import Combine
import CoreLocation

@MainActor
final class NavigationSession: ObservableObject {
    @Published private(set) var state: NavigationState = .idle
    @Published private(set) var nextText = ""
    @Published private(set) var remainingText = ""

    private let locations: LocationSource
    private let planner: RoutePlanning
    private let watch: WatchAlerting
    private let tools: GuidanceTools
    private let backoff: RerouteBackingOff
    private let timer: RepeatingTiming
    private let disconnectLimit = 300.0
    private var route: NavigationRoute?
    private var destination: Destination?
    private var provider = MapProviderKind.vietmap
    private var rerouteTask: Task<Void, Never>?
    private var disconnectedAt: Date?

    init(
        locations: LocationSource,
        planner: RoutePlanning,
        watch: WatchAlerting,
        tools: GuidanceTools,
        backoff: RerouteBackingOff,
        timer: RepeatingTiming
    ) {
        self.locations = locations
        self.planner = planner
        self.watch = watch
        self.tools = tools
        self.backoff = backoff
        self.timer = timer
        locations.onUpdate = { [weak self] in self?.receive($0) }
        locations.onFailure = { [weak self] in self?.fail($0.localizedDescription) }
    }

    func start(_ route: NavigationRoute, to destination: Destination, with provider: MapProviderKind) throws {
        try locations.startTracking()
        self.destination = destination
        self.provider = provider
        backoff.reset()
        disconnectedAt = nil
        tools.signal.reset(at: Date())
        follow(route)
        state = .navigating
        watch.send(tools.composer.departure(route))
        timer.start(every: 2) { [weak self] in self?.checkHealth() }
    }

    func stop() {
        finish(.idle)
    }

    func connectionChanged(isConnected: Bool) {
        disconnectedAt = isConnected ? nil : (disconnectedAt ?? Date())
    }

    private func follow(_ route: NavigationRoute) {
        self.route = route
        tools.tracker.follow(route)
        tools.engine.follow(route)
        tools.offRoute.reset()
        remainingText = tools.composer.distance(route.length)
        nextText = ""
    }

    private func receive(_ location: CLLocation) {
        guard state.isActive else {
            return
        }
        let now = Date()
        let isUsable = tools.signal.isUsable(location, at: now)
        updateSignal(isUsable: isUsable, at: now)
        guard isUsable, state != .rerouting, let match = tools.tracker.match(GeoPoint(location)) else {
            return
        }
        let isOff = tools.offRoute.isOff(match.offset, accuracy: location.horizontalAccuracy)
        if tools.offRoute.register(isOff: isOff) {
            reroute(from: location)
        }
        guard !isOff else {
            nextText = "Đang lệch khỏi tuyến"
            return
        }
        tools.tracker.accept(match)
        guide(at: match.progress, speed: max(0, location.speed))
    }

    private func guide(at progress: Double, speed: Double) {
        guard let route else {
            return
        }
        remainingText = tools.composer.distance(max(0, route.length - progress))
        switch tools.engine.advance(to: progress, speed: speed) {
        case .arrived:
            watch.send("Đã tới nơi")
            finish(.arrived)
            return
        case .maneuver(let alert):
            watch.send(tools.composer.text(for: alert))
        case nil:
            break
        }
        nextText = tools.engine.upcoming(from: progress).map {
            "\(tools.composer.distance($0.remaining)): \(tools.composer.label($0.maneuver))"
        } ?? "Đi tiếp tới điểm đến"
    }

    private func updateSignal(isUsable: Bool, at date: Date) {
        switch tools.signal.update(isUsable: isUsable, at: date) {
        case .lost:
            if state == .navigating {
                state = .weakSignal
            }
            watch.send("GPS yếu, tạm dừng chỉ đường")
        case .recovered:
            if state == .weakSignal {
                state = .navigating
            }
            tools.tracker.searchWholeRoute()
            watch.send("Đã có GPS, chỉ đường tiếp")
        case nil:
            break
        }
    }

    private func reroute(from location: CLLocation) {
        guard rerouteTask == nil, backoff.isAllowed(at: Date()), let destination else {
            return
        }
        state = .rerouting
        let isMoving = location.course >= 0 && location.speed > 2
        let request = RouteRequest(origin: GeoPoint(location),
                                   destination: destination.location,
                                   heading: isMoving ? Int(location.course.rounded()) % 360 : nil)
        rerouteTask = Task { [weak self] in
            await self?.performReroute(request)
        }
    }

    private func performReroute(_ request: RouteRequest) async {
        do {
            let updated = try await planner.plan(request, with: provider)
            guard !Task.isCancelled else {
                return
            }
            backoff.succeeded(at: Date())
            follow(updated)
            watch.send("Đã tính lại đường, còn \(tools.composer.distance(updated.length))")
        } catch {
            guard !Task.isCancelled else {
                return
            }
            registerFailure(error)
        }
        rerouteTask = nil
        state = tools.signal.isWeak ? .weakSignal : .navigating
    }

    private func registerFailure(_ error: Error) {
        let isFirst = backoff.failed(at: Date())
        watch.log("Dẫn đường: chưa tính lại được đường. \(error.localizedDescription)")
        if isFirst {
            watch.send("Lạc đường, chưa tính lại được. Dừng xe và xem điện thoại")
        }
    }

    private func checkHealth() {
        updateSignal(isUsable: false, at: Date())
        if let disconnectedAt, Date().timeIntervalSince(disconnectedAt) > disconnectLimit {
            fail("Đã dừng vì mất kết nối vòng quá 5 phút.")
        }
    }

    private func fail(_ reason: String) {
        guard state.isActive else {
            return
        }
        watch.send("Đã dừng chỉ đường. Xem điện thoại")
        finish(.failed(reason))
    }

    private func finish(_ final: NavigationState) {
        locations.stopTracking()
        timer.stop()
        rerouteTask?.cancel()
        rerouteTask = nil
        route = nil
        destination = nil
        nextText = ""
        remainingText = ""
        state = final
    }
}

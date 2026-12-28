import Combine
import CoreLocation

@MainActor
final class NavigationSession: ObservableObject {
    @Published private(set) var state: NavigationState = .idle
    @Published private(set) var nextText = ""
    @Published private(set) var remainingText = ""
    @Published private(set) var warningText = ""

    private let locations: LocationSource
    private let rerouter: Rerouting
    private let watch: WatchAlerting
    private let tools: GuidanceTools
    private let timer: RepeatingTiming
    private let disconnectLimit = 300.0
    private var route: NavigationRoute?
    private var destination: Destination?
    private var provider = MapProviderKind.vietmap
    private var disconnectedAt: Date?

    init(
        locations: LocationSource,
        rerouter: Rerouting,
        watch: WatchAlerting,
        tools: GuidanceTools,
        timer: RepeatingTiming
    ) {
        self.locations = locations
        self.rerouter = rerouter
        self.watch = watch
        self.tools = tools
        self.timer = timer
        locations.onUpdate = { [weak self] in self?.receive($0) }
        watch.onSuspended = { [weak self] in self?.warnSuspended() }
        locations.onFailure = { [weak self] in self?.fail($0.localizedDescription) }
    }

    func start(_ route: NavigationRoute, to destination: Destination, with provider: MapProviderKind) throws {
        try locations.startTracking()
        watch.beginTrip()
        warningText = ""
        self.destination = destination
        self.provider = provider
        rerouter.reset()
        disconnectedAt = nil
        tools.signal.reset(at: Date())
        follow(route)
        state = .navigating
        watch.send(tools.composer.departure(route), .trip)
        timer.start(every: 2) { [weak self] in self?.checkHealth() }
    }

    func stop() {
        finish(.idle)
    }

    func connectionChanged(isConnected: Bool) {
        disconnectedAt = isConnected ? nil : (disconnectedAt ?? Date())
        if !isConnected {
            watch.disconnected()
        }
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
            finish(.arrived)
            watch.send("Đã tới nơi", .trip)
            return
        case .maneuver(let alert):
            watch.send(tools.composer.text(for: alert), .turn)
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
            watch.send("GPS yếu, tạm dừng chỉ đường", .signal)
        case .recovered:
            if state == .weakSignal {
                state = .navigating
            }
            tools.tracker.searchWholeRoute()
            watch.send("Đã có GPS, chỉ đường tiếp", .signal)
        case nil:
            break
        }
    }

    private func reroute(from location: CLLocation) {
        guard rerouter.isReady, let destination else {
            return
        }
        state = .rerouting
        let isMoving = location.course >= 0 && location.speed > 2
        let heading = isMoving ? Int(location.course.rounded()) % 360 : nil
        let request = RouteRequest(origin: GeoPoint(location), destination: destination.location, heading: heading)
        rerouter.begin(request, with: provider) { [weak self] in self?.finishReroute($0) }
    }

    private func finishReroute(_ outcome: RerouteOutcome) {
        state = tools.signal.isWeak ? .weakSignal : .navigating
        switch outcome {
        case .success(let updated):
            follow(updated)
            watch.cancelPending()
            watch.send("Đã tính lại đường, còn \(tools.composer.distance(updated.length))", .reroute)
        case .failure(let error, let isFirst):
            watch.log("Dẫn đường: chưa tính lại được đường. \(error.localizedDescription)")
            if isFirst {
                watch.send("Lạc đường. Dừng xe và xem điện thoại", .lost)
            }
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
        finish(.failed(reason))
        watch.send("Đã dừng chỉ đường. Xem điện thoại", .trip)
    }

    private func warnSuspended() {
        warningText = "Vòng mất kết nối 2 lần ngay sau khi nhận tin. App đã ngừng gửi tin đến hết chuyến."
    }

    private func finish(_ final: NavigationState) {
        locations.stopTracking()
        watch.cancelPending()
        timer.stop()
        rerouter.cancel()
        route = nil
        destination = nil
        nextText = ""
        remainingText = ""
        state = final
    }
}

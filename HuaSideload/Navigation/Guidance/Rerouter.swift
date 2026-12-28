import Foundation

enum RerouteOutcome {
    case success(NavigationRoute)
    case failure(Error, isFirst: Bool)
}

@MainActor
protocol Rerouting: AnyObject {
    var isReady: Bool { get }
    func reset()
    func cancel()
    func begin(_ request: RouteRequest, with provider: MapProviderKind, _ completion: @escaping @MainActor (RerouteOutcome) -> Void)
}

@MainActor
final class Rerouter: Rerouting {
    private let planner: RoutePlanning
    private let backoff: RerouteBackingOff
    private var task: Task<Void, Never>?

    init(planner: RoutePlanning, backoff: RerouteBackingOff) {
        self.planner = planner
        self.backoff = backoff
    }

    var isReady: Bool { task == nil && backoff.isAllowed(at: Date()) }

    func reset() {
        cancel()
        backoff.reset()
    }

    func cancel() {
        task?.cancel()
        task = nil
    }

    func begin(_ request: RouteRequest, with provider: MapProviderKind, _ completion: @escaping @MainActor (RerouteOutcome) -> Void) {
        task = Task { [weak self] in
            await self?.perform(request, provider, completion)
        }
    }

    private func perform(_ request: RouteRequest, _ provider: MapProviderKind, _ completion: @MainActor (RerouteOutcome) -> Void) async {
        do {
            let route = try await planner.plan(request, with: provider)
            guard !Task.isCancelled else {
                return
            }
            task = nil
            backoff.succeeded(at: Date())
            completion(.success(route))
        } catch {
            guard !Task.isCancelled else {
                return
            }
            task = nil
            completion(.failure(error, isFirst: backoff.failed(at: Date())))
        }
    }
}

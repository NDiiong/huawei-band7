import Foundation

protocol RoutePlanning {
    func plan(_ request: RouteRequest, with provider: MapProviderKind) async throws -> NavigationRoute
}

final class RoutePlanner: RoutePlanning {
    private let providers: MapProviderResolving
    private let builder: RouteBuilding

    init(providers: MapProviderResolving, builder: RouteBuilding) {
        self.providers = providers
        self.builder = builder
    }

    func plan(_ request: RouteRequest, with provider: MapProviderKind) async throws -> NavigationRoute {
        try builder.build(await providers.provider(for: provider).route(request))
    }
}

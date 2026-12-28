import Foundation

protocol RouteBuilding {
    func build(_ route: ProviderRoute) throws -> NavigationRoute
}

final class RouteBuilder: RouteBuilding {
    private let calculator: GeoCalculating
    private let resolver: TurnResolving

    init(calculator: GeoCalculating, resolver: TurnResolving) {
        self.calculator = calculator
        self.resolver = resolver
    }

    func build(_ route: ProviderRoute) throws -> NavigationRoute {
        guard route.points.count > 1 else {
            throw NavigationError.noRoute
        }
        let cumulative = cumulativeDistances(route.points)
        let maneuvers = try route.steps.dropFirst().compactMap { step -> Maneuver? in
            guard route.points.indices.contains(step.startIndex) else {
                throw NavigationError.invalidResponse
            }
            guard let kind = resolver.kind(of: step, points: route.points, cumulative: cumulative) else {
                return nil
            }
            return Maneuver(kind: kind, distanceAlong: cumulative[step.startIndex], streetName: step.streetName, instruction: step.instruction)
        }
        return NavigationRoute(points: route.points,
                               cumulative: cumulative,
                               maneuvers: maneuvers.sorted { $0.distanceAlong < $1.distanceAlong },
                               duration: route.duration)
    }

    private func cumulativeDistances(_ points: [GeoPoint]) -> [Double] {
        var total = 0.0
        var distances = [0.0]
        for index in 1..<points.count {
            total += calculator.distance(points[index - 1], points[index])
            distances.append(total)
        }
        return distances
    }
}

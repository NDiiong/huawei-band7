import Foundation

struct RouteMatch {
    let progress: Double
    let offset: Double
}

protocol RouteTracking: AnyObject {
    func follow(_ route: NavigationRoute)
    func searchWholeRoute()
    func match(_ point: GeoPoint) -> RouteMatch?
    func accept(_ match: RouteMatch)
}

final class RouteTracker: RouteTracking {
    private let calculator: GeoCalculating
    private let lookBehind = 60.0
    private let lookAhead = 400.0
    private var route: NavigationRoute?
    private var progress: Double?

    init(calculator: GeoCalculating) {
        self.calculator = calculator
    }

    func follow(_ route: NavigationRoute) {
        self.route = route
        progress = nil
    }

    func searchWholeRoute() {
        progress = nil
    }

    func match(_ point: GeoPoint) -> RouteMatch? {
        guard let route else {
            return nil
        }
        let lower = progress.map { $0 - lookBehind } ?? 0
        let upper = progress.map { $0 + lookAhead } ?? route.length
        var best: RouteMatch?
        for index in 1..<route.points.count where route.cumulative[index] >= lower && route.cumulative[index - 1] <= upper {
            let projection = calculator.project(point, from: route.points[index - 1], to: route.points[index])
            guard projection.offset < (best?.offset ?? .infinity) else {
                continue
            }
            let segment = route.cumulative[index] - route.cumulative[index - 1]
            best = RouteMatch(progress: route.cumulative[index - 1] + segment * projection.fraction, offset: projection.offset)
        }
        return best
    }

    func accept(_ match: RouteMatch) {
        progress = match.progress
    }
}

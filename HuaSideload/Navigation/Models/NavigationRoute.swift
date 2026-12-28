import Foundation

struct ProviderStep {
    let startIndex: Int
    let streetName: String
    let instruction: String
    let hint: ManeuverHint
}

struct ProviderRoute {
    let points: [GeoPoint]
    let steps: [ProviderStep]
    let duration: TimeInterval
}

struct Maneuver: Equatable {
    let kind: ManeuverKind
    let distanceAlong: Double
    let streetName: String
    let instruction: String
}

struct NavigationRoute {
    let points: [GeoPoint]
    let cumulative: [Double]
    let maneuvers: [Maneuver]
    let duration: TimeInterval

    var length: Double { cumulative.last ?? 0 }
}

struct RouteRequest {
    let origin: GeoPoint
    let destination: GeoPoint
    let heading: Int?
}

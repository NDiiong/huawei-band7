import Foundation

enum GuidanceStage: Int {
    case far = 1
    case near
    case now
}

struct ManeuverAlert: Equatable {
    let maneuver: Maneuver
    let stage: GuidanceStage
    let remaining: Double
    let following: Maneuver?
}

enum GuidanceEvent: Equatable {
    case maneuver(ManeuverAlert)
    case arrived
}

protocol GuidanceEngine: AnyObject {
    func follow(_ route: NavigationRoute)
    func advance(to progress: Double, speed: Double) -> GuidanceEvent?
    func upcoming(from progress: Double) -> (maneuver: Maneuver, remaining: Double)?
}

final class DistanceGuidanceEngine: GuidanceEngine {
    private let farDistance = 300.0
    private let nearDistance = 100.0
    private let firstNearDistance = 150.0
    private let nowRange = 25.0...45.0
    private let nowSeconds = 3.0
    private let quietMargin = 15.0
    private let passedDistance = 10.0
    private let missedDistance = 40.0
    private let arrivalDistance = 30.0
    private let combineDistance = 150.0
    private var route: NavigationRoute?
    private var nextIndex = 0
    private var lastStage = 0

    func follow(_ route: NavigationRoute) {
        self.route = route
        nextIndex = 0
        lastStage = 0
    }

    func advance(to progress: Double, speed: Double) -> GuidanceEvent? {
        guard let route else {
            return nil
        }
        if route.length - progress <= arrivalDistance {
            return .arrived
        }
        skipPassed(route, progress)
        guard nextIndex < route.maneuvers.count else {
            return nil
        }
        let maneuver = route.maneuvers[nextIndex]
        let remaining = max(0, maneuver.distanceAlong - progress)
        guard let stage = currentStage(remaining, speed), stage.rawValue > lastStage else {
            return nil
        }
        lastStage = stage.rawValue
        return .maneuver(ManeuverAlert(maneuver: maneuver, stage: stage, remaining: remaining, following: following(route, maneuver)))
    }

    func upcoming(from progress: Double) -> (maneuver: Maneuver, remaining: Double)? {
        guard let route, nextIndex < route.maneuvers.count else {
            return nil
        }
        let maneuver = route.maneuvers[nextIndex]
        return (maneuver, max(0, maneuver.distanceAlong - progress))
    }

    private func skipPassed(_ route: NavigationRoute, _ progress: Double) {
        while nextIndex < route.maneuvers.count, progress > route.maneuvers[nextIndex].distanceAlong + allowedOvershoot(route) {
            nextIndex += 1
            lastStage = 0
        }
    }

    private func allowedOvershoot(_ route: NavigationRoute) -> Double {
        guard lastStage < GuidanceStage.now.rawValue else {
            return passedDistance
        }
        guard nextIndex + 1 < route.maneuvers.count else {
            return missedDistance
        }
        let gap = route.maneuvers[nextIndex + 1].distanceAlong - route.maneuvers[nextIndex].distanceAlong
        return max(passedDistance, min(missedDistance, gap / 2))
    }

    private func currentStage(_ remaining: Double, _ speed: Double) -> GuidanceStage? {
        let now = min(nowRange.upperBound, max(nowRange.lowerBound, speed * nowSeconds))
        if remaining <= now {
            return .now
        }
        if remaining <= now + quietMargin {
            return nil
        }
        let nearLimit = lastStage == 0 ? firstNearDistance : nearDistance
        if remaining <= nearLimit {
            return .near
        }
        return remaining <= farDistance ? .far : nil
    }

    private func following(_ route: NavigationRoute, _ maneuver: Maneuver) -> Maneuver? {
        let index = nextIndex + 1
        guard index < route.maneuvers.count else {
            return nil
        }
        let candidate = route.maneuvers[index]
        return candidate.distanceAlong - maneuver.distanceAlong <= combineDistance ? candidate : nil
    }
}

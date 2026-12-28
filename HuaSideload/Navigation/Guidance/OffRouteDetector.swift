import Foundation

protocol OffRouteDetecting: AnyObject {
    func reset()
    func isOff(_ offset: Double, accuracy: Double) -> Bool
    func register(isOff: Bool) -> Bool
}

final class OffRouteDetector: OffRouteDetecting {
    private let allowedOffset = 40.0
    private let requiredFixes = 3
    private var fixes = 0

    func reset() {
        fixes = 0
    }

    func isOff(_ offset: Double, accuracy: Double) -> Bool {
        offset > max(allowedOffset, accuracy)
    }

    func register(isOff: Bool) -> Bool {
        fixes = isOff ? fixes + 1 : 0
        return fixes >= requiredFixes
    }
}

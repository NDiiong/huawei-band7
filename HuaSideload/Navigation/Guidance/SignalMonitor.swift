import CoreLocation

enum SignalChange {
    case lost
    case recovered
}

protocol SignalMonitoring: AnyObject {
    var isWeak: Bool { get }
    func reset(at date: Date)
    func isUsable(_ location: CLLocation, at date: Date) -> Bool
    func update(isUsable: Bool, at date: Date) -> SignalChange?
}

final class SignalMonitor: SignalMonitoring {
    private(set) var isWeak = false
    private let maximumAccuracy = 50.0
    private let maximumAge = 10.0
    private let weakAfter = 12.0
    private var lastUsable = Date.distantPast

    func reset(at date: Date) {
        isWeak = false
        lastUsable = date
    }

    func isUsable(_ location: CLLocation, at date: Date) -> Bool {
        let accuracy = location.horizontalAccuracy
        return accuracy >= 0 && accuracy <= maximumAccuracy && date.timeIntervalSince(location.timestamp) <= maximumAge
    }

    func update(isUsable: Bool, at date: Date) -> SignalChange? {
        if isUsable {
            lastUsable = date
            guard isWeak else {
                return nil
            }
            isWeak = false
            return .recovered
        }
        guard !isWeak, date.timeIntervalSince(lastUsable) >= weakAfter else {
            return nil
        }
        isWeak = true
        return .lost
    }
}

import Foundation

protocol RerouteBackingOff: AnyObject {
    func reset()
    func isAllowed(at date: Date) -> Bool
    func succeeded(at date: Date)
    func failed(at date: Date) -> Bool
}

final class RerouteBackoff: RerouteBackingOff {
    private let delays = [15.0, 30.0, 60.0]
    private var allowedAt = Date.distantPast
    private var failures = 0

    func reset() {
        allowedAt = .distantPast
        failures = 0
    }

    func isAllowed(at date: Date) -> Bool {
        date >= allowedAt
    }

    func succeeded(at date: Date) {
        failures = 0
        allowedAt = date.addingTimeInterval(delays[0])
    }

    func failed(at date: Date) -> Bool {
        allowedAt = date.addingTimeInterval(delays[min(failures, delays.count - 1)])
        failures += 1
        return failures == 1
    }
}

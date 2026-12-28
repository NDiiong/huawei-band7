import Foundation

protocol BandHealthGuarding: AnyObject {
    var isTripped: Bool { get }
    func reset()
    func recordSent(at date: Date)
    func recordDisconnect(at date: Date) -> Bool
}

final class BandHealthGuard: BandHealthGuarding {
    private(set) var isTripped = false
    private let suspiciousDelay = 10.0
    private let maximumSuspicions = 2
    private var lastSentAt: Date?
    private var suspicions = 0

    func reset() {
        isTripped = false
        lastSentAt = nil
        suspicions = 0
    }

    func recordSent(at date: Date) {
        lastSentAt = date
    }

    func recordDisconnect(at date: Date) -> Bool {
        guard !isTripped, let sent = lastSentAt else {
            return false
        }
        lastSentAt = nil
        guard date.timeIntervalSince(sent) <= suspiciousDelay else {
            return false
        }
        suspicions += 1
        isTripped = suspicions >= maximumSuspicions
        return isTripped
    }
}

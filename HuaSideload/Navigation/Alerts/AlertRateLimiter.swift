import Foundation

protocol AlertRateLimiting: AnyObject {
    func reset()
    func accepts(_ kind: WatchAlertKind, at date: Date) -> Bool
    func delay(for kind: WatchAlertKind, at date: Date) -> TimeInterval
    func recordSent(at date: Date)
}

final class AlertRateLimiter: AlertRateLimiting {
    private let minimumGap = 2.0
    private let window = 60.0
    private let maximumPerWindow = 10
    private let maximumRoutinePerWindow = 6
    private var acceptedAt: [WatchAlertKind: Date] = [:]
    private var sentAt: [Date] = []

    func reset() {
        acceptedAt = [:]
    }

    func accepts(_ kind: WatchAlertKind, at date: Date) -> Bool {
        if let last = acceptedAt[kind], date.timeIntervalSince(last) < kind.minimumGap {
            return false
        }
        acceptedAt[kind] = date
        return true
    }

    func delay(for kind: WatchAlertKind, at date: Date) -> TimeInterval {
        sentAt.removeAll { date.timeIntervalSince($0) >= window }
        let limit = kind.isPriority ? maximumPerWindow : maximumRoutinePerWindow
        let gapDelay = sentAt.last.map { minimumGap - date.timeIntervalSince($0) } ?? 0
        guard sentAt.count >= limit else {
            return max(0, gapDelay)
        }
        let blocking = sentAt[sentAt.count - limit]
        return max(gapDelay, window - date.timeIntervalSince(blocking))
    }

    func recordSent(at date: Date) {
        sentAt.append(date)
    }
}

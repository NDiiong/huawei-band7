import Foundation

protocol AlertQueueing: AnyObject {
    func clear()
    func add(_ alert: WatchAlert)
    func next(at date: Date) -> WatchAlert?
    func remove(_ kind: WatchAlertKind)
}

final class AlertQueue: AlertQueueing {
    private let maximumAge = 5.0
    private var alerts: [WatchAlert] = []

    func clear() {
        alerts = []
    }

    func add(_ alert: WatchAlert) {
        remove(alert.kind)
        alerts.append(alert)
    }

    func next(at date: Date) -> WatchAlert? {
        alerts.removeAll { date.timeIntervalSince($0.createdAt) > maximumAge }
        return alerts.first { $0.kind.isPriority } ?? alerts.first
    }

    func remove(_ kind: WatchAlertKind) {
        alerts.removeAll { $0.kind == kind }
    }
}

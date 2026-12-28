import Foundation

@MainActor
protocol WatchAlerting: AnyObject {
    var onSuspended: (() -> Void)? { get set }
    func beginTrip()
    func cancelPending()
    func send(_ text: String, _ kind: WatchAlertKind)
    func disconnected()
    func log(_ text: String)
}

struct AlertTools {
    let limiter: AlertTextLimiting
    let rate: AlertRateLimiting
    let queue: AlertQueueing
    let health: BandHealthGuarding
}

@MainActor
final class WatchAlertSink: WatchAlerting {
    weak var host: WatchFeatureHost?
    var onSuspended: (() -> Void)?

    private let title = "Dẫn đường"
    private let tools: AlertTools
    private var delivery: Task<Void, Never>?

    init(tools: AlertTools) {
        self.tools = tools
    }

    func beginTrip() {
        cancelPending()
        tools.rate.reset()
        tools.health.reset()
    }

    func cancelPending() {
        delivery?.cancel()
        delivery = nil
        tools.queue.clear()
    }

    func send(_ text: String, _ kind: WatchAlertKind) {
        let now = Date()
        let limited = tools.limiter.limit(text)
        guard !limited.isEmpty, canDeliver, tools.rate.accepts(kind, at: now) else {
            return
        }
        tools.queue.add(WatchAlert(text: limited, kind: kind, createdAt: now))
        deliver()
    }

    func disconnected() {
        cancelPending()
        guard tools.health.recordDisconnect(at: Date()) else {
            return
        }
        log("Dẫn đường: ngừng gửi tin vì vòng mất kết nối 2 lần ngay sau khi nhận tin.")
        onSuspended?()
    }

    func log(_ text: String) {
        host?.log(.info, text)
    }

    private var canDeliver: Bool { (host?.isPaired ?? false) && !tools.health.isTripped }

    private func deliver() {
        delivery?.cancel()
        delivery = nil
        let now = Date()
        guard canDeliver, let alert = tools.queue.next(at: now) else {
            return
        }
        let delay = tools.rate.delay(for: alert.kind, at: now)
        guard delay <= 0 else {
            schedule(after: delay)
            return
        }
        tools.queue.remove(alert.kind)
        tools.rate.recordSent(at: now)
        tools.health.recordSent(at: now)
        host?.notify(title: title, text: alert.text)
        deliver()
    }

    private func schedule(after delay: TimeInterval) {
        delivery = Task { [weak self] in
            try? await Task.sleep(for: .seconds(delay))
            guard !Task.isCancelled else {
                return
            }
            self?.deliver()
        }
    }
}

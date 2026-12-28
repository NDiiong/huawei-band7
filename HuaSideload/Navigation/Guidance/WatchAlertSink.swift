import Foundation

@MainActor
protocol WatchAlerting: AnyObject {
    var isConnected: Bool { get }
    func send(_ text: String)
    func log(_ text: String)
}

@MainActor
final class WatchAlertSink: WatchAlerting {
    weak var host: WatchFeatureHost?
    private let title = "Dẫn đường"

    var isConnected: Bool { host?.isPaired ?? false }

    func send(_ text: String) {
        host?.notify(title: title, text: text)
    }

    func log(_ text: String) {
        host?.log(.info, text)
    }
}

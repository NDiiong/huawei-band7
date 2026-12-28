import SwiftUI

@MainActor
final class NavigationFeature: WatchFeature {
    private let model: NavigationViewModel
    private let session: NavigationSession
    private let watch: WatchAlertSink

    init(model: NavigationViewModel, session: NavigationSession, watch: WatchAlertSink) {
        self.model = model
        self.session = session
        self.watch = watch
    }

    var watchPackages: [String] { [] }

    func attach(to host: WatchFeatureHost) {
        watch.host = host
    }

    func watchPaired() {
        session.connectionChanged(isConnected: true)
    }

    func connectionLost() {
        session.connectionChanged(isConnected: false)
    }

    func handle(_ message: [String: Any], from package: String) async -> Bool {
        false
    }

    func sections() -> AnyView {
        AnyView(NavigationSections(model: model, session: session))
    }
}

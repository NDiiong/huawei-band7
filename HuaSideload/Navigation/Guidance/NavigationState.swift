enum NavigationState: Equatable {
    case idle
    case navigating
    case rerouting
    case weakSignal
    case arrived
    case failed(String)

    var isActive: Bool {
        switch self {
        case .navigating, .rerouting, .weakSignal: return true
        case .idle, .arrived, .failed: return false
        }
    }
}

struct GuidanceTools {
    let tracker: RouteTracking
    let engine: GuidanceEngine
    let composer: AlertComposing
    let signal: SignalMonitoring
    let offRoute: OffRouteDetecting
}

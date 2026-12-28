import Foundation

enum WatchAlertKind: Hashable {
    case turn
    case trip
    case signal
    case reroute
    case lost

    var isPriority: Bool { self == .turn || self == .trip }

    var minimumGap: TimeInterval {
        switch self {
        case .turn, .trip: return 0
        case .signal: return 120
        case .reroute, .lost: return 60
        }
    }
}

struct WatchAlert {
    let text: String
    let kind: WatchAlertKind
    let createdAt: Date
}

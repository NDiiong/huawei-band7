enum TurnArrow {
    case straight
    case slightLeft
    case slightRight
    case left
    case right
    case sharpLeft
    case sharpRight
    case uTurn

    var symbol: String {
        switch self {
        case .straight: return "↑"
        case .slightLeft: return "↖"
        case .slightRight: return "↗"
        case .left, .sharpLeft: return "←"
        case .right, .sharpRight: return "→"
        case .uTurn: return "↓"
        }
    }

    var phrase: String {
        switch self {
        case .straight: return "Đi thẳng"
        case .slightLeft: return "Chếch trái"
        case .slightRight: return "Chếch phải"
        case .left: return "Rẽ trái"
        case .right: return "Rẽ phải"
        case .sharpLeft: return "Rẽ gắt trái"
        case .sharpRight: return "Rẽ gắt phải"
        case .uTurn: return "Quay đầu"
        }
    }
}

enum ManeuverKind: Equatable {
    case turn(TurnArrow)
    case roundabout
    case notice
}

enum ManeuverHint: Equatable {
    case none
    case skip
    case resolved(ManeuverKind)
}

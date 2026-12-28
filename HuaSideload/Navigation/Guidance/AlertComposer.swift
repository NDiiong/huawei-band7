import Foundation

protocol AlertComposing {
    func text(for alert: ManeuverAlert) -> String
    func departure(_ route: NavigationRoute) -> String
    func distance(_ meters: Double) -> String
    func label(_ maneuver: Maneuver) -> String
}

final class AlertComposer: AlertComposing {
    private let maximumBytes = 70

    func text(for alert: ManeuverAlert) -> String {
        let main = alert.stage == .now ? nowText(alert.maneuver) : approachText(alert)
        guard let following = alert.following else {
            return limited(main)
        }
        let gap = following.distanceAlong - alert.maneuver.distanceAlong
        let suffix = ", rồi \(symbol(following.kind)) \(distance(gap))"
        return limited(main, reserved: suffix.utf8.count) + suffix
    }

    func departure(_ route: NavigationRoute) -> String {
        let minutes = max(1, Int((route.duration / 60).rounded()))
        return "Bắt đầu: \(distance(route.length)), \(minutes) phút"
    }

    func distance(_ meters: Double) -> String {
        if meters >= 995 {
            return String(format: "%.1f km", meters / 1000).replacingOccurrences(of: ".", with: ",")
        }
        return "\(max(10, Int((meters / 10).rounded()) * 10)) m"
    }

    func label(_ maneuver: Maneuver) -> String {
        joined([symbol(maneuver.kind), place(maneuver)])
    }

    private func approachText(_ alert: ManeuverAlert) -> String {
        joined([symbol(alert.maneuver.kind), distance(alert.remaining), place(alert.maneuver)])
    }

    private func nowText(_ maneuver: Maneuver) -> String {
        switch maneuver.kind {
        case .turn(let arrow):
            let isUnnamed = maneuver.streetName.isEmpty && !maneuver.instruction.isEmpty
            let action = isUnnamed ? maneuver.instruction : arrow.phrase
            return joined([arrow.symbol, action, maneuver.streetName])
        case .roundabout, .notice:
            return label(maneuver)
        }
    }

    private func symbol(_ kind: ManeuverKind) -> String {
        switch kind {
        case .turn(let arrow): return arrow.symbol
        case .roundabout: return "Vòng xoay"
        case .notice: return "Chú ý"
        }
    }

    private func place(_ maneuver: Maneuver) -> String {
        switch maneuver.kind {
        case .turn(let arrow):
            if maneuver.streetName.isEmpty {
                return maneuver.instruction.isEmpty ? arrow.phrase : maneuver.instruction
            }
            return needsPhrase(arrow) ? joined([arrow.phrase, maneuver.streetName]) : maneuver.streetName
        case .roundabout, .notice: return maneuver.instruction.isEmpty ? maneuver.streetName : maneuver.instruction
        }
    }

    private func needsPhrase(_ arrow: TurnArrow) -> Bool {
        arrow == .uTurn || arrow == .sharpLeft || arrow == .sharpRight
    }

    private func joined(_ parts: [String]) -> String {
        parts.filter { !$0.isEmpty }.joined(separator: " ")
    }

    private func limited(_ text: String, reserved: Int = 0) -> String {
        let singleLine = text.replacingOccurrences(of: "\n", with: ". ")
        let limit = maximumBytes - reserved
        guard singleLine.utf8.count > limit else {
            return singleLine
        }
        var result = ""
        for character in singleLine {
            guard result.utf8.count + String(character).utf8.count + 3 <= limit else {
                break
            }
            result.append(character)
        }
        return result + "…"
    }
}

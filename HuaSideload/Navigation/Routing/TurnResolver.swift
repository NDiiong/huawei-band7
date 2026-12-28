import Foundation

protocol TurnResolving {
    func kind(of step: ProviderStep, points: [GeoPoint], cumulative: [Double]) -> ManeuverKind?
}

final class TurnResolver: TurnResolving {
    private let calculator: GeoCalculating
    private let sampleDistance = 20.0
    private let roundaboutWords = ["vòng xoay", "vòng xuyến", "bùng binh", "roundabout"]

    init(calculator: GeoCalculating) {
        self.calculator = calculator
    }

    func kind(of step: ProviderStep, points: [GeoPoint], cumulative: [Double]) -> ManeuverKind? {
        if step.hint == .skip {
            return nil
        }
        if case .resolved(let kind) = step.hint {
            return kind
        }
        let text = step.instruction.lowercased()
        if roundaboutWords.contains(where: { text.contains($0) }) {
            return .roundabout
        }
        let shape = shapeArrow(at: step.startIndex, points: points, cumulative: cumulative)
        if shape != .straight {
            return .turn(shape)
        }
        return sideMentioned(in: text).map { ManeuverKind.turn($0) }
    }

    private func shapeArrow(at index: Int, points: [GeoPoint], cumulative: [Double]) -> TurnArrow {
        let position = cumulative[index]
        let before = point(at: position - sampleDistance, points: points, cumulative: cumulative)
        let after = point(at: position + sampleDistance, points: points, cumulative: cumulative)
        guard before != points[index], after != points[index] else {
            return .straight
        }
        let turn = calculator.bearing(points[index], after) - calculator.bearing(before, points[index])
        return angleArrow(normalized(turn))
    }

    private func angleArrow(_ angle: Double) -> TurnArrow {
        let isLeft = angle < 0
        switch abs(angle) {
        case ..<25: return .straight
        case ..<55: return isLeft ? .slightLeft : .slightRight
        case ..<130: return isLeft ? .left : .right
        case ..<165: return isLeft ? .sharpLeft : .sharpRight
        default: return .uTurn
        }
    }

    private func sideMentioned(in text: String) -> TurnArrow? {
        let left = text.contains("bên trái") || text.contains("rẽ trái") || text.contains("chếch trái")
        let right = text.contains("bên phải") || text.contains("rẽ phải") || text.contains("chếch phải")
        guard left != right else {
            return nil
        }
        return left ? .slightLeft : .slightRight
    }

    private func normalized(_ angle: Double) -> Double {
        let wrapped = angle.truncatingRemainder(dividingBy: 360)
        if wrapped > 180 {
            return wrapped - 360
        }
        return wrapped < -180 ? wrapped + 360 : wrapped
    }

    private func point(at distance: Double, points: [GeoPoint], cumulative: [Double]) -> GeoPoint {
        guard distance > 0, let upper = cumulative.firstIndex(where: { $0 >= distance }), upper > 0 else {
            return distance > 0 ? points[points.count - 1] : points[0]
        }
        let span = cumulative[upper] - cumulative[upper - 1]
        let fraction = span > 0 ? (distance - cumulative[upper - 1]) / span : 0
        return calculator.interpolate(points[upper - 1], points[upper], fraction)
    }
}

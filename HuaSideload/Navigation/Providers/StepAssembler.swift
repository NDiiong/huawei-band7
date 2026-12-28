import Foundation

struct EncodedStep {
    let polyline: String
    let streetName: String
    let instruction: String
    let hint: ManeuverHint
}

protocol StepAssembling {
    func assemble(_ steps: [EncodedStep], duration: TimeInterval) throws -> ProviderRoute
}

final class StepAssembler: StepAssembling {
    private let decoder: PolylineDecoding

    init(decoder: PolylineDecoding) {
        self.decoder = decoder
    }

    func assemble(_ steps: [EncodedStep], duration: TimeInterval) throws -> ProviderRoute {
        var points: [GeoPoint] = []
        var result: [ProviderStep] = []
        for step in steps {
            let segment = try decoder.decode(step.polyline)
            guard let first = segment.first else {
                continue
            }
            let isJoined = points.last == first
            let start = isJoined ? points.count - 1 : points.count
            points.append(contentsOf: isJoined ? Array(segment.dropFirst()) : segment)
            result.append(ProviderStep(startIndex: start, streetName: step.streetName, instruction: step.instruction, hint: step.hint))
        }
        return ProviderRoute(points: points, steps: result, duration: duration)
    }
}

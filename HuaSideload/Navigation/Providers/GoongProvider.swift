import Foundation

final class GoongProvider: BaseMapProvider {
    private let host = "https://rsapi.goong.io"
    private let assembler: StepAssembling

    init(client: HTTPClient, keys: APIKeyStoring, decoder: PolylineDecoding, assembler: StepAssembling) {
        self.assembler = assembler
        super.init(kind: .goong, client: client, keys: keys, decoder: decoder)
    }

    override func search(_ text: String, near origin: GeoPoint) async throws -> [PlaceSuggestion] {
        let request = try getRequest("\(host)/Place/AutoComplete", [
            URLQueryItem(name: "api_key", value: try apiKey()),
            URLQueryItem(name: "input", value: text),
            URLQueryItem(name: "location", value: origin.queryValue)
        ])
        let response = try await fetch(GoongAutocompleteResponse.self, request)
        return (response.predictions ?? []).map { item in
            PlaceSuggestion(id: item.placeId,
                            title: item.formatting?.mainText ?? item.description,
                            subtitle: item.formatting?.secondaryText ?? "",
                            location: nil)
        }
    }

    override func resolve(_ suggestion: PlaceSuggestion) async throws -> Destination {
        let request = try getRequest("\(host)/Place/Detail", [
            URLQueryItem(name: "api_key", value: try apiKey()),
            URLQueryItem(name: "place_id", value: suggestion.id)
        ])
        let location = try await fetch(GoongPlaceResponse.self, request).result.geometry.location
        return Destination(name: suggestion.title, location: GeoPoint(latitude: location.lat, longitude: location.lng))
    }

    override func route(_ request: RouteRequest) async throws -> ProviderRoute {
        let httpRequest = try getRequest("\(host)/v2/direction", [
            URLQueryItem(name: "api_key", value: try apiKey()),
            URLQueryItem(name: "origin", value: request.origin.queryValue),
            URLQueryItem(name: "destination", value: request.destination.queryValue),
            URLQueryItem(name: "vehicle", value: "bike")
        ])
        let response = try await fetch(GoongDirectionResponse.self, httpRequest)
        guard let legs = response.routes?.first?.legs, !legs.isEmpty else {
            throw NavigationError.noRoute
        }
        let steps = legs.flatMap { $0.steps ?? [] }.map { step in
            EncodedStep(polyline: step.polyline?.points ?? "",
                        streetName: "",
                        instruction: plainText(step.instruction ?? ""),
                        hint: .none)
        }
        return try assembler.assemble(steps, duration: legs.reduce(0) { $0 + ($1.duration?.value ?? 0) })
    }

    private func plainText(_ html: String) -> String {
        html.replacingOccurrences(of: "<[^>]+>", with: " ", options: .regularExpression)
            .replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespaces)
    }
}

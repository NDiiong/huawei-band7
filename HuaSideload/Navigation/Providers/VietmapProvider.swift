import Foundation

final class VietmapProvider: BaseMapProvider {
    private let host = "https://maps.vietmap.vn/api"
    private let unnamedStreet = "đường không tên"

    init(client: HTTPClient, keys: APIKeyStoring, decoder: PolylineDecoding) {
        super.init(kind: .vietmap, client: client, keys: keys, decoder: decoder)
    }

    override func search(_ text: String, near origin: GeoPoint) async throws -> [PlaceSuggestion] {
        let request = try getRequest("\(host)/autocomplete/v4", [
            URLQueryItem(name: "apikey", value: try apiKey()),
            URLQueryItem(name: "text", value: text),
            URLQueryItem(name: "focus", value: origin.queryValue),
            URLQueryItem(name: "display_type", value: "1")
        ])
        return try await fetch([VietmapSuggestion].self, request).map { item in
            let name = item.name ?? ""
            return PlaceSuggestion(id: item.refId,
                                   title: name.isEmpty ? (item.display ?? "") : name,
                                   subtitle: item.address ?? "",
                                   location: nil)
        }
    }

    override func resolve(_ suggestion: PlaceSuggestion) async throws -> Destination {
        let request = try getRequest("\(host)/place/v4", [
            URLQueryItem(name: "apikey", value: try apiKey()),
            URLQueryItem(name: "refid", value: suggestion.id)
        ])
        let place = try await fetch(VietmapPlace.self, request)
        return Destination(name: suggestion.title, location: GeoPoint(latitude: place.lat, longitude: place.lng))
    }

    override func route(_ request: RouteRequest) async throws -> ProviderRoute {
        var items = [
            URLQueryItem(name: "apikey", value: try apiKey()),
            URLQueryItem(name: "point", value: request.origin.queryValue),
            URLQueryItem(name: "point", value: request.destination.queryValue),
            URLQueryItem(name: "vehicle", value: "motorcycle"),
            URLQueryItem(name: "points_encoded", value: "true")
        ]
        if let heading = request.heading {
            items.append(URLQueryItem(name: "heading", value: String(heading)))
        }
        let response = try await fetch(VietmapRouteResponse.self, try getRequest("\(host)/route/v4", items))
        try check(response.code)
        guard let path = response.paths?.first else {
            throw NavigationError.noRoute
        }
        return ProviderRoute(points: try decoder.decode(path.points),
                             steps: try path.instructions.map(step),
                             duration: path.time / 1000)
    }

    private func check(_ code: String) throws {
        switch code {
        case "OK": return
        case "ZERO_RESULTS": throw NavigationError.noRoute
        case "OVER_DAILY_LIMIT": throw NavigationError.quotaExceeded(kind.title)
        default: throw NavigationError.invalidResponse
        }
    }

    private func step(_ instruction: VietmapRouteResponse.Instruction) throws -> ProviderStep {
        guard let start = instruction.interval.first else {
            throw NavigationError.invalidResponse
        }
        let street = instruction.streetName ?? ""
        return ProviderStep(startIndex: start,
                            streetName: street.lowercased() == unnamedStreet ? "" : street,
                            instruction: instruction.text ?? "",
                            hint: hint(for: instruction.sign))
    }

    private func hint(for sign: Int) -> ManeuverHint {
        switch sign {
        case 0, 4: return .skip
        case 6: return .resolved(.roundabout)
        default: return .none
        }
    }
}

import Foundation

class BaseMapProvider: MapProvider {
    let kind: MapProviderKind
    let decoder: PolylineDecoding
    private let client: HTTPClient
    private let keys: APIKeyStoring

    init(kind: MapProviderKind, client: HTTPClient, keys: APIKeyStoring, decoder: PolylineDecoding) {
        self.kind = kind
        self.client = client
        self.keys = keys
        self.decoder = decoder
    }

    func search(_ text: String, near origin: GeoPoint) async throws -> [PlaceSuggestion] {
        throw NavigationError.noResults
    }

    func resolve(_ suggestion: PlaceSuggestion) async throws -> Destination {
        guard let location = suggestion.location else {
            throw NavigationError.noResults
        }
        return Destination(name: suggestion.title, location: location)
    }

    func route(_ request: RouteRequest) async throws -> ProviderRoute {
        throw NavigationError.noRoute
    }

    func apiKey() throws -> String {
        guard let key = keys.key(for: kind) else {
            throw NavigationError.missingAPIKey(kind.title)
        }
        return key
    }

    func getRequest(_ base: String, _ items: [URLQueryItem]) throws -> URLRequest {
        guard var components = URLComponents(string: base) else {
            throw NavigationError.invalidResponse
        }
        components.queryItems = items
        components.percentEncodedQuery = components.percentEncodedQuery?.replacingOccurrences(of: "+", with: "%2B")
        guard let url = components.url else {
            throw NavigationError.invalidResponse
        }
        return URLRequest(url: url)
    }

    func fetch<T: Decodable>(_ type: T.Type, _ request: URLRequest) async throws -> T {
        let result = try await client.send(request)
        guard (200..<300).contains(result.status) else {
            throw error(for: result.status)
        }
        do {
            return try JSONDecoder().decode(type, from: result.data)
        } catch {
            throw NavigationError.invalidResponse
        }
    }

    func error(for status: Int) -> NavigationError {
        switch status {
        case 401, 403: return .rejectedAPIKey(kind.title)
        case 423, 429: return .quotaExceeded(kind.title)
        default: return .serverError(status)
        }
    }
}

import Foundation

final class GoogleProvider: BaseMapProvider {
    private let usage: UsageCounting
    private let assembler: StepAssembling
    private let placeFields = "places.id,places.displayName,places.formattedAddress,places.location"
    private let routeFields = "routes.duration,routes.legs.steps.polyline.encodedPolyline,routes.legs.steps.navigationInstruction"

    init(
        client: HTTPClient,
        keys: APIKeyStoring,
        decoder: PolylineDecoding,
        assembler: StepAssembling,
        usage: UsageCounting
    ) {
        self.assembler = assembler
        self.usage = usage
        super.init(kind: .google, client: client, keys: keys, decoder: decoder)
    }

    override func search(_ text: String, near origin: GeoPoint) async throws -> [PlaceSuggestion] {
        let circle: [String: Any] = ["center": ["latitude": origin.latitude, "longitude": origin.longitude], "radius": 30_000.0]
        let body: [String: Any] = [
            "textQuery": text,
            "languageCode": "vi",
            "regionCode": "VN",
            "pageSize": 8,
            "locationBias": ["circle": circle]
        ]
        let request = try postRequest("https://places.googleapis.com/v1/places:searchText", placeFields, body)
        usage.record(.googleSearch)
        let response = try await fetch(GooglePlacesResponse.self, request)
        return (response.places ?? []).map { place in
            PlaceSuggestion(id: place.id,
                            title: place.displayName?.text ?? place.formattedAddress ?? "",
                            subtitle: place.formattedAddress ?? "",
                            location: place.location.map { GeoPoint(latitude: $0.latitude, longitude: $0.longitude) })
        }
    }

    override func route(_ request: RouteRequest) async throws -> ProviderRoute {
        let body: [String: Any] = [
            "origin": waypoint(request.origin, heading: request.heading),
            "destination": waypoint(request.destination, heading: nil),
            "travelMode": "TWO_WHEELER",
            "routingPreference": "TRAFFIC_AWARE",
            "polylineQuality": "HIGH_QUALITY",
            "languageCode": "vi",
            "units": "METRIC"
        ]
        let httpRequest = try postRequest("https://routes.googleapis.com/directions/v2:computeRoutes", routeFields, body)
        usage.record(.googleRoute)
        let response = try await fetch(GoogleRoutesResponse.self, httpRequest)
        guard let route = response.routes?.first else {
            throw NavigationError.noRoute
        }
        let steps = (route.legs ?? []).flatMap { $0.steps ?? [] }.map { step in
            EncodedStep(polyline: step.polyline?.encodedPolyline ?? "",
                        streetName: "",
                        instruction: step.navigationInstruction?.instructions ?? "",
                        hint: hint(for: step.navigationInstruction?.maneuver ?? ""))
        }
        return try assembler.assemble(steps, duration: seconds(route.duration))
    }

    override func error(for status: Int) -> NavigationError {
        status == 400 ? .rejectedAPIKey(kind.title) : super.error(for: status)
    }

    private func postRequest(_ address: String, _ fields: String, _ body: [String: Any]) throws -> URLRequest {
        guard let url = URL(string: address) else {
            throw NavigationError.invalidResponse
        }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(try apiKey(), forHTTPHeaderField: "X-Goog-Api-Key")
        request.setValue(fields, forHTTPHeaderField: "X-Goog-FieldMask")
        request.setValue(Bundle.main.bundleIdentifier, forHTTPHeaderField: "X-Ios-Bundle-Identifier")
        return request
    }

    private func waypoint(_ point: GeoPoint, heading: Int?) -> [String: Any] {
        var location: [String: Any] = ["latLng": ["latitude": point.latitude, "longitude": point.longitude]]
        if let heading {
            location["heading"] = heading
        }
        return ["location": location]
    }

    private func seconds(_ duration: String?) -> TimeInterval {
        Double(duration?.dropLast() ?? "") ?? 0
    }

    private func hint(for maneuver: String) -> ManeuverHint {
        switch maneuver {
        case "DEPART", "NAME_CHANGE", "STRAIGHT": return .skip
        case "TURN_LEFT": return .resolved(.turn(.left))
        case "TURN_RIGHT": return .resolved(.turn(.right))
        case "TURN_SLIGHT_LEFT", "FORK_LEFT", "RAMP_LEFT": return .resolved(.turn(.slightLeft))
        case "TURN_SLIGHT_RIGHT", "FORK_RIGHT", "RAMP_RIGHT": return .resolved(.turn(.slightRight))
        case "TURN_SHARP_LEFT": return .resolved(.turn(.sharpLeft))
        case "TURN_SHARP_RIGHT": return .resolved(.turn(.sharpRight))
        case "UTURN_LEFT", "UTURN_RIGHT": return .resolved(.turn(.uTurn))
        case "ROUNDABOUT_LEFT", "ROUNDABOUT_RIGHT": return .resolved(.roundabout)
        case "FERRY", "FERRY_TRAIN": return .resolved(.notice)
        default: return .none
        }
    }
}

struct GooglePlacesResponse: Decodable {
    struct Place: Decodable {
        let id: String
        let displayName: Text?
        let formattedAddress: String?
        let location: Location?
    }

    struct Text: Decodable {
        let text: String
    }

    struct Location: Decodable {
        let latitude: Double
        let longitude: Double
    }

    let places: [Place]?
}

struct GoogleRoutesResponse: Decodable {
    struct Route: Decodable {
        let duration: String?
        let legs: [Leg]?
    }

    struct Leg: Decodable {
        let steps: [Step]?
    }

    struct Step: Decodable {
        let polyline: Polyline?
        let navigationInstruction: Instruction?
    }

    struct Polyline: Decodable {
        let encodedPolyline: String
    }

    struct Instruction: Decodable {
        let maneuver: String?
        let instructions: String?
    }

    let routes: [Route]?
}

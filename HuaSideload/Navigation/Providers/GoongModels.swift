struct GoongAutocompleteResponse: Decodable {
    struct Prediction: Decodable {
        let placeId: String
        let description: String
        let formatting: Formatting?

        enum CodingKeys: String, CodingKey {
            case placeId = "place_id"
            case description
            case formatting = "structured_formatting"
        }
    }

    struct Formatting: Decodable {
        let mainText: String?
        let secondaryText: String?

        enum CodingKeys: String, CodingKey {
            case mainText = "main_text"
            case secondaryText = "secondary_text"
        }
    }

    let predictions: [Prediction]?
}

struct GoongPlaceResponse: Decodable {
    struct Place: Decodable {
        let geometry: Geometry
    }

    struct Geometry: Decodable {
        let location: Location
    }

    struct Location: Decodable {
        let lat: Double
        let lng: Double
    }

    let result: Place
}

struct GoongDirectionResponse: Decodable {
    struct Route: Decodable {
        let legs: [Leg]?
    }

    struct Leg: Decodable {
        let duration: Measure?
        let steps: [Step]?
    }

    struct Measure: Decodable {
        let value: Double
    }

    struct Step: Decodable {
        let instruction: String?
        let polyline: Polyline?

        enum CodingKeys: String, CodingKey {
            case instruction = "html_instructions"
            case polyline
        }
    }

    struct Polyline: Decodable {
        let points: String
    }

    let routes: [Route]?
}

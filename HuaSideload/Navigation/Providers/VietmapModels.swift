struct VietmapSuggestion: Decodable {
    let refId: String
    let display: String?
    let name: String?
    let address: String?

    enum CodingKeys: String, CodingKey {
        case refId = "ref_id"
        case display
        case name
        case address
    }
}

struct VietmapPlace: Decodable {
    let lat: Double
    let lng: Double
}

struct VietmapRouteResponse: Decodable {
    struct Path: Decodable {
        let time: Double
        let points: String
        let instructions: [Instruction]
    }

    struct Instruction: Decodable {
        let sign: Int
        let interval: [Int]
        let text: String?
        let streetName: String?

        enum CodingKeys: String, CodingKey {
            case sign
            case interval
            case text
            case streetName = "street_name"
        }
    }

    let code: String
    let paths: [Path]?
}

struct PlaceSuggestion: Identifiable, Equatable {
    let id: String
    let title: String
    let subtitle: String
    let location: GeoPoint?
}

struct Destination: Equatable {
    let name: String
    let location: GeoPoint
}

enum DestinationInput: Equatable {
    case place(Destination)
    case query(String)
}

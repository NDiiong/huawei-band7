import Foundation

enum MapProviderKind: String, CaseIterable, Identifiable {
    case vietmap
    case google
    case goong

    var id: String { rawValue }

    var title: String {
        switch self {
        case .vietmap: return "VIETMAP"
        case .google: return "Google Maps"
        case .goong: return "Goong (thử nghiệm)"
        }
    }

    var warning: String? {
        switch self {
        case .vietmap: return nil
        case .google: return "Cần tài khoản thanh toán. Hết lượt miễn phí, Google sẽ tính tiền. Hãy đặt giới hạn trong Google Cloud."
        case .goong: return "Tài liệu Goong ghi chế độ này là xe đạp, nên đường đi có thể không hợp với xe máy. Hãy so với tuyến bạn đã quen."
        }
    }
}

protocol PlaceSearching {
    func search(_ text: String, near origin: GeoPoint) async throws -> [PlaceSuggestion]
    func resolve(_ suggestion: PlaceSuggestion) async throws -> Destination
}

protocol RouteProviding {
    func route(_ request: RouteRequest) async throws -> ProviderRoute
}

protocol MapProvider: PlaceSearching, RouteProviding {
    var kind: MapProviderKind { get }
}

protocol MapProviderResolving {
    func provider(for kind: MapProviderKind) -> MapProvider
}

final class MapProviderRegistry: MapProviderResolving {
    private let providers: [MapProviderKind: MapProvider]
    private let fallback: MapProvider

    init(fallback: MapProvider, others: [MapProvider]) {
        self.fallback = fallback
        providers = Dictionary(uniqueKeysWithValues: others.map { ($0.kind, $0) })
    }

    func provider(for kind: MapProviderKind) -> MapProvider {
        providers[kind] ?? fallback
    }
}

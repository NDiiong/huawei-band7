import Combine
import Foundation

@MainActor
final class NavigationSettings: ObservableObject {
    @Published var provider: MapProviderKind {
        didSet { defaults.set(provider.rawValue, forKey: Self.providerKey) }
    }

    private static let providerKey = "navigation.provider"
    private let defaults: UserDefaults
    private let keys: APIKeyStoring
    private let usage: UsageCounting
    private let routeWarningLevel = 800
    private let freeRoutes = 1000

    init(defaults: UserDefaults, keys: APIKeyStoring, usage: UsageCounting) {
        self.defaults = defaults
        self.keys = keys
        self.usage = usage
        provider = defaults.string(forKey: Self.providerKey).flatMap(MapProviderKind.init(rawValue:)) ?? .vietmap
    }

    var hasKey: Bool { keys.key(for: provider) != nil }

    func saveKey(_ key: String) -> Bool {
        let saved = keys.save(key, for: provider)
        objectWillChange.send()
        return saved
    }

    var usageText: String? {
        guard provider == .google else {
            return nil
        }
        return "Tháng này: \(usage.count(.googleRoute))/\(freeRoutes) lượt tính đường, \(usage.count(.googleSearch)) lượt tìm kiếm (ước lượng trên máy này)."
    }

    var isNearFreeLimit: Bool { provider == .google && usage.count(.googleRoute) >= routeWarningLevel }
}

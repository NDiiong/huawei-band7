import Foundation

enum UsageKind: String {
    case googleRoute
    case googleSearch
}

protocol UsageCounting {
    func record(_ kind: UsageKind)
    func count(_ kind: UsageKind) -> Int
}

final class MonthlyUsageCounter: UsageCounting {
    private let defaults: UserDefaults
    private let lock = NSLock()

    init(defaults: UserDefaults) {
        self.defaults = defaults
    }

    func record(_ kind: UsageKind) {
        lock.lock()
        defer { lock.unlock() }
        let name = storageKey(kind)
        defaults.set(defaults.integer(forKey: name) + 1, forKey: name)
    }

    func count(_ kind: UsageKind) -> Int {
        defaults.integer(forKey: storageKey(kind))
    }

    private func storageKey(_ kind: UsageKind) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/Los_Angeles") ?? .current
        let parts = calendar.dateComponents([.year, .month], from: Date())
        return "navigation.usage.\(kind.rawValue).\(parts.year ?? 0)-\(parts.month ?? 0)"
    }
}

import Foundation

protocol APIKeyStoring {
    func key(for provider: MapProviderKind) -> String?
    func save(_ key: String, for provider: MapProviderKind) -> Bool
}

final class KeychainAPIKeyStore: APIKeyStoring {
    private let backend: SecretBackend

    init(backend: SecretBackend) {
        self.backend = backend
    }

    func key(for provider: MapProviderKind) -> String? {
        guard let value = backend.read(account(provider)), !value.isEmpty else {
            return nil
        }
        return value
    }

    func save(_ key: String, for provider: MapProviderKind) -> Bool {
        let value = key.trimmingCharacters(in: .whitespacesAndNewlines)
        if value.isEmpty {
            backend.delete(account(provider))
            return true
        }
        return backend.write(value, for: account(provider))
    }

    private func account(_ provider: MapProviderKind) -> String { "navigation.apiKey." + provider.rawValue }
}

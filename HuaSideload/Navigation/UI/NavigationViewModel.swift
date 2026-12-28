import Combine
import CoreLocation

@MainActor
final class NavigationViewModel: ObservableObject {
    @Published var query = ""
    @Published private(set) var suggestions: [PlaceSuggestion] = []
    @Published private(set) var destination: Destination?
    @Published private(set) var preview: NavigationRoute?
    @Published private(set) var isBusy = false
    @Published private(set) var errorText: String?

    let session: NavigationSession
    let settings: NavigationSettings
    private let services: NavigationServices
    private var previewProvider = MapProviderKind.vietmap
    private var work: Task<Void, Never>?

    init(session: NavigationSession, settings: NavigationSettings, services: NavigationServices) {
        self.session = session
        self.settings = settings
        self.services = services
    }

    var previewText: String? {
        guard let preview else {
            return nil
        }
        let minutes = max(1, Int((preview.duration / 60).rounded()))
        return "\(services.composer.distance(preview.length)), khoảng \(minutes) phút, \(preview.maneuvers.count) chỗ rẽ. Nguồn: \(previewProvider.title)"
    }

    func search() {
        let text = query
        run { [self] in
            clearResults()
            switch try await services.parser.parse(text) {
            case .place(let destination):
                try await showRoute(to: destination)
            case .query(let words):
                try await showSuggestions(for: words)
            }
        }
    }

    func choose(_ suggestion: PlaceSuggestion) {
        run { [self] in
            let destination = try await services.providers.provider(for: settings.provider).resolve(suggestion)
            try await showRoute(to: destination)
        }
    }

    func start() {
        guard let preview, let destination else {
            return
        }
        do {
            errorText = nil
            try session.start(preview, to: destination, with: previewProvider)
        } catch {
            errorText = error.localizedDescription
        }
    }

    func reset() {
        work?.cancel()
        isBusy = false
        clearResults()
    }

    private func showSuggestions(for words: String) async throws {
        let origin = GeoPoint(try await services.locations.currentLocation())
        let found = try await services.providers.provider(for: settings.provider).search(words, near: origin)
        guard !found.isEmpty else {
            throw NavigationError.noResults
        }
        try Task.checkCancellation()
        suggestions = found
    }

    private func showRoute(to destination: Destination) async throws {
        let provider = settings.provider
        let origin = GeoPoint(try await services.locations.currentLocation())
        let request = RouteRequest(origin: origin, destination: destination.location, heading: nil)
        let route = try await services.planner.plan(request, with: provider)
        try Task.checkCancellation()
        suggestions = []
        previewProvider = provider
        self.destination = destination
        preview = route
    }

    private func clearResults() {
        suggestions = []
        destination = nil
        preview = nil
        errorText = nil
    }

    private func run(_ operation: @escaping @MainActor () async throws -> Void) {
        work?.cancel()
        isBusy = true
        errorText = nil
        work = Task {
            do {
                try await operation()
            } catch {
                if !Task.isCancelled {
                    errorText = error.localizedDescription
                }
            }
            if !Task.isCancelled {
                isBusy = false
            }
        }
    }
}

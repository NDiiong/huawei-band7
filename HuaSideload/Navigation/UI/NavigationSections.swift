import SwiftUI

struct NavigationSections: View {
    @ObservedObject var model: NavigationViewModel
    @ObservedObject var session: NavigationSession

    var body: some View {
        if session.state.isActive {
            ActiveNavigationSection(session: session)
        } else {
            DestinationSection(model: model, session: session)
            NavigationSettingsSection(settings: model.settings, onProviderChange: model.reset)
        }
    }
}

struct ActiveNavigationSection: View {
    @ObservedObject var session: NavigationSession

    var body: some View {
        Section {
            LabeledContent("Trạng thái", value: statusText)
            if !session.nextText.isEmpty {
                Text(session.nextText).font(.headline)
            }
            LabeledContent("Còn lại", value: session.remainingText)
            if !session.warningText.isEmpty {
                Text(session.warningText).font(.footnote).foregroundStyle(.red)
            }
            Button("Dừng chỉ đường", role: .destructive) { session.stop() }
        } header: {
            Text("Dẫn đường")
        } footer: {
            Text("Để app chạy nền, đừng vuốt tắt. Hãy nhìn đường và biển báo, chỉ dẫn có thể sai.")
        }
    }

    private var statusText: String {
        switch session.state {
        case .rerouting: return "Đang tính lại đường"
        case .weakSignal: return "GPS yếu, tạm dừng"
        default: return "Đang chỉ đường"
        }
    }
}

struct DestinationSection: View {
    @ObservedObject var model: NavigationViewModel
    @ObservedObject var session: NavigationSession
    @FocusState private var isFocused: Bool

    private var canSearch: Bool { !model.isBusy && !model.query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    var body: some View {
        Section {
            TextField("Tên địa điểm hoặc link Google Maps", text: $model.query, axis: .vertical)
                .lineLimit(1...3)
                .focused($isFocused)
            Button {
                isFocused = false
                model.search()
            } label: {
                Label("Tìm đường xe máy", systemImage: "magnifyingglass")
            }
            .disabled(!canSearch)
            if model.isBusy {
                ProgressView()
            }
            ForEach(model.suggestions) { suggestion in
                Button { model.choose(suggestion) } label: { SuggestionRow(suggestion: suggestion) }
                    .disabled(model.isBusy)
            }
            if let destination = model.destination, let preview = model.previewText {
                RoutePreviewRow(name: destination.name, summary: preview, start: model.start)
            }
            if let error = model.errorText {
                Text(error).font(.footnote).foregroundStyle(.red)
            }
        } header: {
            Text("Dẫn đường")
        } footer: {
            Text(footerText)
        }
    }

    private var footerText: String {
        switch session.state {
        case .arrived: return "Đã tới nơi."
        case .failed(let reason): return reason
        default: return "Chọn điểm đến trước khi chạy xe. Lộ trình có thể khác Google Maps."
        }
    }
}

struct SuggestionRow: View {
    let suggestion: PlaceSuggestion

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(suggestion.title).foregroundStyle(.primary)
            if !suggestion.subtitle.isEmpty {
                Text(suggestion.subtitle).font(.footnote).foregroundStyle(.secondary)
            }
        }
    }
}

struct RoutePreviewRow: View {
    let name: String
    let summary: String
    let start: @MainActor () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(name).font(.headline)
            Text(summary).font(.footnote).foregroundStyle(.secondary)
            Button(action: start) {
                Label("Bắt đầu", systemImage: "location.fill").frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
        }
    }
}

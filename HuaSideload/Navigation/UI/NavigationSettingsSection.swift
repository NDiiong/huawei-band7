import SwiftUI

struct NavigationSettingsSection: View {
    @ObservedObject var settings: NavigationSettings
    let onProviderChange: @MainActor () -> Void
    @State private var key = ""
    @State private var saveFailed = false

    var body: some View {
        Section {
            Picker("Nguồn bản đồ", selection: $settings.provider) {
                ForEach(MapProviderKind.allCases) { Text($0.title).tag($0) }
            }
            .onChange(of: settings.provider) { _, _ in
                key = ""
                saveFailed = false
                onProviderChange()
            }
            SecureField(settings.hasKey ? "Đã lưu khóa. Nhập để thay" : "Dán khóa API", text: $key)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
            Button("Lưu khóa", action: save)
                .disabled(key.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            if settings.hasKey {
                Button("Xóa khóa đã lưu", role: .destructive) { saveFailed = !settings.saveKey("") }
            }
            if saveFailed {
                Text("Không lưu được khóa vào Keychain.").font(.footnote).foregroundStyle(.red)
            }
            if let usage = settings.usageText {
                Text(usage).font(.footnote).foregroundStyle(settings.isNearFreeLimit ? Color.red : Color.secondary)
            }
        } header: {
            Text("Cài đặt dẫn đường")
        } footer: {
            if let warning = settings.provider.warning {
                Text(warning)
            }
        }
    }

    private func save() {
        saveFailed = !settings.saveKey(key)
        if !saveFailed {
            key = ""
        }
    }
}

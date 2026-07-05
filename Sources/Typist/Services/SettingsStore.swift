import Foundation

@MainActor
final class SettingsStore: ObservableObject {
    @Published var settings: AppSettings {
        didSet { save() }
    }

    private let url: URL

    init() {
        self.url = AppPaths.settings

        if let data = try? Data(contentsOf: url),
           let decoded = try? JSONDecoder().decode(AppSettings.self, from: data) {
            self.settings = decoded
        } else if let data = try? Data(
            contentsOf: AppPaths.legacyDirectory.appendingPathComponent("settings.json")
        ), let decoded = try? JSONDecoder().decode(AppSettings.self, from: data) {
            self.settings = decoded
            save()
        } else {
            self.settings = AppSettings()
        }
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(settings) else { return }
        try? data.write(to: url, options: [.atomic])
    }
}

import SwiftUI

struct SettingsView: View {
    @ObservedObject var controller: TypistController

    var body: some View {
        Form {
            Toggle("Auto-copy transcript", isOn: binding(\.autoCopy))
            Toggle("Show snippet popup", isOn: binding(\.showSnippetPopup))
            Toggle("Save history", isOn: binding(\.saveHistory))

            Picker("Transcription engine", selection: .constant("Apple Speech")) {
                Text("Apple Speech").tag("Apple Speech")
                Text("Local Whisper Coming Soon").tag("Local Whisper Coming Soon")
            }
            .disabled(true)

            Button("Clear History") {
                controller.historyStore.clear()
            }
        }
        .padding(20)
        .frame(minWidth: 420, minHeight: 260)
    }

    private func binding<Value>(_ keyPath: WritableKeyPath<AppSettings, Value>) -> Binding<Value> {
        Binding(
            get: { controller.settingsStore.settings[keyPath: keyPath] },
            set: { controller.settingsStore.settings[keyPath: keyPath] = $0 }
        )
    }
}

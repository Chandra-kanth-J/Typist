import SwiftUI

struct SettingsView: View {
    @ObservedObject var controller: TypistController

    var body: some View {
        Form {
            Toggle("Auto-copy transcript", isOn: binding(\.autoCopy))
            Toggle("Show snippet popup", isOn: binding(\.showSnippetPopup))

            Picker("Transcription engine", selection: .constant("Whisper")) {
                Text("Local Whisper").tag("Whisper")
            }
            .disabled(true)

            LabeledContent("Model", value: "ggml-base.en")

            Button("Clear History") {
                controller.clearHistory()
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

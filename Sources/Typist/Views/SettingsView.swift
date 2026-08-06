import SwiftUI

struct SettingsView: View {
    @ObservedObject var controller: TypistController

    var body: some View {
        Form {
            Toggle("Auto-paste transcript", isOn: binding(\.autoPaste))
            Toggle("Show snippet popup", isOn: binding(\.showSnippetPopup))

            LabeledContent("Speech model", value: "ggml-base.en")
            LabeledContent("Transcript cleanup", value: "Deterministic cleanup")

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

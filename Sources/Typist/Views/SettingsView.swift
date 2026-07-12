import SwiftUI

struct SettingsView: View {
    @ObservedObject var controller: TypistController

    var body: some View {
        Form {
            Toggle("Auto-copy transcript", isOn: binding(\.autoCopy))
            Toggle("Show snippet popup", isOn: binding(\.showSnippetPopup))

            Picker("Rewrite mode", selection: binding(\.rewriteMode)) {
                ForEach(TranscriptRewriteMode.allCases, id: \.self) { mode in
                    Text(mode.displayName).tag(mode)
                }
            }
            
            Picker("Rewrite model", selection: binding(\.rewriteModel)) {
                ForEach(TranscriptRewriteModel.allCases, id: \.self) { model in
                    Text(model.displayName).tag(model)
                }
            }

            LabeledContent("Speech model", value: "ggml-base.en")
            LabeledContent("Rewrite engine", value: "llama.cpp")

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

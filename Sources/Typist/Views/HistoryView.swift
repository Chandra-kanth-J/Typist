import SwiftUI

struct HistoryView: View {
    @ObservedObject var controller: TypistController

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("History")
                    .font(.title2.bold())
                Spacer()
                Button("Clear History") {
                    controller.historyStore.clear()
                }
            }

            if controller.historyStore.snippets.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "text.quote")
                        .font(.largeTitle)
                        .foregroundStyle(.secondary)
                    Text("No snippets yet")
                        .font(.headline)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List(controller.historyStore.snippets) { snippet in
                    VStack(alignment: .leading, spacing: 8) {
                        Text(snippet.text)
                            .lineLimit(4)
                        HStack {
                            Text(snippet.createdAt.formatted(date: .abbreviated, time: .shortened))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Spacer()
                            Button("Copy") {
                                controller.copy(snippet.text)
                            }
                        }
                    }
                    .padding(.vertical, 6)
                }
            }
        }
        .padding(16)
        .frame(minWidth: 560, minHeight: 440)
    }
}

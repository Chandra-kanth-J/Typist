import SwiftUI

struct HistoryView: View {
    @ObservedObject var controller: TypistController
    @StateObject private var playback = AudioPlaybackService()

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("History")
                    .font(.title2.bold())
                Spacer()
                Button("Clear History", role: .destructive) {
                    playback.stop()
                    controller.clearHistory()
                }
                .disabled(controller.sessionStore.sessions.isEmpty)
            }

            if controller.sessionStore.sessions.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "waveform")
                        .font(.largeTitle)
                        .foregroundStyle(.secondary)
                    Text("No dictation sessions yet")
                        .font(.headline)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List(controller.sessionStore.sessions) { session in
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 8) {
                            Text(session.createdAt.formatted(date: .abbreviated, time: .shortened))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text(session.pasteStatus.displayName)
                                .font(.caption2.weight(.semibold))
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(.quaternary, in: Capsule())
                            Spacer()
                            if !session.audioFilePath.isEmpty {
                                Button {
                                    playback.toggle(session: session)
                                } label: {
                                    Image(
                                        systemName: playback.playingSessionID == session.id
                                            ? "stop.fill"
                                            : "play.fill"
                                    )
                                }
                                .buttonStyle(.borderless)
                                .help(playback.playingSessionID == session.id ? "Stop" : "Play recording")

                                Button {
                                    playback.reveal(session: session)
                                } label: {
                                    Image(systemName: "folder")
                                }
                                .buttonStyle(.borderless)
                                .help("Reveal recording in Finder")
                            }
                            Button {
                                controller.copy(session.cleanedTranscript)
                            } label: {
                                Image(systemName: "doc.on.doc")
                            }
                            .buttonStyle(.borderless)
                            .help("Copy cleaned transcript")
                        }

                        transcript("Cleaned", text: session.cleanedTranscript)
                        if session.rawTranscript != session.cleanedTranscript {
                            transcript("Raw", text: session.rawTranscript)
                        }

                        HStack {
                            Text("\(session.modelName) · \(session.durationSeconds, format: .number.precision(.fractionLength(1)))s")
                            if let sourceApp = session.sourceApp {
                                Text("· \(sourceApp)")
                            }
                        }
                        .font(.caption2)
                        .foregroundStyle(.tertiary)

                        if let error = session.errorMessage, !error.isEmpty {
                            Text(error)
                                .font(.caption)
                                .foregroundStyle(.red)
                        }
                    }
                    .padding(.vertical, 6)
                }
            }
        }
        .padding(16)
        .frame(minWidth: 640, minHeight: 480)
    }

    private func transcript(_ label: String, text: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(.secondary)
            Text(text.isEmpty ? "—" : text)
                .font(.body)
                .textSelection(.enabled)
                .lineLimit(5)
        }
    }
}

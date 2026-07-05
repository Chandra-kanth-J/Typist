import AppKit
import AVFoundation
import Foundation

@MainActor
final class AudioPlaybackService: ObservableObject {
    @Published private(set) var playingSessionID: UUID?
    private var player: AVAudioPlayer?
    private var completionTask: Task<Void, Never>?

    func toggle(session: DictationSession) {
        if playingSessionID == session.id {
            stop()
            return
        }

        do {
            let player = try AVAudioPlayer(
                contentsOf: URL(fileURLWithPath: session.audioFilePath)
            )
            player.prepareToPlay()
            guard player.play() else { return }
            self.player = player
            playingSessionID = session.id
            completionTask?.cancel()
            completionTask = Task { [weak self] in
                let nanoseconds = UInt64(max(0, player.duration) * 1_000_000_000)
                try? await Task.sleep(nanoseconds: nanoseconds)
                guard !Task.isCancelled else { return }
                self?.stop()
            }
        } catch {
            stop()
        }
    }

    func reveal(session: DictationSession) {
        guard !session.audioFilePath.isEmpty else { return }
        NSWorkspace.shared.activateFileViewerSelecting([
            URL(fileURLWithPath: session.audioFilePath)
        ])
    }

    func stop() {
        completionTask?.cancel()
        completionTask = nil
        player?.stop()
        player = nil
        playingSessionID = nil
    }
}

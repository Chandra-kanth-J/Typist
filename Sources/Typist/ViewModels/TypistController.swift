import AppKit
import Foundation
import Speech

@MainActor
final class TypistController: ObservableObject {
    @Published var state: RecorderState = .idle
    @Published var lastSnippet: Snippet?
    @Published var statusMessage = "Ready"
    @Published var audioLevel: Double = 0
    var onStateChanged: (() -> Void)?

    let settingsStore: SettingsStore
    let historyStore: SnippetHistoryStore

    private let recorder = AudioRecorderService()
    private let transcriber: TranscriptionServicing = AppleSpeechTranscriptionService()
    private let clipboard = ClipboardService()
    private let pasteService = PasteService()
    private var shortcutMonitor: GlobalShortcutMonitor?
    private var meteringTimer: Timer?
    private var pasteTargetApplication: NSRunningApplication?

    init(settingsStore: SettingsStore, historyStore: SnippetHistoryStore) {
        self.settingsStore = settingsStore
        self.historyStore = historyStore
    }

    func registerShortcut() {
        do {
            let monitor = GlobalShortcutMonitor { [weak self] in
                Task { @MainActor in self?.toggleRecording() }
            }
            try monitor.register()
            shortcutMonitor = monitor
        } catch {
            setState(.error(error.localizedDescription), message: error.localizedDescription)
        }
    }

    func toggleRecording() {
        switch state {
        case .listening:
            stopRecording()
        case .idle, .error:
            startRecording()
        case .transcribing:
            break
        }
    }

    func startRecording() {
        guard state != .transcribing else { return }
        if case .listening = state { return }
        rememberPasteTarget()
        WindowCoordinator.shared.closeSnippet()

        Task {
            let hasMicPermission = await recorder.requestPermission()
            guard hasMicPermission else {
                showError(TypistError.microphonePermissionDenied)
                return
            }

            let speechStatus = await transcriber.requestPermission()
            guard speechStatus == .authorized else {
                showError(TypistError.speechPermissionDenied)
                return
            }

            do {
                _ = try recorder.startRecording()
                startMetering()
                setState(.listening(startedAt: Date()), message: "Listening...")
                WindowCoordinator.shared.showRecorder(controller: self)
            } catch {
                showError(error)
            }
        }
    }

    func stopRecording() {
        guard case .listening = state else { return }

        Task {
            var urlToCleanUp: URL?
            do {
                let url = try recorder.stopRecording()
                stopMetering()
                urlToCleanUp = url
                setState(.transcribing, message: "Transcribing...")
                WindowCoordinator.shared.showRecorder(controller: self)

                let text = try await transcriber.transcribe(audioURL: url)
                finishTranscription(text)
            } catch {
                stopMetering()
                showError(error)
            }
            if let urlToCleanUp {
                try? FileManager.default.removeItem(at: urlToCleanUp)
            }
        }
    }

    func copy(_ text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            showError(TypistError.noSpeechDetected)
            return
        }

        if clipboard.copy(trimmed) {
            if var snippet = lastSnippet {
                snippet.text = trimmed
                lastSnippet = snippet
            }
            let targetApplication = pasteTargetApplication
            Task { @MainActor [weak self] in
                guard let self else { return }
                if await pasteService.pasteClipboardIntoActiveApp(targetApplication) {
                    statusMessage = "Pasted into the active text field."
                } else {
                    statusMessage = "Copied to clipboard. Enable Accessibility for auto-paste, or press Cmd + V."
                }
                onStateChanged?()
            }
        } else {
            showError(TypistError.clipboardCopyFailed)
        }
    }

    func clearLastSnippet() {
        lastSnippet = nil
        statusMessage = "Ready"
        onStateChanged?()
    }

    private func finishTranscription(_ text: String) {
        let snippet = Snippet(text: text)
        lastSnippet = snippet
        setState(.idle, message: "Ready")

        if settingsStore.settings.saveHistory {
            historyStore.add(text)
        }
        if settingsStore.settings.autoCopy {
            copy(text)
        }
        if settingsStore.settings.showSnippetPopup {
            WindowCoordinator.shared.showSnippet(controller: self)
        }
        WindowCoordinator.shared.closeRecorder()
    }

    private func showError(_ error: Error) {
        stopMetering()
        setState(.error(error.localizedDescription), message: error.localizedDescription)
        WindowCoordinator.shared.showRecorder(controller: self)
    }

    private func setState(_ newState: RecorderState, message: String) {
        state = newState
        statusMessage = message
        onStateChanged?()
    }

    private func startMetering() {
        meteringTimer?.invalidate()
        audioLevel = 0
        meteringTimer = Timer.scheduledTimer(withTimeInterval: 0.06, repeats: true) { [weak self] _ in
            guard let self else { return }
            Task { @MainActor in
                self.audioLevel = self.recorder.normalizedPowerLevel
            }
        }
    }

    private func stopMetering() {
        meteringTimer?.invalidate()
        meteringTimer = nil
        audioLevel = 0
    }

    private func rememberPasteTarget() {
        guard let application = NSWorkspace.shared.frontmostApplication,
              application.processIdentifier != ProcessInfo.processInfo.processIdentifier else {
            return
        }
        pasteTargetApplication = application
    }
}

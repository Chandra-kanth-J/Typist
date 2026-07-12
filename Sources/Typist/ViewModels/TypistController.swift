import AppKit
import Foundation

@MainActor
final class TypistController: ObservableObject {
    @Published var state: RecorderState = .idle
    @Published var lastSnippet: Snippet?
    @Published var statusMessage = "Ready"
    @Published var audioLevel: Double = 0
    var onStateChanged: (() -> Void)?

    let settingsStore: SettingsStore
    let sessionStore: DictationSessionStore

    private let recorder: AudioRecorderService
    private let transcriber: TranscriptionServicing
    private let audioStorage: AudioStorageService
    private let cleanupService: TranscriptCleaning
    private let rewriteService: TranscriptRewriting
    private let clipboard: ClipboardService
    private let pasteService: PasteService
    private var shortcutMonitor: GlobalShortcutMonitor?
    private var shortcutRetryTimer: Timer?
    private var meteringTimer: Timer?
    private var pasteTargetApplication: NSRunningApplication?
    private var currentSessionID: UUID?

    init(
        settingsStore: SettingsStore,
        sessionStore: DictationSessionStore,
        recorder: AudioRecorderService = AudioRecorderService(),
        transcriber: TranscriptionServicing = WhisperTranscriptionService(),
        audioStorage: AudioStorageService = AudioStorageService(),
        cleanupService: TranscriptCleaning = TranscriptCleanupService(),
        rewriteService: TranscriptRewriting = QwenTranscriptRewriteService(),
        clipboard: ClipboardService = ClipboardService(),
        pasteService: PasteService? = nil
    ) {
        self.settingsStore = settingsStore
        self.sessionStore = sessionStore
        self.recorder = recorder
        self.transcriber = transcriber
        self.audioStorage = audioStorage
        self.cleanupService = cleanupService
        self.rewriteService = rewriteService
        self.clipboard = clipboard
        self.pasteService = pasteService ?? PasteService()
    }

    func registerShortcut() {
        guard shortcutMonitor == nil else { return }

        do {
            try installShortcutMonitor(promptForAccessibility: true)
        } catch {
            setState(.error(error.localizedDescription), message: error.localizedDescription)
            scheduleShortcutRetry()
        }
    }

    func toggleRecording() {
        print("[DEBUG] TypistController: toggleRecording called, current state = \(state)")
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
        print("[DEBUG] TypistController: startRecording initiated")
        guard state != .transcribing else {
            print("[DEBUG] TypistController: startRecording aborted because state is transcribing")
            return
        }
        if case .listening = state {
            print("[DEBUG] TypistController: startRecording aborted because state is listening")
            return
        }

        rememberPasteTarget()
        WindowCoordinator.shared.closeSnippet()

        Task {
            do {
                print("[DEBUG] TypistController: Requesting microphone permission...")
                let hasMicPermission = await recorder.requestPermission()
                print("[DEBUG] TypistController: Microphone permission result = \(hasMicPermission)")
                guard hasMicPermission else { throw TypistError.microphonePermissionDenied }

                setState(.transcribing, message: "Preparing Whisper...")
                WindowCoordinator.shared.showRecorder(controller: self)
                print("[DEBUG] TypistController: Preparing Whisper model...")
                try await transcriber.prepareModel()
                print("[DEBUG] TypistController: Whisper model prepared successfully.")

                let id = UUID()
                let createdAt = Date()
                let audioURL = try audioStorage.recordingURL(
                    sessionID: id,
                    createdAt: createdAt
                )
                print("[DEBUG] TypistController: Created session ID = \(id), audio URL = \(audioURL.path)")
                let session = DictationSession(
                    id: id,
                    createdAt: createdAt,
                    audioFilePath: audioURL.path,
                    rawTranscript: "",
                    cleanedTranscript: "",
                    transcriptionEngine: transcriber.engineName,
                    modelName: transcriber.modelName,
                    durationSeconds: 0,
                    sourceApp: pasteTargetApplication?.localizedName,
                    pasteStatus: .pending,
                    errorMessage: nil
                )
                try sessionStore.create(session)
                currentSessionID = id

                print("[DEBUG] TypistController: Starting audio recording...")
                try recorder.startRecording(at: audioURL)
                startMetering()
                setState(.listening(startedAt: createdAt), message: "Listening...")
                print("[DEBUG] TypistController: Recording started successfully. Listening...")
                WindowCoordinator.shared.showRecorder(controller: self)
            } catch {
                print("[DEBUG] TypistController: startRecording failed with error: \(error.localizedDescription)")
                persistCurrentError(error)
                showError(error)
            }
        }
    }

    func stopRecording() {
        guard case .listening = state, let sessionID = currentSessionID else { return }

        Task {
            do {
                let recording = try recorder.stopRecording()
                stopMetering()
                try sessionStore.updateDuration(
                    id: sessionID,
                    durationSeconds: recording.durationSeconds
                )
                setState(.transcribing, message: "Transcribing with Whisper...")
                WindowCoordinator.shared.showRecorder(controller: self)

                let rawTranscript = try await transcriber.transcribe(audioURL: recording.url)
                try sessionStore.updateRawTranscript(id: sessionID, raw: rawTranscript)
                setState(.transcribing, message: "Rewriting with Qwen...")
                let cleanedTranscript = try await cleanedTranscript(for: rawTranscript)
                try sessionStore.updateCleanedTranscript(id: sessionID, cleaned: cleanedTranscript)
                await finishTranscription(cleanedTranscript, sessionID: sessionID)
            } catch {
                stopMetering()
                if let typistError = error as? TypistError {
                    switch typistError {
                    case .emptyRecording, .noSpeechDetected:
                        print("[DEBUG] TypistController: silence/empty recording detected. Deleting empty session.")
                        try? sessionStore.delete(id: sessionID)
                        setState(.idle, message: "Ready")
                        WindowCoordinator.shared.closeRecorder()
                    default:
                        persistError(error, for: sessionID)
                        showError(error)
                    }
                } else {
                    persistError(error, for: sessionID)
                    showError(error)
                }
            }
            currentSessionID = nil
        }
    }

    func copy(_ text: String) {
        if clipboard.copy(text) {
            statusMessage = "Copied to clipboard."
            onStateChanged?()
        }
    }

    func clearHistory() {
        do {
            try sessionStore.clear()
        } catch {
            showError(error)
        }
    }

    func clearLastSnippet() {
        lastSnippet = nil
        statusMessage = "Ready"
        onStateChanged?()
    }

    private func finishTranscription(_ text: String, sessionID: UUID) async {
        lastSnippet = Snippet(id: sessionID, text: text)
        setState(.idle, message: "Ready")

        let pasteStatus: PasteStatus
        if settingsStore.settings.autoCopy {
            pasteStatus = await copyAndPaste(
                text,
                sessionID: sessionID,
                targetApplication: pasteTargetApplication
            )
        } else {
            pasteStatus = .notRequested
            try? sessionStore.updatePasteStatus(id: sessionID, status: .notRequested)
        }

        // Only show the snippet popup if the text was NOT successfully pasted
        if settingsStore.settings.showSnippetPopup && pasteStatus != .pasted {
            WindowCoordinator.shared.showSnippet(controller: self)
        }
        WindowCoordinator.shared.closeRecorder()
    }

    @discardableResult
    private func copyAndPaste(
        _ text: String,
        sessionID: UUID?,
        targetApplication: NSRunningApplication?
    ) async -> PasteStatus {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            let error = TypistError.noSpeechDetected
            if let sessionID { persistError(error, for: sessionID) }
            showError(error)
            return .failed
        }

        // Try to paste directly (using clipboard backup & restore under the hood)
        if await pasteService.pasteTextDirectly(trimmed, targetApplication: targetApplication) {
            statusMessage = "Pasted directly into the active field."
            if let sessionID {
                try? sessionStore.updatePasteStatus(id: sessionID, status: .pasted)
            }
            if var snippet = lastSnippet {
                snippet.text = trimmed
                lastSnippet = snippet
            }
            onStateChanged?()
            return .pasted
        }

        // If direct paste failed, do NOT copy to clipboard automatically.
        // Simply return clipboardOnly so the snippet popup with the Copy button shows up.
        statusMessage = "Direct paste unavailable; snippet available to copy."
        if let sessionID {
            try? sessionStore.updatePasteStatus(
                id: sessionID,
                status: .clipboardOnly,
                errorMessage: "Direct paste unavailable."
            )
        }
        if var snippet = lastSnippet {
            snippet.text = trimmed
            lastSnippet = snippet
        }
        onStateChanged?()
        return .clipboardOnly
    }

    private func showError(_ error: Error) {
        stopMetering()
        setState(.error(error.localizedDescription), message: error.localizedDescription)
        WindowCoordinator.shared.showRecorder(controller: self)
    }

    private func persistCurrentError(_ error: Error) {
        guard let currentSessionID else { return }
        persistError(error, for: currentSessionID)
    }

    private func persistError(_ error: Error, for sessionID: UUID) {
        try? sessionStore.recordError(id: sessionID, message: error.localizedDescription)
    }

    private func setState(_ newState: RecorderState, message: String) {
        state = newState
        statusMessage = message
        onStateChanged?()
    }

    private func installShortcutMonitor(promptForAccessibility: Bool) throws {
        let monitor = GlobalShortcutMonitor { [weak self] in
            Task { @MainActor in self?.toggleRecording() }
        }
        try monitor.register(promptForAccessibility: promptForAccessibility)
        shortcutMonitor = monitor
        shortcutRetryTimer?.invalidate()
        shortcutRetryTimer = nil

        if case .error = state {
            setState(.idle, message: "Ready")
            WindowCoordinator.shared.showRecorder(controller: self)
        }
    }

    private func scheduleShortcutRetry() {
        guard shortcutRetryTimer == nil else { return }

        shortcutRetryTimer = Timer.scheduledTimer(withTimeInterval: 1.5, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self, self.shortcutMonitor == nil else { return }
                guard GlobalShortcutMonitor.accessibilityIsTrusted() else { return }

                do {
                    try self.installShortcutMonitor(promptForAccessibility: false)
                } catch {
                    self.setState(.error(error.localizedDescription), message: error.localizedDescription)
                }
            }
        }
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

    private func cleanedTranscript(for rawTranscript: String) async throws -> String {
        switch settingsStore.settings.rewriteMode {
        case .off:
            return try cleanupService.clean(rawTranscript)
        case .lightCleanup:
            return try cleanupService.clean(rawTranscript)
        case .localQwen:
            return try await rewriteService.rewrite(
                rawTranscript,
                model: settingsStore.settings.rewriteModel
            )
        }
    }
}

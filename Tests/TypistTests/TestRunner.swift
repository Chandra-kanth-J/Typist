import Foundation

@main
struct TypistTestRunner {
    @MainActor
    static func main() throws {
        try testCleanup()
        try testSettingsDefaults()
        try testAudioStorage()
        try testSessionStore()
        print("Typist tests passed")
    }

    private static func testCleanup() throws {
        let cleanup = TranscriptCleanupService()
        let normalized = try cleanup.clean("  Hello   world  ,this is Typist !  ")
        try expect(
            normalized == "Hello world, this is Typist!",
            "Cleanup should normalize spaces around punctuation."
        )
        let paragraphs = try cleanup.clean("First line \n\n\n Second line")
        try expect(
            paragraphs == "First line\n\nSecond line",
            "Cleanup should preserve a single paragraph break."
        )
    }

    private static func testSettingsDefaults() throws {
        let settings = AppSettings()
        try expect(settings.autoPaste, "Auto-paste should default to true.")
        try expect(settings.showSnippetPopup, "Snippet popup should default to true.")
    }

    private static func testAudioStorage() throws {
        let root = temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }

        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let id = UUID(uuidString: "AAAAAAAA-BBBB-CCCC-DDDD-EEEEEEEEEEEE")!
        let storage = AudioStorageService(rootDirectory: root, calendar: calendar)
        let url = try storage.recordingURL(
            sessionID: id,
            createdAt: Date(timeIntervalSince1970: 1_767_225_600)
        )

        try expect(url.lastPathComponent == "\(id.uuidString).wav", "Audio filename should use session ID.")
        try expect(
            url.deletingLastPathComponent().lastPathComponent == "2026-01-01",
            "Audio should be grouped by local date."
        )
    }

    @MainActor
    private static func testSessionStore() throws {
        let directory = temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }

        let recordingRoot = directory.appendingPathComponent("Recordings", isDirectory: true)
        let storage = AudioStorageService(rootDirectory: recordingRoot)
        let store = DictationSessionStore(
            databaseURL: directory.appendingPathComponent("typist.sqlite"),
            audioStorage: storage,
            legacyHistoryURL: nil
        )
        let id = UUID()
        let createdAt = Date()
        let audioURL = try storage.recordingURL(sessionID: id, createdAt: createdAt)
        FileManager.default.createFile(atPath: audioURL.path, contents: Data([0, 1]))

        try store.create(
            DictationSession(
                id: id,
                createdAt: createdAt,
                audioFilePath: audioURL.path,
                rawTranscript: "",
                cleanedTranscript: "",
                transcriptionEngine: "whisper.cpp",
                modelName: "ggml-base.en",
                durationSeconds: 0,
                sourceApp: "Tests",
                pasteStatus: .pending,
                errorMessage: nil
            )
        )
        try store.updateDuration(id: id, durationSeconds: 2.5)
        try store.updateRawTranscript(id: id, raw: " raw ")
        try store.updateCleanedTranscript(id: id, cleaned: "raw")
        try store.updatePasteStatus(id: id, status: .pasted)

        try expect(store.sessions.count == 1, "Store should return the inserted session.")
        try expect(store.sessions[0].durationSeconds == 2.5, "Duration should update.")
        try expect(store.sessions[0].rawTranscript == " raw ", "Raw transcript should persist.")
        try expect(store.sessions[0].cleanedTranscript == "raw", "Cleaned transcript should persist.")
        try expect(store.sessions[0].pasteStatus == .pasted, "Paste status should update.")

        try store.clear()
        try expect(store.sessions.isEmpty, "Clear should remove database rows.")
        try expect(
            !FileManager.default.fileExists(atPath: audioURL.path),
            "Clear should remove linked audio."
        )
    }

    private static func temporaryDirectory() -> URL {
        FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
    }

    private static func expect(
        _ condition: @autoclosure () -> Bool,
        _ message: String
    ) throws {
        guard condition() else {
            throw TestFailure(message: message)
        }
    }
}

private struct TestFailure: LocalizedError {
    let message: String
    var errorDescription: String? { message }
}

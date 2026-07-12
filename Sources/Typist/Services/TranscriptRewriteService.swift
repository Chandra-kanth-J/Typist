import CryptoKit
import Foundation

protocol TranscriptRewriting {
    var engineName: String { get }
    func prepareModel(_ model: TranscriptRewriteModel) async throws
    func rewrite(_ transcript: String, model: TranscriptRewriteModel) async throws -> String
}

actor QwenTranscriptRewriteService: TranscriptRewriting {
    nonisolated let engineName = "llama.cpp"

    private let modelsDirectory: URL
    private let cleanupService: TranscriptCleaning
    private let runtimeTimeout: TimeInterval
    private let downloadSession: URLSession

    init(
        modelsDirectory: URL = AppPaths.models,
        cleanupService: TranscriptCleaning = TranscriptCleanupService(),
        runtimeTimeout: TimeInterval = 10
    ) {
        self.modelsDirectory = modelsDirectory
        self.cleanupService = cleanupService
        self.runtimeTimeout = runtimeTimeout
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = 30
        configuration.timeoutIntervalForResource = 45
        self.downloadSession = URLSession(configuration: configuration)
    }

    func prepareModel(_ model: TranscriptRewriteModel) async throws {
        try FileManager.default.createDirectory(
            at: modelsDirectory,
            withIntermediateDirectories: true
        )

        let modelURL = modelsDirectory.appendingPathComponent(model.fileName)
        if !isValidModel(at: modelURL, expectedSHA256: model.sha256) {
            try? FileManager.default.removeItem(at: modelURL)
            try await downloadModel(from: model.downloadURL, to: modelURL, expectedSHA256: model.sha256)
        }
    }

    func rewrite(_ transcript: String, model: TranscriptRewriteModel) async throws -> String {
        let trimmed = transcript.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw TypistError.noSpeechDetected }

        do {
            try await prepareModel(model)
            let modelURL = modelsDirectory.appendingPathComponent(model.fileName)
            let prompt = Self.prompt(for: trimmed)
            let output = try await runLlamaCLI(modelURL: modelURL, prompt: prompt)
            let cleaned = output.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !cleaned.isEmpty else { throw TypistError.rewriteUnavailable("Local model returned an empty response.") }
            return cleaned
        } catch {
            return try cleanupService.clean(trimmed)
        }
    }

    private func runLlamaCLI(modelURL: URL, prompt: String) async throws -> String {
        guard let executable = findExecutable(named: "llama-cli") else {
            throw TypistError.rewriteUnavailable("llama-cli is not available on this Mac.")
        }

        let process = Process()
        process.executableURL = executable
        process.arguments = [
            "-m", modelURL.path,
            "-p", prompt,
            "-n", "96",
            "--temp", "0",
            "--top-p", "1",
            "--top-k", "1",
            "--no-display-prompt"
        ]

        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = Pipe()

        try process.run()
        let result = try await wait(for: process, timeout: runtimeTimeout)
        guard result.terminationReason == .exit, result.terminationStatus == 0 else {
            throw TypistError.rewriteUnavailable("llama-cli exited with status \(result.terminationStatus).")
        }

        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        return String(decoding: data, as: UTF8.self)
    }

    private func wait(for process: Process, timeout: TimeInterval) async throws -> Process {
        try await withCheckedThrowingContinuation { continuation in
            let timeoutWorkItem = DispatchWorkItem {
                if process.isRunning {
                    process.terminate()
                }
            }

            DispatchQueue.global().asyncAfter(deadline: .now() + timeout, execute: timeoutWorkItem)

            process.terminationHandler = { finished in
                timeoutWorkItem.cancel()
                continuation.resume(returning: finished)
            }
        }
    }

    private func downloadModel(from source: URL, to destination: URL, expectedSHA256: String) async throws {
        do {
            let (temporaryURL, response) = try await downloadSession.download(from: source)
            guard let httpResponse = response as? HTTPURLResponse,
                  (200..<300).contains(httpResponse.statusCode) else {
                throw TypistError.modelDownloadFailed("The model server returned an invalid response.")
            }
            guard isValidModel(at: temporaryURL, expectedSHA256: expectedSHA256) else {
                throw TypistError.modelDownloadFailed("Downloaded model checksum did not match.")
            }
            try? FileManager.default.removeItem(at: destination)
            try FileManager.default.moveItem(at: temporaryURL, to: destination)
        } catch let error as TypistError {
            throw error
        } catch {
            throw TypistError.modelDownloadFailed(error.localizedDescription)
        }
    }

    private func isValidModel(at url: URL, expectedSHA256: String) -> Bool {
        guard let handle = try? FileHandle(forReadingFrom: url) else { return false }
        defer { try? handle.close() }

        var hasher = SHA256()
        while autoreleasepool(invoking: {
            let data = try? handle.read(upToCount: 1_048_576)
            guard let data, !data.isEmpty else { return false }
            hasher.update(data: data)
            return true
        }) {}

        let digest = hasher.finalize().map { String(format: "%02x", $0) }.joined()
        return digest == expectedSHA256
    }

    private func findExecutable(named name: String) -> URL? {
        let directCandidates = [
            AppPaths.tools.appendingPathComponent(name),
            URL(fileURLWithPath: "/opt/homebrew/bin", isDirectory: true).appendingPathComponent(name),
            URL(fileURLWithPath: "/usr/local/bin", isDirectory: true).appendingPathComponent(name)
        ] + (ProcessInfo.processInfo.environment["PATH"]?
            .split(separator: ":")
            .map(String.init)
            .map { URL(fileURLWithPath: $0, isDirectory: true).appendingPathComponent(name) } ?? [])

        if let direct = directCandidates.first(where: { FileManager.default.isExecutableFile(atPath: $0.path) }) {
            return direct
        }

        guard let enumerator = FileManager.default.enumerator(
            at: AppPaths.tools,
            includingPropertiesForKeys: [.isRegularFileKey],
            options: [.skipsHiddenFiles]
        ) else { return nil }

        for case let url as URL in enumerator {
            if url.lastPathComponent == name, FileManager.default.isExecutableFile(atPath: url.path) {
                return url
            }
        }
        return nil
    }

    static func prompt(for transcript: String) -> String {
        """
        You are rewriting a spoken dictation transcript into the user's intended final text.
        Return only the corrected text. Do not explain.

        Rules:
        - Keep the meaning the user ended on.
        - Remove false starts, repetitions, and self-corrections.
        - Fix punctuation, spacing, and capitalization.
        - Convert spoken punctuation naturally when obvious.
        - If the user is enumerating items, format them as a numbered list.
        - Keep the intro sentence, then put each item on its own line.
        - Replace spoken ordinals like first, second, third, fourth, fifth with 1., 2., 3., 4., 5. when they are clearly listing items.
        - Do not hardcode any one topic; generalize the pattern from the words and structure.
        - Do not add new facts.
        - Preserve names, numbers, URLs, code, and technical terms when they are already clear.
        - Never change exact product or model names like Qwen, Typist, llama.cpp, or Whisper into similar-sounding words.

        Examples:
        Raw: Can we connect at 8? No, can we connect at 7?
        Output: Can we connect at 7?

        Raw: hello comma can you check this question mark
        Output: Hello, can you check this?

        Raw: Typist is using Qwen and llama.cpp.
        Output: Typist is using Qwen and llama.cpp.

        Raw: I want to make a list of the things which I need to buy from the grocery stop. First is milk, second is vegetables, third is paneer, fourth is carrot, fifth is onions.
        Output:
        I want to make a list of the things which I need to buy from the grocery stop.
        1. Milk
        2. Vegetables
        3. Paneer
        4. Carrot
        5. Onions

        Raw:
        \(transcript)

        Output:
        """
    }
}

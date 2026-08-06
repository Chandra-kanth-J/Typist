import AVFoundation
import CryptoKit
import Foundation
import whisper

protocol TranscriptionServicing {
    var engineName: String { get }
    var modelName: String { get }
    func prepareModel() async throws
    func transcribe(audioURL: URL) async throws -> String
}

actor WhisperTranscriptionService: TranscriptionServicing {
    nonisolated let engineName = "whisper.cpp"
    nonisolated let modelName = "ggml-base.en"

    private static let modelFileName = "ggml-base.en.bin"
    private static let modelURL = URL(
        string: "https://huggingface.co/ggerganov/whisper.cpp/resolve/main/ggml-base.en.bin"
    )!
    private static let modelSHA256 = "a03779c86df3323075f5e796cb2ce5029f00ec8869eee3fdfb897afe36c6d002"

    private let modelsDirectory: URL
    private var context: OpaquePointer?

    init(modelsDirectory: URL = AppPaths.models) {
        self.modelsDirectory = modelsDirectory
    }

    deinit {
        if let context {
            whisper_free(context)
        }
    }

    func prepareModel() async throws {
        if context != nil { return }

        let modelURL = modelsDirectory.appendingPathComponent(Self.modelFileName)
        try FileManager.default.createDirectory(
            at: modelsDirectory,
            withIntermediateDirectories: true
        )

        if !isValidModel(at: modelURL) {
            try? FileManager.default.removeItem(at: modelURL)
            try await downloadModel(to: modelURL)
        }

        var parameters = whisper_context_default_params()
        parameters.use_gpu = true
        parameters.flash_attn = true
        let loaded = modelURL.path.withCString {
            whisper_init_from_file_with_params($0, parameters)
        }
        guard let loaded else {
            throw TypistError.modelLoadFailed("whisper.cpp rejected \(Self.modelFileName).")
        }
        context = loaded
    }

    func transcribe(audioURL: URL) async throws -> String {
        try await prepareModel()
        guard let context else {
            throw TypistError.modelLoadFailed("Whisper context is unavailable.")
        }

        let samples = try Self.loadSamples(from: audioURL)
        guard !samples.isEmpty else { throw TypistError.emptyRecording }

        var parameters = whisper_full_default_params(WHISPER_SAMPLING_GREEDY)
        parameters.print_progress = false
        parameters.print_realtime = false
        parameters.print_timestamps = false
        parameters.translate = false
        parameters.no_context = true
        parameters.single_segment = false
        parameters.n_threads = Int32(max(1, min(8, ProcessInfo.processInfo.activeProcessorCount - 2)))

        let result = samples.withUnsafeBufferPointer { buffer in
            whisper_full(context, parameters, buffer.baseAddress, Int32(buffer.count))
        }
        guard result == 0 else {
            throw TypistError.transcriptionFailed("whisper.cpp returned error \(result).")
        }

        let segmentCount = whisper_full_n_segments(context)
        var transcript = ""
        for index in 0..<segmentCount {
            guard let text = whisper_full_get_segment_text(context, index) else { continue }
            transcript += String(cString: text)
        }

        let trimmed = transcript.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw TypistError.noSpeechDetected }
        return trimmed
    }

    private func downloadModel(to destination: URL) async throws {
        do {
            let (temporaryURL, response) = try await URLSession.shared.download(from: Self.modelURL)
            guard let httpResponse = response as? HTTPURLResponse,
                  (200..<300).contains(httpResponse.statusCode) else {
                throw TypistError.modelDownloadFailed("The model server returned an invalid response.")
            }
            guard isValidModel(at: temporaryURL) else {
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

    private func isValidModel(at url: URL) -> Bool {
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
        return digest == Self.modelSHA256
    }

    private static func loadSamples(from url: URL) throws -> [Float] {
        let file = try AVAudioFile(forReading: url)
        let format = file.processingFormat
        guard format.sampleRate == 16_000, format.channelCount == 1,
              let buffer = AVAudioPCMBuffer(
                pcmFormat: format,
                frameCapacity: AVAudioFrameCount(file.length)
              ) else {
            throw TypistError.transcriptionFailed("Recording is not 16 kHz mono PCM.")
        }

        try file.read(into: buffer)
        guard let channel = buffer.floatChannelData?[0] else {
            throw TypistError.transcriptionFailed("Could not read PCM samples.")
        }
        return Array(UnsafeBufferPointer(start: channel, count: Int(buffer.frameLength)))
    }
}

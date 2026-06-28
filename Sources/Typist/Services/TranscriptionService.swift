import Foundation
import Speech

protocol TranscriptionServicing {
    func requestPermission() async -> SFSpeechRecognizerAuthorizationStatus
    func transcribe(audioURL: URL) async throws -> String
}

final class AppleSpeechTranscriptionService: TranscriptionServicing {
    private let recognizer = SFSpeechRecognizer()

    func requestPermission() async -> SFSpeechRecognizerAuthorizationStatus {
        await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { status in
                continuation.resume(returning: status)
            }
        }
    }

    func transcribe(audioURL: URL) async throws -> String {
        guard let recognizer, recognizer.isAvailable else {
            throw TypistError.transcriptionFailed("Speech recognizer is unavailable.")
        }

        let request = SFSpeechURLRecognitionRequest(url: audioURL)
        request.shouldReportPartialResults = false

        return try await withCheckedThrowingContinuation { continuation in
            var didResume = false
            let task = recognizer.recognitionTask(with: request) { result, error in
                if let error, !didResume {
                    didResume = true
                    continuation.resume(throwing: TypistError.transcriptionFailed(error.localizedDescription))
                    return
                }

                guard let result, result.isFinal, !didResume else { return }
                let text = result.bestTranscription.formattedString.trimmingCharacters(in: .whitespacesAndNewlines)
                didResume = true
                if text.isEmpty {
                    continuation.resume(throwing: TypistError.noSpeechDetected)
                } else {
                    continuation.resume(returning: text)
                }
            }

            DispatchQueue.main.asyncAfter(deadline: .now() + 90) {
                guard !didResume else { return }
                didResume = true
                task.cancel()
                continuation.resume(throwing: TypistError.transcriptionFailed("Speech recognition timed out."))
            }
        }
    }
}

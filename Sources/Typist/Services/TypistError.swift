import Foundation

enum TypistError: LocalizedError {
    case microphonePermissionDenied
    case speechPermissionDenied
    case emptyRecording
    case noSpeechDetected
    case shortcutRegistrationFailed
    case clipboardCopyFailed
    case transcriptionFailed(String)

    var errorDescription: String? {
        switch self {
        case .microphonePermissionDenied:
            "Microphone permission is disabled. Enable it in System Settings > Privacy & Security > Microphone."
        case .speechPermissionDenied:
            "Speech recognition permission is disabled. Enable it in System Settings > Privacy & Security > Speech Recognition."
        case .emptyRecording:
            "The recording was empty. Please try again."
        case .noSpeechDetected:
            "No speech was detected. Please try again."
        case .shortcutRegistrationFailed:
            "The Fn key monitor could not be registered. Enable Accessibility permission for Typist and try again."
        case .clipboardCopyFailed:
            "The transcript could not be copied to the clipboard."
        case .transcriptionFailed(let reason):
            "Transcription failed: \(reason)"
        }
    }
}

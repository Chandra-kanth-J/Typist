import Foundation

enum TypistError: LocalizedError {
    case microphonePermissionDenied
    case emptyRecording
    case noSpeechDetected
    case shortcutRegistrationFailed
    case clipboardCopyFailed
    case modelDownloadFailed(String)
    case modelLoadFailed(String)
    case rewriteUnavailable(String)
    case audioStorageFailed(String)
    case databaseFailed(String)
    case transcriptionFailed(String)

    var errorDescription: String? {
        switch self {
        case .microphonePermissionDenied:
            "Microphone permission is disabled. Enable it in System Settings > Privacy & Security > Microphone."
        case .emptyRecording:
            "The recording was empty. Please try again."
        case .noSpeechDetected:
            "No speech was detected. Please try again."
        case .shortcutRegistrationFailed:
            "Turn on Typist in System Settings > Privacy & Security > Accessibility."
        case .clipboardCopyFailed:
            "The transcript could not be copied to the clipboard."
        case .modelDownloadFailed(let reason):
            "Whisper model download failed: \(reason)"
        case .modelLoadFailed(let reason):
            "Whisper model could not be loaded: \(reason)"
        case .rewriteUnavailable(let reason):
            "Transcript rewrite unavailable: \(reason)"
        case .audioStorageFailed(let reason):
            "Audio storage failed: \(reason)"
        case .databaseFailed(let reason):
            "Session database failed: \(reason)"
        case .transcriptionFailed(let reason):
            "Transcription failed: \(reason)"
        }
    }
}

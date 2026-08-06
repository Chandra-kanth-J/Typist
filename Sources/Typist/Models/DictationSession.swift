import Foundation

enum PasteStatus: String, Codable, CaseIterable {
    case pending
    case pasted
    case clipboardOnly
    case notRequested
    case failed
    case legacy

    var displayName: String {
        switch self {
        case .pending: "Pending"
        case .pasted: "Pasted"
        case .clipboardOnly: "Clipboard only"
        case .notRequested: "Not requested"
        case .failed: "Failed"
        case .legacy: "Legacy"
        }
    }
}

struct DictationSession: Identifiable, Equatable {
    let id: UUID
    let createdAt: Date
    var audioFilePath: String
    var rawTranscript: String
    var cleanedTranscript: String
    let transcriptionEngine: String
    let modelName: String
    var durationSeconds: Double
    let sourceApp: String?
    var pasteStatus: PasteStatus
    var errorMessage: String?
}

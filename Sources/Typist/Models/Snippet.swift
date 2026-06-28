import Foundation

struct Snippet: Codable, Identifiable, Equatable {
    let id: UUID
    var text: String
    let createdAt: Date

    init(id: UUID = UUID(), text: String, createdAt: Date = Date()) {
        self.id = id
        self.text = text
        self.createdAt = createdAt
    }
}

enum RecorderState: Equatable {
    case idle
    case listening(startedAt: Date)
    case transcribing
    case error(String)
}

struct AppSettings: Codable, Equatable {
    var autoCopy: Bool = true
    var showSnippetPopup: Bool = true
    var saveHistory: Bool = true
}

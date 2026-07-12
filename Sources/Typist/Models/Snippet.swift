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
    var autoPaste: Bool = true
    var showSnippetPopup: Bool = true

    init(
        autoPaste: Bool = true,
        showSnippetPopup: Bool = true
    ) {
        self.autoPaste = autoPaste
        self.showSnippetPopup = showSnippetPopup
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        autoPaste = try container.decodeIfPresent(Bool.self, forKey: .autoPaste)
            ?? container.decodeIfPresent(Bool.self, forKey: .autoCopy)
            ?? true
        showSnippetPopup = try container.decodeIfPresent(Bool.self, forKey: .showSnippetPopup) ?? true
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(autoPaste, forKey: .autoPaste)
        try container.encode(autoPaste, forKey: .autoCopy)
        try container.encode(showSnippetPopup, forKey: .showSnippetPopup)
    }

    private enum CodingKeys: String, CodingKey {
        case autoPaste
        case autoCopy
        case showSnippetPopup
    }
}

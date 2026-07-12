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
    var rewriteMode: TranscriptRewriteMode = .localQwen
    var rewriteModel: TranscriptRewriteModel = .qwen25_05bQ4KM

    init(
        autoCopy: Bool = true,
        showSnippetPopup: Bool = true,
        rewriteMode: TranscriptRewriteMode = .localQwen,
        rewriteModel: TranscriptRewriteModel = .qwen25_05bQ4KM
    ) {
        self.autoCopy = autoCopy
        self.showSnippetPopup = showSnippetPopup
        self.rewriteMode = rewriteMode
        self.rewriteModel = rewriteModel
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        autoCopy = try container.decodeIfPresent(Bool.self, forKey: .autoCopy) ?? true
        showSnippetPopup = try container.decodeIfPresent(Bool.self, forKey: .showSnippetPopup) ?? true
        rewriteMode = try container.decodeIfPresent(TranscriptRewriteMode.self, forKey: .rewriteMode) ?? .localQwen
        rewriteModel = try container.decodeIfPresent(TranscriptRewriteModel.self, forKey: .rewriteModel) ?? .qwen25_05bQ4KM
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(autoCopy, forKey: .autoCopy)
        try container.encode(showSnippetPopup, forKey: .showSnippetPopup)
        try container.encode(rewriteMode, forKey: .rewriteMode)
        try container.encode(rewriteModel, forKey: .rewriteModel)
    }

    private enum CodingKeys: String, CodingKey {
        case autoCopy
        case showSnippetPopup
        case rewriteMode
        case rewriteModel
    }
}

enum TranscriptRewriteMode: String, Codable, CaseIterable {
    case localQwen
    case lightCleanup
    case off

    var displayName: String {
        switch self {
        case .localQwen: "LLM rewrite"
        case .lightCleanup: "Light cleanup"
        case .off: "Off"
        }
    }
}

enum TranscriptRewriteModel: String, Codable, CaseIterable {
    case qwen25_05bQ5KM
    case qwen25_05bQ4KM

    var displayName: String {
        switch self {
        case .qwen25_05bQ5KM: "Qwen 2.5 0.5B Q5_K_M"
        case .qwen25_05bQ4KM: "Qwen 2.5 0.5B Q4_K_M"
        }
    }

    var fileName: String {
        switch self {
        case .qwen25_05bQ5KM: "qwen2.5-0.5b-instruct-q5_k_m.gguf"
        case .qwen25_05bQ4KM: "qwen2.5-0.5b-instruct-q4_k_m.gguf"
        }
    }

    var downloadURL: URL {
        URL(string: "https://huggingface.co/Qwen/Qwen2.5-0.5B-Instruct-GGUF/resolve/main/\(fileName)")!
    }

    var sha256: String {
        switch self {
        case .qwen25_05bQ5KM: "a0a413dcbb4676f21d4c951b98a393324694edb1a20a4f9547d1de8d2919ff3b"
        case .qwen25_05bQ4KM: "6eb923e7d26e9cea28811e1a8e852009b21242fb157b26149d3b188f3a8c8653"
        }
    }
}

import Foundation

protocol TranscriptCleaning {
    func clean(_ transcript: String) throws -> String
}

struct TranscriptCleanupService: TranscriptCleaning {
    func clean(_ transcript: String) throws -> String {
        var text = transcript.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { throw TypistError.noSpeechDetected }

        // Remove square bracket [audio] and parentheses (cough) annotations
        text = replacing(#"\[[^\]]*\]"#, in: text, with: "")
        text = replacing(#"\([^)]*\)"#, in: text, with: "")

        let trimmedText = text.trimmingCharacters(in: .whitespacesAndNewlines)
            .trimmingCharacters(in: .init(charactersIn: ",.;:!? "))
        guard !trimmedText.isEmpty else { throw TypistError.noSpeechDetected }

        text = replacing(#"[ \t]+"#, in: text, with: " ")
        text = replacing(#" *\n *"#, in: text, with: "\n")
        text = replacing(#"\n{3,}"#, in: text, with: "\n\n")
        text = replacing(#"\s+([,.;:!?])"#, in: text, with: "$1")
        text = replacing(#"([,.;:!?])([^\s\n])"#, in: text, with: "$1 $2")
        return text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func replacing(_ pattern: String, in value: String, with template: String) -> String {
        guard let expression = try? NSRegularExpression(pattern: pattern) else { return value }
        let range = NSRange(value.startIndex..., in: value)
        return expression.stringByReplacingMatches(
            in: value,
            range: range,
            withTemplate: template
        )
    }
}

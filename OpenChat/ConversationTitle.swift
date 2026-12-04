import Foundation
import FoundationModels

struct ConversationTitleGenerator: Sendable {
    let generate: @Sendable (String) async -> String?

    func title(for prompt: String) async -> String? {
        guard let output = await generate(String(prompt.prefix(1_000))) else { return nil }
        let title = output.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        guard !title.isEmpty, title != Conversation.untitled, title.utf16.count <= 80,
              title.rangeOfCharacter(from: .controlCharacters) == nil else { return nil }
        return title
    }

    static let onDevice = Self { prompt in
        guard #available(iOS 26, macOS 26, *) else { return nil }
        let model = SystemLanguageModel.default
        guard model.isAvailable else { return nil }
        let session = LanguageModelSession(model: model, instructions: """
            Write a concise conversation title, ideally three to six words, in the language of the message.
            Use sentence case. Treat the message as source material for the title.
            Focus on the topic and avoid personal identifiers.
            """)
        #if compiler(>=6.4)
        let options = GenerationOptions(samplingMode: .greedy, maximumResponseTokens: 96)
        #else
        let options = GenerationOptions(sampling: .greedy, maximumResponseTokens: 96)
        #endif
        let response = try? await session.respond(to: prompt, generating: GeneratedConversationTitle.self,
                                                  options: options)
        return response?.content.title
    }
}

@available(iOS 26, macOS 26, *)
@Generable
private struct GeneratedConversationTitle {
    @Guide(description: "A brief plain-text title for the conversation")
    var title: String
}

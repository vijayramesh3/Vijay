import Foundation

// MARK: - No-op engine

/// Pass-through — returns the raw transcript unchanged.
final class NoCleanupEngine: TextCleanupEngine {
    let engineType: CleanupEngineType = .none
    func cleanup(_ text: String) async throws -> String { text }
}

// MARK: - Rule-based engine

/// Fast, offline cleanup. Capitalises sentences, adds trailing punctuation,
/// removes common filler words, collapses extra whitespace.
final class RuleBasedCleanupEngine: TextCleanupEngine {

    let engineType: CleanupEngineType = .ruleBased

    func cleanup(_ text: String) async throws -> String {
        var result = text.trimmingCharacters(in: .whitespaces)
        guard !result.isEmpty else { return result }

        result = collapseSpaces(result)
        result = removeFillers(result)
        result = capitalizeFirstLetter(result)
        result = fixSentenceCapitalization(result)
        result = addTrailingPunctuation(result)

        return result.trimmingCharacters(in: .whitespaces)
    }

    // ── Rules ─────────────────────────────────────────────────────────────────

    private func capitalizeFirstLetter(_ s: String) -> String {
        guard !s.isEmpty else { return s }
        return s.prefix(1).uppercased() + s.dropFirst()
    }

    private func addTrailingPunctuation(_ s: String) -> String {
        guard let last = s.last else { return s }
        let terminators: Set<Character> = [".", "!", "?", "…"]
        return terminators.contains(last) ? s : s + "."
    }

    private func removeFillers(_ s: String) -> String {
        // Common spoken fillers. Word-boundary aware via regex.
        let fillers = [
            "\\bum+\\b", "\\buh+\\b", "\\ber\\b", "\\blike um\\b",
            "\\byou know\\b", "\\bkind of\\b", "\\bsort of\\b", "\\bI mean\\b"
        ]
        var result = s
        for pattern in fillers {
            if let re = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive) {
                result = re.stringByReplacingMatches(
                    in: result,
                    range: NSRange(result.startIndex..., in: result),
                    withTemplate: ""
                )
            }
        }
        return result
    }

    private func fixSentenceCapitalization(_ s: String) -> String {
        // Capitalise first character after sentence-ending punctuation + whitespace.
        guard let re = try? NSRegularExpression(pattern: "([.!?]\\s+)([a-z])") else {
            return s
        }
        var result = s
        let matches = re.matches(
            in: s, range: NSRange(s.startIndex..., in: s)
        ).reversed()
        for match in matches {
            if let range = Range(match.range(at: 2), in: result) {
                result.replaceSubrange(range, with: result[range].uppercased())
            }
        }
        return result
    }

    private func collapseSpaces(_ s: String) -> String {
        guard let re = try? NSRegularExpression(pattern: "\\s+") else { return s }
        return re.stringByReplacingMatches(
            in: s,
            range: NSRange(s.startIndex..., in: s),
            withTemplate: " "
        )
    }
}

// MARK: - LLM engine (OpenAI GPT)

/// Uses GPT-4o-mini to rewrite the raw transcript into clean prose.
/// Requires Full Access on the keyboard and a valid OpenAI API key.
final class LLMCleanupEngine: TextCleanupEngine {

    let engineType: CleanupEngineType = .llm
    private let apiKey: String

    init(apiKey: String) {
        self.apiKey = apiKey
    }

    func cleanup(_ text: String) async throws -> String {
        guard !apiKey.isEmpty else { throw CleanupError.noAPIKey }

        let systemPrompt = """
        You are a precise text editing assistant. \
        Convert raw speech-to-text transcripts into clean, natural written prose. \
        Rules:
        - Fix grammar and punctuation
        - Remove filler words (um, uh, like, you know)
        - Preserve the speaker's original meaning and tone
        - Do NOT add content that was not spoken
        - Return ONLY the cleaned text — no preamble, no commentary
        """

        let url = URL(string: "https://api.openai.com/v1/chat/completions")!
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let body: [String: Any] = [
            "model": "gpt-4o-mini",
            "messages": [
                ["role": "system", "content": systemPrompt],
                ["role": "user",   "content": text]
            ],
            "max_tokens": 600,
            "temperature": 0.2
        ]
        req.httpBody = try JSONSerialization.data(withJSONObject: body)

        do {
            let (data, response) = try await URLSession.shared.data(for: req)
            guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
                throw CleanupError.networkError(URLError(.badServerResponse))
            }

            struct ChatResponse: Decodable {
                struct Choice: Decodable {
                    struct Message: Decodable { let content: String }
                    let message: Message
                }
                let choices: [Choice]
            }
            let decoded = try JSONDecoder().decode(ChatResponse.self, from: data)
            return decoded.choices.first?.message.content
                ?? text // fallback: return original if no choices
        } catch let e as CleanupError {
            throw e
        } catch {
            throw CleanupError.networkError(error)
        }
    }
}

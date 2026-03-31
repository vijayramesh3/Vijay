import Foundation

// MARK: - Engine type enumerations

enum TranscriptionEngineType: String, CaseIterable, Codable, Identifiable {
    case apple      = "apple"
    case whisperAPI = "whisperAPI"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .apple:      return "Apple Speech (on-device)"
        case .whisperAPI: return "OpenAI Whisper API"
        }
    }

    var requiresNetwork: Bool {
        switch self {
        case .apple:      return false
        case .whisperAPI: return true
        }
    }

    var requiresAPIKey: Bool {
        switch self {
        case .apple:      return false
        case .whisperAPI: return true
        }
    }
}

enum CleanupEngineType: String, CaseIterable, Codable, Identifiable {
    case none      = "none"
    case ruleBased = "ruleBased"
    case llm       = "llm"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .none:      return "None (raw transcript)"
        case .ruleBased: return "Smart Cleanup"
        case .llm:       return "AI Polish (GPT-4o-mini)"
        }
    }
}

// MARK: - Errors

enum TranscriptionError: LocalizedError {
    case engineNotAvailable
    case permissionDenied
    case audioSessionFailed(Error)
    case recognitionFailed(Error)
    case networkError(Error)
    case noAPIKey
    case timeout

    var errorDescription: String? {
        switch self {
        case .engineNotAvailable:         return "Transcription engine not available."
        case .permissionDenied:           return "Microphone or speech recognition permission denied. Enable in Settings → Privacy."
        case .audioSessionFailed(let e):  return "Audio session error: \(e.localizedDescription)"
        case .recognitionFailed(let e):   return "Recognition failed: \(e.localizedDescription)"
        case .networkError(let e):        return "Network error: \(e.localizedDescription)"
        case .noAPIKey:                   return "No OpenAI API key. Add it in the app Settings."
        case .timeout:                    return "Transcription timed out."
        }
    }
}

enum CleanupError: LocalizedError {
    case noAPIKey
    case networkError(Error)
    case invalidResponse

    var errorDescription: String? {
        switch self {
        case .noAPIKey:               return "No OpenAI API key configured."
        case .networkError(let e):    return "Network error: \(e.localizedDescription)"
        case .invalidResponse:        return "Invalid response from cleanup API."
        }
    }
}

// MARK: - Transcription engine protocol

/// All transcription engines implement this protocol.
/// The contract: call startRecording(), receive partial updates via onPartialTranscript,
/// then call stopRecording() to get the final string.
@MainActor
protocol TranscriptionEngine: AnyObject {
    var engineType: TranscriptionEngineType { get }

    /// Async check — Apple engine depends on auth status; Whisper on API key presence.
    var isAvailable: Bool { get async }

    /// Fires on the main actor with every interim transcript update.
    var onPartialTranscript: ((String) -> Void)? { get set }

    /// Begin recording / live recognition.
    func startRecording() async throws

    /// Stop recording and return the final transcript string.
    func stopRecording() async throws -> String

    /// Abort — do not deliver a result.
    func cancel()
}

// MARK: - Text cleanup engine protocol

protocol TextCleanupEngine: AnyObject {
    var engineType: CleanupEngineType { get }
    func cleanup(_ text: String) async throws -> String
}

// MARK: - Factory

@MainActor
enum EngineFactory {
    static func makeTranscriptionEngine(
        type: TranscriptionEngineType = AppGroupStorage.transcriptionEngineType
    ) -> TranscriptionEngine {
        switch type {
        case .apple:
            return AppleSpeechEngine()
        case .whisperAPI:
            return WhisperAPIEngine(apiKey: AppGroupStorage.openAIAPIKey)
        }
    }

    static func makeCleanupEngine(
        type: CleanupEngineType = AppGroupStorage.cleanupEngineType
    ) -> TextCleanupEngine {
        switch type {
        case .none:
            return NoCleanupEngine()
        case .ruleBased:
            return RuleBasedCleanupEngine()
        case .llm:
            return LLMCleanupEngine(apiKey: AppGroupStorage.openAIAPIKey)
        }
    }
}

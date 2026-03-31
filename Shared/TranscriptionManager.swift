import Foundation
import Combine

// MARK: - Pipeline state machine

/// Drives the full record → transcribe → cleanup → done pipeline.
/// Both the main app and the keyboard extension observe this object.
@MainActor
final class TranscriptionManager: ObservableObject {

    // ── State ─────────────────────────────────────────────────────────────────

    enum PipelineState: Equatable {
        case idle
        case listening        // actively recording + live partials
        case transcribing     // Whisper API: uploading/waiting for response
        case polishing        // LLM cleanup pass
        case done(String)     // final polished text is ready
        case error(String)    // something went wrong

        static func == (lhs: PipelineState, rhs: PipelineState) -> Bool {
            switch (lhs, rhs) {
            case (.idle, .idle), (.listening, .listening),
                 (.transcribing, .transcribing), (.polishing, .polishing):
                return true
            case (.done(let a), .done(let b)): return a == b
            case (.error(let a), .error(let b)): return a == b
            default: return false
            }
        }

        var isActive: Bool {
            switch self {
            case .listening, .transcribing, .polishing: return true
            default: return false
            }
        }

        var displayLabel: String {
            switch self {
            case .idle:          return "Tap mic to start"
            case .listening:     return "Listening…"
            case .transcribing:  return "Transcribing…"
            case .polishing:     return "Polishing…"
            case .done:          return "Done"
            case .error(let m):  return m
            }
        }

        var sfSymbol: String {
            switch self {
            case .idle:          return "mic"
            case .listening:     return "waveform"
            case .transcribing:  return "arrow.triangle.2.circlepath"
            case .polishing:     return "sparkles"
            case .done:          return "checkmark.circle"
            case .error:         return "exclamationmark.circle"
            }
        }
    }

    // ── Published ─────────────────────────────────────────────────────────────

    @Published private(set) var pipelineState: PipelineState = .idle
    /// Live partial text while the engine is listening (Apple engine only).
    @Published private(set) var partialTranscript: String = ""

    // ── Engines ───────────────────────────────────────────────────────────────

    private var transcriptionEngine: TranscriptionEngine
    private var cleanupEngine: TextCleanupEngine

    // ── Init ──────────────────────────────────────────────────────────────────

    init(
        transcriptionEngine: TranscriptionEngine? = nil,
        cleanupEngine: TextCleanupEngine? = nil
    ) {
        self.transcriptionEngine = transcriptionEngine
            ?? EngineFactory.makeTranscriptionEngine()
        self.cleanupEngine = cleanupEngine
            ?? EngineFactory.makeCleanupEngine()
        bindEngineCallbacks()
    }

    // ── Public API ────────────────────────────────────────────────────────────

    /// Start recording. Safe to call from any state — resets first if needed.
    func start() async {
        guard !pipelineState.isActive else { return }
        partialTranscript = ""
        pipelineState = .listening

        do {
            try await transcriptionEngine.startRecording()
        } catch {
            pipelineState = .error(error.localizedDescription)
        }
    }

    /// Stop recording and run the cleanup pipeline.
    func stop() async {
        guard pipelineState == .listening else { return }

        do {
            let raw = try await transcriptionEngine.stopRecording()
            guard !raw.trimmingCharacters(in: .whitespaces).isEmpty else {
                pipelineState = .idle
                return
            }

            pipelineState = .polishing
            let polished = try await cleanupEngine.cleanup(raw)
            pipelineState = .done(polished)
        } catch {
            pipelineState = .error(error.localizedDescription)
        }
    }

    /// Abort mid-flight; returns to idle.
    func cancel() {
        transcriptionEngine.cancel()
        pipelineState = .idle
        partialTranscript = ""
    }

    /// Return to idle and clear state.
    func reset() {
        pipelineState = .idle
        partialTranscript = ""
    }

    /// Convenience: returns the final text if the pipeline is done.
    var finalText: String? {
        if case .done(let t) = pipelineState { return t }
        return nil
    }

    /// Reload engines from AppGroupStorage (call after settings change).
    func reloadEngines() {
        transcriptionEngine = EngineFactory.makeTranscriptionEngine()
        cleanupEngine       = EngineFactory.makeCleanupEngine()
        bindEngineCallbacks()
    }

    // ── Private ───────────────────────────────────────────────────────────────

    private func bindEngineCallbacks() {
        transcriptionEngine.onPartialTranscript = { [weak self] text in
            self?.partialTranscript = text
        }
    }
}

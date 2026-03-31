import Foundation
import Speech
import AVFoundation

/// Transcription engine backed by Apple's SFSpeechRecognizer.
///
/// Works entirely on-device (for supported languages/devices) or via Apple's servers.
/// Provides live partial results as the user speaks.
///
/// iOS Keyboard Extension note:
///   - Requires "Allow Full Access" to be enabled in iOS Settings for the keyboard.
///   - AVAudioSession.setCategory must be called before starting the engine.
///   - SFSpeechRecognizer.requestAuthorization should be called from the MAIN APP
///     during onboarding so the permission dialog appears in the right context.
@MainActor
final class AppleSpeechEngine: TranscriptionEngine {

    let engineType: TranscriptionEngineType = .apple

    var onPartialTranscript: ((String) -> Void)?

    // ── Private state ─────────────────────────────────────────────────────────
    private let speechRecognizer: SFSpeechRecognizer?
    private var recognitionRequest:  SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask:     SFSpeechRecognitionTask?
    private let audioEngine = AVAudioEngine()

    private var lastTranscript = ""
    /// Held until isFinal fires or stopRecording times out.
    private var finalContinuation: CheckedContinuation<String, Error>?
    private var silenceTimer: Timer?

    // ── Init ──────────────────────────────────────────────────────────────────

    init(locale: Locale = .current) {
        self.speechRecognizer = SFSpeechRecognizer(locale: locale)
        self.speechRecognizer?.defaultTaskHint = .dictation
    }

    // ── isAvailable ───────────────────────────────────────────────────────────

    var isAvailable: Bool {
        get async {
            guard let r = speechRecognizer, r.isAvailable else { return false }
            return SFSpeechRecognizer.authorizationStatus() == .authorized
        }
    }

    // ── startRecording ────────────────────────────────────────────────────────

    func startRecording() async throws {
        guard let recognizer = speechRecognizer, recognizer.isAvailable else {
            throw TranscriptionError.engineNotAvailable
        }
        guard SFSpeechRecognizer.authorizationStatus() == .authorized else {
            throw TranscriptionError.permissionDenied
        }

        // Tear down any leftover session
        cleanupSession()

        // Configure AVAudioSession
        // .duckOthers reduces playback from other apps (e.g. music) during recording.
        // In a keyboard extension this takes over the host app's audio briefly.
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.record, mode: .measurement,
                                    options: [.duckOthers, .allowBluetooth])
            try session.setActive(true, options: .notifyOthersOnDeactivation)
        } catch {
            throw TranscriptionError.audioSessionFailed(error)
        }

        // Build recognition request
        let request = SFSpeechAudioBufferRecognitionRequest()
        request.shouldReportPartialResults = true
        // On-device recognition: better privacy; requires device support.
        // requiresOnDeviceRecognition is available since iOS 13; our target is iOS 17.
        request.requiresOnDeviceRecognition = AppGroupStorage.requiresOnDeviceRecognition
        recognitionRequest = request

        // Start recognition task.
        // The completion handler fires on an arbitrary thread; we hop back to
        // MainActor immediately so all @MainActor-isolated state is safe.
        recognitionTask = recognizer.recognitionTask(with: request) { [weak self] result, error in
            Task { @MainActor [weak self] in
                guard let self else { return }

                if let result {
                    let text = result.bestTranscription.formattedString
                    self.lastTranscript = text
                    self.onPartialTranscript?(text)
                    self.resetSilenceTimer()

                    if result.isFinal {
                        self.finalContinuation?.resume(returning: text)
                        self.finalContinuation = nil
                    }
                }

                if let error {
                    let ns = error as NSError
                    // Code 301 = kLSApplicationNotFoundErr / user-cancelled — safe to ignore.
                    if ns.code != 301 {
                        self.finalContinuation?.resume(throwing:
                            TranscriptionError.recognitionFailed(error))
                        self.finalContinuation = nil
                    }
                    self.cleanupSession()
                }
            }
        }

        // Tap the audio input node.
        // The tap callback fires on a real-time audio thread; we capture a local
        // reference to the request so we never touch @MainActor state on that thread.
        let inputNode = audioEngine.inputNode
        let format    = inputNode.outputFormat(forBus: 0)
        let capturedRequest = request   // nonisolated local copy — safe from audio thread
        inputNode.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, _ in
            capturedRequest.append(buffer)
        }

        audioEngine.prepare()
        do {
            try audioEngine.start()
        } catch {
            throw TranscriptionError.audioSessionFailed(error)
        }
    }

    // ── stopRecording ─────────────────────────────────────────────────────────

    func stopRecording() async throws -> String {
        guard recognitionTask != nil else {
            return lastTranscript
        }

        // Signal that no more audio is coming; the recognizer will fire isFinal.
        recognitionRequest?.endAudio()
        silenceTimer?.invalidate()
        silenceTimer = nil

        // Stop the audio engine so we stop writing buffers
        if audioEngine.isRunning {
            audioEngine.stop()
            audioEngine.inputNode.removeTap(onBus: 0)
        }

        // Wait up to 5 s for the recognition task to deliver isFinal.
        let finalText = try await withTimeoutThrows(seconds: 5) { [weak self] in
            guard let self else { return "" }
            return try await withCheckedThrowingContinuation { continuation in
                self.finalContinuation = continuation
            }
        }

        cleanupSession()
        return finalText
    }

    // ── cancel ────────────────────────────────────────────────────────────────

    func cancel() {
        // Resume with whatever we have so any awaiting Task is released.
        finalContinuation?.resume(returning: lastTranscript)
        finalContinuation = nil
        cleanupSession()
    }

    // MARK: - Private helpers

    private func cleanupSession() {
        silenceTimer?.invalidate()
        silenceTimer = nil

        recognitionTask?.cancel()
        recognitionTask    = nil
        recognitionRequest = nil

        if audioEngine.isRunning {
            audioEngine.stop()
            audioEngine.inputNode.removeTap(onBus: 0)
        }

        try? AVAudioSession.sharedInstance()
            .setActive(false, options: .notifyOthersOnDeactivation)
    }

    /// Restart a timer that calls endAudio() after silence threshold elapses.
    private func resetSilenceTimer() {
        silenceTimer?.invalidate()
        let threshold = AppGroupStorage.silenceThresholdSeconds
        silenceTimer = Timer.scheduledTimer(
            withTimeInterval: threshold, repeats: false
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.recognitionRequest?.endAudio()
            }
        }
    }

    /// Races `operation` against a timeout; throws TranscriptionError.timeout if slow.
    private func withTimeoutThrows<T: Sendable>(
        seconds: Double,
        operation: @escaping @Sendable () async throws -> T
    ) async throws -> T {
        try await withThrowingTaskGroup(of: T.self) { group in
            group.addTask { try await operation() }
            group.addTask {
                try await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
                throw TranscriptionError.timeout
            }
            let result = try await group.next()!
            group.cancelAll()
            return result
        }
    }
}

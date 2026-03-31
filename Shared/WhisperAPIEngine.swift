import Foundation
import AVFoundation

/// Transcription engine that records audio locally then uploads to OpenAI's Whisper API.
///
/// Unlike AppleSpeechEngine there are no live partial results during recording —
/// the partial transcript shows "Recording…" until stopRecording() returns.
/// After stop, the audio is POSTed to api.openai.com/v1/audio/transcriptions.
///
/// Requires: "Allow Full Access" enabled on the keyboard (for network access from extension).
/// Requires: A valid OpenAI API key stored in AppGroupStorage.
@MainActor
final class WhisperAPIEngine: TranscriptionEngine {

    let engineType: TranscriptionEngineType = .whisperAPI

    var onPartialTranscript: ((String) -> Void)?

    private var apiKey: String
    private let audioEngine = AVAudioEngine()
    private var audioFile: AVAudioFile?
    private var audioFileURL: URL?

    init(apiKey: String) {
        self.apiKey = apiKey
    }

    // ── isAvailable ───────────────────────────────────────────────────────────

    var isAvailable: Bool {
        get async { !apiKey.isEmpty }
    }

    // ── startRecording ────────────────────────────────────────────────────────

    func startRecording() async throws {
        guard !apiKey.isEmpty else { throw TranscriptionError.noAPIKey }

        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.record, mode: .measurement, options: [.duckOthers])
            try session.setActive(true, options: .notifyOthersOnDeactivation)
        } catch {
            throw TranscriptionError.audioSessionFailed(error)
        }

        let inputNode = audioEngine.inputNode
        let format    = inputNode.outputFormat(forBus: 0)

        // Write PCM to a temp .caf file; we'll convert to m4a on stop for smaller upload.
        let tmp = FileManager.default.temporaryDirectory
            .appendingPathComponent("vk_recording_\(Int(Date().timeIntervalSince1970)).caf")
        audioFileURL = tmp

        audioFile = try AVAudioFile(forWriting: tmp, settings: format.settings)

        inputNode.installTap(onBus: 0, bufferSize: 4096, format: format) { [weak self] buf, _ in
            try? self?.audioFile?.write(from: buf)
        }

        audioEngine.prepare()
        do {
            try audioEngine.start()
        } catch {
            throw TranscriptionError.audioSessionFailed(error)
        }

        onPartialTranscript?("Recording…")
    }

    // ── stopRecording ─────────────────────────────────────────────────────────

    func stopRecording() async throws -> String {
        audioEngine.stop()
        audioEngine.inputNode.removeTap(onBus: 0)
        audioFile = nil // finalises the AVAudioFile
        try? AVAudioSession.sharedInstance().setActive(false)

        guard let fileURL = audioFileURL else { throw TranscriptionError.engineNotAvailable }
        audioFileURL = nil

        onPartialTranscript?("Transcribing…")

        let text = try await transcribeWithWhisper(fileURL: fileURL)

        try? FileManager.default.removeItem(at: fileURL)
        return text
    }

    // ── cancel ────────────────────────────────────────────────────────────────

    func cancel() {
        if audioEngine.isRunning {
            audioEngine.stop()
        }
        // removeTap is safe to call even when no tap is installed on bus 0
        audioEngine.inputNode.removeTap(onBus: 0)
        audioFile = nil
        if let url = audioFileURL {
            try? FileManager.default.removeItem(at: url)
            audioFileURL = nil
        }
        try? AVAudioSession.sharedInstance().setActive(false)
    }

    // MARK: - Whisper API

    private func transcribeWithWhisper(fileURL: URL) async throws -> String {
        guard !apiKey.isEmpty else { throw TranscriptionError.noAPIKey }

        let endpoint = URL(string: "https://api.openai.com/v1/audio/transcriptions")!
        var req = URLRequest(url: endpoint)
        req.httpMethod = "POST"
        req.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")

        let boundary = "VoiceKeyboard-\(UUID().uuidString)"
        req.setValue("multipart/form-data; boundary=\(boundary)",
                     forHTTPHeaderField: "Content-Type")

        let audioData: Data
        do {
            audioData = try Data(contentsOf: fileURL)
        } catch {
            throw TranscriptionError.audioSessionFailed(error)
        }

        var body = Data()
        // model field
        body.appendString("--\(boundary)\r\n")
        body.appendString("Content-Disposition: form-data; name=\"model\"\r\n\r\n")
        body.appendString("whisper-1\r\n")
        // file field
        body.appendString("--\(boundary)\r\n")
        body.appendString(
            "Content-Disposition: form-data; name=\"file\"; filename=\"audio.caf\"\r\n")
        body.appendString("Content-Type: audio/x-caf\r\n\r\n")
        body.append(audioData)
        body.appendString("\r\n")
        body.appendString("--\(boundary)--\r\n")

        req.httpBody = body

        do {
            let (data, response) = try await URLSession.shared.data(for: req)
            guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
                // Attempt to surface the API error message
                if let errText = String(data: data, encoding: .utf8) {
                    throw TranscriptionError.networkError(
                        NSError(domain: "WhisperAPI", code: 0,
                                userInfo: [NSLocalizedDescriptionKey: errText]))
                }
                throw TranscriptionError.networkError(URLError(.badServerResponse))
            }

            struct Response: Decodable { let text: String }
            let decoded = try JSONDecoder().decode(Response.self, from: data)
            return decoded.text
        } catch let e as TranscriptionError {
            throw e
        } catch {
            throw TranscriptionError.networkError(error)
        }
    }
}

// MARK: - Data helper

private extension Data {
    mutating func appendString(_ string: String) {
        if let d = string.data(using: .utf8) { append(d) }
    }
}

import SwiftUI

struct SettingsView: View {

    // Using @State + AppGroupStorage to keep the two in sync.
    @State private var transcriptionEngine = AppGroupStorage.transcriptionEngineType
    @State private var cleanupEngine       = AppGroupStorage.cleanupEngineType
    @State private var apiKey              = AppGroupStorage.openAIAPIKey
    @State private var silenceSeconds      = AppGroupStorage.silenceThresholdSeconds
    @State private var onDevice            = AppGroupStorage.requiresOnDeviceRecognition
    @State private var debugMode           = AppGroupStorage.debugMode
    @State private var showAPIKey          = false

    var body: some View {
        NavigationStack {
            Form {
                transcriptionSection
                cleanupSection
                apiKeySection
                advancedSection
                aboutSection
            }
            .navigationTitle("Settings")
            .onChange(of: transcriptionEngine) { _, v in AppGroupStorage.transcriptionEngineType = v }
            .onChange(of: cleanupEngine)       { _, v in AppGroupStorage.cleanupEngineType       = v }
            .onChange(of: silenceSeconds)      { _, v in AppGroupStorage.silenceThresholdSeconds = v }
            .onChange(of: onDevice)            { _, v in AppGroupStorage.requiresOnDeviceRecognition = v }
            .onChange(of: debugMode)           { _, v in AppGroupStorage.debugMode               = v }
        }
    }

    // MARK: - Transcription

    var transcriptionSection: some View {
        Section {
            Picker("Engine", selection: $transcriptionEngine) {
                ForEach(TranscriptionEngineType.allCases) { type in
                    Text(type.displayName).tag(type)
                }
            }
            .pickerStyle(.inline)
        } header: {
            Label("Transcription Engine", systemImage: "waveform")
        } footer: {
            Text(engineFooter)
        }
    }

    var engineFooter: String {
        switch transcriptionEngine {
        case .apple:
            return "Uses Apple Speech Recognition. Works offline for most languages. Requires the Speech Recognition permission."
        case .whisperAPI:
            return "Sends audio to OpenAI's Whisper API. Higher accuracy, requires network and an API key. Keyboard must have Full Access."
        }
    }

    // MARK: - Cleanup

    var cleanupSection: some View {
        Section {
            Picker("Cleanup Mode", selection: $cleanupEngine) {
                ForEach(CleanupEngineType.allCases) { type in
                    Text(type.displayName).tag(type)
                }
            }
            .pickerStyle(.inline)
        } header: {
            Label("Text Cleanup", systemImage: "sparkles")
        } footer: {
            Text(cleanupFooter)
        }
    }

    var cleanupFooter: String {
        switch cleanupEngine {
        case .none:
            return "Raw transcript inserted exactly as recognised."
        case .ruleBased:
            return "Fast, offline pass: capitalises sentences, removes filler words, adds punctuation."
        case .llm:
            return "Sends the transcript to GPT-4o-mini for a full rewrite. Requires network + API key."
        }
    }

    // MARK: - API key

    var apiKeySection: some View {
        Section {
            HStack {
                if showAPIKey {
                    TextField("sk-...", text: $apiKey)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                        .onChange(of: apiKey) { _, v in
                            AppGroupStorage.openAIAPIKey = v
                        }
                } else {
                    SecureField("sk-...", text: $apiKey)
                        .onChange(of: apiKey) { _, v in
                            AppGroupStorage.openAIAPIKey = v
                        }
                }
                Button {
                    showAPIKey.toggle()
                } label: {
                    Image(systemName: showAPIKey ? "eye.slash" : "eye")
                        .foregroundColor(.secondary)
                }
            }

            if apiKey.isEmpty && (transcriptionEngine == .whisperAPI || cleanupEngine == .llm) {
                Label("API key required for selected engines.", systemImage: "exclamationmark.triangle.fill")
                    .foregroundColor(.orange)
                    .font(.footnote)
            }
        } header: {
            Label("OpenAI API Key", systemImage: "key.fill")
        } footer: {
            Text("Required for Whisper API transcription and AI cleanup. Stored in your App Group container — never sent anywhere except api.openai.com.")
        }
    }

    // MARK: - Advanced

    var advancedSection: some View {
        Section {
            VStack(alignment: .leading) {
                HStack {
                    Text("Auto-stop silence")
                    Spacer()
                    Text("\(silenceSeconds, specifier: "%.1f")s")
                        .foregroundColor(.secondary)
                }
                Slider(value: $silenceSeconds, in: 0.5...5.0, step: 0.5)
                    .accentColor(.blue)
            }

            Toggle("Prefer on-device recognition", isOn: $onDevice)

            Toggle("Debug mode", isOn: $debugMode)
        } header: {
            Label("Advanced", systemImage: "slider.horizontal.3")
        } footer: {
            Text("On-device recognition: uses local model when available (Apple engine only). Requires device support.")
        }
    }

    // MARK: - About

    var aboutSection: some View {
        Section("About") {
            HStack {
                Text("App Group ID")
                Spacer()
                Text(AppGroupStorage.groupID)
                    .foregroundColor(.secondary)
                    .font(.caption)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
            Link("Report an Issue",
                 destination: URL(string: "https://github.com")!)
        }
    }
}

import SwiftUI

/// Lets the user test the full transcription + cleanup pipeline inside the main app,
/// without needing to switch to the keyboard.  Useful for verifying API keys and
/// checking engine behavior before using the keyboard.
struct TestTranscriptionView: View {

    @StateObject private var manager = TranscriptionManager()
    @State private var resultLog: [LogEntry] = []

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                pipelineStatus
                Divider()
                logList
            }
            .navigationTitle("Test Transcription")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Clear") { resultLog.removeAll() }
                }
            }
        }
    }

    // MARK: - Pipeline status panel

    var pipelineStatus: some View {
        VStack(spacing: 20) {
            // Engine info
            HStack {
                Label(AppGroupStorage.transcriptionEngineType.displayName,
                      systemImage: "waveform")
                    .font(.caption)
                    .foregroundColor(.secondary)
                Spacer()
                Label(AppGroupStorage.cleanupEngineType.displayName,
                      systemImage: "sparkles")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .padding(.horizontal)

            // Waveform / status ring
            ZStack {
                Circle()
                    .stroke(ringColor.opacity(0.2), lineWidth: 10)
                    .frame(width: 100, height: 100)

                Circle()
                    .trim(from: 0, to: manager.pipelineState.isActive ? 0.75 : 0)
                    .stroke(ringColor, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .frame(width: 100, height: 100)
                    .animation(
                        manager.pipelineState.isActive
                            ? .linear(duration: 1.0).repeatForever(autoreverses: false)
                            : .default,
                        value: manager.pipelineState
                    )

                Image(systemName: manager.pipelineState.sfSymbol)
                    .font(.system(size: 28))
                    .foregroundColor(ringColor)
            }

            // Partial / final text
            Text(displayText)
                .font(.body)
                .foregroundColor(textColor)
                .multilineTextAlignment(.center)
                .frame(minHeight: 44)
                .padding(.horizontal)
                .animation(.default, value: displayText)

            // Control buttons
            HStack(spacing: 20) {
                if manager.pipelineState == .listening {
                    Button(role: .cancel) {
                        manager.cancel()
                    } label: {
                        Label("Cancel", systemImage: "xmark")
                    }
                    .buttonStyle(.bordered)

                    Button {
                        Task { await manager.stop() }
                    } label: {
                        Label("Stop", systemImage: "stop.fill")
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.red)

                } else if manager.pipelineState.isActive {
                    ProgressView()
                } else {
                    Button {
                        Task {
                            if case .done(let t) = manager.pipelineState {
                                addLog(t)
                            }
                            manager.reset()
                            await manager.start()
                        }
                    } label: {
                        Label("Start Recording", systemImage: "mic.fill")
                    }
                    .buttonStyle(.borderedProminent)

                    if case .done = manager.pipelineState {
                        Button {
                            if case .done(let t) = manager.pipelineState {
                                addLog(t)
                                manager.reset()
                            }
                        } label: {
                            Label("Save", systemImage: "checkmark")
                        }
                        .buttonStyle(.bordered)
                        .tint(.green)
                    }
                }
            }
        }
        .padding()
        .background(Color(UIColor.secondarySystemBackground))
    }

    // MARK: - Log list

    var logList: some View {
        Group {
            if resultLog.isEmpty {
                VStack {
                    Spacer()
                    Text("Results will appear here.")
                        .foregroundColor(.secondary)
                    Spacer()
                }
            } else {
                List(resultLog) { entry in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(entry.text)
                            .font(.body)
                        Text(entry.timestamp, style: .time)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .contextMenu {
                        Button {
                            UIPasteboard.general.string = entry.text
                        } label: {
                            Label("Copy", systemImage: "doc.on.doc")
                        }
                    }
                }
            }
        }
    }

    // MARK: - Helpers

    var displayText: String {
        switch manager.pipelineState {
        case .listening:
            return manager.partialTranscript.isEmpty
                ? "Listening…" : manager.partialTranscript
        case .transcribing: return "Transcribing…"
        case .polishing:    return "Polishing text…"
        case .done(let t):  return t
        case .error(let m): return "Error: \(m)"
        default:            return "Tap Start Recording"
        }
    }

    var textColor: Color {
        switch manager.pipelineState {
        case .error:  return .red
        case .done:   return Color(UIColor.label)
        default:      return Color(UIColor.secondaryLabel)
        }
    }

    var ringColor: Color {
        switch manager.pipelineState {
        case .listening:            return .red
        case .transcribing,
             .polishing:            return .orange
        case .done:                 return .green
        case .error:                return .red
        default:                    return .blue
        }
    }

    func addLog(_ text: String) {
        resultLog.insert(LogEntry(text: text), at: 0)
    }

    // MARK: - Log entry model

    struct LogEntry: Identifiable {
        let id = UUID()
        let text: String
        let timestamp = Date()
    }
}

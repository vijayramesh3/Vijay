import SwiftUI

/// Full-keyboard-height overlay shown when the user taps the mic button.
///
/// State machine driven by TranscriptionManager.PipelineState:
///
///   idle      → listening  (tap mic / auto-starts on appear)
///   listening → polishing  (tap stop, or auto-stop after silence)
///   polishing → done       (cleanup complete)
///   done      → [insert]   (tap checkmark or main button)
///   any       → idle       (tap ✕)
///   error     → listening  (tap retry)
struct VoiceInputOverlay: View {
    @ObservedObject var context: KeyboardContext

    var body: some View {
        VStack(spacing: 0) {
            transcriptPanel
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            Divider()

            controlBar
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
        }
        .background(Color(UIColor.systemBackground))
        .onAppear {
            Task { await context.transcriptionManager.start() }
        }
    }

    // MARK: - Transcript panel

    var transcriptPanel: some View {
        VStack(spacing: 10) {
            // Status pill
            StatusPillView(state: context.transcriptionManager.pipelineState)

            // Live / final text
            ScrollView {
                Text(displayedText)
                    .font(.system(size: 16))
                    .foregroundColor(textColor)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 16)
                    .animation(.default, value: displayedText)
            }
            .frame(maxHeight: 110)
        }
        .padding(.top, 14)
    }

    var displayedText: String {
        switch context.transcriptionManager.pipelineState {
        case .idle:
            return "Tap the mic to start speaking."
        case .listening:
            let partial = context.transcriptionManager.partialTranscript
            return partial.isEmpty ? "Listening…" : partial
        case .transcribing:
            return "Transcribing…"
        case .polishing:
            return "Polishing text…"
        case .done(let t):
            return t
        case .error(let msg):
            return "⚠️ \(msg)"
        }
    }

    var textColor: Color {
        switch context.transcriptionManager.pipelineState {
        case .error:   return .red
        case .done:    return Color(UIColor.label)
        default:       return Color(UIColor.secondaryLabel)
        }
    }

    // MARK: - Control bar

    var controlBar: some View {
        HStack {
            // Cancel / dismiss
            CircleButton(
                icon: "xmark",
                background: Color(UIColor.systemGray5),
                foreground: Color(UIColor.secondaryLabel)
            ) {
                context.transcriptionManager.cancel()
                context.isVoiceMode = false
            }

            Spacer()

            // Main action button
            mainActionButton

            Spacer()

            // Insert (only when done)
            if case .done = context.transcriptionManager.pipelineState {
                CircleButton(icon: "checkmark", background: .green, foreground: .white) {
                    context.insertFinalTranscript()
                }
            } else {
                // Invisible placeholder keeps layout stable
                Color.clear.frame(width: 36, height: 36)
            }
        }
    }

    // MARK: - Main action button

    var mainActionButton: some View {
        Button {
            Task {
                switch context.transcriptionManager.pipelineState {
                case .listening:
                    await context.transcriptionManager.stop()
                case .done:
                    context.insertFinalTranscript()
                case .error:
                    context.transcriptionManager.reset()
                    await context.transcriptionManager.start()
                case .idle:
                    await context.transcriptionManager.start()
                default:
                    break // busy — ignore tap
                }
            }
        } label: {
            ZStack {
                Circle()
                    .fill(mainButtonColor)
                    .frame(width: 62, height: 62)
                    .shadow(color: mainButtonColor.opacity(0.4), radius: 6, y: 3)

                mainButtonIcon
                    .foregroundColor(.white)
            }
        }
        .disabled(isMainButtonBusy)
        .animation(.spring(response: 0.3), value: context.transcriptionManager.pipelineState)
    }

    var mainButtonColor: Color {
        switch context.transcriptionManager.pipelineState {
        case .listening:           return .red
        case .transcribing,
             .polishing:           return Color.orange.opacity(0.75)
        case .done:                return .green
        case .error:               return .orange
        default:                   return .blue
        }
    }

    @ViewBuilder
    var mainButtonIcon: some View {
        switch context.transcriptionManager.pipelineState {
        case .listening:
            Image(systemName: "stop.fill").font(.system(size: 22))
        case .transcribing, .polishing:
            ProgressView().tint(.white).scaleEffect(1.3)
        case .done:
            Image(systemName: "arrow.up").font(.system(size: 22, weight: .semibold))
        case .error:
            Image(systemName: "arrow.counterclockwise").font(.system(size: 22))
        default:
            Image(systemName: "mic.fill").font(.system(size: 22))
        }
    }

    var isMainButtonBusy: Bool {
        switch context.transcriptionManager.pipelineState {
        case .transcribing, .polishing: return true
        default: return false
        }
    }
}

// MARK: - Status pill

struct StatusPillView: View {
    let state: TranscriptionManager.PipelineState

    var body: some View {
        HStack(spacing: 6) {
            indicator
            Text(state.displayLabel)
                .font(.caption)
                .fontWeight(.medium)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 5)
        .background(Capsule().fill(pillColor.opacity(0.15)))
        .foregroundColor(pillColor)
        .animation(.default, value: state)
    }

    @ViewBuilder
    var indicator: some View {
        switch state {
        case .listening:
            PulsingDot(color: .red)
        case .transcribing, .polishing:
            ProgressView().scaleEffect(0.55).frame(width: 8, height: 8)
        case .done:
            Image(systemName: "checkmark.circle.fill").font(.system(size: 9))
        case .error:
            Image(systemName: "exclamationmark.circle.fill").font(.system(size: 9))
        default:
            Circle().fill(Color(UIColor.systemGray3)).frame(width: 8, height: 8)
        }
    }

    var pillColor: Color {
        switch state {
        case .listening:            return .red
        case .transcribing,
             .polishing:            return .orange
        case .done:                 return .green
        case .error:                return .red
        default:                    return Color(UIColor.secondaryLabel)
        }
    }
}

// MARK: - Pulsing dot

struct PulsingDot: View {
    let color: Color
    @State private var scale: CGFloat = 1.0

    var body: some View {
        Circle()
            .fill(color)
            .frame(width: 8, height: 8)
            .scaleEffect(scale)
            .onAppear {
                withAnimation(.easeInOut(duration: 0.55).repeatForever(autoreverses: true)) {
                    scale = 1.5
                }
            }
    }
}

// MARK: - Reusable circle button

struct CircleButton: View {
    let icon: String
    let background: Color
    let foreground: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 13, weight: .semibold))
                .frame(width: 36, height: 36)
                .background(Circle().fill(background))
                .foregroundColor(foreground)
        }
    }
}

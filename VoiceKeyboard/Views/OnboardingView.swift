import SwiftUI
import Speech
import AVFoundation

/// Multi-step onboarding flow shown on first launch.
/// Requests all required permissions before the user switches to the keyboard.
struct OnboardingView: View {
    let onComplete: () -> Void

    @State private var step = 0

    var body: some View {
        VStack {
            // Progress dots
            HStack(spacing: 8) {
                ForEach(0..<4) { i in
                    Circle()
                        .fill(i == step ? Color.blue : Color(UIColor.systemGray4))
                        .frame(width: 8, height: 8)
                        .animation(.spring(), value: step)
                }
            }
            .padding(.top, 24)

            // Page content
            Group {
                switch step {
                case 0: WelcomePage(onNext: { step = 1 })
                case 1: MicPermissionPage(onNext: { step = 2 })
                case 2: SpeechPermissionPage(onNext: { step = 3 })
                case 3: KeyboardSetupPage(onComplete: onComplete)
                default: EmptyView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(Color(UIColor.systemBackground))
    }
}

// MARK: - Page 1: Welcome

private struct WelcomePage: View {
    let onNext: () -> Void
    var body: some View {
        OnboardingPageLayout(
            icon: "waveform.and.mic",
            iconColor: .blue,
            title: "AI Voice Keyboard",
            body: "Speak naturally in any app — your words are transcribed and polished by AI before they're typed for you.",
            buttonTitle: "Get Started",
            action: onNext
        )
    }
}

// MARK: - Page 2: Microphone permission

private struct MicPermissionPage: View {
    let onNext: () -> Void
    /// We read the current status on init; `currentMicPermission()` avoids
    /// calling a method directly in the @State default-value position.
    @State private var status: MicPermStatus = currentMicPermStatus()

    var body: some View {
        OnboardingPageLayout(
            icon: "mic.fill",
            iconColor: .red,
            title: "Microphone Access",
            body: "The keyboard needs microphone access to capture your voice. Tap below to grant permission.",
            buttonTitle: buttonTitle,
            buttonDisabled: status == .denied,
            action: requestPermission
        ) {
            if status == .denied {
                Button("Open Settings") { openSettings() }
                    .font(.footnote)
                    .foregroundColor(.blue)
                    .padding(.top, 4)
            }
        }
    }

    var buttonTitle: String {
        switch status {
        case .undetermined: return "Allow Microphone"
        case .granted:      return "Continue ✓"
        case .denied:       return "Denied — Open Settings"
        }
    }

    func requestPermission() {
        if status == .granted { onNext(); return }
        // iOS 17+: use AVAudioApplication; fall back to AVAudioSession on older OS.
        if #available(iOS 17.0, *) {
            AVAudioApplication.requestRecordPermission { granted in
                DispatchQueue.main.async {
                    status = granted ? .granted : .denied
                    if granted { onNext() }
                }
            }
        } else {
            AVAudioSession.sharedInstance().requestRecordPermission { granted in
                DispatchQueue.main.async {
                    status = granted ? .granted : .denied
                    if granted { onNext() }
                }
            }
        }
    }

    func openSettings() {
        if let url = URL(string: UIApplication.openSettingsURLString) {
            UIApplication.shared.open(url)
        }
    }
}

/// Simple 3-case enum so we don't store AVAudioSession.RecordPermission in @State.
private enum MicPermStatus { case undetermined, granted, denied }

private func currentMicPermStatus() -> MicPermStatus {
    if #available(iOS 17.0, *) {
        switch AVAudioApplication.shared.recordPermission {
        case .granted:       return .granted
        case .denied:        return .denied
        default:             return .undetermined
        }
    } else {
        switch AVAudioSession.sharedInstance().recordPermission {
        case .granted:       return .granted
        case .denied:        return .denied
        default:             return .undetermined
        }
    }
}

// MARK: - Page 3: Speech recognition permission

private struct SpeechPermissionPage: View {
    let onNext: () -> Void
    @State private var status = SFSpeechRecognizer.authorizationStatus()

    var body: some View {
        OnboardingPageLayout(
            icon: "text.bubble.fill",
            iconColor: .purple,
            title: "Speech Recognition",
            body: "Used by the Apple Speech engine to convert your voice to text. You can use Whisper API instead if you prefer not to grant this.",
            buttonTitle: buttonTitle,
            action: requestPermission
        ) {
            Button("Skip — I'll use Whisper API") {
                onNext()
            }
            .font(.footnote)
            .foregroundColor(.secondary)
            .padding(.top, 6)
        }
    }

    var buttonTitle: String {
        switch status {
        case .notDetermined: return "Allow Speech Recognition"
        case .authorized:    return "Continue ✓"
        default:             return "Skip"
        }
    }

    func requestPermission() {
        if status == .authorized { onNext(); return }
        if status != .notDetermined { onNext(); return }
        SFSpeechRecognizer.requestAuthorization { auth in
            DispatchQueue.main.async {
                status = auth
                onNext()
            }
        }
    }
}

// MARK: - Page 4: Keyboard setup

private struct KeyboardSetupPage: View {
    let onComplete: () -> Void

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                // Icon
                Image(systemName: "keyboard.fill")
                    .font(.system(size: 56))
                    .foregroundColor(.blue)
                    .padding(.top, 40)

                Text("Enable the Keyboard")
                    .font(.title2).fontWeight(.bold)

                Text("Follow these steps in iOS Settings:")
                    .foregroundColor(.secondary)

                VStack(alignment: .leading, spacing: 14) {
                    SetupStep(number: 1, text: "Open **Settings** → **General** → **Keyboard** → **Keyboards**")
                    SetupStep(number: 2, text: "Tap **Add New Keyboard…**")
                    SetupStep(number: 3, text: "Select **AI Voice Keyboard**")
                    SetupStep(number: 4, text: "Tap the keyboard name, then enable **Allow Full Access**")
                    SetupStep(number: 5, text: "Tap **Allow** on the Full Access confirmation dialog")
                }
                .padding(.horizontal, 24)

                // ⚠️ Full Access note
                VStack(spacing: 8) {
                    HStack(spacing: 6) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundColor(.orange)
                        Text("Why Full Access?")
                            .fontWeight(.semibold)
                    }
                    Text("Full Access is required for microphone recording and network calls (Whisper API / AI cleanup). No data is collected — all processing happens in your app or via your own API key.")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding()
                .background(RoundedRectangle(cornerRadius: 12)
                    .fill(Color.orange.opacity(0.08)))
                .padding(.horizontal, 20)

                Button("I've Added the Keyboard") {
                    onComplete()
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .padding(.top, 8)

                Button("Open Settings Now") {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                }
                .font(.subheadline)
                .padding(.bottom, 32)
            }
        }
    }
}

private struct SetupStep: View {
    let number: Int
    let text: String   // supports basic ** bold **
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text("\(number)")
                .font(.system(size: 13, weight: .bold))
                .frame(width: 24, height: 24)
                .background(Circle().fill(Color.blue))
                .foregroundColor(.white)
            Text(.init(text))   // LocalizedStringKey respects markdown ** **
                .font(.subheadline)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

// MARK: - Shared page layout

private struct OnboardingPageLayout<Footer: View>: View {
    let icon: String
    let iconColor: Color
    let title: String
    let body: String
    let buttonTitle: String
    var buttonDisabled: Bool = false
    let action: () -> Void
    @ViewBuilder var footer: () -> Footer

    init(
        icon: String,
        iconColor: Color,
        title: String,
        body: String,
        buttonTitle: String,
        buttonDisabled: Bool = false,
        action: @escaping () -> Void,
        @ViewBuilder footer: @escaping () -> Footer = { EmptyView() }
    ) {
        self.icon = icon; self.iconColor = iconColor
        self.title = title; self.body = body
        self.buttonTitle = buttonTitle; self.buttonDisabled = buttonDisabled
        self.action = action; self.footer = footer
    }

    var body: some View {
        VStack(spacing: 24) {
            Spacer()

            Image(systemName: icon)
                .font(.system(size: 60))
                .foregroundColor(iconColor)

            VStack(spacing: 10) {
                Text(title)
                    .font(.title2).fontWeight(.bold)
                Text(body)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
            }

            Spacer()

            VStack(spacing: 12) {
                Button(buttonTitle, action: action)
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .disabled(buttonDisabled)
                footer()
            }
            .padding(.bottom, 48)
        }
    }
}

import SwiftUI
import Speech
import AVFoundation

struct HomeView: View {

    // Live permission states
    @State private var micStatus: AVAudioSession.RecordPermission = .undetermined
    @State private var speechStatus: SFSpeechRecognizerAuthorizationStatus = .notDetermined
    @State private var keyboardEnabled = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    heroCard
                    statusCards
                    quickActions
                }
                .padding()
            }
            .navigationTitle("AI Voice Keyboard")
            .onAppear { refreshStatus() }
        }
    }

    // MARK: - Hero

    var heroCard: some View {
        HStack(spacing: 16) {
            Image(systemName: "mic.fill")
                .font(.system(size: 36))
                .foregroundColor(.white)
                .frame(width: 72, height: 72)
                .background(Circle().fill(Color.blue))

            VStack(alignment: .leading, spacing: 4) {
                Text("Voice Dictation")
                    .font(.headline)
                Text("Speak in any app — AI types for you.")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            Spacer()
        }
        .padding()
        .background(RoundedRectangle(cornerRadius: 16).fill(Color(UIColor.secondarySystemBackground)))
    }

    // MARK: - Status cards

    var statusCards: some View {
        VStack(spacing: 10) {
            Text("Setup Status").font(.headline).frame(maxWidth: .infinity, alignment: .leading)

            StatusRowView(
                icon: "mic.fill",
                title: "Microphone",
                status: micStatusLabel,
                statusColor: micStatusColor,
                action: micStatus == .denied ? openSettings : nil,
                actionLabel: "Fix"
            )

            StatusRowView(
                icon: "text.bubble.fill",
                title: "Speech Recognition",
                status: speechStatusLabel,
                statusColor: speechStatusColor,
                action: speechStatus == .denied ? openSettings : nil,
                actionLabel: "Fix"
            )

            StatusRowView(
                icon: "keyboard.fill",
                title: "Keyboard Enabled",
                status: keyboardEnabled ? "Enabled" : "Not added",
                statusColor: keyboardEnabled ? .green : .orange,
                action: keyboardEnabled ? nil : openSettings,
                actionLabel: "Add"
            )

            StatusRowView(
                icon: "key.fill",
                title: "OpenAI API Key",
                status: AppGroupStorage.openAIAPIKey.isEmpty ? "Not set" : "Configured ✓",
                statusColor: AppGroupStorage.openAIAPIKey.isEmpty ? .orange : .green,
                action: nil, actionLabel: nil
            )
        }
    }

    // MARK: - Quick actions

    var quickActions: some View {
        VStack(spacing: 10) {
            Text("Quick Actions").font(.headline).frame(maxWidth: .infinity, alignment: .leading)

            NavigationLink(destination: TestTranscriptionView()) {
                QuickActionRow(icon: "mic.circle.fill", title: "Test Transcription", color: .blue)
            }

            NavigationLink(destination: SettingsView()) {
                QuickActionRow(icon: "gear.circle.fill", title: "Settings & Engine", color: .gray)
            }

            NavigationLink(destination: KeyboardSetupInstructionsView()) {
                QuickActionRow(icon: "keyboard.badge.ellipsis", title: "Keyboard Setup Help", color: .purple)
            }
        }
    }

    // MARK: - Helpers

    func refreshStatus() {
        micStatus     = AVAudioSession.sharedInstance().recordPermission
        speechStatus  = SFSpeechRecognizer.authorizationStatus()

        // Detect if our keyboard extension is enabled by checking available input modes.
        // Note: there's no direct API to check — this heuristic uses UITextInputMode.
        let modes = UITextInputMode.activeInputModes
        keyboardEnabled = modes.contains {
            $0.primaryLanguage?.contains("AI") == true
                || $0.primaryLanguage?.contains("voice") == true
        }
        // Fallback: show "Check Settings" if we can't determine.
        // In practice the user has to verify manually.
    }

    var micStatusLabel: String {
        switch micStatus {
        case .granted:       return "Granted ✓"
        case .denied:        return "Denied"
        case .undetermined:  return "Not requested"
        @unknown default:    return "Unknown"
        }
    }
    var micStatusColor: Color {
        switch micStatus {
        case .granted: return .green
        case .denied:  return .red
        default:       return .orange
        }
    }

    var speechStatusLabel: String {
        switch speechStatus {
        case .authorized:    return "Authorized ✓"
        case .denied:        return "Denied"
        case .restricted:    return "Restricted"
        case .notDetermined: return "Not requested"
        @unknown default:    return "Unknown"
        }
    }
    var speechStatusColor: Color {
        switch speechStatus {
        case .authorized: return .green
        case .denied, .restricted: return .red
        default: return .orange
        }
    }

    func openSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }
}

// MARK: - Sub-views

struct StatusRowView: View {
    let icon: String
    let title: String
    let status: String
    let statusColor: Color
    let action: (() -> Void)?
    let actionLabel: String?

    var body: some View {
        HStack {
            Image(systemName: icon)
                .foregroundColor(statusColor)
                .frame(width: 28)
            Text(title)
            Spacer()
            Text(status)
                .foregroundColor(statusColor)
                .font(.subheadline)
            if let action, let label = actionLabel {
                Button(label, action: action)
                    .font(.subheadline)
                    .foregroundColor(.blue)
                    .padding(.leading, 8)
            }
        }
        .padding()
        .background(RoundedRectangle(cornerRadius: 12)
            .fill(Color(UIColor.secondarySystemBackground)))
    }
}

struct QuickActionRow: View {
    let icon: String
    let title: String
    let color: Color
    var body: some View {
        HStack {
            Image(systemName: icon)
                .font(.system(size: 22))
                .foregroundColor(color)
                .frame(width: 36)
            Text(title).foregroundColor(Color(UIColor.label))
            Spacer()
            Image(systemName: "chevron.right")
                .font(.footnote)
                .foregroundColor(.secondary)
        }
        .padding()
        .background(RoundedRectangle(cornerRadius: 12)
            .fill(Color(UIColor.secondarySystemBackground)))
    }
}

import SwiftUI

/// Standalone help screen with step-by-step keyboard setup instructions.
/// Accessible from the home screen quick-actions list.
struct KeyboardSetupInstructionsView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                addKeyboardSection
                fullAccessSection
                troubleshootSection
            }
            .padding()
        }
        .navigationTitle("Keyboard Setup")
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: - Add keyboard

    var addKeyboardSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Add the Keyboard", icon: "keyboard.badge.plus", color: .blue)

            StepCard(steps: [
                "Open **Settings** on your iPhone.",
                "Tap **General → Keyboard → Keyboards**.",
                "Tap **Add New Keyboard…**",
                "Scroll to find **AI Voice Keyboard** and tap it.",
            ])
        }
    }

    // MARK: - Full Access

    var fullAccessSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Enable Full Access", icon: "lock.open.fill", color: .orange)

            Text("""
            **Full Access is required** for the keyboard to use the microphone and make network calls.
            Without it, the mic button will show an error.
            """)
            .font(.subheadline)

            StepCard(steps: [
                "In **Settings → General → Keyboard → Keyboards**, tap **AI Voice Keyboard**.",
                "Toggle **Allow Full Access** to ON.",
                "Tap **Allow** on the confirmation dialog.",
            ])

            NoteCard(
                icon: "info.circle.fill",
                color: .blue,
                text: "Apple requires this extra step for keyboards that access the network or microphone. Your audio and text are only sent to api.openai.com using your own API key."
            )
        }
    }

    // MARK: - Troubleshoot

    var troubleshootSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Troubleshooting", icon: "wrench.fill", color: .gray)

            TroubleRow(
                problem: "Mic button shows "Permission Denied"",
                solution: "Go to Settings → Privacy & Security → Microphone → enable the toggle for this app."
            )
            TroubleRow(
                problem: "\"Allow Full Access\" toggle is greyed out",
                solution: "Make sure you added the keyboard first (it won't appear until the keyboard extension is installed in the app)."
            )
            TroubleRow(
                problem: "Globe key doesn't appear",
                solution: "You need at least two keyboards enabled. After adding this keyboard a globe icon will appear on the bottom-left key."
            )
            TroubleRow(
                problem: "Keyboard doesn't switch to this one",
                solution: "Tap and hold the globe key on the system keyboard, then select AI Voice Keyboard from the list."
            )
        }
    }
}

// MARK: - Sub-views

private struct SectionHeader: View {
    let title: String; let icon: String; let color: Color
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: icon).foregroundColor(color)
            Text(title).font(.headline)
        }
    }
}

private struct StepCard: View {
    let steps: [String]
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(Array(steps.enumerated()), id: \.offset) { idx, text in
                HStack(alignment: .top, spacing: 10) {
                    Text("\(idx + 1)")
                        .font(.system(size: 12, weight: .bold))
                        .frame(width: 22, height: 22)
                        .background(Circle().fill(Color.blue))
                        .foregroundColor(.white)
                    Text(.init(text))
                        .font(.subheadline)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .padding()
        .background(RoundedRectangle(cornerRadius: 12)
            .fill(Color(UIColor.secondarySystemBackground)))
    }
}

private struct NoteCard: View {
    let icon: String; let color: Color; let text: String
    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon).foregroundColor(color)
            Text(.init(text)).font(.footnote).fixedSize(horizontal: false, vertical: true)
        }
        .padding()
        .background(RoundedRectangle(cornerRadius: 10).fill(color.opacity(0.08)))
    }
}

private struct TroubleRow: View {
    let problem: String; let solution: String
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(problem).font(.subheadline).fontWeight(.semibold)
            Text(solution).font(.footnote).foregroundColor(.secondary)
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 10)
            .fill(Color(UIColor.secondarySystemBackground)))
    }
}

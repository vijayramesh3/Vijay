import UIKit
import SwiftUI

/// Root UIInputViewController for the custom keyboard extension.
///
/// Responsibilities:
///   - Host the SwiftUI keyboard UI via UIHostingController
///   - Provide KeyboardContext (the bridge between UIKit proxy and SwiftUI)
///   - Manage keyboard height
///
/// iOS Limitation note:
///   The keyboard extension runs in a sandbox. To use the microphone and make
///   network calls you MUST enable "Allow Full Access" in:
///   iOS Settings → General → Keyboard → Keyboards → AI Voice Keyboard → Allow Full Access
///
///   Without Full Access, AVAudioSession will throw an error and network calls will fail silently.
@MainActor
class KeyboardViewController: UIInputViewController {

    // One shared context for the lifetime of this keyboard session.
    private let context = KeyboardContext()

    override func viewDidLoad() {
        super.viewDidLoad()
        context.inputViewController = self
        embedKeyboardView()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        // Re-point context in case the VC was recycled by iOS
        context.inputViewController = self
        // Reload engines in case settings changed while keyboard was hidden
        context.transcriptionManager.reloadEngines()
    }

    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        // Stop recording if the keyboard is dismissed mid-session
        context.transcriptionManager.cancel()
    }

    // MARK: - Layout

    private func embedKeyboardView() {
        let rootView = KeyboardRootView(context: context)
        let hosting  = UIHostingController(rootView: rootView)

        addChild(hosting)
        view.addSubview(hosting.view)
        hosting.didMove(toParent: self)

        hosting.view.translatesAutoresizingMaskIntoConstraints = false
        hosting.view.backgroundColor = .clear

        NSLayoutConstraint.activate([
            hosting.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            hosting.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            hosting.view.topAnchor.constraint(equalTo: view.topAnchor),
            hosting.view.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])

        // Set preferred height — keyboard extension height is controlled by the
        // leading view's intrinsic content size or an explicit constraint.
        let height = preferredKeyboardHeight
        let hc = view.heightAnchor.constraint(equalToConstant: height)
        hc.priority = UILayoutPriority(999)
        hc.isActive  = true
    }

    private var preferredKeyboardHeight: CGFloat {
        // Standard portrait keyboard heights for common iPhone models.
        // Voice overlay needs a bit more space for the transcript area.
        let h = UIScreen.main.bounds.height
        switch h {
        case ..<668:  return 253   // SE / 8
        case ..<845:  return 271   // 12 / 13 / 14
        default:      return 291   // Pro Max
        }
    }
}

// MARK: - KeyboardContext

/// Observable bridge between the UIKit world (UIInputViewController, textDocumentProxy)
/// and the SwiftUI keyboard views.
@MainActor
final class KeyboardContext: ObservableObject {

    weak var inputViewController: UIInputViewController?

    // Single pipeline manager shared across the full keyboard session
    let transcriptionManager = TranscriptionManager()

    // Keyboard mode state
    @Published var isVoiceMode  = false
    @Published var isCapsLock   = false
    @Published var isShifted    = false
    @Published var isNumberMode = false

    // MARK: Input mode

    var needsInputModeSwitchKey: Bool {
        inputViewController?.needsInputModeSwitchKey ?? false
    }

    func advanceToNextInputMode() {
        inputViewController?.advanceToNextInputMode()
    }

    // MARK: Text actions

    func insertText(_ text: String) {
        inputViewController?.textDocumentProxy.insertText(text)
    }

    func deleteBackward() {
        inputViewController?.textDocumentProxy.deleteBackward()
    }

    /// Called when user confirms the transcription result — inserts and resets.
    func insertFinalTranscript() {
        guard let text = transcriptionManager.finalText, !text.isEmpty else { return }
        insertText(text)
        transcriptionManager.reset()
        isVoiceMode = false
    }
}

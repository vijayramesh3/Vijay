# AI Voice Keyboard — Wispr Flow Clone for iPhone

A native iOS app + custom keyboard extension that does AI voice dictation directly inside any text field on iPhone.  Tap the mic on the keyboard, speak, and polished text appears — no switching apps required.

---

## 1. Feasibility Assessment

### What is possible inside a keyboard extension?

| Capability | Possible? | Requirement |
|---|---|---|
| Microphone capture | ✅ Yes | Full Access must be enabled |
| Live speech recognition (Apple) | ✅ Yes | Full Access + Speech permission |
| Network calls | ✅ Yes | Full Access must be enabled |
| App Group shared storage | ✅ Yes | Both targets need same group ID |
| Insert text into active field | ✅ Yes | `textDocumentProxy.insertText()` |
| Local on-device Whisper | ⚠️ Partial | Extensions have ~50 MB RAM limit; only tiny model (39 MB) might fit |
| Background processing | ❌ No | Extensions run only while keyboard is visible |

### iOS limitations vs Wispr Flow

| Wispr Flow feature | Status in this app |
|---|---|
| Floating mic overlay in any app | ❌ Not possible — no background overlays in iOS sandbox |
| Always-on dictation | ❌ Not possible without entitlement (VoiceControl-level) |
| System-wide audio capture | ❌ Restricted |
| One-tap from keyboard | ✅ Implemented |
| Polished AI text insertion | ✅ Implemented |

### Architecture chosen: **Keyboard-First (Option C/D hybrid)**

The keyboard extension does everything:
1. Records audio via `AVAudioEngine`
2. Transcribes via Apple Speech or Whisper API
3. Cleans up via rules or GPT-4o-mini
4. Inserts via `textDocumentProxy`

The companion app handles onboarding, permissions, settings, and testing.

---

## 2. Project Structure

```
VoiceKeyboard/
├── VoiceKeyboard/          ← main app target
│   ├── App/
│   │   └── VoiceKeyboardApp.swift
│   ├── Views/
│   │   ├── MainTabView.swift
│   │   ├── HomeView.swift
│   │   ├── OnboardingView.swift
│   │   ├── TestTranscriptionView.swift
│   │   ├── SettingsView.swift
│   │   └── KeyboardSetupInstructionsView.swift
│   └── Resources/
│       └── Info.plist
│
├── KeyboardExtension/      ← keyboard extension target
│   ├── KeyboardViewController.swift   ← UIInputViewController root
│   ├── KeyboardView.swift             ← QWERTY + numbers layout
│   ├── VoiceInputOverlay.swift        ← mic UI + status
│   └── Info.plist
│
├── Shared/                 ← compiled into BOTH targets
│   ├── AppGroupStorage.swift          ← shared UserDefaults
│   ├── TranscriptionEngine.swift      ← protocols + enums + factory
│   ├── AppleSpeechEngine.swift        ← SFSpeechRecognizer engine
│   ├── WhisperAPIEngine.swift         ← OpenAI Whisper engine
│   ├── TextCleanupEngines.swift       ← none / rule / LLM
│   └── TranscriptionManager.swift     ← pipeline state machine
│
├── Entitlements/
│   ├── VoiceKeyboard.entitlements
│   └── KeyboardExtension.entitlements
│
├── project.yml             ← XcodeGen spec
└── README.md
```

---

## 3. Xcode Setup (Manual)

### 3.1 Create the project

1. **Xcode → File → New → Project → iOS App**
   - Product Name: `VoiceKeyboard`
   - Bundle ID: `com.yourname.voicekeyboard`
   - Interface: SwiftUI · Language: Swift
   - Uncheck Tests for now

2. **Add Keyboard Extension target**
   - File → New → Target → Custom Keyboard Extension
   - Product Name: `KeyboardExtension`
   - Bundle ID: `com.yourname.voicekeyboard.keyboard`

3. **Add source files**
   - Copy the files from this repo into the Xcode project
   - Files in `Shared/` → add membership to **both** targets
   - Files in `VoiceKeyboard/` → main app target only
   - Files in `KeyboardExtension/` → extension target only

### 3.2 App Groups

1. Select the **VoiceKeyboard** target → Signing & Capabilities → **+ Capability** → App Groups
2. Add `group.com.yourname.voicekeyboard`
3. Repeat for the **KeyboardExtension** target — use the **exact same group ID**
4. Update `AppGroupStorage.groupID` in `Shared/AppGroupStorage.swift`

### 3.3 Entitlements

Xcode auto-generates `.entitlements` files when you add App Groups.
Replace the generated files with the ones in `Entitlements/` (or merge them).

### 3.4 Info.plist entries

Verify your `VoiceKeyboard/Info.plist` contains:

```xml
<key>NSMicrophoneUsageDescription</key>
<string>AI Voice Keyboard uses the microphone to capture your voice for dictation.</string>

<key>NSSpeechRecognitionUsageDescription</key>
<string>AI Voice Keyboard uses speech recognition to convert your voice to text.</string>
```

Verify `KeyboardExtension/Info.plist` contains:
- `NSExtensionPointIdentifier = com.apple.keyboard-service`
- `RequestsOpenAccess = YES`

### 3.5 Keyboard extension height

The extension's view height is set in `KeyboardViewController.preferredKeyboardHeight`.
Adjust for your target devices if needed.

---

## 4. Generate with XcodeGen (alternative to manual setup)

```bash
# Install XcodeGen
brew install xcodegen

# Clone this repo, cd into it, then:
xcodegen generate

# Open the generated project
open VoiceKeyboard.xcodeproj
```

**Before generating**, edit `project.yml`:
- Replace `com.yourname` with your real bundle ID prefix
- Replace `YOURTEAMID` with your Apple Developer Team ID
- Replace the App Group ID in both `.entitlements` files

---

## 5. How to Run on Device

### Prerequisites
- Xcode 15+
- An Apple Developer account (free or paid — free works for personal side-loading)
- iPhone running iOS 17+

### Steps

1. Connect your iPhone via USB
2. In Xcode, select your iPhone as the run destination
3. Build & Run (⌘R) — both targets install together
4. On iPhone, open **Settings → General → Keyboard → Keyboards → Add New Keyboard**
5. Select **AI Voice Keyboard**
6. Tap the keyboard entry → enable **Allow Full Access** → tap Allow
7. Open any app (Messages, Notes, etc.) and tap a text field
8. Tap the globe key to switch to AI Voice Keyboard
9. Tap the blue 🎤 key on the bottom row

### First use
- The app will show an onboarding flow requesting microphone + speech permissions
- Add your OpenAI API key in **Settings** tab if using Whisper API or AI cleanup

---

## 6. Data Flow

```
User taps 🎤
     │
     ▼
KeyboardContext.isVoiceMode = true
     │
     ▼
VoiceInputOverlay appears → onAppear calls TranscriptionManager.start()
     │
     ▼
TranscriptionEngine.startRecording()
  ├─ AppleSpeechEngine: AVAudioEngine tap → SFSpeechAudioBufferRecognitionRequest
  │                     live partials → onPartialTranscript → UI updates
  └─ WhisperAPIEngine:  AVAudioEngine tap → writes to temp .caf file
                        shows "Recording…" only
     │
     ▼
User taps stop (or auto-stop after N seconds of silence)
     │
     ▼
TranscriptionEngine.stopRecording() → raw String
     │
     ▼
TextCleanupEngine.cleanup(raw) → polished String
  ├─ NoCleanupEngine:       returns raw unchanged
  ├─ RuleBasedCleanupEngine: offline cleanup
  └─ LLMCleanupEngine:       POST to api.openai.com/v1/chat/completions
     │
     ▼
TranscriptionManager.pipelineState = .done(polishedText)
     │
     ▼
User taps ✓ / main button
     │
     ▼
KeyboardContext.insertFinalTranscript()
  └─ textDocumentProxy.insertText(polishedText)
     │
     ▼
isVoiceMode = false → returns to QWERTY
```

---

## 7. Engine Modes

### Transcription

| Mode | Quality | Network | Cost |
|---|---|---|---|
| Apple Speech | Good | Optional (on-device possible) | Free |
| OpenAI Whisper API | Excellent | Required | ~$0.006/min |

### Cleanup

| Mode | Quality | Network | Cost |
|---|---|---|---|
| None | Raw | No | Free |
| Rule-based | Good | No | Free |
| LLM (GPT-4o-mini) | Excellent | Required | ~$0.0003/cleanup |

---

## 8. Known Limitations vs Wispr Flow

1. **No floating overlay** — iOS sandboxing prevents system-wide overlays outside the keyboard
2. **Keyboard must be visible** — recording stops when the user dismisses the keyboard
3. **Full Access friction** — users must manually enable Full Access in Settings; this is a system-level requirement that cannot be automated
4. **Memory limit** — ~50 MB for extensions; local Whisper model (39 MB tiny, 244 MB base) may cause OOM; Apple Speech or API is recommended
5. **Audio session interruption** — starting `AVAudioSession.record` from the extension pauses host-app music/podcasts (`.duckOthers` mitigates this but doesn't prevent it)
6. **No continuous listening** — iOS doesn't allow always-on microphone in extensions
7. **Simulator limitations** — microphone doesn't work in Simulator; test on a real device

---

## 9. Recommended Next Improvements

- [ ] **Numbers keyboard** — complete the `NumbersKeyboardView` symbol rows
- [ ] **Landscape support** — adjust key sizes for landscape keyboard height
- [ ] **Haptic feedback** — `UIImpactFeedbackGenerator` on key press
- [ ] **Custom wake word** — use Speech framework to detect "Hey Keyboard"
- [ ] **History / clipboard** — save recent transcriptions to the App Group for paste access
- [ ] **Local Whisper** — integrate WhisperKit for on-device transcription (tiny model, ~39 MB)
- [ ] **iCloud sync** — sync API key and settings across devices via CloudKit
- [ ] **Autocorrect** — hook into `UITextChecker` for basic spell correction
- [ ] **Multi-language** — `Picker` to choose `SFSpeechRecognizer(locale:)`

---

## 10. Fastest MVP Checklist

Build these first (everything needed for a working demo):

- [x] `AppleSpeechEngine` — works without API key
- [x] `RuleBasedCleanupEngine` — works offline
- [x] `KeyboardViewController` + QWERTY layout
- [x] `VoiceInputOverlay` — mic → live text → insert
- [x] Onboarding + permissions
- [x] `TestTranscriptionView` — validate before switching to keyboard

Defer until after first demo:

- Numbers/symbols keyboard rows
- Whisper API engine (needs API key)
- LLM cleanup (needs API key)
- iCloud settings sync

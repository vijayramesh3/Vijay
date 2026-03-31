import SwiftUI

// MARK: - Root

/// Top-level keyboard view.  Switches between QWERTY and voice overlay.
struct KeyboardRootView: View {
    @ObservedObject var context: KeyboardContext

    var body: some View {
        ZStack {
            // Background
            Color(UIColor.systemBackground)
                .ignoresSafeArea()

            if context.isVoiceMode {
                VoiceInputOverlay(context: context)
                    .transition(.opacity)
            } else if context.isNumberMode {
                NumbersKeyboardView(context: context)
                    .transition(.opacity)
            } else {
                QWERTYKeyboardView(context: context)
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.15), value: context.isVoiceMode)
        .animation(.easeInOut(duration: 0.15), value: context.isNumberMode)
    }
}

// MARK: - QWERTY

struct QWERTYKeyboardView: View {
    @ObservedObject var context: KeyboardContext

    private let row1 = ["q","w","e","r","t","y","u","i","o","p"]
    private let row2 = ["a","s","d","f","g","h","j","k","l"]
    private let row3 = ["z","x","c","v","b","n","m"]

    var body: some View {
        VStack(spacing: 0) {
            // ── Row 1 ─────────────────────────────────────────────────────────
            HStack(spacing: keySpacing) {
                ForEach(row1, id: \.self) { LetterKeyView(key: $0, context: context) }
            }
            .padding(.horizontal, hPad)
            .padding(.top, topPad)

            // ── Row 2 ─────────────────────────────────────────────────────────
            HStack(spacing: keySpacing) {
                ForEach(row2, id: \.self) { LetterKeyView(key: $0, context: context) }
            }
            .padding(.horizontal, hPad + 16)
            .padding(.top, rowSpacing)

            // ── Row 3  (shift + letters + backspace) ──────────────────────────
            HStack(spacing: keySpacing) {
                ShiftKeyView(context: context)
                ForEach(row3, id: \.self) { LetterKeyView(key: $0, context: context) }
                BackspaceKeyView(context: context)
            }
            .padding(.horizontal, hPad)
            .padding(.top, rowSpacing)

            // ── Row 4  (globe/123 · space · mic · return) ─────────────────────
            HStack(spacing: keySpacing) {
                if context.needsInputModeSwitchKey {
                    GlobeKeyView(context: context)
                } else {
                    NumbersModeKeyView(context: context)
                }
                SpaceKeyView(context: context)
                MicKeyView(context: context)
                ReturnKeyView(context: context)
            }
            .padding(.horizontal, hPad)
            .padding(.top, rowSpacing)
            .padding(.bottom, bottomPad)
        }
    }

    // ── Layout constants ──────────────────────────────────────────────────────
    private var keySpacing: CGFloat  { 6 }
    private var hPad: CGFloat        { 3 }
    private var topPad: CGFloat      { 8 }
    private var rowSpacing: CGFloat  { 8 }
    private var bottomPad: CGFloat   { 4 }
}

// MARK: - Numbers / Symbols keyboard (stub — extend as needed)

struct NumbersKeyboardView: View {
    @ObservedObject var context: KeyboardContext

    private let row1 = ["1","2","3","4","5","6","7","8","9","0"]
    private let row2 = ["-","/",":",";","(",")",  "$","&","@","\""]
    private let row3 = [".",",","?","!","'"]

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 6) {
                ForEach(row1, id: \.self) { SymbolKeyView(key: $0, context: context) }
            }
            .padding(.horizontal, 3).padding(.top, 8)

            HStack(spacing: 6) {
                ForEach(row2, id: \.self) { SymbolKeyView(key: $0, context: context) }
            }
            .padding(.horizontal, 3).padding(.top, 8)

            HStack(spacing: 6) {
                ForEach(row3, id: \.self) { SymbolKeyView(key: $0, context: context) }
            }
            .padding(.horizontal, 3).padding(.top, 8)

            HStack(spacing: 6) {
                // Back to ABC
                Button("ABC") { context.isNumberMode = false }
                    .keyStyle(width: 44, background: Color(UIColor.systemGray5))
                SpaceKeyView(context: context)
                MicKeyView(context: context)
                ReturnKeyView(context: context)
            }
            .padding(.horizontal, 3).padding(.top, 8).padding(.bottom, 4)
        }
    }
}

// MARK: - Key views

struct LetterKeyView: View {
    let key: String
    @ObservedObject var context: KeyboardContext

    var displayKey: String {
        (context.isCapsLock || context.isShifted) ? key.uppercased() : key
    }

    var body: some View {
        Button(displayKey) {
            context.insertText(displayKey)
            if context.isShifted && !context.isCapsLock {
                context.isShifted = false
            }
        }
        .keyStyle()
    }
}

struct SymbolKeyView: View {
    let key: String
    @ObservedObject var context: KeyboardContext
    var body: some View {
        Button(key) { context.insertText(key) }
            .keyStyle()
    }
}

struct ShiftKeyView: View {
    @ObservedObject var context: KeyboardContext
    var body: some View {
        Button {
            if context.isCapsLock {
                context.isCapsLock = false
                context.isShifted  = false
            } else if context.isShifted {
                context.isCapsLock = true
            } else {
                context.isShifted = true
            }
        } label: {
            Image(systemName: shiftIcon)
                .font(.system(size: 15, weight: .regular))
        }
        .keyStyle(
            width: 44,
            background: context.isShifted || context.isCapsLock
                ? Color(UIColor.systemGray3) : Color(UIColor.systemGray5)
        )
    }
    private var shiftIcon: String {
        context.isCapsLock ? "capslock.fill"
            : context.isShifted ? "shift.fill" : "shift"
    }
}

struct BackspaceKeyView: View {
    @ObservedObject var context: KeyboardContext
    @State private var timer: Timer?

    var body: some View {
        Button { context.deleteBackward() } label: {
            Image(systemName: "delete.left")
                .font(.system(size: 15))
        }
        .keyStyle(width: 44, background: Color(UIColor.systemGray5))
        .onLongPressGesture(minimumDuration: 0.35,
                            pressing: { pressing in
            if pressing { startRepeat() } else { stopRepeat() }
        }, perform: {})
    }

    private func startRepeat() {
        timer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { _ in
            Task { @MainActor in context.deleteBackward() }
        }
    }
    private func stopRepeat() { timer?.invalidate(); timer = nil }
}

struct SpaceKeyView: View {
    @ObservedObject var context: KeyboardContext
    var body: some View {
        Button("space") { context.insertText(" ") }
            .keyStyle(
                width: nil,
                background: Color(UIColor.systemBackground),
                hasShadow: true
            )
    }
}

struct ReturnKeyView: View {
    @ObservedObject var context: KeyboardContext
    var body: some View {
        Button("return") { context.insertText("\n") }
            .keyStyle(width: 88, background: Color(UIColor.systemGray5))
    }
}

struct MicKeyView: View {
    @ObservedObject var context: KeyboardContext
    var body: some View {
        Button {
            context.isVoiceMode = true
        } label: {
            Image(systemName: "mic.fill")
                .font(.system(size: 16))
                .foregroundColor(.white)
        }
        .keyStyle(width: 44, background: Color.blue, textColor: .white)
    }
}

struct GlobeKeyView: View {
    @ObservedObject var context: KeyboardContext
    var body: some View {
        Button { context.advanceToNextInputMode() } label: {
            Image(systemName: "globe")
                .font(.system(size: 16))
        }
        .keyStyle(width: 44, background: Color(UIColor.systemGray5))
    }
}

struct NumbersModeKeyView: View {
    @ObservedObject var context: KeyboardContext
    var body: some View {
        Button("123") { context.isNumberMode = true }
            .keyStyle(width: 44, background: Color(UIColor.systemGray5))
    }
}

// MARK: - Shared key style modifier

private struct KeyStyle: ViewModifier {
    var width: CGFloat?
    var background: Color
    var textColor: Color
    var hasShadow: Bool

    func body(content: Content) -> some View {
        content
            .font(.system(size: 16))
            .foregroundColor(textColor)
            .frame(maxWidth: width == nil ? .infinity : nil)
            .frame(width: width, height: 42)
            .background(
                RoundedRectangle(cornerRadius: 5)
                    .fill(background)
                    .shadow(
                        color: hasShadow ? Color(UIColor.systemGray3) : .clear,
                        radius: 0, x: 0, y: 1
                    )
            )
            .buttonStyle(ScaleButtonStyle())
    }
}

extension View {
    fileprivate func keyStyle(
        width: CGFloat? = nil,
        background: Color = Color(UIColor.systemBackground),
        textColor: Color = Color(UIColor.label),
        hasShadow: Bool = false
    ) -> some View {
        modifier(KeyStyle(
            width: width, background: background,
            textColor: textColor, hasShadow: hasShadow
        ))
    }
}

struct ScaleButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.93 : 1.0)
            .animation(.easeInOut(duration: 0.06), value: configuration.isPressed)
    }
}

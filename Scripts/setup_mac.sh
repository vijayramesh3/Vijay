#!/usr/bin/env bash
# ─────────────────────────────────────────────────────────────────────────────
# AI Voice Keyboard — Mac setup script
# Run from the repo root on your Mac:
#   chmod +x Scripts/setup_mac.sh && ./Scripts/setup_mac.sh
# ─────────────────────────────────────────────────────────────────────────────
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$REPO_ROOT"

echo ""
echo "╔══════════════════════════════════════════════╗"
echo "║   AI Voice Keyboard — Project Setup          ║"
echo "╚══════════════════════════════════════════════╝"
echo ""

# ── 1. Check macOS ────────────────────────────────────────────────────────────
if [[ "$(uname)" != "Darwin" ]]; then
  echo "❌  This script must be run on macOS."
  exit 1
fi

# ── 2. Check Xcode ────────────────────────────────────────────────────────────
if ! xcode-select -p &>/dev/null; then
  echo "❌  Xcode Command Line Tools not found."
  echo "    Run: xcode-select --install"
  exit 1
fi

XCODE_VERSION=$(xcodebuild -version 2>/dev/null | head -1 || echo "")
echo "✅  $XCODE_VERSION found"

# ── 3. Install Homebrew if missing ───────────────────────────────────────────
if ! command -v brew &>/dev/null; then
  echo "→  Installing Homebrew…"
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
fi
echo "✅  Homebrew: $(brew --version | head -1)"

# ── 4. Install XcodeGen ───────────────────────────────────────────────────────
if ! command -v xcodegen &>/dev/null; then
  echo "→  Installing XcodeGen…"
  brew install xcodegen
fi
echo "✅  XcodeGen: $(xcodegen --version)"

# ── 5. Prompt for customisation ───────────────────────────────────────────────
echo ""
echo "━━━  Customise your build  ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

read -rp "  Bundle ID prefix  (default: com.yourname) → " BUNDLE_PREFIX
BUNDLE_PREFIX="${BUNDLE_PREFIX:-com.yourname}"

read -rp "  Apple Team ID     (10-char, from developer.apple.com) → " TEAM_ID
TEAM_ID="${TEAM_ID:-YOURTEAMID}"

APP_GROUP="group.${BUNDLE_PREFIX}.voicekeyboard"
echo ""
echo "  App Group will be: $APP_GROUP"
echo ""

# ── 6. Patch project.yml and entitlements ────────────────────────────────────
echo "→  Patching project.yml…"
sed -i '' \
  -e "s|com\.yourname|${BUNDLE_PREFIX}|g" \
  -e "s|YOURTEAMID|${TEAM_ID}|g" \
  project.yml

echo "→  Patching entitlements…"
sed -i '' "s|group\.com\.yourname\.voicekeyboard|${APP_GROUP}|g" \
  Entitlements/VoiceKeyboard.entitlements \
  Entitlements/KeyboardExtension.entitlements

echo "→  Patching AppGroupStorage.swift…"
sed -i '' "s|group\.com\.yourname\.voicekeyboard|${APP_GROUP}|g" \
  Shared/AppGroupStorage.swift

# ── 7. Generate Xcode project ─────────────────────────────────────────────────
echo ""
echo "→  Generating VoiceKeyboard.xcodeproj…"
xcodegen generate

if [[ ! -d "VoiceKeyboard.xcodeproj" ]]; then
  echo "❌  xcodegen failed — check project.yml for errors."
  exit 1
fi
echo "✅  VoiceKeyboard.xcodeproj generated"

# ── 8. Print next steps ───────────────────────────────────────────────────────
echo ""
echo "━━━  Next steps  ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "  1. open VoiceKeyboard.xcodeproj"
echo ""
echo "  2. For BOTH targets (VoiceKeyboard + KeyboardExtension):"
echo "     Signing & Capabilities → App Groups → + → $APP_GROUP"
echo ""
echo "  3. Select your iPhone as run target → ⌘R"
echo ""
echo "  4. On iPhone: Settings → General → Keyboard → Keyboards"
echo "     → Add New Keyboard → AI Voice Keyboard"
echo "     → Tap entry → Allow Full Access → Allow"
echo ""
echo "  5. Open any app, tap a text field, switch to this keyboard, tap 🎤"
echo ""
echo "  For Whisper API / AI cleanup: open the app → Settings → add OpenAI key"
echo ""
echo "✅  Setup complete."
echo ""

# ── 9. Open project ───────────────────────────────────────────────────────────
read -rp "  Open in Xcode now? [Y/n] " OPEN_NOW
if [[ "${OPEN_NOW:-Y}" =~ ^[Yy] ]]; then
  open VoiceKeyboard.xcodeproj
fi

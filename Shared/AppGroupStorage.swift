import Foundation

/// Shared persistent storage between the main app and keyboard extension.
/// Uses an App Group container so both targets read/write the same UserDefaults.
///
/// SETUP: Replace the groupID below with your actual App Group identifier.
/// In Xcode → Signing & Capabilities → "+ Capability" → App Groups → add the same ID to BOTH targets.
final class AppGroupStorage {

    // ─── CHANGE THIS to match your provisioning profile ────────────────────────
    static let groupID = "group.com.yourname.voicekeyboard"
    // ───────────────────────────────────────────────────────────────────────────

    static var defaults: UserDefaults {
        guard let d = UserDefaults(suiteName: groupID) else {
            // Fallback to standard defaults in simulator/preview when App Group
            // entitlement is not yet configured.
            return .standard
        }
        return d
    }

    // MARK: - Keys
    private enum Keys {
        static let transcriptionEngine   = "transcriptionEngine"
        static let cleanupEngine         = "cleanupEngine"
        static let openAIAPIKey          = "openAIAPIKey"
        static let hasCompletedOnboarding = "hasCompletedOnboarding"
        static let silenceThreshold      = "silenceThresholdSeconds"
        static let debugMode             = "debugMode"
        static let requiresOnDevice      = "requiresOnDeviceRecognition"
    }

    // MARK: - Typed accessors

    static var transcriptionEngineType: TranscriptionEngineType {
        get {
            let raw = defaults.string(forKey: Keys.transcriptionEngine)
                ?? TranscriptionEngineType.apple.rawValue
            return TranscriptionEngineType(rawValue: raw) ?? .apple
        }
        set { defaults.set(newValue.rawValue, forKey: Keys.transcriptionEngine) }
    }

    static var cleanupEngineType: CleanupEngineType {
        get {
            let raw = defaults.string(forKey: Keys.cleanupEngine)
                ?? CleanupEngineType.ruleBased.rawValue
            return CleanupEngineType(rawValue: raw) ?? .ruleBased
        }
        set { defaults.set(newValue.rawValue, forKey: Keys.cleanupEngine) }
    }

    static var openAIAPIKey: String {
        get { defaults.string(forKey: Keys.openAIAPIKey) ?? "" }
        set { defaults.set(newValue, forKey: Keys.openAIAPIKey) }
    }

    static var hasCompletedOnboarding: Bool {
        get { defaults.bool(forKey: Keys.hasCompletedOnboarding) }
        set { defaults.set(newValue, forKey: Keys.hasCompletedOnboarding) }
    }

    /// Seconds of silence before auto-stop (default 2.0)
    static var silenceThresholdSeconds: Double {
        get {
            let v = defaults.double(forKey: Keys.silenceThreshold)
            return v > 0 ? v : 2.0
        }
        set { defaults.set(newValue, forKey: Keys.silenceThreshold) }
    }

    static var debugMode: Bool {
        get { defaults.bool(forKey: Keys.debugMode) }
        set { defaults.set(newValue, forKey: Keys.debugMode) }
    }

    /// Prefer on-device speech recognition (Apple engine only, iOS 13+, device must support it)
    static var requiresOnDeviceRecognition: Bool {
        get { defaults.bool(forKey: Keys.requiresOnDevice) }
        set { defaults.set(newValue, forKey: Keys.requiresOnDevice) }
    }
}

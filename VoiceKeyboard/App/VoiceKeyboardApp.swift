import SwiftUI

@main
struct VoiceKeyboardApp: App {

    // Store in the App Group container so the value is readable from the
    // keyboard extension too (e.g. to skip full onboarding on extension side).
    @AppStorage("hasCompletedOnboarding",
                store: UserDefaults(suiteName: AppGroupStorage.groupID) ?? .standard)
    private var hasCompletedOnboarding = false

    var body: some Scene {
        WindowGroup {
            if hasCompletedOnboarding {
                MainTabView()
            } else {
                OnboardingView {
                    hasCompletedOnboarding = true
                }
            }
        }
    }
}

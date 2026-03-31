import SwiftUI

struct MainTabView: View {
    var body: some View {
        TabView {
            HomeView()
                .tabItem { Label("Home", systemImage: "house") }

            TestTranscriptionView()
                .tabItem { Label("Test", systemImage: "mic") }

            SettingsView()
                .tabItem { Label("Settings", systemImage: "gear") }
        }
    }
}

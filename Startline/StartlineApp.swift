import SwiftUI

@main
struct StartlineApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
                .preferredColorScheme(.dark)
                .tint(Color(red: 0.35, green: 0.66, blue: 0.96))
        }
    }
}

struct RootView: View {
    var body: some View {
        TabView {
            EventsView()
                .tabItem { Label("Events", systemImage: "flag.checkered") }
            DocsView()
                .tabItem { Label("Documents", systemImage: "folder") }
            AskView()
                .tabItem { Label("Ask", systemImage: "questionmark.bubble") }
            SettingsView()
                .tabItem { Label("Settings", systemImage: "gearshape") }
        }
    }
}

import SwiftUI

struct SettingsView: View {
    @AppStorage("serverURL") private var serverURL = "http://100.88.76.51:8095"
    @State private var status: String?
    @State private var checking = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Server") {
                    TextField("http://100.88.76.51:8095", text: $serverURL)
                        .keyboardType(.URL)
                        .autocapitalization(.none)
                        .autocorrectionDisabled()
                    Button {
                        Task {
                            checking = true
                            status = await APIClient.healthy()
                                ? "✓ Connected" : "✗ Not reachable — is Tailscale on?"
                            checking = false
                        }
                    } label: {
                        if checking { ProgressView() } else { Text("Test connection") }
                    }
                    if let status {
                        Text(status).font(.subheadline).foregroundStyle(.secondary)
                    }
                }
                Section {
                    Text("The server runs on the Mac (launchd service on port 8095). " +
                         "This phone reaches it over Tailscale — keep the Tailscale " +
                         "app installed and connected.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Settings")
        }
    }
}

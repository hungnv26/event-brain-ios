import SwiftUI

/// "My events" — the Sportity-style event list, from /api/events.
struct EventsView: View {
    @State private var events: [EventInfo] = []
    @State private var error: String?
    @State private var loading = true

    var body: some View {
        NavigationStack {
            Group {
                if loading {
                    ProgressView("Loading events…")
                } else if let error {
                    ContentUnavailableView(
                        "Can't reach the server",
                        systemImage: "wifi.exclamationmark",
                        description: Text("\(error)\n\nCheck Tailscale is on, then pull to retry."))
                } else {
                    List(events) { ev in
                        NavigationLink(value: ev) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(ev.name)
                                    .font(.headline)
                                Text("\(ev.venue)  ·  \(ev.docs) docs")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                            .padding(.vertical, 4)
                        }
                    }
                    .refreshable { await load() }
                }
            }
            .navigationTitle("My events")
            .navigationDestination(for: EventInfo.self) { ev in
                TimelineView(event: ev)
            }
        }
        .task { await load() }
    }

    private func load() async {
        loading = events.isEmpty
        do {
            events = try await APIClient.events()
            error = nil
        } catch {
            self.error = error.localizedDescription
        }
        loading = false
    }
}

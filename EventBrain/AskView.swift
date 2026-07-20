import SwiftUI

/// Ask the event documents — same engine as the web app and Siri.
/// English or Vietnamese; answers come back in the question's language.
struct AskView: View {
    @State private var question = ""
    @State private var answer: String?
    @State private var engine: String?
    @State private var asking = false
    @State private var events: [EventInfo] = []
    @State private var selected: String = ""

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                if events.count > 1 {
                    Picker("Event", selection: $selected) {
                        ForEach(events) { Text($0.name).tag($0.event) }
                    }
                    .pickerStyle(.menu)
                }

                HStack {
                    TextField("Ask the event documents…", text: $question,
                              axis: .vertical)
                        .textFieldStyle(.roundedBorder)
                        .lineLimit(1...3)
                        .onSubmit { Task { await ask() } }
                    Button {
                        Task { await ask() }
                    } label: {
                        if asking { ProgressView() }
                        else { Image(systemName: "arrow.up.circle.fill").font(.title2) }
                    }
                    .disabled(asking || question.trimmingCharacters(in: .whitespaces).isEmpty)
                }

                if let answer {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(answer)
                                .font(.system(size: 17))
                                .frame(maxWidth: .infinity, alignment: .leading)
                            if let engine {
                                Text("engine: \(engine)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding()
                        .background(.quaternary.opacity(0.5),
                                    in: RoundedRectangle(cornerRadius: 12))
                        .overlay(RoundedRectangle(cornerRadius: 12)
                            .stroke(Color.accentColor, lineWidth: 1))
                    }
                } else {
                    Spacer()
                    Text("Try: “when does sign on close saturday”\nor “mấy giờ đóng sign on thứ bảy?”")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                Spacer()
            }
            .padding()
            .navigationTitle("Ask")
        }
        .task {
            events = (try? await APIClient.events()) ?? []
            if selected.isEmpty { selected = events.first?.event ?? "" }
        }
    }

    private func ask() async {
        let q = question.trimmingCharacters(in: .whitespaces)
        guard !q.isEmpty, !asking else { return }
        asking = true
        answer = nil
        do {
            let r = try await APIClient.ask(q, event: selected.isEmpty ? nil : selected)
            answer = r.answer
            engine = r.engine
        } catch {
            answer = "Could not reach the answer engine: \(error.localizedDescription)"
            engine = nil
        }
        asking = false
    }
}

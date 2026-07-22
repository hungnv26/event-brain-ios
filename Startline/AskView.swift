import SwiftUI

/// Ask the event documents — same engine as the web app and Siri.
/// Shows a grounded FAQ of common questions first; free-form ask below.
/// English or Vietnamese; answers come back in the question's language.
struct AskView: View {
    @State private var question = ""
    @State private var answer: String?
    @State private var engine: String?
    @State private var asking = false
    @State private var events: [EventInfo] = []
    @State private var selected: String = ""
    @State private var faq: [FAQItem] = []
    @State private var expanded: Set<String> = []

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if events.count > 1 {
                        Picker("Event", selection: $selected) {
                            ForEach(events) { Text($0.name).tag($0.event) }
                        }
                        .pickerStyle(.menu)
                    }

                    askBox

                    if let answer {
                        answerCard(answer)
                    }

                    if !faq.isEmpty {
                        Text("Common questions")
                            .font(.headline)
                            .padding(.top, 4)
                        ForEach(faq) { item in faqRow(item) }
                    }
                }
                .padding()
            }
            .navigationTitle("Ask")
        }
        .task { await loadEvents() }
        .onChange(of: selected) {
            answer = nil
            Task { await loadFAQ() }
        }
    }

    private var askBox: some View {
        HStack {
            TextField("Ask the event documents…", text: $question, axis: .vertical)
                .textFieldStyle(.roundedBorder)
                .lineLimit(1...3)
                .onSubmit { Task { await ask(question) } }
            Button {
                Task { await ask(question) }
            } label: {
                if asking { ProgressView() }
                else { Image(systemName: "arrow.up.circle.fill").font(.title2) }
            }
            .disabled(asking || question.trimmingCharacters(in: .whitespaces).isEmpty)
        }
    }

    private func answerCard(_ text: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(text)
                .font(.system(size: 17))
                .frame(maxWidth: .infinity, alignment: .leading)
            if let engine {
                Text("engine: \(engine)")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
        .padding()
        .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.accentColor, lineWidth: 1))
    }

    private func faqRow(_ item: FAQItem) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Button {
                withAnimation(.easeInOut(duration: 0.15)) {
                    if expanded.contains(item.id) { expanded.remove(item.id) }
                    else { expanded.insert(item.id) }
                }
            } label: {
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: expanded.contains(item.id)
                          ? "chevron.down" : "chevron.right")
                        .font(.footnote).foregroundStyle(.secondary).padding(.top, 3)
                    Text(item.q).font(.body).multilineTextAlignment(.leading)
                    Spacer(minLength: 0)
                }
            }
            .buttonStyle(.plain)
            if expanded.contains(item.id) {
                Text(item.a)
                    .font(.system(size: 15))
                    .foregroundStyle(.secondary)
                    .padding(.leading, 20)
            }
        }
        .padding(.vertical, 10)
        .padding(.horizontal, 4)
        .overlay(Divider(), alignment: .bottom)
    }

    private func loadEvents() async {
        events = (try? await APIClient.events()) ?? []
        if selected.isEmpty { selected = events.first?.event ?? "" }
        await loadFAQ()
    }

    private func loadFAQ() async {
        guard !selected.isEmpty else { return }
        faq = (try? await APIClient.faq(event: selected))?.items ?? []
        expanded = []
    }

    private func ask(_ q: String) async {
        let text = q.trimmingCharacters(in: .whitespaces)
        guard !text.isEmpty, !asking else { return }
        asking = true
        answer = nil
        do {
            let r = try await APIClient.ask(text, event: selected.isEmpty ? nil : selected)
            answer = r.answer
            engine = r.engine
        } catch {
            answer = "Could not reach the answer engine: \(error.localizedDescription)"
            engine = nil
        }
        asking = false
    }
}

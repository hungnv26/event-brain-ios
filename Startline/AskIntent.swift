import AppIntents

/// Real Siri integration: "Ask Startline" as a first-class App Intent —
/// no Shortcuts assembly needed once the app is installed.
struct AskStartlineIntent: AppIntent {
    static var title: LocalizedStringResource = "Ask Startline"
    static var description = IntentDescription(
        "Ask the event documents a question and hear the answer.")

    @Parameter(title: "Question", requestValueDialog: "What do you want to know?")
    var question: String

    static var parameterSummary: some ParameterSummary {
        Summary("Ask Startline \(\.$question)")
    }

    func perform() async throws -> some IntentResult & ProvidesDialog {
        do {
            let r = try await APIClient.ask(question, event: nil)
            return .result(dialog: IntentDialog(stringLiteral: r.answer))
        } catch {
            return .result(dialog: "I could not reach the Startline server. Check Tailscale is connected.")
        }
    }
}

struct StartlineShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: AskStartlineIntent(),
            phrases: [
                "Ask \(.applicationName)",
                "Ask \(.applicationName) a question",
            ],
            shortTitle: "Ask Startline",
            systemImageName: "flag.checkered")
    }
}

import AppIntents

/// Real Siri integration: "Ask EventBrain" as a first-class App Intent —
/// no Shortcuts assembly needed once the app is installed.
struct AskEventBrainIntent: AppIntent {
    static var title: LocalizedStringResource = "Ask EventBrain"
    static var description = IntentDescription(
        "Ask the event documents a question and hear the answer.")

    @Parameter(title: "Question", requestValueDialog: "What do you want to know?")
    var question: String

    static var parameterSummary: some ParameterSummary {
        Summary("Ask EventBrain \(\.$question)")
    }

    func perform() async throws -> some IntentResult & ProvidesDialog {
        do {
            let r = try await APIClient.ask(question, event: nil)
            return .result(dialog: IntentDialog(stringLiteral: r.answer))
        } catch {
            return .result(dialog: "I could not reach the EventBrain server. Check Tailscale is connected.")
        }
    }
}

struct EventBrainShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: AskEventBrainIntent(),
            phrases: [
                "Ask \(.applicationName)",
                "Ask \(.applicationName) a question",
            ],
            shortTitle: "Ask EventBrain",
            systemImageName: "flag.checkered")
    }
}

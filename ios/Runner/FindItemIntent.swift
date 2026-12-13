import AppIntents

/// "Hey Siri, find something in Stashly" → "What are you looking for?" →
/// "Passport" → "Passport is in Office, Document folder."
/// Answers from the database on the phone without opening the app.
@available(iOS 16.0, *)
struct FindItemIntent: AppIntent {
  static let title: LocalizedStringResource = "Find an item"
  static let description = IntentDescription("Tells you where something is stored in Stashly.")
  static let openAppWhenRun = false

  @Parameter(title: "Item", requestValueDialog: IntentDialog("What are you looking for?"))
  var item: String

  func perform() async throws -> some IntentResult & ProvidesDialog {
    .result(dialog: IntentDialog(stringLiteral: ItemLookup.answer(for: item)))
  }
}

/// Registers the Siri phrases; they appear in the Shortcuts app as soon as
/// Stashly is installed, with no setup.
@available(iOS 16.0, *)
struct StashlyShortcuts: AppShortcutsProvider {
  static var appShortcuts: [AppShortcut] {
    AppShortcut(
      intent: FindItemIntent(),
      phrases: [
        "Find something in \(.applicationName)",
        "Where is something in \(.applicationName)",
        "Ask \(.applicationName) where something is",
        "Search \(.applicationName)",
      ],
      shortTitle: "Find an item",
      systemImageName: "magnifyingglass"
    )
  }
}

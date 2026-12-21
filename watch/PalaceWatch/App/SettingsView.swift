import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var model: PalaceModel
    @State private var url = FeedStore.feedURLString
    @AppStorage(ReminderScheduler.enabledKey, store: FeedStore.defaults) private var remindersOn = true

    var body: some View {
        Form {
            Section {
                TextField("https://…/palace-feed.json", text: $url)
                    .onSubmit(save)
                Button("Save & refresh", action: save)
                if !url.isEmpty {
                    Button("Use sample data", role: .destructive) {
                        url = ""
                        save()
                    }
                }
            } header: {
                Text("Feed URL")
            } footer: {
                Text(FeedStore.feedURL == nil ? "Showing the bundled sample." :
                     "Last fetched \(FeedStore.lastFetch?.shortRelative ?? "never").")
            }

            Section {
                Toggle("Reminder alerts", isOn: $remindersOn)
                    .onChange(of: remindersOn) { _, _ in
                        Task { await ReminderScheduler.sync(with: model.feed) }
                    }
            } footer: {
                Text("Reminders in your feed become watch notifications.")
            }
        }
        .navigationTitle("Settings")
    }

    private func save() {
        FeedStore.feedURLString = url
        Task { await model.refresh() }
    }
}

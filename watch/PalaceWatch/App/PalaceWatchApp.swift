import SwiftUI

@main
struct PalaceWatchApp: App {
    @StateObject private var model = PalaceModel()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            NavigationStack(path: $model.path) {
                PulseView()
                    .navigationDestination(for: String.self) { id in
                        BuildDetailView(buildID: id)
                    }
            }
            .tint(PalaceStyle.accent)
            .environmentObject(model)
            .onOpenURL { model.open($0) }
            .task { await model.refresh() }
            .onChange(of: scenePhase) { _, phase in
                if phase == .active { Task { await model.refresh() } }
            }
        }
    }
}

@MainActor
final class PalaceModel: ObservableObject {
    @Published var feed: PalaceFeed = FeedStore.current()
    @Published var isRefreshing = false
    @Published var path: [String] = []

    func refresh() async {
        guard !isRefreshing else { return }
        isRefreshing = true
        defer { isRefreshing = false }
        let fresh = await FeedStore.refresh()
        if fresh != feed { feed = fresh }
        FeedStore.reloadWidgets()
        await ReminderScheduler.sync(with: feed)
    }

    /// palace://build/<id> opens that build; palace://pulse opens the list.
    func open(_ url: URL) {
        guard url.scheme == PalaceConfig.urlScheme else { return }
        if url.host == "build", let id = url.pathComponents.dropFirst().first, feed.build(id: id) != nil {
            path = [id]
        } else {
            path = []
        }
    }
}

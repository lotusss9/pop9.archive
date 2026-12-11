import WidgetKit

private let refreshInterval: TimeInterval = 30 * 60

// MARK: - Pulse

struct PulseEntry: TimelineEntry {
    let date: Date
    let feed: PalaceFeed
    var relevance: TimelineEntryRelevance? {
        // Float up the Smart Stack when something is blocked.
        TimelineEntryRelevance(score: feed.count(.blocked) > 0 ? 60 : 20)
    }
}

struct PulseProvider: TimelineProvider {
    func placeholder(in context: Context) -> PulseEntry {
        PulseEntry(date: .now, feed: .bundledSample)
    }

    func getSnapshot(in context: Context, completion: @escaping (PulseEntry) -> Void) {
        completion(PulseEntry(date: .now, feed: context.isPreview ? .bundledSample : FeedStore.current()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<PulseEntry>) -> Void) {
        Task {
            let feed = await FeedStore.refresh()
            let entry = PulseEntry(date: .now, feed: feed)
            completion(Timeline(entries: [entry], policy: .after(.now.addingTimeInterval(refreshInterval))))
        }
    }
}

// MARK: - Build

struct BuildEntry: TimelineEntry {
    let date: Date
    let build: Build?
    var relevance: TimelineEntryRelevance? {
        guard let build else { return nil }
        if build.status == .blocked { return TimelineEntryRelevance(score: 80) }
        if build.isDueSoon { return TimelineEntryRelevance(score: 70) }
        return TimelineEntryRelevance(score: build.status == .active ? 30 : 5)
    }
}

struct BuildProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> BuildEntry {
        BuildEntry(date: .now, build: PalaceFeed.bundledSample.builds.first)
    }

    func snapshot(for configuration: SelectBuildIntent, in context: Context) async -> BuildEntry {
        let feed = context.isPreview ? PalaceFeed.bundledSample : FeedStore.current()
        return BuildEntry(date: .now, build: resolve(configuration, in: feed))
    }

    func timeline(for configuration: SelectBuildIntent, in context: Context) async -> Timeline<BuildEntry> {
        let feed = await FeedStore.refresh()
        let entry = BuildEntry(date: .now, build: resolve(configuration, in: feed))
        return Timeline(entries: [entry], policy: .after(.now.addingTimeInterval(refreshInterval)))
    }

    /// watchOS lists these in the face editor and Smart Stack: one per build in the feed.
    func recommendations() -> [AppIntentRecommendation<SelectBuildIntent>] {
        FeedStore.current().byUrgency.map { build in
            let intent = SelectBuildIntent()
            intent.build = BuildEntity(build)
            return AppIntentRecommendation(intent: intent, description: "\(build.name)")
        }
    }

    private func resolve(_ configuration: SelectBuildIntent, in feed: PalaceFeed) -> Build? {
        if let id = configuration.build?.id, let build = feed.build(id: id) { return build }
        return feed.mostUrgent
    }
}

// MARK: - Next reminder

struct ReminderEntry: TimelineEntry {
    let date: Date
    let build: Build?
    let reminder: Reminder?
    var relevance: TimelineEntryRelevance? {
        guard let reminder else { return nil }
        let hours = reminder.at.timeIntervalSince(date) / 3600
        return TimelineEntryRelevance(score: hours < 3 ? 90 : (hours < 24 ? 40 : 10))
    }
}

struct ReminderProvider: TimelineProvider {
    func placeholder(in context: Context) -> ReminderEntry {
        entry(for: .bundledSample, at: .now)
    }

    func getSnapshot(in context: Context, completion: @escaping (ReminderEntry) -> Void) {
        completion(entry(for: context.isPreview ? .bundledSample : FeedStore.current(), at: .now))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<ReminderEntry>) -> Void) {
        Task {
            let feed = await FeedStore.refresh()
            let now = Date.now
            var entries = [entry(for: feed, at: now)]
            // Advance to the following reminder the moment the current one passes.
            if let first = feed.upcomingReminders(after: now).first?.reminder.at,
               first < now.addingTimeInterval(refreshInterval) {
                entries.append(entry(for: feed, at: first.addingTimeInterval(1)))
            }
            completion(Timeline(entries: entries, policy: .after(now.addingTimeInterval(refreshInterval))))
        }
    }

    private func entry(for feed: PalaceFeed, at date: Date) -> ReminderEntry {
        let next = feed.upcomingReminders(after: date).first
        return ReminderEntry(date: date, build: next?.build, reminder: next?.reminder)
    }
}

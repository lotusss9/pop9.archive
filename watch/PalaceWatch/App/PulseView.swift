import SwiftUI

/// Every build, most urgent first.
struct PulseView: View {
    @EnvironmentObject private var model: PalaceModel

    var body: some View {
        List {
            Section {
                PulseHeader(feed: model.feed)
                    .listRowBackground(Color.clear)
            }
            Section {
                ForEach(model.feed.byUrgency) { build in
                    NavigationLink(value: build.id) {
                        BuildRow(build: build)
                    }
                    .listItemTint(build.tint.opacity(0.25))
                }
            }
            Section {
                NavigationLink {
                    SettingsView()
                } label: {
                    Label("Feed & reminders", systemImage: "gearshape")
                }
                FreshnessFooter(feed: model.feed)
                    .listRowBackground(Color.clear)
            }
        }
        .navigationTitle("Palace")
        .refreshable { await model.refresh() }
        .overlay {
            if model.feed.builds.isEmpty {
                ContentUnavailableView("No builds yet", systemImage: "sparkles",
                                       description: Text("Add builds to your feed."))
            }
        }
    }
}

struct PulseHeader: View {
    let feed: PalaceFeed

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            if let focus = feed.focus {
                Text(focus)
                    .font(.headline)
                    .lineLimit(2)
            }
            HStack(spacing: 10) {
                StatusCount(status: .active, n: feed.count(.active))
                StatusCount(status: .blocked, n: feed.count(.blocked))
                StatusCount(status: .waiting, n: feed.count(.waiting))
            }
            .font(.caption2)
        }
    }
}

struct StatusCount: View {
    let status: Build.Status
    let n: Int

    var body: some View {
        Label("\(n)", systemImage: status.symbol)
            .foregroundStyle(status == .blocked && n > 0 ? Build.Lane.urgent.color : .secondary)
            .accessibilityLabel("\(n) \(status.label)")
    }
}

struct BuildRow: View {
    let build: Build

    var body: some View {
        HStack(spacing: 8) {
            ZStack {
                if let p = build.progress {
                    Gauge(value: p) { EmptyView() }
                        .gaugeStyle(.accessoryCircularCapacity)
                        .tint(build.tint)
                        .scaleEffect(0.6)
                }
                Image(systemName: build.sfSymbol)
                    .font(.caption)
                    .foregroundStyle(build.tint)
            }
            .frame(width: 30, height: 30)

            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: 4) {
                    Text(build.name).font(.headline).lineLimit(1)
                    if build.status != .active {
                        Image(systemName: build.status.symbol)
                            .font(.caption2)
                            .foregroundStyle(build.status == .blocked ? Build.Lane.urgent.color : .secondary)
                    }
                }
                Text(build.nextMove)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
    }
}

struct FreshnessFooter: View {
    let feed: PalaceFeed

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            if feed.sample == true {
                Text("Sample data. Add your feed URL in Settings.")
            } else {
                Text("Feed updated \(feed.generatedAt.shortRelative)")
            }
            if let err = FeedStore.lastError {
                Text("Offline: showing last good data. \(err)")
                    .foregroundStyle(Build.Lane.urgent.color)
            }
        }
        .font(.caption2)
        .foregroundStyle(.secondary)
    }
}

import SwiftUI
import WidgetKit

// MARK: - Shared helpers

private extension View {
    /// Disc behind circular complications, soft lane tint in the Smart Stack, clear elsewhere.
    @ViewBuilder
    func palaceBackground(_ family: WidgetFamily, tint: Color) -> some View {
        switch family {
        case .accessoryCircular:
            containerBackground(for: .widget) { AccessoryWidgetBackground() }
        case .accessoryRectangular:
            containerBackground(tint.gradient.opacity(0.35), for: .widget)
        default:
            containerBackground(for: .widget) { Color.clear }
        }
    }
}

private struct StatusGlyph: View {
    let status: Build.Status
    var body: some View {
        Image(systemName: status.symbol)
            .foregroundStyle(status == .blocked ? Build.Lane.urgent.color : .secondary)
    }
}

// MARK: - Pulse

struct PulseWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: PulseEntry

    private var feed: PalaceFeed { entry.feed }
    private var top: Build? { feed.mostUrgent }
    private var blocked: Int { feed.count(.blocked) }

    var body: some View {
        content
            .palaceBackground(family, tint: top?.tint ?? PalaceStyle.accent)
            .widgetURL(PalaceConfig.pulseLink)
    }

    @ViewBuilder
    private var content: some View {
        switch family {
        case .accessoryCircular:
            Gauge(value: feed.overallProgress) {
                Image(systemName: "sparkles")
            } currentValueLabel: {
                if blocked > 0 {
                    Image(systemName: Build.Status.blocked.symbol)
                } else {
                    Text("\(feed.count(.active))")
                }
            }
            .gaugeStyle(.accessoryCircular)
            .tint(blocked > 0 ? Build.Lane.urgent.color : PalaceStyle.accent)
            .widgetAccentable()

        case .accessoryInline:
            if let top {
                Label(blocked > 0 ? "\(blocked) blocked · \(top.name)" : "\(top.name): \(top.nextMove)",
                      systemImage: "sparkles")
            } else {
                Label("Palace clear", systemImage: "sparkles")
            }

        case .accessoryCorner:
            Image(systemName: blocked > 0 ? Build.Status.blocked.symbol : "sparkles")
                .font(.title2)
                .widgetAccentable()
                .widgetLabel {
                    Gauge(value: feed.overallProgress) { Text("Palace") }
                        .tint(PalaceStyle.accent)
                }

        default: // rectangular
            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: 6) {
                    Text("PALACE").font(.caption2.weight(.bold)).widgetAccentable()
                    Spacer(minLength: 0)
                    Label("\(feed.count(.active))", systemImage: Build.Status.active.symbol)
                    if blocked > 0 {
                        Label("\(blocked)", systemImage: Build.Status.blocked.symbol)
                            .foregroundStyle(Build.Lane.urgent.color)
                    }
                    if feed.count(.waiting) > 0 {
                        Label("\(feed.count(.waiting))", systemImage: Build.Status.waiting.symbol)
                    }
                }
                .font(.caption2)
                .labelStyle(CompactLabelStyle())

                if let top {
                    Text(top.name).font(.headline).lineLimit(1)
                    Text(top.nextMove).font(.caption2).lineLimit(2).foregroundStyle(.secondary)
                } else {
                    Text("All builds clear").font(.headline)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

private struct CompactLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 2) { configuration.icon; configuration.title }
    }
}

// MARK: - Build

struct BuildWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: BuildEntry

    var body: some View {
        Group {
            if let build = entry.build {
                content(build)
                    .widgetURL(PalaceConfig.deepLink(build: build.id))
            } else {
                Label("No build", systemImage: "questionmark.circle")
            }
        }
        .palaceBackground(family, tint: entry.build?.tint ?? PalaceStyle.accent)
    }

    @ViewBuilder
    private func content(_ build: Build) -> some View {
        switch family {
        case .accessoryCircular:
            Gauge(value: build.progress ?? 0) {
                Text(build.name)
            } currentValueLabel: {
                Image(systemName: build.status == .blocked ? build.status.symbol : build.sfSymbol)
            }
            .gaugeStyle(.accessoryCircular)
            .tint(build.tint)
            .widgetAccentable()

        case .accessoryInline:
            Label("\(build.name): \(build.nextMove)", systemImage: build.sfSymbol)

        case .accessoryCorner:
            Image(systemName: build.sfSymbol)
                .font(.title2)
                .foregroundStyle(build.tint)
                .widgetAccentable()
                .widgetLabel {
                    if let p = build.progress {
                        Gauge(value: p) { Text(build.name) }.tint(build.tint)
                    } else {
                        Text(build.name)
                    }
                }

        default: // rectangular
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 4) {
                    Image(systemName: build.sfSymbol).foregroundStyle(build.tint).widgetAccentable()
                    Text(build.name).font(.headline).lineLimit(1)
                    Spacer(minLength: 0)
                    StatusGlyph(status: build.status).font(.caption2)
                }
                Text(build.nextMove)
                    .font(.caption2)
                    .lineLimit(2)
                if let p = build.progress {
                    ProgressView(value: p).tint(build.tint)
                } else if let due = build.due {
                    Text("Due \(due.shortRelative)").font(.caption2).foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

// MARK: - Next reminder

struct ReminderWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: ReminderEntry

    var body: some View {
        Group {
            if let reminder = entry.reminder, let build = entry.build {
                content(reminder, build)
                    .widgetURL(PalaceConfig.deepLink(build: build.id))
            } else {
                switch family {
                case .accessoryCircular, .accessoryCorner:
                    Image(systemName: "bell.slash").font(.title3)
                default:
                    Label("No reminders", systemImage: "bell.slash")
                }
            }
        }
        .palaceBackground(family, tint: entry.build?.tint ?? PalaceStyle.accent)
    }

    @ViewBuilder
    private func content(_ reminder: Reminder, _ build: Build) -> some View {
        switch family {
        case .accessoryCircular:
            VStack(spacing: 0) {
                Image(systemName: "bell.fill").font(.caption).widgetAccentable()
                Text(reminder.at, format: .dateTime.day().month(.abbreviated))
                    .font(.system(size: 11, weight: .semibold))
                    .minimumScaleFactor(0.6)
            }

        case .accessoryInline:
            Label("\(reminder.text) · \(reminder.at.shortRelative)", systemImage: "bell.fill")

        case .accessoryCorner:
            Image(systemName: "bell.fill")
                .font(.title2)
                .foregroundStyle(build.tint)
                .widgetAccentable()
                .widgetLabel { Text(reminder.text) }

        default: // rectangular
            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: 4) {
                    Image(systemName: "bell.fill").foregroundStyle(build.tint).widgetAccentable()
                    Text(reminder.at, style: .relative).font(.caption2.weight(.semibold))
                    Spacer(minLength: 0)
                    Image(systemName: build.sfSymbol).font(.caption2).foregroundStyle(build.tint)
                }
                Text(reminder.text).font(.headline).lineLimit(2)
                Text(build.name).font(.caption2).foregroundStyle(.secondary).lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

// MARK: - Previews

#Preview("Pulse", as: .accessoryRectangular) {
    PulseWidget()
} timeline: {
    PulseEntry(date: .now, feed: .bundledSample)
}

#Preview("Build", as: .accessoryRectangular) {
    BuildWidget()
} timeline: {
    BuildEntry(date: .now, build: PalaceFeed.bundledSample.build(id: "atelier"))
    BuildEntry(date: .now, build: PalaceFeed.bundledSample.build(id: "launch"))
}

#Preview("Build circular", as: .accessoryCircular) {
    BuildWidget()
} timeline: {
    BuildEntry(date: .now, build: PalaceFeed.bundledSample.build(id: "codex"))
}

#Preview("Reminder", as: .accessoryRectangular) {
    ReminderWidget()
} timeline: {
    ReminderEntry(date: .now,
                  build: PalaceFeed.bundledSample.build(id: "atelier"),
                  reminder: Reminder(id: "p", text: "Measure window and door positions",
                                     at: .now.addingTimeInterval(5400)))
}

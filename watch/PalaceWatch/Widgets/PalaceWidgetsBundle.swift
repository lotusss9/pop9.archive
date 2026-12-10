import SwiftUI
import WidgetKit

@main
struct PalaceWidgetsBundle: WidgetBundle {
    var body: some Widget {
        PulseWidget()
        BuildWidget()
        ReminderWidget()
    }
}

/// All builds at a glance: counts by status and the one most urgent next move.
struct PulseWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "PalacePulse", provider: PulseProvider()) { entry in
            PulseWidgetView(entry: entry)
        }
        .configurationDisplayName("Palace Pulse")
        .description("Every build at a glance, with your most urgent next move.")
        .supportedFamilies([.accessoryRectangular, .accessoryCircular, .accessoryInline, .accessoryCorner])
    }
}

/// One build you choose (or, unset, whichever build is most urgent).
struct BuildWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "PalaceBuild", intent: SelectBuildIntent.self, provider: BuildProvider()) { entry in
            BuildWidgetView(entry: entry)
        }
        .configurationDisplayName("Palace Build")
        .description("Status, progress and next move for one build.")
        .supportedFamilies([.accessoryRectangular, .accessoryCircular, .accessoryInline, .accessoryCorner])
    }
}

/// The soonest upcoming reminder across all builds.
struct ReminderWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "PalaceReminder", provider: ReminderProvider()) { entry in
            ReminderWidgetView(entry: entry)
        }
        .configurationDisplayName("Next Reminder")
        .description("Your soonest Palace reminder.")
        .supportedFamilies([.accessoryRectangular, .accessoryCircular, .accessoryInline, .accessoryCorner])
    }
}

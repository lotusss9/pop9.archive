import SwiftUI

struct BuildDetailView: View {
    @EnvironmentObject private var model: PalaceModel
    let buildID: String

    var body: some View {
        if let build = model.feed.build(id: buildID) {
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Label(build.status.label, systemImage: build.status.symbol)
                            .font(.caption)
                            .foregroundStyle(build.status == .blocked ? Build.Lane.urgent.color : build.tint)
                        Spacer()
                        if let lane = build.lane {
                            Text(lane.label)
                                .font(.caption2)
                                .foregroundStyle(lane.color)
                        }
                    }

                    if let p = build.progress {
                        Gauge(value: p) {
                            Text("Progress")
                        } currentValueLabel: {
                            Text(p, format: .percent.precision(.fractionLength(0)))
                        }
                        .gaugeStyle(.accessoryLinearCapacity)
                        .tint(build.tint)
                    }

                    Block(title: "Next move", icon: "arrow.right.circle.fill", tint: build.tint) {
                        Text(build.nextMove).font(.body)
                        if let due = build.due {
                            Text("Due \(due.formatted(date: .abbreviated, time: .shortened))")
                                .font(.caption2)
                                .foregroundStyle(build.isDueSoon ? Build.Lane.urgent.color : .secondary)
                        }
                    }

                    if let loops = build.openLoops, loops > 0 {
                        Label("\(loops) open loop\(loops == 1 ? "" : "s")", systemImage: "circle.dashed")
                            .font(.caption)
                    }

                    let upcoming = (build.reminders ?? []).filter { $0.at > .now }.sorted { $0.at < $1.at }
                    if !upcoming.isEmpty {
                        Block(title: "Reminders", icon: "bell.fill", tint: build.tint) {
                            ForEach(upcoming) { r in
                                VStack(alignment: .leading) {
                                    Text(r.text).font(.caption)
                                    Text(r.at.formatted(date: .abbreviated, time: .shortened))
                                        .font(.caption2).foregroundStyle(.secondary)
                                }
                            }
                        }
                    }

                    if let reflection = build.reflection {
                        Block(title: "Reflect", icon: "moon.stars.fill", tint: build.tint) {
                            Text(reflection).font(.caption).italic()
                        }
                    }

                    if let component = build.component {
                        Text(component).font(.caption2).foregroundStyle(.secondary)
                    }
                    Text("Updated \(build.updatedAt.shortRelative)")
                        .font(.caption2).foregroundStyle(.secondary)
                }
                .padding(.horizontal, 4)
            }
            .navigationTitle(build.name)
            .containerBackground(build.tint.gradient.opacity(0.35), for: .navigation)
        } else {
            ContentUnavailableView("Build not in feed", systemImage: "questionmark.circle")
        }
    }
}

private struct Block<Content: View>: View {
    let title: String
    let icon: String
    let tint: Color
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Label(title, systemImage: icon)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(tint)
                .textCase(.uppercase)
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(8)
        .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 10))
    }
}

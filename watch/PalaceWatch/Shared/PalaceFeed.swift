import Foundation

/// The status feed every Palace build publishes to. See feed/palace-feed.schema.json.
struct PalaceFeed: Codable, Hashable {
    var version: Int
    var sample: Bool?
    var generatedAt: Date
    var focus: String?
    var builds: [Build]

    /// Builds ordered by what needs Lotus first.
    var byUrgency: [Build] {
        builds.sorted { a, b in
            if a.urgencyRank != b.urgencyRank { return a.urgencyRank < b.urgencyRank }
            switch (a.due, b.due) {
            case let (x?, y?): return x < y
            case (_?, nil): return true
            case (nil, _?): return false
            default: return a.updatedAt > b.updatedAt
            }
        }
    }

    var mostUrgent: Build? { byUrgency.first { $0.status != .done } }

    func build(id: String) -> Build? { builds.first { $0.id == id } }

    func count(_ status: Build.Status) -> Int { builds.filter { $0.status == status }.count }

    /// Upcoming reminders across all builds, soonest first.
    func upcomingReminders(after date: Date = .now) -> [(build: Build, reminder: Reminder)] {
        builds.flatMap { b in (b.reminders ?? []).map { (build: b, reminder: $0) } }
            .filter { $0.reminder.at > date }
            .sorted { $0.reminder.at < $1.reminder.at }
    }

    /// Mean progress of builds that report it.
    var overallProgress: Double {
        let values = builds.compactMap(\.progress)
        guard !values.isEmpty else { return 0 }
        return values.reduce(0, +) / Double(values.count)
    }
}

struct Build: Codable, Hashable, Identifiable {
    var id: String
    var name: String
    var component: String?
    var lane: Lane?
    var symbol: String?
    var status: Status
    var progress: Double?
    var nextMove: String
    var due: Date?
    var openLoops: Int?
    var reminders: [Reminder]?
    var reflection: String?
    var link: URL?
    var updatedAt: Date

    var sfSymbol: String { symbol ?? "circle.hexagongrid.fill" }
    var resolvedLane: Lane { status == .blocked ? .urgent : (lane ?? .creative) }

    var isDueSoon: Bool {
        guard let due, status != .done else { return false }
        return due.timeIntervalSinceNow < 48 * 3600
    }

    var urgencyRank: Int {
        if status == .blocked { return 0 }
        if isDueSoon { return 1 }
        switch status {
        case .active: return 2
        case .waiting: return 3
        case .paused: return 4
        case .done: return 5
        case .blocked: return 0
        }
    }

    enum Status: String, Codable, CaseIterable {
        case active, blocked, waiting, paused, done

        init(from decoder: Decoder) throws {
            let raw = try decoder.singleValueContainer().decode(String.self)
            self = Status(rawValue: raw.lowercased()) ?? .active
        }

        var label: String { rawValue.capitalized }

        var symbol: String {
            switch self {
            case .active: return "play.circle.fill"
            case .blocked: return "exclamationmark.octagon.fill"
            case .waiting: return "hourglass"
            case .paused: return "pause.circle.fill"
            case .done: return "checkmark.seal.fill"
            }
        }
    }

    /// Lotus's colour legend: 💚 creative 💙 business 💛 planning ◻️ maintenance 🩶 learning ❤️ urgent.
    enum Lane: String, Codable, CaseIterable {
        case creative, business, planning, maintenance, learning, urgent

        init(from decoder: Decoder) throws {
            let raw = try decoder.singleValueContainer().decode(String.self)
            self = Lane(rawValue: raw.lowercased()) ?? .creative
        }
    }
}

struct Reminder: Codable, Hashable, Identifiable {
    var id: String
    var text: String
    var at: Date
}

extension PalaceFeed {
    static let decoder: JSONDecoder = {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        return d
    }()

    static let encoder: JSONEncoder = {
        let e = JSONEncoder()
        e.dateEncodingStrategy = .iso8601
        return e
    }()

    static func decode(_ data: Data) throws -> PalaceFeed {
        try decoder.decode(PalaceFeed.self, from: data)
    }

    /// Bundled sample so the app and widgets always have something to show.
    static let bundledSample: PalaceFeed = {
        guard let url = Bundle.main.url(forResource: "palace-feed.sample", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let feed = try? decode(data)
        else {
            return PalaceFeed(version: 1, sample: true, generatedAt: .now, focus: nil, builds: [])
        }
        return feed
    }()
}

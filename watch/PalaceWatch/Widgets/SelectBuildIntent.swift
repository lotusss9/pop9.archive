import AppIntents
import WidgetKit

struct SelectBuildIntent: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "Choose build"
    static var description = IntentDescription("Pick which Palace build this complication follows.")

    @Parameter(title: "Build")
    var build: BuildEntity?

    init() {}
}

struct BuildEntity: AppEntity {
    let id: String
    let name: String

    static var typeDisplayRepresentation: TypeDisplayRepresentation = "Palace build"
    static var defaultQuery = BuildQuery()

    var displayRepresentation: DisplayRepresentation { DisplayRepresentation(title: "\(name)") }

    init(id: String, name: String) {
        self.id = id
        self.name = name
    }

    init(_ build: Build) {
        self.init(id: build.id, name: build.name)
    }
}

struct BuildQuery: EntityQuery {
    func entities(for identifiers: [String]) async throws -> [BuildEntity] {
        let feed = FeedStore.current()
        return identifiers.compactMap { id in feed.build(id: id).map(BuildEntity.init) }
    }

    func suggestedEntities() async throws -> [BuildEntity] {
        FeedStore.current().builds.map(BuildEntity.init)
    }

    func defaultResult() async -> BuildEntity? {
        FeedStore.current().mostUrgent.map(BuildEntity.init)
    }
}

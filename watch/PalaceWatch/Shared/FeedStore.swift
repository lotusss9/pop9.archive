import Foundation
import WidgetKit

/// Fetches, caches and serves the Palace feed for both the app and the widgets.
/// Uses the App Group container when signing allows it, otherwise the target's own caches.
enum FeedStore {
    static let appGroup = "group.art.pop9.palacewatch"
    private static let feedURLKey = "feedURL"
    private static let lastFetchKey = "lastFetch"
    private static let lastErrorKey = "lastError"

    static var defaults: UserDefaults { UserDefaults(suiteName: appGroup) ?? .standard }

    /// Live feed URL. Empty means "show the bundled sample".
    static var feedURLString: String {
        get { defaults.string(forKey: feedURLKey) ?? PalaceConfig.defaultFeedURL }
        set { defaults.set(newValue.trimmingCharacters(in: .whitespacesAndNewlines), forKey: feedURLKey) }
    }

    static var feedURL: URL? {
        let s = feedURLString
        guard !s.isEmpty, let url = URL(string: s), url.scheme == "https" else { return nil }
        return url
    }

    static var lastFetch: Date? { defaults.object(forKey: lastFetchKey) as? Date }
    static var lastError: String? { defaults.string(forKey: lastErrorKey) }

    private static var cacheFile: URL {
        let base = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroup)
            ?? FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
        return base.appendingPathComponent("palace-feed.json")
    }

    /// Best data available right now, without touching the network.
    static func current() -> PalaceFeed {
        guard feedURL != nil else { return .bundledSample }
        if let data = try? Data(contentsOf: cacheFile), let feed = try? PalaceFeed.decode(data) {
            return feed
        }
        return .bundledSample
    }

    /// Fetches the live feed. On any failure, returns the last good data.
    @discardableResult
    static func refresh() async -> PalaceFeed {
        guard let url = feedURL else {
            defaults.removeObject(forKey: lastErrorKey)
            return .bundledSample
        }
        var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 15)
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
                throw URLError(.badServerResponse)
            }
            let feed = try PalaceFeed.decode(data)
            try? data.write(to: cacheFile, options: .atomic)
            defaults.set(Date.now, forKey: lastFetchKey)
            defaults.removeObject(forKey: lastErrorKey)
            return feed
        } catch is DecodingError {
            defaults.set("Feed is not valid JSON for Palace. Run palace_feed.py validate.", forKey: lastErrorKey)
        } catch {
            defaults.set(error.localizedDescription, forKey: lastErrorKey)
        }
        return current()
    }

    static func reloadWidgets() {
        WidgetCenter.shared.reloadAllTimelines()
    }
}

enum PalaceConfig {
    /// Paste a live feed URL here to ship it as the default, e.g. a secret Gist raw URL:
    /// https://gist.githubusercontent.com/<user>/<gist-id>/raw/palace-feed.json
    /// Keep it out of this public repo if the feed is private; the in-app Settings field works too.
    static let defaultFeedURL = ""

    static let urlScheme = "palace"

    static func deepLink(build id: String) -> URL { URL(string: "\(urlScheme)://build/\(id)")! }
    static let pulseLink = URL(string: "palace://pulse")!
}

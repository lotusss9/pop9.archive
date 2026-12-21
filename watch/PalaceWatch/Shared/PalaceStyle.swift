import SwiftUI

extension Build.Lane {
    var color: Color {
        switch self {
        case .creative: return Color(red: 0.36, green: 0.86, blue: 0.55)    // 💚
        case .business: return Color(red: 0.35, green: 0.62, blue: 1.00)    // 💙
        case .planning: return Color(red: 1.00, green: 0.83, blue: 0.30)    // 💛
        case .maintenance: return Color(white: 0.92)                       // ◻️
        case .learning: return Color(white: 0.62)                          // 🩶
        case .urgent: return Color(red: 1.00, green: 0.33, blue: 0.40)      // ❤️
        }
    }

    var label: String { rawValue.capitalized }
}

extension Build {
    var tint: Color { resolvedLane.color }
}

enum PalaceStyle {
    /// Palace accent for app chrome.
    static let accent = Color(red: 0.73, green: 0.45, blue: 1.00)
}

extension Date {
    /// "in 2d", "3h ago" style, short enough for complications.
    var shortRelative: String {
        let f = RelativeDateTimeFormatter()
        f.unitsStyle = .abbreviated
        return f.localizedString(for: self, relativeTo: .now)
    }
}

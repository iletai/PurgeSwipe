import SwiftUI

/// The four decks on Home. Raw values double as accessibility-id suffixes and group keys.
enum DeckKind: String, CaseIterable, Identifiable, Hashable, Sendable {
    case screenshots, similar, blurry, videos

    var id: String { rawValue }

    var titleKey: LocalizedStringKey {
        switch self {
        case .screenshots: "deck.screenshots"
        case .similar: "deck.similar"
        case .blurry: "deck.blurry"
        case .videos: "deck.videos"
        }
    }

    var symbol: String {
        switch self {
        case .screenshots: "rectangle.on.rectangle"
        case .similar: "square.on.square"
        case .blurry: "camera.filters"
        case .videos: "film"
        }
    }

    /// Similar and blurry decks are split into groups; free users open two groups a day.
    var isGrouped: Bool { self == .similar || self == .blurry }
}

/// One library item as the decks see it. `group` is the similar-set / blurry-chunk index (0 elsewhere).
struct CleanupAsset: Identifiable, Hashable, Sendable {
    let id: String
    let byteCount: Int64
    var isVideo = false
    var duration: TimeInterval = 0
    var group = 0
    var creationDate: Date?

    /// Whole days since the shot was taken, for the age stamp. nil when PhotoKit has no date.
    var ageDays: Int? {
        guard let creationDate else { return nil }
        return max(0, Int(Date.now.timeIntervalSince(creationDate) / 86400))
    }
}

/// One near-duplicate set: every shot the analysis compared, plus the keeper it picked.
struct SimilarGroup: Identifiable, Hashable, Sendable {
    /// Index inside the analysis run; doubles as the free-tier group key.
    let id: Int
    let assets: [CleanupAsset]
    let bestID: String

    var best: CleanupAsset? { assets.first { $0.id == bestID } }
    var rejects: [CleanupAsset] { assets.filter { $0.id != bestID } }
    /// Keeper first, so the gold card is always on screen even in a large set.
    var orderedAssets: [CleanupAsset] {
        guard let best else { return assets }
        return [best] + rejects
    }

    var totalBytes: Int64 { assets.totalBytes }
}

enum Decision: Sendable {
    case keep, delete
}

extension [CleanupAsset] {
    var totalBytes: Int64 { reduce(0) { $0 + $1.byteCount } }

    /// "18 photos", "3 videos" or "21 items" for a mixed selection.
    var countLabel: String {
        if !isEmpty, allSatisfy(\.isVideo) { return AppLanguage.text("noun.videos \(count)") }
        if contains(where: \.isVideo) { return AppLanguage.text("noun.items \(count)") }
        return AppLanguage.text("noun.photos \(count)")
    }
}

extension Int64 {
    /// Localized "486 MB" style size.
    var byteString: String { formatted(.byteCount(style: .file, spellsOutZero: false).locale(AppLanguage.locale)) }
}

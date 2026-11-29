import Foundation
import Observation

/// Assets the user pinned. Pinned shots are skipped by every future scan and never enter a deck.
/// Stored on device in UserDefaults (same privacy reason as the usage counters).
@MainActor
@Observable
final class PinStore {
    private(set) var ids: Set<String>

    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private static let key = "pinnedAssetIDs"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        ids = Set(defaults.stringArray(forKey: Self.key) ?? [])
    }

    func isPinned(_ id: String) -> Bool { ids.contains(id) }

    /// Returns true when the asset is pinned after the call.
    @discardableResult
    func toggle(_ id: String) -> Bool {
        let pinned: Bool
        if ids.contains(id) {
            ids.remove(id)
            pinned = false
        } else {
            ids.insert(id)
            pinned = true
        }
        defaults.set(Array(ids), forKey: Self.key)
        return pinned
    }
}

import Observation

/// Swipe decisions, per-deck position and undo history for the running session. In memory only.
@MainActor
@Observable
final class CleanupSession {
    private(set) var decks: [DeckKind: [CleanupAsset]] = [:]
    private(set) var decisions: [String: Decision] = [:]
    /// Pinned ids kept out of every deck. `HomeView` syncs this from `PinStore` before each scan.
    var excludedIDs: Set<String> = []
    /// Near-duplicate sets behind the Similar deck, in analysis order.
    private(set) var similarGroups: [SimilarGroup] = []
    /// Cursor of the "pick the best" screen; == `similarGroups.count` means every set is done.
    private(set) var groupPosition = 0
    private var positions: [DeckKind: Int] = [:]
    private var history: [DeckKind: [(id: String, previous: Decision?)]] = [:]
    /// Assets decided outside a deck cursor (a "pick the best" group). They leave the swipe queue but
    /// stay in the review batch.
    private var grouped: [String: CleanupAsset] = [:]

    func assets(_ kind: DeckKind) -> [CleanupAsset] { decks[kind] ?? [] }
    func position(_ kind: DeckKind) -> Int { positions[kind] ?? 0 }
    func canUndo(_ kind: DeckKind) -> Bool { !(history[kind] ?? []).isEmpty }

    /// Assets marked for deletion, once each: deck order first, then the grouped ones.
    var marked: [CleanupAsset] {
        var seen = Set<String>()
        let inDecks = DeckKind.allCases
            .flatMap { assets($0) }
            .filter { decisions[$0.id] == .delete && seen.insert($0.id).inserted }
        let outside = grouped.values
            .sorted { $0.id < $1.id }
            .filter { decisions[$0.id] == .delete && seen.insert($0.id).inserted }
        return inDecks + outside
    }

    /// Analysis finished (or refreshed) a deck. Decisions for assets that still exist survive.
    func setDeck(_ kind: DeckKind, _ assets: [CleanupAsset]) {
        let visible = assets.filter { !excludedIDs.contains($0.id) }
        decks[kind] = visible
        positions[kind] = min(position(kind), visible.count)
        history[kind] = nil
    }

    func clearDecks() {
        decks = [:]
        positions = [:]
        history = [:]
        similarGroups = []
        groupPosition = 0
        grouped = [:]
    }

    /// Records a decision for the card on top and advances.
    func decide(_ decision: Decision, in kind: DeckKind) {
        let list = assets(kind)
        let index = position(kind)
        guard index < list.count else { return }
        let id = list[index].id
        history[kind, default: []].append((id, decisions[id]))
        decisions[id] = decision
        positions[kind] = index + 1
    }

    func undo(in kind: DeckKind) {
        guard let last = history[kind]?.popLast() else { return }
        decisions[last.id] = last.previous
        positions[kind] = max(0, position(kind) - 1)
    }

    /// Review grid "x": the item stays in the library.
    func unmark(_ id: String) {
        decisions[id] = .keep
    }

    /// "Review each": puts the first marked item on top of its deck. Returns that deck.
    func jumpToFirstMarked() -> DeckKind? {
        guard let first = marked.first else { return nil }
        for kind in DeckKind.allCases {
            if let index = assets(kind).firstIndex(where: { $0.id == first.id }) {
                positions[kind] = index
                return kind
            }
        }
        return nil
    }

    // MARK: Pick the best

    func setSimilarGroups(_ groups: [SimilarGroup]) {
        similarGroups = groups
        groupPosition = min(groupPosition, groups.count)
    }

    /// The set the screen shows; nil once every set has been reviewed.
    var currentGroup: SimilarGroup? {
        similarGroups.indices.contains(groupPosition) ? similarGroups[groupPosition] : nil
    }

    /// Board frame 21 "Keep best": the keeper stays, the rest go to review. Nothing deletes yet.
    func keepBest(in group: SimilarGroup) {
        let ids = Set(group.rejects.map(\.id))
        for reject in group.rejects {
            decisions[reject.id] = .delete
            grouped[reject.id] = reject
        }
        if let list = decks[.similar] {
            let removedBefore = list.prefix(position(.similar)).filter { ids.contains($0.id) }.count
            decks[.similar] = list.filter { !ids.contains($0.id) }
            positions[.similar] = max(0, position(.similar) - removedBefore)
            history[.similar] = nil
        }
        advanceGroup()
    }

    func skipGroup() {
        advanceGroup()
    }

    private func advanceGroup() {
        groupPosition = min(groupPosition + 1, similarGroups.count)
    }

    /// After the system deletion succeeded.
    func removeDeleted(_ ids: Set<String>) {
        for kind in DeckKind.allCases {
            decks[kind]?.removeAll { ids.contains($0.id) }
        }
        ids.forEach { decisions[$0] = nil }
        grouped = grouped.filter { !ids.contains($0.key) }
        // A set with a deleted shot is no longer a fair comparison.
        similarGroups.removeAll { group in group.assets.contains { ids.contains($0.id) } }
        groupPosition = min(groupPosition, similarGroups.count)
        positions = [:]
        history = [:]
    }
}

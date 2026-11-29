import Foundation
import Observation

/// Free-tier counters and the last cleanup result, kept in UserDefaults (on device, privacy reason CA92.1).
/// Rules: the first cleanup is uncapped; after it free users delete 25 items per local day and open
/// two similar/blurry groups per local day. Pro ignores all of it.
@MainActor
@Observable
final class UsageStore {
    static let dailyDeletionCap = 25
    static let freeGroupsPerDay = 2

    struct LastCleanup: Codable, Equatable {
        var count: Int
        var bytes: Int64
        var date: Date?
    }

    struct State: Codable, Equatable {
        var firstCleanupDone = false
        /// Local day the two daily counters below belong to.
        var day = ""
        var deletedToday = 0
        var openedGroups: [String] = []
        var last: LastCleanup?
        /// One entry per cleanup, for the weekly streak. Optional so older stored state still decodes.
        var cleanupDates: [Date]?
    }

    private(set) var state: State
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let now: () -> Date
    @ObservationIgnored private let calendar: Calendar
    @ObservationIgnored private static let key = "usageState"

    init(defaults: UserDefaults = .standard, now: @escaping () -> Date = Date.init, calendar: Calendar = .current) {
        self.defaults = defaults
        self.now = now
        self.calendar = calendar
        state = defaults.data(forKey: Self.key).flatMap { try? JSONDecoder().decode(State.self, from: $0) } ?? State()
    }

    /// UI tests start with a clean daily allowance.
    static func reset(_ defaults: UserDefaults = .standard) {
        defaults.removeObject(forKey: key)
    }

    var lastCleanup: LastCleanup? { state.last }
    var lastCleanupDate: Date? { state.last?.date }

    func isCapped(isPro: Bool) -> Bool { state.firstCleanupDone && !isPro }

    func remainingToday() -> Int {
        max(0, Self.dailyDeletionCap - (state.day == today ? state.deletedToday : 0))
    }

    func canOpen(groupKey: String, isPro: Bool) -> Bool {
        guard !isPro else { return true }
        let opened = state.day == today ? state.openedGroups : []
        return opened.contains(groupKey) || opened.count < Self.freeGroupsPerDay
    }

    func markOpened(groupKey: String) {
        mutate { state in
            if !state.openedGroups.contains(groupKey) { state.openedGroups.append(groupKey) }
        }
    }

    /// Call after PhotoKit confirmed the deletion. `date` defaults to now; tests backfill history.
    func recordDeletion(count: Int, bytes: Int64, isPro: Bool, date: Date? = nil) {
        let counts = isCapped(isPro: isPro)
        let when = date ?? now()
        mutate { state in
            if counts { state.deletedToday += count }
            state.firstCleanupDone = true
            state.last = LastCleanup(count: count, bytes: bytes, date: when)
            state.cleanupDates = Array(((state.cleanupDates ?? []) + [when]).suffix(Self.maxCleanupDates))
        }
    }

    /// Weeks in a row with at least one cleanup, counting back from this week (an idle current week
    /// does not break it). Board frame 14: the "N weeks clear" pill.
    var weeksClear: Int {
        let weeks = Set(cleanupWeeks)
        guard let thisWeek = calendar.dateInterval(of: .weekOfYear, for: now())?.start else { return 0 }
        var week = weeks.contains(thisWeek)
            ? thisWeek
            : calendar.date(byAdding: .weekOfYear, value: -1, to: thisWeek) ?? thisWeek
        var count = 0
        while weeks.contains(week) {
            count += 1
            guard let previous = calendar.date(byAdding: .weekOfYear, value: -1, to: week) else { break }
            week = previous
        }
        return count
    }

    /// Last seven weeks, oldest first; true when that week had a cleanup.
    var recentWeeks: [Bool] {
        let weeks = Set(cleanupWeeks)
        guard let thisWeek = calendar.dateInterval(of: .weekOfYear, for: now())?.start else { return [] }
        return (0 ..< 7).reversed().map { offset in
            guard let week = calendar.date(byAdding: .weekOfYear, value: -offset, to: thisWeek) else { return false }
            return weeks.contains(week)
        }
    }

    private var cleanupWeeks: [Date] {
        (state.cleanupDates ?? []).compactMap { calendar.dateInterval(of: .weekOfYear, for: $0)?.start }
    }

    private static let maxCleanupDates = 400

    private var today: String {
        let parts = calendar.dateComponents([.year, .month, .day], from: now())
        return "\(parts.year ?? 0)-\(parts.month ?? 0)-\(parts.day ?? 0)"
    }

    /// Rolls the daily counters over before applying a change, then persists.
    private func mutate(_ change: (inout State) -> Void) {
        var next = state
        if next.day != today {
            next.day = today
            next.deletedToday = 0
            next.openedGroups = []
        }
        change(&next)
        state = next
        if let data = try? JSONEncoder().encode(next) { defaults.set(data, forKey: Self.key) }
    }
}

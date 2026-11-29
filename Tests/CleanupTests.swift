import Foundation
import Testing
@testable import PurgeSwipe

@MainActor
struct UsageStoreTests {
    private func makeStore(now: @escaping () -> Date = Date.init, calendar: Calendar = .current) -> UsageStore {
        let suite = "usage-\(UUID().uuidString)"
        return UsageStore(defaults: UserDefaults(suiteName: suite) ?? .standard, now: now, calendar: calendar)
    }

    @Test func firstCleanupIsUncappedThenFreeIsCapped() {
        let store = makeStore()
        #expect(!store.isCapped(isPro: false))
        store.recordDeletion(count: 100, bytes: 1, isPro: false)
        #expect(store.isCapped(isPro: false))
        #expect(!store.isCapped(isPro: true))
        // The uncapped first cleanup does not eat the daily allowance.
        #expect(store.remainingToday() == UsageStore.dailyDeletionCap)
        store.recordDeletion(count: 10, bytes: 1, isPro: false)
        #expect(store.remainingToday() == UsageStore.dailyDeletionCap - 10)
        #expect(store.lastCleanup?.count == 10)
        #expect(store.lastCleanup?.bytes == 1)
        #expect(store.lastCleanupDate != nil)
    }

    @Test func dailyCountersResetAtMidnight() {
        var date = Date(timeIntervalSince1970: 1_800_000_000)
        let store = makeStore { date }
        store.recordDeletion(count: 5, bytes: 1, isPro: false)
        store.recordDeletion(count: 20, bytes: 1, isPro: false)
        store.markOpened(groupKey: "similar#0")
        #expect(store.remainingToday() == 5)
        date.addTimeInterval(24 * 3600)
        #expect(store.remainingToday() == UsageStore.dailyDeletionCap)
        #expect(store.canOpen(groupKey: "similar#1", isPro: false))
    }

    @Test func freeUsersOpenTwoGroupsPerDay() {
        let store = makeStore()
        store.markOpened(groupKey: "similar#0")
        store.markOpened(groupKey: "similar#1")
        store.markOpened(groupKey: "similar#1")
        #expect(store.canOpen(groupKey: "similar#0", isPro: false))
        #expect(!store.canOpen(groupKey: "similar#2", isPro: false))
        #expect(store.canOpen(groupKey: "similar#2", isPro: true))
    }

    @Test func weeksClearCountsConsecutiveCleanupWeeks() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.firstWeekday = 2
        let now = try #require(calendar.date(from: DateComponents(year: 2026, month: 11, day: 25)))
        let store = makeStore(now: { now }, calendar: calendar)
        #expect(store.weeksClear == 0)
        #expect(store.recentWeeks.filter(\.self).isEmpty)

        // Cleanup in this week and the two before it.
        for weeksAgo in [0, 1, 2] {
            let day = try #require(calendar.date(byAdding: .weekOfYear, value: -weeksAgo, to: now))
            store.recordDeletion(count: 1, bytes: 1, isPro: true, date: day)
        }
        #expect(store.weeksClear == 3)
        #expect(Array(store.recentWeeks.suffix(3)) == [true, true, true])
        #expect(Array(store.recentWeeks.prefix(4)) == [false, false, false, false])
    }

    @Test func idleCurrentWeekKeepsTheStreak() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.firstWeekday = 2
        let now = try #require(calendar.date(from: DateComponents(year: 2026, month: 11, day: 25)))
        let lastWeek = try #require(calendar.date(byAdding: .weekOfYear, value: -1, to: now))
        let store = makeStore(now: { now }, calendar: calendar)
        store.recordDeletion(count: 1, bytes: 1, isPro: true, date: lastWeek)
        #expect(store.weeksClear == 1)
    }
}

@MainActor
struct CleanupSessionTests {
    private func session(_ ids: [String]) -> CleanupSession {
        let session = CleanupSession()
        session.setDeck(.screenshots, ids.map { CleanupAsset(id: $0, byteCount: 10) })
        return session
    }

    @Test func swipeMarksAndUndoRestores() {
        let session = session(["a", "b", "c"])
        session.decide(.delete, in: .screenshots)
        session.decide(.keep, in: .screenshots)
        #expect(session.marked.map(\.id) == ["a"])
        #expect(session.position(.screenshots) == 2)
        session.undo(in: .screenshots)
        session.undo(in: .screenshots)
        #expect(session.marked.isEmpty)
        #expect(session.position(.screenshots) == 0)
        #expect(!session.canUndo(.screenshots))
    }

    @Test func unmarkAndReviewEach() {
        let session = session(["a", "b", "c"])
        for _ in 0 ..< 3 {
            session.decide(.delete, in: .screenshots)
        }
        session.unmark("a")
        #expect(session.marked.map(\.id) == ["b", "c"])
        #expect(session.jumpToFirstMarked() == .screenshots)
        #expect(session.position(.screenshots) == 1)
    }

    @Test func removeDeletedClearsDecksAndDecisions() {
        let session = session(["a", "b"])
        session.decide(.delete, in: .screenshots)
        session.removeDeleted(["a"])
        #expect(session.assets(.screenshots).map(\.id) == ["b"])
        #expect(session.marked.isEmpty)
        #expect(session.position(.screenshots) == 0)
    }

    @Test func countLabelPicksNoun() {
        let photo = CleanupAsset(id: "p", byteCount: 1)
        let video = CleanupAsset(id: "v", byteCount: 1, isVideo: true)
        #expect([photo].countLabel.contains("1"))
        #expect([video, video].countLabel != [photo, photo].countLabel)
        #expect([photo, video].countLabel != [video, video].countLabel)
    }
}

struct AnalysisMathTests {
    @Test func flatImageHasNoSharpness() {
        let flat = [UInt8](repeating: 128, count: 16 * 16)
        #expect(Sharpness.laplacianVariance(gray: flat, width: 16, height: 16) == 0)
    }

    @Test func checkerboardIsSharperThanSmoothGradient() {
        let size = 32
        let checker = (0 ..< size * size).map { UInt8(($0 % size + $0 / size) % 2 == 0 ? 0 : 255) }
        let gradient = (0 ..< size * size).map { UInt8($0 % size * 8) }
        let sharp = Sharpness.laplacianVariance(gray: checker, width: size, height: size)
        let smooth = Sharpness.laplacianVariance(gray: gradient, width: size, height: size)
        #expect(sharp > AnalysisService.blurThreshold)
        #expect(smooth < AnalysisService.blurThreshold)
    }

    @Test func groupingKeepsOnlyRunsOfTwoOrMore() {
        // 0~1~2, 3 alone, 4~5
        let similarPairs: Set<[Int]> = [[0, 1], [1, 2], [4, 5]]
        let runs = SimilarGrouping.runs(count: 6) { similarPairs.contains([$0, $1]) }
        #expect(runs == [[0, 1, 2], [4, 5]])
        #expect(SimilarGrouping.runs(count: 0) { _, _ in true }.isEmpty)
    }
}

@MainActor
struct SimilarGroupTests {
    private func asset(_ id: String, bytes: Int64 = 1_000) -> CleanupAsset {
        CleanupAsset(id: id, byteCount: bytes)
    }

    @Test func keepBestMarksTheDuplicatesAndLeavesTheSwipeQueue() throws {
        let session = CleanupSession()
        let keeper = asset("a", bytes: 3_000)
        let first = asset("b", bytes: 2_000)
        let second = asset("c", bytes: 1_000)
        session.setDeck(.similar, [first, second])
        session.setSimilarGroups([SimilarGroup(id: 0, assets: [keeper, first, second], bestID: keeper.id)])

        let group = try #require(session.currentGroup)
        #expect(group.best?.id == keeper.id)
        #expect(group.rejects.map(\.id) == ["b", "c"])
        #expect(group.totalBytes == 6_000)

        session.keepBest(in: group)
        #expect(session.marked.map(\.id) == ["b", "c"])
        #expect(session.assets(.similar).isEmpty)
        #expect(session.currentGroup == nil)
        #expect(session.groupPosition == 1)
    }

    @Test func skipMovesOnWithoutDeciding() {
        let session = CleanupSession()
        let group = SimilarGroup(id: 0, assets: [asset("a"), asset("b")], bestID: "a")
        session.setSimilarGroups([group, SimilarGroup(id: 1, assets: [asset("c"), asset("d")], bestID: "c")])
        session.skipGroup()
        #expect(session.marked.isEmpty)
        #expect(session.currentGroup?.id == 1)
        session.skipGroup()
        #expect(session.currentGroup == nil)
        // Skipping past the end does not run off the array.
        session.skipGroup()
        #expect(session.groupPosition == 2)
    }

    @Test func deletingADuplicateDropsItsGroup() {
        let session = CleanupSession()
        session.setDeck(.similar, [asset("b")])
        session.setSimilarGroups([SimilarGroup(id: 0, assets: [asset("a"), asset("b")], bestID: "a")])
        session.keepBest(in: session.similarGroups[0])
        #expect(session.marked.count == 1)
        session.removeDeleted(["b"])
        #expect(session.marked.isEmpty)
        #expect(session.similarGroups.isEmpty)
        #expect(session.currentGroup == nil)
    }
}

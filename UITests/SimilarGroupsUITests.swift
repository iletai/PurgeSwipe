import XCTest

/// Pick-the-best groups (board frame 21): the deck opens the sets, "Keep best" moves to the next one.
final nonisolated class SimilarGroupsUITests: XCTestCase {
    @MainActor
    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor
    func testKeepBestAdvancesToTheNextGroup() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-hasCompletedOnboarding", "YES", "-resetUsage"]
        app.launch()

        let deck = app.buttons["home.deck.similar"]
        XCTAssertTrue(deck.waitForExistence(timeout: 25))
        let ready = XCTNSPredicateExpectation(predicate: NSPredicate(format: "isEnabled == true"), object: deck)
        XCTAssertEqual(XCTWaiter().wait(for: [ready], timeout: 60), .completed)
        sleep(1)
        deck.tap()

        let pick = app.buttons["deck.pickBest"]
        XCTAssertTrue(pick.waitForExistence(timeout: 15))
        pick.tap()

        let keep = app.buttons["groups.keepBest"]
        XCTAssertTrue(keep.waitForExistence(timeout: 15))
        let counter = app.staticTexts["groups.counter"]
        XCTAssertTrue(counter.waitForExistence(timeout: 5))
        let before = counter.label
        keep.tap()

        // Either the counter moves on, or the last set finished the screen.
        let done = app.staticTexts["groups.done.title"]
        let deadline = Date().addingTimeInterval(10)
        var moved = false
        while Date() < deadline {
            if counter.exists, counter.label != before { moved = true; break }
            if done.exists { moved = true; break }
            Thread.sleep(forTimeInterval: 0.3)
        }
        XCTAssertTrue(moved, "Keep best did not advance the group screen")
    }
}

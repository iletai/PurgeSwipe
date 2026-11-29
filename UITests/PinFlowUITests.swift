import XCTest

/// Pin flow: pinning in the deck keeps the shot, shows the tip, and lands in the Pinned tab.
final nonisolated class PinFlowUITests: XCTestCase {
    @MainActor
    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor
    func testPinFromDeckShowsInPinnedTab() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-hasCompletedOnboarding", "YES"]
        app.launch()

        let deck = app.buttons["home.deck.similar"]
        XCTAssertTrue(deck.waitForExistence(timeout: 25))
        // The row exists while the deck is still scanning; it only opens once ready.
        let ready = XCTNSPredicateExpectation(predicate: NSPredicate(format: "isEnabled == true"), object: deck)
        XCTAssertEqual(XCTWaiter().wait(for: [ready], timeout: 45), .completed)
        // Let the enabled state settle before tapping, or the tap lands on the disabled hit area.
        sleep(1)
        deck.tap()

        let pin = app.buttons["deck.pin"]
        XCTAssertTrue(pin.waitForExistence(timeout: 15))
        pin.tap()
        XCTAssertTrue(app.staticTexts["Pinned · kept out of every purge"].waitForExistence(timeout: 4))

        app.buttons["deck.back"].tap()
        app.tabBars.buttons["Pinned"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["pinned.root"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["Tap to unpin"].firstMatch.waitForExistence(timeout: 10))
    }
}

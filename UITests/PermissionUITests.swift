import XCTest

/// The allow path of the first-run permission page: full access must land on the inbox, not the notice.
final nonisolated class PermissionUITests: XCTestCase {
    @MainActor
    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor
    func testAllowFullAccessReachesInbox() throws {
        let app = XCUIApplication()
        app.resetAuthorizationStatus(for: .photos)
        app.launchArguments += ["-resetOnboarding"]
        app.launch()

        XCTAssertTrue(app.buttons["onboarding.primary"].waitForExistence(timeout: 10))
        // Skip lands on the permission page; its primary button is the only way out.
        app.buttons["onboarding.skip"].tap()
        app.buttons["onboarding.primary"].tap()

        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let allow = springboard.buttons["Allow Full Access"]
        if allow.waitForExistence(timeout: 5) { allow.tap() }

        XCTAssertTrue(app.buttons["home.settings"].waitForExistence(timeout: 10))
        // The inbox replaces the access notice once PhotoKit reports full access.
        XCTAssertTrue(app.staticTexts["Inbox"].waitForExistence(timeout: 10))
    }
}

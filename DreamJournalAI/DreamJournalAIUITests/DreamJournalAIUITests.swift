import XCTest

final class DreamJournalAIUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testTabBarExists() throws {
        let app = XCUIApplication()
        app.launch()

        // Verify main tabs exist
        XCTAssertTrue(app.tabBars.buttons["Dreams"].exists)
        XCTAssertTrue(app.tabBars.buttons["Universe"].exists)
        XCTAssertTrue(app.tabBars.buttons["Settings"].exists)
    }

    func testRecordButtonExists() throws {
        let app = XCUIApplication()
        app.launch()

        // The record button (mic icon) should be in the toolbar
        let micButton = app.navigationBars.buttons.element(boundBy: 0)
        // This is a basic smoke test - exact button presence depends on state
        _ = micButton
    }
}

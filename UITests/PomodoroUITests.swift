import XCTest

final class PomodoroUITests: XCTestCase {
    func testLaunchAndSwitchTabs() {
        let app = XCUIApplication()
        app.launch()

        XCTAssertTrue(app.buttons["primary-toggle-button"].waitForExistence(timeout: 5))
        app.buttons["tab-stats"].tap()
        app.buttons["tab-settings"].tap()
        app.buttons["tab-focus"].tap()
    }
}

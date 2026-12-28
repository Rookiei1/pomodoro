import XCTest

final class PomodoroUITests: XCTestCase {
    func testSwitchThemesAndSheets() {
        let app = XCUIApplication()
        app.launchArguments = ["-PomodoroSeedSample"]
        app.launch()
        XCTAssertTrue(app.buttons["primary-toggle-button"].waitForExistence(timeout: 10))
        app.buttons["tab-skins"].tap()
        XCTAssertTrue(app.buttons["skin-bunny"].waitForExistence(timeout: 3))
        app.buttons["skin-bunny"].tap()
        XCTAssertTrue(app.buttons["skin-bunny"].isSelected)
        app.buttons["tab-focus"].tap()
        for tab in ["stats", "settings"] {
            app.buttons["tab-" + tab].tap()
            XCTAssertTrue(app.buttons["tab-focus"].waitForExistence(timeout: 3))
            app.buttons["tab-focus"].tap()
        }
    }
}

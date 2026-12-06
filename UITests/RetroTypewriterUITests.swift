import XCTest

final class RetroTypewriterUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testOnboardingSkipAndHomeDeskLaunch() throws {
        let app = XCUIApplication()
        app.launchArguments = ["--uitesting"]
        app.launch()

        let skipButton = app.buttons["onboarding.skip"]
        XCTAssertTrue(skipButton.waitForExistence(timeout: 10))
        skipButton.tap()

        let startWriting = app.buttons["home.startWriting"]
        XCTAssertTrue(startWriting.waitForExistence(timeout: 8))
    }

    func testCoreWritingCustomizeStickersAndExportFlow() throws {
        let app = XCUIApplication()
        app.launchArguments = ["--uitesting", "--skip-onboarding"]
        app.launch()

        let startWriting = app.buttons["home.startWriting"]
        XCTAssertTrue(startWriting.waitForExistence(timeout: 10))
        startWriting.tap()

        // Verify unified editor opens cleanly
        let customizeButton = app.buttons["editor.customize"]
        XCTAssertTrue(customizeButton.waitForExistence(timeout: 8))
        customizeButton.tap()

        // Dismiss Customize sheet
        let navDone = app.navigationBars.buttons.firstMatch
        XCTAssertTrue(navDone.waitForExistence(timeout: 5))
        navDone.tap()

        // Open Sticker Picker sheet and close
        let stickersButton = app.buttons["editor.stickers"]
        XCTAssertTrue(stickersButton.waitForExistence(timeout: 5))
        stickersButton.tap()
        XCTAssertTrue(app.navigationBars.buttons.firstMatch.waitForExistence(timeout: 5))
        app.navigationBars.buttons.firstMatch.tap()

        // Open Export Preview sheet and verify it loads cleanly
        let exportButton = app.buttons["editor.export"]
        XCTAssertTrue(exportButton.waitForExistence(timeout: 5))
        exportButton.tap()
        XCTAssertTrue(app.navigationBars.buttons.firstMatch.waitForExistence(timeout: 8))
        app.navigationBars.buttons.firstMatch.tap()

        // Close editor back to Home Desk
        let editorDone = app.buttons["editor.done"]
        XCTAssertTrue(editorDone.waitForExistence(timeout: 5))
        editorDone.tap()
        XCTAssertTrue(startWriting.waitForExistence(timeout: 8))
    }

    func testTabsTypewriterPickerAndSettingsAcknowledgements() throws {
        let app = XCUIApplication()
        app.launchArguments = ["--uitesting", "--skip-onboarding"]
        app.launch()

        let startWriting = app.buttons["home.startWriting"]
        XCTAssertTrue(startWriting.waitForExistence(timeout: 10))

        // Open Typewriter Picker carousel directly from Home Desk
        let badge = app.buttons["home.typewriterBadge"]
        XCTAssertTrue(badge.waitForExistence(timeout: 5))
        badge.tap()
        XCTAssertTrue(app.navigationBars.buttons.firstMatch.waitForExistence(timeout: 5))
        app.navigationBars.buttons.firstMatch.tap()

        // Navigate across bottom tabs on iPhone (Home -> Journal -> Letters -> Studio)
        let tabBar = app.tabBars.firstMatch
        if tabBar.waitForExistence(timeout: 5) {
            let tabButtons = tabBar.buttons
            XCTAssertEqual(tabButtons.count, 4)
            tabButtons.element(boundBy: 1).tap()
            tabButtons.element(boundBy: 2).tap()
            tabButtons.element(boundBy: 3).tap()
        }

        // Open Settings from Studio and open Open Source Font Licenses
        let settingsButton = app.buttons["studio.settings"]
        XCTAssertTrue(settingsButton.waitForExistence(timeout: 8))
        settingsButton.tap()

        let ackLink = app.buttons["settings.acknowledgements"]
        for _ in 0..<3 where !ackLink.exists {
            app.swipeUp()
        }
        XCTAssertTrue(ackLink.waitForExistence(timeout: 6))
        ackLink.tap()

        XCTAssertTrue(app.staticTexts["Courier Prime"].waitForExistence(timeout: 6))
    }
}

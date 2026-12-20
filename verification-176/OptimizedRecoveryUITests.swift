import XCTest

nonisolated final class OptimizedRecoveryUITests: XCTestCase {
    override func setUpWithError() throws { continueAfterFailure = false }

    @MainActor private func tap(_ element: XCUIElement, _ app: XCUIApplication) {
        if !element.exists { XCTAssertTrue(element.waitForExistence(timeout: 10), app.debugDescription) }
        XCTAssertTrue(element.isHittable)
        element.tap()
    }

    @MainActor private func capture(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    @MainActor func testOptimizedLandscape() {
        XCUIDevice.shared.orientation = .portrait
        let app = XCUIApplication()
        app.launch()
        tap(app.buttons.matching(NSPredicate(format: "label BEGINSWITH[c] %@", "Updates")).firstMatch, app)
        XCTAssertTrue(app.staticTexts["November payout"].firstMatch.waitForExistence(timeout: 15))
        tap(app.buttons["Hide list"].firstMatch, app)
        XCTAssertTrue(app.buttons["Back to Inbox"].firstMatch.waitForExistence(timeout: 5))
        capture("optimized-landscape-before")
        tap(app.buttons["Done"].firstMatch, app)
        XCTAssertTrue(app.staticTexts["3 issues assigned"].firstMatch.waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Back to Inbox"].exists)
        tap(app.buttons["Done"].firstMatch, app)
        XCTAssertTrue(app.buttons["Undo"].firstMatch.exists)
        XCTAssertTrue(app.buttons["Show sidebar"].firstMatch.waitForExistence(timeout: 3))
        capture("optimized-landscape-recovered")
        Thread.sleep(forTimeInterval: 6)
        XCTAssertTrue(app.buttons["Show sidebar"].exists)
        capture("optimized-landscape-after-toast")
    }

    @MainActor func testOptimizedPortrait() {
        XCUIDevice.shared.orientation = .landscapeLeft
        let app = XCUIApplication()
        app.launch()
        tap(app.buttons.matching(NSPredicate(format: "label BEGINSWITH[c] %@", "Updates")).firstMatch, app)
        tap(app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", "November payout")).firstMatch, app)
        tap(app.buttons["Hide list"].firstMatch, app)
        Thread.sleep(forTimeInterval: 1)
        capture("optimized-portrait-before")
        tap(app.buttons["Done"].firstMatch, app)
        XCTAssertTrue(app.buttons["Undo"].firstMatch.exists)
        let remaining = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", "3 issues assigned")).firstMatch
        XCTAssertTrue(remaining.waitForExistence(timeout: 5))
        capture("optimized-portrait-recovered")
        tap(remaining, app)
        tap(app.buttons["Hide list"].firstMatch, app)
        tap(app.buttons["Done"].firstMatch, app)
        XCTAssertTrue(app.buttons["Undo"].firstMatch.exists)
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label BEGINSWITH[c] %@", "Updates")).firstMatch.waitForExistence(timeout: 3))
        capture("optimized-portrait-zero")
    }
}

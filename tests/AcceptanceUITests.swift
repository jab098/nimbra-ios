import XCTest

nonisolated final class AcceptanceUITests: XCTestCase {
    @MainActor func testMixedCover() {
        let app = launch()
        XCTAssertEqual(app.frame.width, 466, accuracy: 1)
        let personal = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", "Nimbra moodboard")).firstMatch
        XCTAssertTrue(personal.waitForExistence(timeout: 20), app.debugDescription)
        verifySideActions(in: app)
        capture("sample-populated")
        let search = app.buttons["Search"].firstMatch
        search.tap()
        XCTAssertTrue(app.searchFields["Search mail"].firstMatch.waitForExistence(timeout: 8))
        app.buttons["Close"].firstMatch.tap()
        XCTAssertTrue(app.searchFields["Search mail"].firstMatch.waitForNonExistence(timeout: 8))
        let accounts = app.buttons["Accounts"].firstMatch
        XCTAssertTrue(accounts.waitForExistence(timeout: 8))
        accounts.tap()
        let work = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", "luan@riangle.com")).firstMatch
        XCTAssertTrue(work.waitForExistence(timeout: 8), app.debugDescription)
        work.tap()
        XCTAssertTrue(personal.waitForNonExistence(timeout: 10))
        verifySideActions(in: app)
        capture("sample-work-inbox-zero")
        search.tap()
        let field = app.searchFields["Search mail"].firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 8), app.debugDescription)
        field.tap()
        field.typeText("launch")
        XCTAssertTrue(app.staticTexts["CONVERSATIONS"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", "Q4 launch plan")).allElementsBoundByIndex.contains { $0.isHittable })
        capture("sample-zero-search-results")
    }

    @MainActor func testLandscapeEmptySearch() {
        let app = launch()
        let show = app.buttons["Show sidebar"].firstMatch
        XCTAssertTrue(show.waitForExistence(timeout: 15), app.debugDescription)
        show.tap()
        let search = app.buttons["Search mail"].firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 8))
        capture("sample-landscape-zero-sidebar")
        search.tap()
        let field = app.searchFields["Search mail"].firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 8), app.debugDescription)
        capture("sample-landscape-search")
    }

    @MainActor func testEmptyUnfoldedRotation() {
        let app = launch()
        for portrait in [false, true] {
            if portrait {
                XCUIDevice.shared.orientation = .landscapeLeft
                Thread.sleep(forTimeInterval: 2)
            }
            let name = portrait ? "sample-open-portrait-zero" : "sample-open-landscape-zero"
            let viewport = XCUIScreen.main.screenshot().image.size
            XCTAssertGreaterThan(min(viewport.width, viewport.height), 600)
            XCTAssertEqual(viewport.height > viewport.width, portrait)
            let search = app.buttons["Search"].firstMatch
            let more = app.buttons["More"].firstMatch
            XCTAssertTrue(search.waitForExistence(timeout: 8), app.debugDescription)
            XCTAssertTrue(more.exists)
            XCTAssertLessThan(search.frame.midX, more.frame.midX)
            capture(name)
            search.tap()
            let field = app.searchFields["Search mail"].firstMatch
            XCTAssertTrue(field.waitForExistence(timeout: 8))
            field.tap()
            field.typeText("launch")
            XCTAssertTrue(app.staticTexts["CONVERSATIONS"].waitForExistence(timeout: 10))
            XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", "Q4 launch plan")).firstMatch.exists)
            capture("\(name)-results")
            let close = app.buttons["Close"].firstMatch
            close.tap()
            if !field.waitForNonExistence(timeout: 2) { close.tap() }
            XCTAssertTrue(field.waitForNonExistence(timeout: 8))
            more.tap()
            XCTAssertTrue(app.buttons["Mark all as read"].firstMatch.waitForExistence(timeout: 8))
            capture("\(name)-more")
            if !portrait {
                app.coordinate(withNormalizedOffset: CGVector(dx: 0.35, dy: 0.7)).tap()
            }
        }
    }

    @MainActor private func launch() -> XCUIApplication {
        let app = XCUIApplication()
        XCUIDevice.shared.orientation = .portrait
        app.launchArguments = ["-AppleLanguages", "(en)"]
        app.launch()
        XCTAssertTrue(app.buttons["Compose"].firstMatch.waitForExistence(timeout: 20))
        return app
    }

    @MainActor private func verifySideActions(in app: XCUIApplication) {
        let search = app.buttons["Search"].firstMatch
        let more = app.buttons["More"].firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 10), app.debugDescription)
        XCTAssertTrue(more.exists)
        XCTAssertGreaterThan(search.frame.midX, app.frame.width * 0.85)
        XCTAssertEqual(search.frame.midX, more.frame.midX, accuracy: 2)
        XCTAssertLessThan(search.frame.midY, more.frame.midY)
    }

    @MainActor private func capture(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}

import XCTest

nonisolated final class DuoInboxHeaderUITests: XCTestCase {
    override func setUpWithError() throws { continueAfterFailure = false }

    @MainActor private func launch(_ appearance: String) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-SignedIn", "YES", "-Appearance", appearance, "-AppleLanguages", "(en)"]
        app.launch()
        return app
    }

    @MainActor private func capture(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    @MainActor private func chip(_ app: XCUIApplication, _ title: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH[c] %@", title)).firstMatch
    }

    @MainActor private func checkPortrait(_ app: XCUIApplication, name: String, interact: Bool = true) {
        let accounts = app.buttons["Accounts"]
        let search = app.buttons["Search"]
        let primary = chip(app, "Primary")
        XCTAssertTrue(accounts.waitForExistence(timeout: 15), app.debugDescription)
        XCTAssertTrue(search.waitForExistence(timeout: 10))
        XCTAssertTrue(primary.waitForExistence(timeout: 10), app.debugDescription)
        capture(name)
        print("HEADER_GEOMETRY app=\(app.frame) account=\(accounts.frame) search=\(search.frame) primary=\(primary.frame)")
        XCTAssertGreaterThan(app.frame.height, app.frame.width)
        XCTAssertGreaterThan(app.frame.width, 600)
        XCTAssertLessThan(accounts.frame.maxX, 300)
        XCTAssertLessThan(search.frame.maxX, 300)
        XCTAssertGreaterThanOrEqual(primary.frame.minY, max(accounts.frame.maxY, search.frame.maxY) + 8)
        let title = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Inbox,")).firstMatch
        XCTAssertTrue(title.exists)
        XCTAssertGreaterThanOrEqual(primary.frame.minY, title.frame.maxY + 8)
        if interact {
            XCTAssertTrue(search.isHittable)
            search.tap()
            XCTAssertTrue(app.searchFields.firstMatch.waitForExistence(timeout: 5), app.debugDescription)
            let close = app.buttons["Close"].firstMatch
            XCTAssertTrue(close.waitForExistence(timeout: 5))
            close.tap()
            XCTAssertTrue(primary.waitForExistence(timeout: 5))
            XCTAssertTrue(primary.isHittable)
            primary.tap()
            XCTAssertTrue(primary.isSelected)
            let updates = chip(app, "Updates")
            XCTAssertTrue(updates.exists)
            primary.swipeLeft()
            let social = chip(app, "Social")
            XCTAssertTrue(social.waitForExistence(timeout: 5))
            if !social.isHittable { updates.swipeLeft() }
            XCTAssertTrue(social.isHittable)
            social.tap()
            XCTAssertTrue(social.isSelected)
            capture(name + "-social")
        }
    }

    @MainActor func testPortraitDark() {
        let app = launch("dark")
        XCUIDevice.shared.orientation = .landscapeLeft
        checkPortrait(app, name: "portrait-dark")
    }

    @MainActor func testPortraitLight() {
        let app = launch("light")
        XCUIDevice.shared.orientation = .landscapeLeft
        checkPortrait(app, name: "portrait-light")
    }

    @MainActor func testLargestText() {
        let app = launch("light")
        XCUIDevice.shared.orientation = .landscapeLeft
        checkPortrait(app, name: "largest-text", interact: false)
        let primary = chip(app, "Primary")
        let horizontal = app.scrollViews.allElementsBoundByIndex.first {
            abs($0.frame.minY - primary.frame.minY) < 2 && $0.frame.height < 100
        }
        guard let chips = horizontal else {
            XCTFail("Expected the horizontal category scroll view")
            return
        }
        let start = chips.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5))
        let end = chips.coordinate(withNormalizedOffset: CGVector(dx: 0.4, dy: 0.5))
        start.press(forDuration: 0.1, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.2)
        let visible = chips.frame.intersection(primary.frame)
        print("LARGEST_CHIP scroller=\(chips.frame) primary=\(primary.frame) visible=\(visible)")
        XCTAssertGreaterThan(visible.width, 80)
        primary.tap()
        let selected = NSPredicate(format: "selected == true")
        XCTAssertEqual(XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: selected, object: primary)], timeout: 5), .completed)
        capture("largest-text-selected")
    }

    @MainActor private func checkCompact(_ app: XCUIApplication, name: String) {
        let accounts = app.buttons["Accounts"]
        let search = app.buttons["Search"]
        XCTAssertTrue(accounts.waitForExistence(timeout: 10))
        XCTAssertTrue(search.waitForExistence(timeout: 10))
        XCTAssertLessThan(app.frame.width, 600)
        let row = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "November payout")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        XCTAssertGreaterThan(row.frame.minY, max(accounts.frame.maxY, search.frame.maxY))
        capture(name)
        print("COMPACT_HEADER_READY app=\(app.frame) accounts=\(accounts.frame) search=\(search.frame) row=\(row.frame)")
    }

    @MainActor func testPhoneOrCover() {
        let app = launch("dark")
        XCUIDevice.shared.orientation = .portrait
        checkCompact(app, name: "compact")
    }

    @MainActor func testCoverThenUnfold() {
        let app = launch("dark")
        checkCompact(app, name: "folded-cover")
        print("READY_TO_UNFOLD")
        let expanded = NSPredicate { _, _ in app.frame.width >= 600 }
        XCTAssertEqual(XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: expanded, object: app)], timeout: 100), .completed)
        XCUIDevice.shared.orientation = .landscapeLeft
        checkPortrait(app, name: "unfolded-return", interact: false)
    }

    @MainActor func testIPad() {
        let app = launch("light")
        XCUIDevice.shared.orientation = .landscapeLeft
        let compose = app.buttons["Compose"].firstMatch
        let row = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "November payout")).firstMatch
        XCTAssertTrue(compose.waitForExistence(timeout: 10))
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        XCTAssertGreaterThan(row.frame.minY, compose.frame.maxY)
        capture("ipad")
    }

    @MainActor func testSelectedReader() {
        let app = launch("dark")
        XCUIDevice.shared.orientation = .landscapeLeft
        checkPortrait(app, name: "reader-empty", interact: false)
        let row = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Component audit")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        row.tap()
        XCTAssertTrue(app.buttons["Hide list"].waitForExistence(timeout: 10))
        checkPortrait(app, name: "reader-selected", interact: false)
    }

    @MainActor func testMailboxThreadPush() {
        let app = launch("light")
        XCUIDevice.shared.orientation = .landscapeLeft
        checkPortrait(app, name: "before-mailboxes", interact: false)
        app.buttons["Mailboxes"].firstMatch.tap()
        let row = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "November payout")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 10), app.debugDescription)
        capture("mailboxes-inbox")
        row.tap()
        let back = app.buttons["Back"].firstMatch
        XCTAssertTrue(back.waitForExistence(timeout: 10), app.debugDescription)
        capture("mailboxes-thread")
        back.tap()
        XCTAssertTrue(row.waitForExistence(timeout: 10), app.debugDescription)
        capture("mailboxes-return")
    }

    @MainActor func testRotation() {
        let app = launch("dark")
        XCUIDevice.shared.orientation = .landscapeLeft
        checkPortrait(app, name: "portrait-initial", interact: false)
        XCUIDevice.shared.orientation = .portrait
        let sidebar = app.buttons["Show sidebar"]
        XCTAssertTrue(sidebar.waitForExistence(timeout: 10), app.debugDescription)
        capture("landscape")
        XCUIDevice.shared.orientation = .landscapeLeft
        checkPortrait(app, name: "portrait-return", interact: false)
    }
}

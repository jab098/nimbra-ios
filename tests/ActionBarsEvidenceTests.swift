import XCTest

nonisolated final class ActionBarsEvidenceTests: XCTestCase {
    override func setUpWithError() throws { continueAfterFailure = false }

    @MainActor private func launch(_ theme: String = "dark") -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-SignedIn", "YES", "-Appearance", theme, "-AppleLanguages", "(en)"]
        XCUIDevice.shared.orientation = .portrait
        app.launch()
        return app
    }

    @MainActor private func row(_ subject: String, in app: XCUIApplication) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", subject)).firstMatch
    }

    @MainActor private func open(_ subject: String, in app: XCUIApplication) {
        let item = row(subject, in: app)
        XCTAssertTrue(item.waitForExistence(timeout: 15), app.debugDescription)
        XCTAssertTrue(item.isHittable)
        item.tap()
    }

    @MainActor private func capture(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    @MainActor private func assertBottomActions(_ app: XCUIApplication, name: String) {
        let done = app.buttons["Done"].firstMatch
        XCTAssertTrue(done.waitForExistence(timeout: 10), app.debugDescription)
        let actions = [done, app.buttons["Snooze"].firstMatch, app.buttons["Reply"].firstMatch, app.buttons["Forward"].firstMatch]
        capture(name)
        print("\(name) reader controls: \(actions.map { "\($0.label) \($0.frame)" })")
        XCTAssertGreaterThan(done.frame.minY, 480, "The action capsule should be below the conversation on the unfolded landscape display")
        for action in actions {
            XCTAssertTrue(action.exists && action.isHittable, "\(action.label) must remain available")
            XCTAssertEqual(action.frame.midY, done.frame.midY, accuracy: 2)
            XCTAssertGreaterThanOrEqual(action.frame.height, 44)
            XCTAssertGreaterThanOrEqual(action.frame.width, 44)
            XCTAssertLessThan(action.frame.maxY, 669)
            XCTAssertEqual(app.buttons.matching(identifier: action.label).count, 1)
        }
    }

    @MainActor func testLandscapeActionBarPlacement() {
        let app = launch()
        open("November payout", in: app)
        XCTAssertTrue(app.webViews.firstMatch.waitForExistence(timeout: 10))
        assertBottomActions(app, name: "landscape-split-dark")
        let done = app.buttons["Done"].firstMatch
        let original = done.frame
        app.webViews.firstMatch.swipeUp()
        XCTAssertEqual(done.frame.midY, original.midY, accuracy: 3)
        let fullscreen = app.buttons["Hide list"].firstMatch
        let alternatives = app.buttons["Hide sidebar and list"].firstMatch
        let hide = fullscreen.exists ? fullscreen : alternatives
        XCTAssertTrue(hide.waitForExistence(timeout: 5))
        hide.tap()
        XCTAssertTrue(app.buttons["Back to Inbox"].waitForExistence(timeout: 10))
        assertBottomActions(app, name: "landscape-fullscreen-dark")
        app.buttons["Back to Inbox"].tap()
        XCTAssertTrue(row("November payout", in: app).waitForExistence(timeout: 5))
        assertBottomActions(app, name: "landscape-restored-dark")
    }

    @MainActor func testLandscapeLightAndRotation() {
        let app = launch("light")
        open("November payout", in: app)
        XCTAssertTrue(app.webViews.firstMatch.waitForExistence(timeout: 10))
        Thread.sleep(forTimeInterval: 1)
        assertBottomActions(app, name: "landscape-split-light")
        XCUIDevice.shared.orientation = .landscapeLeft
        XCTAssertTrue(app.buttons["Mailboxes"].firstMatch.waitForExistence(timeout: 10), app.debugDescription)
        open("November payout", in: app)
        let done = app.buttons["Done"].firstMatch
        XCTAssertTrue(done.waitForExistence(timeout: 10))
        XCTAssertGreaterThan(done.frame.minY, 750)
        capture("portrait-existing-light")
        XCUIDevice.shared.orientation = .portrait
        open("November payout", in: app)
        XCTAssertTrue(app.webViews.firstMatch.waitForExistence(timeout: 10))
        Thread.sleep(forTimeInterval: 1)
        assertBottomActions(app, name: "landscape-rotated-light")
    }

    @MainActor func testLandscapeReplyAllAndDoneUndo() {
        let app = launch()
        open("Q4 launch plan", in: app)
        assertBottomActions(app, name: "landscape-multiple-recipients")
        let replyAll = app.buttons["Reply all"].firstMatch
        XCTAssertTrue(replyAll.waitForExistence(timeout: 10))
        XCTAssertTrue(replyAll.isHittable)
        XCTAssertEqual(replyAll.frame.midY, app.buttons["Done"].firstMatch.frame.midY, accuracy: 2)
        open("November payout", in: app)
        XCTAssertTrue(app.buttons["Done"].firstMatch.waitForExistence(timeout: 5))
        app.buttons["Done"].firstMatch.tap()
        let undo = app.buttons["Undo"].firstMatch
        XCTAssertTrue(undo.waitForExistence(timeout: 10), app.debugDescription)
        XCTAssertTrue(undo.isHittable)
        capture("landscape-done-undo")
        undo.tap()
        XCTAssertTrue(row("November payout", in: app).waitForExistence(timeout: 10))
        open("November payout", in: app)
        assertBottomActions(app, name: "landscape-undo-restored")
    }

    @MainActor func testLandscapeSnoozeAndUndo() {
        let app = launch("light")
        open("November payout", in: app)
        let snooze = app.buttons["Snooze"].firstMatch
        XCTAssertTrue(snooze.waitForExistence(timeout: 10))
        snooze.tap()
        XCTAssertTrue(app.buttons["Pick a date and time"].firstMatch.waitForExistence(timeout: 10), app.debugDescription)
        capture("landscape-snooze-popover")
        let tomorrow = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Tomorrow")).firstMatch
        XCTAssertTrue(tomorrow.waitForExistence(timeout: 5), app.debugDescription)
        tomorrow.tap()
        let undo = app.buttons["Undo"].firstMatch
        XCTAssertTrue(undo.waitForExistence(timeout: 10), app.debugDescription)
        XCTAssertTrue(undo.isHittable)
        capture("landscape-snooze-undo")
        undo.tap()
        XCTAssertTrue(row("November payout", in: app).waitForExistence(timeout: 10))
        open("November payout", in: app)
        assertBottomActions(app, name: "landscape-snooze-restored")
    }

    @MainActor func testLandscapeAnswerActions() {
        for (action, message, prefix) in [("Reply all", "Q4 launch plan", "Re:"), ("Reply", "November payout", "Re:"), ("Forward", "November payout", "Fwd:")] {
            let app = launch()
            open(message, in: app)
            let button = app.buttons[action].firstMatch
            XCTAssertTrue(button.waitForExistence(timeout: 10), app.debugDescription)
            XCTAssertTrue(button.isHittable)
            button.tap()
            let subject = app.textFields["Subject"].firstMatch
            XCTAssertTrue(subject.waitForExistence(timeout: 10), app.debugDescription)
            XCTAssertTrue((subject.value as? String ?? "").contains("\(prefix) \(message)"))
            capture("landscape-\(action.lowercased().replacingOccurrences(of: " ", with: "-"))-draft")
            app.terminate()
        }
    }

    @MainActor func testLandscapeMailboxAndNativeReaderControls() {
        let app = launch()
        open("November payout", in: app)
        let more = app.buttons.matching(identifier: "More").allElementsBoundByIndex.first { $0.frame.minX > 800 }
        XCTAssertNotNil(more)
        let star = app.buttons["Star"].firstMatch
        let unstar = app.buttons["Unstar"].firstMatch
        let starControl = star.exists ? star : unstar
        XCTAssertTrue(starControl.waitForExistence(timeout: 5))
        XCTAssertEqual(starControl.frame.midX, more?.frame.midX ?? 0, accuracy: 3)
        let next = app.buttons["Next thread"].firstMatch
        XCTAssertTrue(next.waitForExistence(timeout: 5))
        XCTAssertEqual(next.frame.midX, starControl.frame.midX, accuracy: 3)
        next.tap()
        assertBottomActions(app, name: "landscape-next-thread")
        app.buttons["Show sidebar"].firstMatch.tap()
        let starred = app.buttons.matching(NSPredicate(format: "label == %@ OR label BEGINSWITH %@", "Starred", "Starred,")).firstMatch
        XCTAssertTrue(starred.waitForExistence(timeout: 5), app.debugDescription)
        starred.tap()
        XCTAssertTrue(app.buttons["Done"].firstMatch.waitForExistence(timeout: 15), app.debugDescription)
        assertBottomActions(app, name: "landscape-starred-mailbox")
    }

    @MainActor func testCompactReader() {
        let app = launch()
        open("November payout", in: app)
        let done = app.buttons["Done"].firstMatch
        XCTAssertTrue(done.waitForExistence(timeout: 10), app.debugDescription)
        XCTAssertTrue(done.isHittable)
        XCTAssertGreaterThan(done.frame.minY, 500)
        XCTAssertTrue(app.buttons["Move to trash"].firstMatch.exists)
        XCTAssertFalse(app.buttons["Next thread"].firstMatch.exists)
        capture("compact-reader")
    }

    @MainActor func testIPadTopActions() {
        let app = launch("light")
        XCUIDevice.shared.orientation = .landscapeLeft
        open("November payout", in: app)
        XCTAssertTrue(app.webViews.firstMatch.waitForExistence(timeout: 10), app.debugDescription)
        Thread.sleep(forTimeInterval: 1)
        capture("ipad-top-actions")
        // With a docked sidebar, the standard iPad toolbar can overflow into More.
        // Hide the sidebar to verify the existing named toolbar actions themselves.
        let hideSidebar = app.buttons["Hide sidebar"].firstMatch
        if hideSidebar.exists && hideSidebar.isHittable { hideSidebar.tap() }
        let done = app.navigationBars.buttons["Done"].firstMatch
        XCTAssertTrue(done.waitForExistence(timeout: 10), app.debugDescription)
        XCTAssertTrue(done.isHittable && done.frame.minY < 150)
        XCTAssertTrue(app.navigationBars.buttons["Snooze"].firstMatch.exists)
        capture("ipad-top-actions-sidebar-hidden")
    }

    @MainActor func testLandscapeAccessibilityActionBar() {
        let app = launch()
        open("November payout", in: app)
        assertBottomActions(app, name: "landscape-largest-type")
    }

    @MainActor func testLandscapeLongReaderScrollsClearOfCapsule() {
        let app = launch()
        open("Q4 launch plan", in: app)
        assertBottomActions(app, name: "landscape-long-message-initial")
        let done = app.buttons["Done"].firstMatch
        let before = done.frame
        let reader = app.scrollViews.allElementsBoundByIndex.first { $0.frame.minX > 350 && $0.frame.width > 200 }
        XCTAssertNotNil(reader, app.debugDescription)
        reader?.swipeUp(velocity: .slow)
        let attachment = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", "Q4-Launch-Plan.pdf")).firstMatch
        if !attachment.isHittable { reader?.swipeUp(velocity: .slow) }
        XCTAssertTrue(attachment.waitForExistence(timeout: 5), app.debugDescription)
        XCTAssertTrue(attachment.isHittable)
        XCTAssertLessThanOrEqual(attachment.frame.maxY, done.frame.minY)
        XCTAssertEqual(done.frame.midY, before.midY, accuracy: 3)
        capture("landscape-long-message-bottom")
    }
}

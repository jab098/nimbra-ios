import XCTest

nonisolated final class ThreadRetentionUITests: XCTestCase {
    override func setUpWithError() throws { continueAfterFailure = false }

    @MainActor private func launch(_ theme: String = "dark") -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-SignedIn", "YES", "-Appearance", theme, "-AppleLanguages", "(en)", "-SampleSpaces", "NO"]
        XCUIDevice.shared.orientation = .portrait
        app.launch()
        return app
    }

    @MainActor private func row(_ subject: String, in app: XCUIApplication) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", subject)).firstMatch
    }

    @MainActor private func open(_ subject: String, in app: XCUIApplication) {
        let button = row(subject, in: app)
        XCTAssertTrue(button.waitForExistence(timeout: 15), app.debugDescription)
        XCTAssertTrue(button.isHittable)
        button.tap()
    }

    @MainActor private func capture(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    @MainActor private func assertReader(_ subject: String, app: XCUIApplication, split: Bool, name: String) {
        let title = app.staticTexts.matching(identifier: subject)
        let deadline = Date().addingTimeInterval(12)
        let selected = row(subject, in: app)
        var found = false
        repeat {
            found = title.allElementsBoundByIndex.contains { $0.exists && $0.isHittable && (!split || $0.frame.minX > (selected.exists ? selected.frame.maxX - 4 : 290)) }
            if !found { Thread.sleep(forTimeInterval: 0.25) }
        } while !found && Date() < deadline
        capture(name)
        print("READER \(name) subject=\(subject) found=\(found) titles=\(title.allElementsBoundByIndex.map { $0.frame })")
        XCTAssertTrue(found, "Expected the same conversation, \(subject), to be visible in the reader. \(app.debugDescription)")
        if split {
            XCTAssertTrue(selected.exists)
            XCTAssertTrue(selected.isSelected, "The corresponding mailbox row must remain selected")
        }
    }

    @MainActor func testFoldAndUnfoldInbox() {
        let app = launch()
        open("November payout", in: app)
        let back = app.buttons["Back"].firstMatch
        XCTAssertTrue(back.waitForExistence(timeout: 10), app.debugDescription)
        XCTAssertTrue(app.webViews.firstMatch.waitForExistence(timeout: 10))
        assertReader("November payout", app: app, split: false, name: "cover-selected")
        print("FOLD_TEST_READY_TO_UNFOLD")
        // Change the native simulator posture using Device Hub while the app stays running.
        XCTAssertTrue(app.buttons["Next thread"].firstMatch.waitForExistence(timeout: 90), app.debugDescription)
        assertReader("November payout", app: app, split: true, name: "landscape-retained")
        open("Component audit", in: app)
        assertReader("Component audit", app: app, split: true, name: "landscape-new-selection")
        print("FOLD_TEST_READY_TO_CLOSE")
        XCTAssertTrue(back.waitForExistence(timeout: 90), app.debugDescription)
        assertReader("Component audit", app: app, split: false, name: "cover-retained")
        back.tap()
        XCTAssertTrue(row("Component audit", in: app).waitForExistence(timeout: 10))
        XCTAssertFalse(back.exists)
        capture("cover-back-to-inbox")
    }

    @MainActor func testFoldAndUnfoldNamedMailbox() {
        let app = launch("light")
        app.buttons["Mailboxes"].firstMatch.tap()
        let allInboxes = app.buttons.matching(NSPredicate(format: "label == %@ OR label BEGINSWITH %@", "All inboxes", "All inboxes,")).firstMatch
        XCTAssertTrue(allInboxes.waitForExistence(timeout: 10), app.debugDescription)
        allInboxes.tap()
        open("November payout", in: app)
        let back = app.buttons["Back"].firstMatch
        XCTAssertTrue(app.webViews.firstMatch.waitForExistence(timeout: 10))
        assertReader("November payout", app: app, split: false, name: "mailbox-cover-selected")
        print("MAILBOX_TEST_READY_TO_UNFOLD")
        XCTAssertTrue(app.buttons["Next thread"].firstMatch.waitForExistence(timeout: 90), app.debugDescription)
        assertReader("November payout", app: app, split: true, name: "mailbox-landscape-retained")
        open("Component audit", in: app)
        assertReader("Component audit", app: app, split: true, name: "mailbox-landscape-new-selection")
        print("MAILBOX_TEST_READY_TO_CLOSE")
        XCTAssertTrue(back.waitForExistence(timeout: 90), app.debugDescription)
        assertReader("Component audit", app: app, split: false, name: "mailbox-cover-retained")
        back.tap()
        XCTAssertTrue(row("Component audit", in: app).waitForExistence(timeout: 10))
        capture("mailbox-cover-back-to-list")
    }

    @MainActor func testDefaultPreviewDoesNotOpenAnUnselectedCoverReader() {
        let app = launch()
        XCTAssertTrue(row("November payout", in: app).waitForExistence(timeout: 15))
        capture("cover-inbox-before-preview")
        print("PREVIEW_TEST_READY_TO_UNFOLD")
        XCTAssertTrue(app.buttons["Next thread"].firstMatch.waitForExistence(timeout: 90))
        capture("landscape-default-preview")
        print("PREVIEW_TEST_READY_TO_CLOSE")
        let predicate = NSPredicate(format: "exists == false")
        XCTAssertEqual(XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: predicate, object: app.buttons["Next thread"].firstMatch)], timeout: 90), .completed)
        XCTAssertTrue(row("November payout", in: app).waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["Back"].firstMatch.exists)
        capture("cover-inbox-after-preview")
    }

    @MainActor func testUnfoldedRotationRetainsReader() {
        let app = launch("light")
        open("November payout", in: app)
        assertReader("November payout", app: app, split: true, name: "landscape-before-rotation")
        XCUIDevice.shared.orientation = .landscapeLeft
        XCTAssertTrue(app.buttons["Mailboxes"].firstMatch.waitForExistence(timeout: 12), app.debugDescription)
        assertReader("November payout", app: app, split: true, name: "portrait-retained")
        XCUIDevice.shared.orientation = .portrait
        XCTAssertTrue(app.buttons["Next thread"].firstMatch.waitForExistence(timeout: 12), app.debugDescription)
        assertReader("November payout", app: app, split: true, name: "landscape-return-retained")
    }

    @MainActor func testOrdinaryPhoneInboxAndMailboxBack() {
        let app = launch()
        open("November payout", in: app)
        XCTAssertTrue(app.webViews.firstMatch.waitForExistence(timeout: 10))
        assertReader("November payout", app: app, split: false, name: "ordinary-phone-inbox-reader")
        let back = app.buttons["Back"].firstMatch
        XCTAssertTrue(back.waitForExistence(timeout: 5))
        back.tap()
        XCTAssertTrue(row("November payout", in: app).waitForExistence(timeout: 10))
        app.buttons["Mailboxes"].firstMatch.tap()
        let all = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "All inboxes")).firstMatch
        XCTAssertTrue(all.waitForExistence(timeout: 10))
        all.tap()
        open("November payout", in: app)
        assertReader("November payout", app: app, split: false, name: "ordinary-phone-mailbox-reader")
        capture("ordinary-phone-named-mailbox")
        let mailboxBack = app.buttons["BackButton"].firstMatch
        XCTAssertTrue(mailboxBack.waitForExistence(timeout: 5))
        mailboxBack.tap()
        XCTAssertTrue(row("November payout", in: app).waitForExistence(timeout: 10))
    }

    @MainActor func testFoldAndUnfoldOtherAccount() {
        let app = launch()
        let subject = "Nimbra moodboard"
        let item = row(subject, in: app)
        if !item.isHittable { app.scrollViews.firstMatch.swipeUp(velocity: .slow) }
        open(subject, in: app)
        let back = app.buttons["Back"].firstMatch
        XCTAssertTrue(back.waitForExistence(timeout: 10), app.debugDescription)
        assertReader(subject, app: app, split: false, name: "personal-cover-selected")
        print("PERSONAL_TEST_READY_TO_UNFOLD")
        XCTAssertTrue(app.buttons["Next thread"].firstMatch.waitForExistence(timeout: 90), app.debugDescription)
        assertReader(subject, app: app, split: true, name: "personal-landscape-retained")
        print("PERSONAL_TEST_READY_TO_CLOSE")
        XCTAssertTrue(back.waitForExistence(timeout: 90), app.debugDescription)
        assertReader(subject, app: app, split: false, name: "personal-cover-retained")
    }

    @MainActor func testIPadRotationPreservesReader() {
        let app = launch("light")
        XCUIDevice.shared.orientation = .landscapeLeft
        open("November payout", in: app)
        assertReader("November payout", app: app, split: true, name: "ipad-landscape-selected")
        XCUIDevice.shared.orientation = .portrait
        XCTAssertTrue(app.buttons["Mailboxes"].firstMatch.waitForExistence(timeout: 12), app.debugDescription)
        assertReader("November payout", app: app, split: true, name: "ipad-portrait-retained")
        XCUIDevice.shared.orientation = .landscapeLeft
        XCTAssertTrue(app.buttons["Show sidebar"].firstMatch.waitForExistence(timeout: 12) || app.buttons["Hide sidebar"].firstMatch.exists, app.debugDescription)
        assertReader("November payout", app: app, split: true, name: "ipad-landscape-return")
    }
}

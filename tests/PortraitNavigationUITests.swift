import XCTest

nonisolated final class PortraitNavigationUITests: XCTestCase {
    override func setUpWithError() throws { continueAfterFailure = false }

    @MainActor private func launch(_ theme: String = "dark", orientation: UIDeviceOrientation = .landscapeLeft, textSize: String? = nil, spaces: Bool = false) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-SignedIn", "YES", "-Appearance", theme, "-AppleLanguages", "(en)"]
        if let textSize { app.launchArguments += ["-UIPreferredContentSizeCategoryName", textSize] }
        app.launchArguments += ["-SampleSpaces", spaces ? "YES" : "NO"]
        XCUIDevice.shared.orientation = orientation
        app.launch()
        return app
    }

    @MainActor private func row(_ subject: String, in app: XCUIApplication) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", subject)).firstMatch
    }

    @MainActor private func open(_ subject: String, in app: XCUIApplication) {
        let item = row(subject, in: app)
        XCTAssertTrue(item.waitForExistence(timeout: 15), app.debugDescription)
        if !item.isHittable { app.scrollViews.firstMatch.swipeUp() }
        XCTAssertTrue(item.isHittable)
        item.tap()
    }

    @MainActor private func capture(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    @MainActor private func tabs(_ app: XCUIApplication) -> [XCUIElement] {
        ["Inbox", "Mailboxes", "Compose"].map { app.tabBars.buttons[$0].firstMatch }
    }

    @MainActor private func assertMailbox(_ app: XCUIApplication, name: String) -> (CGRect, CGRect, CGRect, CGRect) {
        let buttons = tabs(app)
        XCTAssertFalse(app.tabBars.buttons["Sidebar"].firstMatch.exists)
        let account = app.buttons["Accounts"].firstMatch
        let search = app.buttons["Search"].firstMatch
        let more = app.buttons["More"].firstMatch
        XCTAssertTrue(account.waitForExistence(timeout: 15), app.debugDescription)
        for element in buttons + [account, search, more] {
            XCTAssertTrue(element.exists && element.isHittable, element.debugDescription)
        }
        let nav = buttons.map(\.frame).reduce(CGRect.null) { $0.union($1) }
        XCTAssertEqual(nav.midX, app.frame.midX, accuracy: 3)
        XCTAssertFalse(app.buttons["Hide list"].exists)
        XCTAssertFalse(app.buttons["Done"].exists)
        capture(name)
        print("MAILBOX \(name) tabs=\(nav) account=\(account.frame) search=\(search.frame) more=\(more.frame)")
        return (account.frame, search.frame, more.frame, nav)
    }

    @MainActor private func assertReader(_ app: XCUIApplication, subject: String, name: String, header: (CGRect, CGRect, CGRect, CGRect)? = nil) {
        let back = app.buttons["Back"].firstMatch
        let star = app.buttons["Star"].firstMatch
        let more = app.buttons["More"].firstMatch
        let title = app.staticTexts.matching(identifier: subject).firstMatch
        let actions = ["Done", "Snooze", "Move to trash", "Reply", "Forward"].map { app.buttons[$0].firstMatch }
        XCTAssertTrue(back.waitForExistence(timeout: 15), app.debugDescription)
        XCTAssertTrue(title.waitForExistence(timeout: 10) && title.isHittable, app.debugDescription)
        XCTAssertTrue(actions[0].waitForExistence(timeout: 10), app.debugDescription)
        for element in actions + [back, star, more] {
            XCTAssertTrue(element.exists && element.isHittable, element.debugDescription)
        }
        XCTAssertFalse(row(subject, in: app).isHittable, "The mailbox list is no longer on screen.")
        XCTAssertFalse(app.buttons["Hide list"].exists)
        XCTAssertFalse(app.buttons["Search"].isHittable)
        XCTAssertFalse(app.buttons["Accounts"].isHittable)
        XCTAssertFalse(app.tabBars.buttons["Mailboxes"].firstMatch.isHittable)
        let bar = actions.map(\.frame).reduce(CGRect.null) { $0.union($1) }
        XCTAssertEqual(bar.midX, app.frame.midX, accuracy: 3)
        XCTAssertEqual(bar.height, 54, accuracy: 1)
        if let header {
            XCTAssertEqual(back.frame.midX, header.0.midX, accuracy: 1)
            XCTAssertEqual(back.frame.midY, header.0.midY, accuracy: 1)
            XCTAssertEqual(star.frame.midX, header.1.midX, accuracy: 1)
            XCTAssertEqual(star.frame.midY, header.1.midY, accuracy: 1)
            XCTAssertEqual(more.frame.midX, header.2.midX, accuracy: 1)
            XCTAssertEqual(more.frame.midY, header.2.midY, accuracy: 1)
            XCTAssertEqual(bar.midY, header.3.midY, accuracy: 1)
            XCTAssertEqual(bar.height, header.3.height, accuracy: 1)
        }
        Thread.sleep(forTimeInterval: 0.5)
        capture(name)
        print("READER \(name) actions=\(bar) back=\(back.frame) star=\(star.frame) more=\(more.frame)")
    }

    @MainActor private func verifyInboxAndReader(_ theme: String) {
        let app = launch(theme)
        XCTAssertTrue(row("November payout", in: app).waitForExistence(timeout: 15))
        XCTAssertEqual(app.frame.width, 669, accuracy: 1)
        XCTAssertGreaterThan(row("November payout", in: app).frame.width, 600)
        let header = assertMailbox(app, name: "mailbox-\(theme)")
        open("November payout", in: app)
        XCTAssertTrue(app.webViews.firstMatch.waitForExistence(timeout: 10))
        assertReader(app, subject: "November payout", name: "reader-\(theme)", header: header)
        app.buttons["Back"].tap()
        XCTAssertTrue(row("November payout", in: app).waitForExistence(timeout: 10))
        _ = assertMailbox(app, name: "mailbox-return-\(theme)")
    }

    @MainActor func testPortraitInboxAndReaderDark() { verifyInboxAndReader("dark") }
    @MainActor func testPortraitInboxAndReaderLight() { verifyInboxAndReader("light") }

    @MainActor private func showSidebar(_ app: XCUIApplication) {
        let sidebar = app.tabBars.buttons["Mailboxes"].firstMatch
        XCTAssertTrue(sidebar.waitForExistence(timeout: 10))
        sidebar.tap()
        XCTAssertTrue(app.staticTexts["Mailboxes"].firstMatch.waitForExistence(timeout: 10), app.debugDescription)
        XCTAssertTrue(app.buttons["Hide sidebar"].firstMatch.exists)
    }

    @MainActor func testSidebarMailboxAndReaderBack() {
        let app = launch("light")
        XCTAssertTrue(row("November payout", in: app).waitForExistence(timeout: 15))
        showSidebar(app)
        capture("sidebar-overlay-light")
        let all = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "All inboxes")).firstMatch
        XCTAssertTrue(all.waitForExistence(timeout: 10), app.debugDescription)
        all.tap()
        XCTAssertTrue(row("November payout", in: app).waitForExistence(timeout: 15), app.debugDescription)
        XCTAssertTrue(app.staticTexts["All inboxes"].firstMatch.waitForExistence(timeout: 10))
        XCTAssertGreaterThan(row("November payout", in: app).frame.width, 600)
        let header = assertMailbox(app, name: "named-mailbox")
        open("November payout", in: app)
        assertReader(app, subject: "November payout", name: "named-reader", header: header)
        app.buttons["Back"].tap()
        XCTAssertTrue(app.staticTexts["All inboxes"].firstMatch.waitForExistence(timeout: 10))
        _ = assertMailbox(app, name: "named-mailbox-return")
        showSidebar(app)
        app.buttons["Starred"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Starred"].firstMatch.waitForExistence(timeout: 10))
        capture("starred-mailbox")
        app.tabBars.buttons["Inbox"].tap()
        XCTAssertTrue(row("November payout", in: app).waitForExistence(timeout: 15))
        _ = assertMailbox(app, name: "back-to-inbox-tab")
    }

    @MainActor func testSidebarDismissAndAccount() {
        let app = launch()
        XCTAssertTrue(row("November payout", in: app).waitForExistence(timeout: 15))
        showSidebar(app)
        capture("sidebar-overlay-dark")
        let sidebarButtons = app.buttons.matching(identifier: "Hide sidebar").allElementsBoundByIndex
        print("Sidebar dismissal buttons: \(sidebarButtons.map { $0.frame })")
        let hideButton = try! XCTUnwrap(sidebarButtons.first(where: { $0.frame.width < 100 }))
        hideButton.tap()
        XCTAssertEqual(XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: app.staticTexts["Mailboxes"].firstMatch)], timeout: 5), .completed)
        showSidebar(app)
        let personal = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", "Personal")).firstMatch
        XCTAssertTrue(personal.waitForExistence(timeout: 10))
        personal.tap()
        XCTAssertTrue(row("Nimbra moodboard", in: app).waitForExistence(timeout: 15), app.debugDescription)
        XCTAssertFalse(row("November payout", in: app).exists)
        _ = assertMailbox(app, name: "personal-inbox")
        app.buttons["Accounts"].firstMatch.tap()
        capture("account-menu")
        XCTAssertTrue(app.buttons["Settings"].firstMatch.waitForExistence(timeout: 5))
    }

    @MainActor func testComposeSearchAndSnooze() {
        let app = launch()
        XCTAssertTrue(row("November payout", in: app).waitForExistence(timeout: 15))
        app.tabBars.buttons["Compose"].tap()
        XCTAssertTrue(app.buttons["Send"].firstMatch.waitForExistence(timeout: 10), app.debugDescription)
        capture("compose")
        app.terminate()
        let searchApp = launch()
        XCTAssertTrue(searchApp.buttons["Search"].firstMatch.waitForExistence(timeout: 10))
        searchApp.buttons["Search"].firstMatch.tap()
        XCTAssertTrue(searchApp.searchFields["Search mail"].firstMatch.waitForExistence(timeout: 10), searchApp.debugDescription)
        capture("search")
        searchApp.terminate()
        let readerApp = launch()
        open("November payout", in: readerApp)
        assertReader(readerApp, subject: "November payout", name: "reader-before-snooze")
        readerApp.buttons["Snooze"].tap()
        XCTAssertTrue(readerApp.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Snooze until")).firstMatch.waitForExistence(timeout: 10), readerApp.debugDescription)
        capture("snooze")
    }

    @MainActor func testComposeReturnsToTheSameMailboxInBothThemes() {
        for theme in ["dark", "light"] {
            let app = launch(theme)
            XCTAssertTrue(row("November payout", in: app).waitForExistence(timeout: 15))
            capture("compose-inbox-before-\(theme)")
            for attempt in 1...2 {
                app.tabBars.buttons["Compose"].tap()
                XCTAssertTrue(app.buttons["Send"].firstMatch.waitForExistence(timeout: 10))
                capture("compose-\(theme)-\(attempt)")
                app.buttons["Close"].firstMatch.tap()
                XCTAssertTrue(row("November payout", in: app).waitForExistence(timeout: 10))
                XCTAssertTrue(app.tabBars.buttons["Inbox"].isSelected)
            }
            showSidebar(app)
            app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "All inboxes")).firstMatch.tap()
            XCTAssertTrue(app.staticTexts["All inboxes"].firstMatch.waitForExistence(timeout: 10))
            app.tabBars.buttons["Compose"].tap()
            XCTAssertTrue(app.buttons["Send"].firstMatch.waitForExistence(timeout: 10))
            app.buttons["Close"].firstMatch.tap()
            XCTAssertTrue(app.staticTexts["All inboxes"].firstMatch.waitForExistence(timeout: 10))
            XCTAssertTrue(row("November payout", in: app).waitForExistence(timeout: 10))
            capture("compose-mailbox-return-\(theme)")
            app.terminate()
        }
    }

    @MainActor func testSpacesAndRootSearchFromPortraitSidebar() {
        let app = launch(spaces: true)
        XCTAssertTrue(row("November payout", in: app).waitForExistence(timeout: 20), app.debugDescription)
        XCTAssertFalse(row("Nimbra moodboard", in: app).exists)
        showSidebar(app)
        capture("work-space-sidebar")
        let sidebarSearch = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", "Search mail")).firstMatch
        XCTAssertTrue(sidebarSearch.waitForExistence(timeout: 8), app.debugDescription)
        sidebarSearch.tap()
        XCTAssertTrue(app.searchFields["Search mail"].firstMatch.waitForExistence(timeout: 10), app.debugDescription)
        capture("space-sidebar-search")
        app.buttons["Close"].firstMatch.tap()
        if !app.staticTexts["Mailboxes"].firstMatch.exists { showSidebar(app) }
        let side = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Side project")).firstMatch
        XCTAssertTrue(side.waitForExistence(timeout: 10), app.debugDescription)
        side.tap()
        XCTAssertEqual(XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: row("November payout", in: app))], timeout: 15), .completed)
        capture("space-side-inbox")
        if !app.staticTexts["Mailboxes"].firstMatch.exists { showSidebar(app) }
        let work = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Work")).allElementsBoundByIndex.last!
        XCTAssertTrue(work.isHittable, app.debugDescription)
        work.tap()
        XCTAssertTrue(row("November payout", in: app).waitForExistence(timeout: 20), app.debugDescription)
        XCTAssertFalse(row("Nimbra moodboard", in: app).exists)
        capture("space-work-restored")
    }

    @MainActor func testPortraitRotationRetainsReader() {
        let app = launch("light")
        open("November payout", in: app)
        assertReader(app, subject: "November payout", name: "portrait-before-rotation")
        XCUIDevice.shared.orientation = .portrait
        XCTAssertTrue(app.buttons["Next thread"].firstMatch.waitForExistence(timeout: 12), app.debugDescription)
        let item = row("November payout", in: app)
        XCTAssertTrue(item.waitForExistence(timeout: 10) && item.isSelected)
        XCTAssertTrue(app.staticTexts.matching(identifier: "November payout").allElementsBoundByIndex.contains { $0.frame.minX > 300 })
        capture("landscape-retained")
        open("Component audit", in: app)
        XCUIDevice.shared.orientation = .landscapeLeft
        assertReader(app, subject: "Component audit", name: "portrait-retained")
    }

    @MainActor func testNamedMailboxRotationRetainsReader() {
        let app = launch("light")
        XCTAssertTrue(row("November payout", in: app).waitForExistence(timeout: 15))
        showSidebar(app)
        let all = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "All inboxes")).firstMatch
        XCTAssertTrue(all.waitForExistence(timeout: 10))
        all.tap()
        XCTAssertTrue(app.staticTexts["All inboxes"].firstMatch.waitForExistence(timeout: 10))
        open("November payout", in: app)
        assertReader(app, subject: "November payout", name: "named-before-rotation")
        XCUIDevice.shared.orientation = .portrait
        XCTAssertTrue(app.staticTexts["November payout"].firstMatch.waitForExistence(timeout: 12))
        capture("named-landscape-retained")
        XCUIDevice.shared.orientation = .landscapeLeft
        assertReader(app, subject: "November payout", name: "named-portrait-retained")
        app.buttons["Back"].tap()
        XCTAssertTrue(app.staticTexts["All inboxes"].firstMatch.waitForExistence(timeout: 10))
        XCTAssertTrue(row("November payout", in: app).waitForExistence(timeout: 10))
        capture("named-mailbox-after-rotation")
    }

    @MainActor func testFoldedCoverRoundTrip() {
        let app = launch()
        open("November payout", in: app)
        assertReader(app, subject: "November payout", name: "portrait-before-fold")
        print("PORTRAIT_FOLD_READY_TO_CLOSE")
        let closeDeadline = Date().addingTimeInterval(90)
        while app.frame.width >= 600 && Date() < closeDeadline { Thread.sleep(forTimeInterval: 0.4) }
        XCTAssertLessThan(app.frame.width, 600)
        XCTAssertTrue(app.staticTexts["November payout"].firstMatch.waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["Back"].firstMatch.isHittable)
        capture("cover-retained")
        print("PORTRAIT_FOLD_READY_TO_OPEN")
        let openDeadline = Date().addingTimeInterval(90)
        while app.frame.width < 600 && Date() < openDeadline { Thread.sleep(forTimeInterval: 0.4) }
        XCTAssertGreaterThanOrEqual(app.frame.width, 600)
        XCUIDevice.shared.orientation = .landscapeLeft
        assertReader(app, subject: "November payout", name: "portrait-after-unfold")
    }

    @MainActor func testPortraitLargestText() {
        let app = launch("light", textSize: "UICTContentSizeCategoryAccessibilityXXXL")
        XCTAssertTrue(app.buttons["Accounts"].firstMatch.waitForExistence(timeout: 15))
        let categories = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Primary")).firstMatch
        XCTAssertTrue(categories.waitForExistence(timeout: 10))
        XCTAssertGreaterThan(categories.frame.minY, app.buttons["Accounts"].firstMatch.frame.maxY)
        _ = assertMailbox(app, name: "portrait-largest-text")
    }

    @MainActor func testPhoneRegression() {
        let app = launch("dark", orientation: .portrait)
        XCTAssertTrue(app.tabBars.buttons["Mailboxes"].firstMatch.waitForExistence(timeout: 15))
        XCTAssertFalse(app.tabBars.buttons["Sidebar"].firstMatch.exists)
        open("November payout", in: app)
        let done = app.buttons["Done"].firstMatch
        XCTAssertTrue(done.waitForExistence(timeout: 10))
        XCTAssertEqual(done.frame.height, 48, accuracy: 1)
        capture("ordinary-phone-reader")
        app.buttons["Back"].tap()
        XCTAssertTrue(row("November payout", in: app).waitForExistence(timeout: 10))
    }

    @MainActor func testIPadSplitRegression() {
        let app = launch("light", orientation: .portrait)
        XCTAssertTrue(app.tabBars.buttons["Mailboxes"].firstMatch.waitForExistence(timeout: 15))
        XCTAssertFalse(app.tabBars.buttons["Sidebar"].firstMatch.exists)
        open("November payout", in: app)
        let row = row("November payout", in: app)
        XCTAssertTrue(row.isSelected)
        XCTAssertLessThan(row.frame.width, 320)
        XCTAssertTrue(app.buttons["Hide list"].firstMatch.exists)
        capture("ipad-split-reader")
    }
}

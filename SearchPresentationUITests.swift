import XCTest

nonisolated final class SearchPresentationUITests: XCTestCase {
    @MainActor func testEmptyCategoryDark() { verifyEmptyCategory(appearance: "dark") }
    @MainActor func testEmptyCategoryLight() { verifyEmptyCategory(appearance: "light") }

    @MainActor func testEmptyAllInboxes() {
        let app = launch(appearance: "dark", empty: true)
        choose("All inboxes", in: app)
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "All inboxes")).firstMatch.waitForExistence(timeout: 6))
        Thread.sleep(forTimeInterval: 2)
        verifySearch(from: app, name: "all-inboxes-zero")
    }

    @MainActor func testPopulatedInboxAndSent() {
        let app = launch(appearance: "light")
        XCTAssertTrue(rowContaining("November payout", in: app).waitForExistence(timeout: 15))
        verifySearch(from: app, name: "populated-inbox", query: "payout")
        choose("Sent", in: app)
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Sent")).firstMatch.waitForExistence(timeout: 10))
        verifySearch(from: app, name: "sent")
    }

    @MainActor func testIPadRegularSearch() {
        let app = launch(appearance: "light", empty: true, orientation: .landscapeLeft)
        choose("All inboxes", in: app)
        Thread.sleep(forTimeInterval: 2)
        verifySearch(from: app, name: "ipad-all-inboxes-zero")
        choose("Sent", in: app)
        verifySearch(from: app, name: "ipad-sent")
    }

    @MainActor func testCompactInboxAndSent() {
        let app = launch(appearance: "light")
        let search = app.buttons["Search"].firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 15), app.debugDescription)
        search.tap()
        assertPresented(in: app, name: "compact-inbox-search")
        closeSearch(in: app)
        let mailboxes = app.buttons["Mailboxes"].firstMatch
        XCTAssertTrue(mailboxes.waitForExistence(timeout: 10))
        mailboxes.tap()
        choose("Sent", in: app, opensSidebar: false)
        XCTAssertTrue(search.waitForExistence(timeout: 10), app.debugDescription)
        search.tap()
        assertPresented(in: app, name: "compact-sent-search")
        closeSearch(in: app)
    }

    @MainActor func testCompactSentSearch() {
        let app = launch(appearance: "dark")
        let mailboxes = app.buttons["Mailboxes"].firstMatch
        XCTAssertTrue(mailboxes.waitForExistence(timeout: 10))
        mailboxes.tap()
        choose("Sent", in: app, opensSidebar: false)
        let search = app.buttons["Search"].firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 10), app.debugDescription)
        search.tap()
        assertPresented(in: app, name: "compact-sent-search")
        closeSearch(in: app)
        search.tap()
        assertPresented(in: app, name: "compact-sent-search-reopened")
        closeSearch(in: app)
    }

    @MainActor func testUnfoldedPortraitSearch() {
        let app = launch(appearance: "dark", orientation: .landscapeLeft)
        let search = app.buttons["Search"].firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 15), app.debugDescription)
        search.tap()
        assertPresented(in: app, name: "portrait-inbox-search")
        closeSearch(in: app)
    }

    @MainActor private func verifyEmptyCategory(appearance: String) {
        let app = launch(appearance: appearance)
        choose("Social", in: app)
        Thread.sleep(forTimeInterval: 2)
        XCTAssertFalse(rowContaining("November payout", in: app).isHittable)
        let sidebar = openSidebar(in: app)
        capture("\(appearance)-empty-sidebar", app)
        sidebar.tap()
        let field = app.searchFields["Search mail"].firstMatch
        let appeared = field.waitForExistence(timeout: 5)
        capture("\(appearance)-empty-search-tapped", app)
        XCTAssertTrue(appeared, "Search did not present while still in landscape")
        // The Duo simulator's orientation requests map to its actual unfolded display poses.
        XCUIDevice.shared.orientation = .landscapeLeft
        let afterRotation = field.waitForExistence(timeout: 10)
        capture("\(appearance)-search-after-rotation", app)
        XCTAssertTrue(afterRotation, "Search should remain visible after rotation")
        if appeared && afterRotation {
            XCUIDevice.shared.orientation = .portrait
            XCTAssertTrue(field.waitForExistence(timeout: 10))
            capture("\(appearance)-search-back-landscape", app)
            closeSearch(in: app)
            verifySearch(from: app, name: "\(appearance)-reopened")
        }
    }

    @MainActor private func launch(appearance: String, empty: Bool = false, orientation: UIDeviceOrientation = .portrait) -> XCUIApplication {
        let app = XCUIApplication()
        XCUIDevice.shared.orientation = orientation
        app.launchArguments = ["-SignedIn", "YES", "-Appearance", appearance, "-AppleLanguages", "(en)", "-EmptySampleInbox", empty ? "YES" : "NO"]
        app.launch()
        XCTAssertTrue(app.buttons["Compose"].firstMatch.waitForExistence(timeout: 20), app.debugDescription)
        return app
    }

    @MainActor private func rowContaining(_ text: String, in app: XCUIApplication) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", text)).firstMatch
    }

    @MainActor private func openSidebar(in app: XCUIApplication) -> XCUIElement {
        let search = app.buttons["Search mail"].firstMatch
        if !search.exists || !search.isHittable {
            let show = app.buttons["Show sidebar"].firstMatch
            XCTAssertTrue(show.waitForExistence(timeout: 10), app.debugDescription)
            show.tap()
        }
        XCTAssertTrue(search.waitForExistence(timeout: 10), app.debugDescription)
        XCTAssertTrue(search.isHittable)
        return search
    }

    @MainActor private func choose(_ title: String, in app: XCUIApplication, opensSidebar: Bool = true) {
        if opensSidebar { _ = openSidebar(in: app) }
        let predicate = NSPredicate(format: "label == %@ OR label BEGINSWITH %@", title, title + ",")
        let row = app.buttons.matching(predicate).firstMatch
        for _ in 0..<8 {
            if row.exists && row.isHittable { row.tap(); return }
            let containing = app.scrollViews.containing(predicate).firstMatch
            let scroll = containing.exists ? containing : app.scrollViews.firstMatch
            if !scroll.exists { break }
            if row.exists && row.frame.midY < scroll.frame.midY { scroll.swipeDown(velocity: .slow) }
            else { scroll.swipeUp(velocity: .slow) }
        }
        XCTFail("Could not select \(title)\n\(app.debugDescription)")
    }

    @MainActor private func assertPresented(in app: XCUIApplication, name: String) {
        let field = app.searchFields["Search mail"].firstMatch
        let appeared = field.waitForExistence(timeout: 5)
        capture(name, app)
        XCTAssertTrue(appeared, "Search did not present: \(name)")
    }

    @MainActor private func closeSearch(in app: XCUIApplication) {
        let field = app.searchFields["Search mail"].firstMatch
        let hasQuery = (field.value as? String).map { !$0.isEmpty && $0 != field.placeholderValue } ?? false
        let close = app.buttons["Close"].firstMatch
        XCTAssertTrue(close.waitForExistence(timeout: 8), app.debugDescription)
        close.tap()
        if hasQuery, !field.waitForNonExistence(timeout: 2) {
            // UIKit's first close ends editing and clears the search. The sheet then has its own Close.
            let remainingQuery = field.value as? String ?? ""
            XCTAssertTrue(remainingQuery.isEmpty || remainingQuery == field.placeholderValue)
            XCTAssertTrue(close.waitForExistence(timeout: 8), app.debugDescription)
            close.tap()
        }
        XCTAssertTrue(field.waitForNonExistence(timeout: 8))
    }

    @MainActor private func verifySearch(from app: XCUIApplication, name: String, query: String? = nil) {
        let button = openSidebar(in: app)
        capture("\(name)-sidebar", app)
        button.tap()
        assertPresented(in: app, name: "\(name)-search")
        let field = app.searchFields["Search mail"].firstMatch
        guard field.exists else { return }
        if let query {
            field.tap()
            field.typeText(query)
            let results = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", "November payout"))
            XCTAssertTrue(app.staticTexts["CONVERSATIONS"].waitForExistence(timeout: 10), app.debugDescription)
            XCTAssertTrue(results.allElementsBoundByIndex.contains { $0.isHittable }, app.debugDescription)
            capture("\(name)-results", app)
        }
        closeSearch(in: app)
    }

    @MainActor private func capture(_ name: String, _ app: XCUIApplication) {
        let shot = XCUIScreen.main.screenshot()
        print("SEARCH EVIDENCE \(name) size=\(shot.image.size) presented=\(app.searchFields["Search mail"].firstMatch.exists)")
        let attachment = XCTAttachment(screenshot: shot)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}

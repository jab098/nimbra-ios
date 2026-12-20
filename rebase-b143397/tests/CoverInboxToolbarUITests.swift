import XCTest

nonisolated final class CoverInboxToolbarUITests: XCTestCase {
    @MainActor func testCoverEmptyDark() { checkEmpty(appearance: "dark") }
    @MainActor func testCoverEmptyLight() { checkEmpty(appearance: "light") }
    @MainActor func testCoverPopulatedDark() { checkPopulated(appearance: "dark") }
    @MainActor func testCoverPopulatedLight() { checkPopulated(appearance: "light") }

    @MainActor private func checkEmpty(appearance: String) {
        let app = launch(appearance: appearance, empty: true)
        XCTAssertEqual(app.frame.width, 466, accuracy: 1)
        Thread.sleep(forTimeInterval: 2)
        XCTAssertFalse(row("November payout", in: app).exists)
        capture("\(appearance)-inbox-zero", app)
        guard verifySideActions(in: app) else { return }
        XCTAssertFalse(app.buttons["Accounts"].exists)
        openSearch(in: app, name: "\(appearance)-zero-search")
        let field = app.searchFields["Search mail"].firstMatch
        guard field.exists else { return }
        field.tap()
        field.typeText("launch")
        XCTAssertTrue(app.staticTexts["CONVERSATIONS"].waitForExistence(timeout: 10), app.debugDescription)
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", "Q4 launch plan")).allElementsBoundByIndex.contains { $0.isHittable })
        capture("\(appearance)-zero-search-results", app)
        closeSearch(in: app)
        XCTAssertTrue(verifySideActions(in: app))
        app.buttons["More"].firstMatch.tap()
        XCTAssertTrue(app.buttons["Mark all as read"].firstMatch.waitForExistence(timeout: 8))
        XCTAssertFalse(app.buttons["Select"].firstMatch.exists)
        capture("\(appearance)-zero-more", app)
    }

    @MainActor private func checkPopulated(appearance: String) {
        let app = launch(appearance: appearance)
        XCTAssertEqual(app.frame.width, 466, accuracy: 1)
        XCTAssertTrue(row("November payout", in: app).waitForExistence(timeout: 10), app.debugDescription)
        Thread.sleep(forTimeInterval: 1)
        capture("\(appearance)-inbox-populated", app)
        guard verifySideActions(in: app) else { return }
        XCTAssertTrue(app.buttons["Accounts"].firstMatch.exists)
        openSearch(in: app, name: "\(appearance)-inbox-search")
        closeSearch(in: app)
        app.buttons["More"].firstMatch.tap()
        let select = app.buttons["Select"].firstMatch
        XCTAssertTrue(select.waitForExistence(timeout: 8), app.debugDescription)
        XCTAssertTrue(app.buttons["Mark all as read"].firstMatch.exists || app.staticTexts["Mark all as read"].firstMatch.exists)
        capture("\(appearance)-inbox-more", app)
        select.tap()
        XCTAssertTrue(app.buttons["Select all"].firstMatch.waitForExistence(timeout: 8), app.debugDescription)
        XCTAssertFalse(app.buttons["Search"].firstMatch.isHittable)
        capture("\(appearance)-inbox-selection", app)
        // The cover's custom header Cancel is checked by direct input in Device Hub.
    }

    @MainActor func testCoverReaderAndSent() {
        let app = launch(appearance: "dark")
        XCTAssertEqual(app.frame.width, 466, accuracy: 1)
        let mail = row("November payout", in: app)
        XCTAssertTrue(mail.waitForExistence(timeout: 10))
        capture("cover-inbox-before-reader", app)
        mail.tap()
        let back = app.buttons["Back"].firstMatch
        let star = app.buttons["Star"].firstMatch
        XCTAssertTrue(back.waitForExistence(timeout: 10), app.debugDescription)
        XCTAssertTrue(star.waitForExistence(timeout: 10), app.debugDescription)
        XCTAssertGreaterThan(star.frame.midX, app.frame.width * 0.85)
        XCTAssertFalse(app.buttons["Search"].firstMatch.isHittable)
        capture("cover-reader", app)
        back.tap()
        XCTAssertTrue(mail.waitForExistence(timeout: 10))
        capture("cover-inbox-after-reader", app)
        _ = verifySideActions(in: app)
        let mailboxes = app.buttons["Mailboxes"].firstMatch
        XCTAssertTrue(mailboxes.waitForExistence(timeout: 8))
        mailboxes.tap()
        capture("cover-mailboxes", app)
        choose("Sent", in: app)
        XCTAssertTrue(row("Q4 launch plan", in: app).waitForExistence(timeout: 8), app.debugDescription)
        capture("cover-sent-reference", app)
        guard verifySideActions(in: app) else { return }
        openSearch(in: app, name: "cover-sent-search")
        closeSearch(in: app)
    }

    @MainActor func testCoverLargestLayout() {
        for empty in [true, false] {
            let app = launch(appearance: "light", empty: empty)
            Thread.sleep(forTimeInterval: 2)
            let name = empty ? "largest-zero" : "largest-populated"
            XCTAssertTrue(verifySideActions(in: app))
            capture(name, app)
            openSearch(in: app, name: "\(name)-search")
            closeSearch(in: app)
            app.buttons["More"].firstMatch.tap()
            XCTAssertTrue(app.buttons["Mark all as read"].firstMatch.waitForExistence(timeout: 8))
            XCTAssertEqual(app.buttons["Select"].firstMatch.exists, !empty)
            capture("\(name)-more", app)
            app.terminate()
        }
    }

    @MainActor func testCoverReduceMotion() {
        let settings = XCUIApplication(bundleIdentifier: "com.apple.Preferences")
        settings.activate()
        let reduce = settings.switches["Reduce Motion"].firstMatch
        if !reduce.exists {
            let accessibility = settings.staticTexts["Accessibility"].firstMatch
            XCTAssertTrue(accessibility.waitForExistence(timeout: 10))
            accessibility.tap()
            let motion = settings.staticTexts["Motion"].firstMatch
            XCTAssertTrue(motion.waitForExistence(timeout: 5))
            motion.tap()
        }
        XCTAssertTrue(reduce.waitForExistence(timeout: 5))
        let wasEnabled = reduce.value as? String == "1"
        if !wasEnabled {
            reduce.tap()
            if reduce.value as? String != "1" {
                reduce.coordinate(withNormalizedOffset: CGVector(dx: 0.94, dy: 0.5)).tap()
            }
        }
        defer {
            settings.activate()
            if !wasEnabled, reduce.waitForExistence(timeout: 5), reduce.value as? String == "1" {
                reduce.tap()
                if reduce.value as? String == "1" { reduce.coordinate(withNormalizedOffset: CGVector(dx: 0.94, dy: 0.5)).tap() }
            }
        }
        XCTAssertEqual(XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", "1"), object: reduce)], timeout: 5), .completed)
        testCoverReaderAndSent()
    }

    @MainActor func testOrdinaryPhone() {
        for empty in [false, true] {
            let app = launch(appearance: "light", empty: empty)
            XCTAssertLessThan(app.frame.width, 440)
            let search = app.buttons["Search"].firstMatch
            XCTAssertTrue(search.waitForExistence(timeout: 12), app.debugDescription)
            XCTAssertLessThan(search.frame.midY, 150)
            capture(empty ? "phone-zero" : "phone-inbox", app)
            openSearch(in: app, name: empty ? "phone-zero-search" : "phone-inbox-search")
            closeSearch(in: app)
            app.terminate()
        }
    }

    @MainActor func testIPadSearchCompatibility() {
        let app = launch(appearance: "light", orientation: .portrait)
        let inboxSearch = app.buttons["Search"].firstMatch
        XCTAssertTrue(inboxSearch.waitForExistence(timeout: 12), app.debugDescription)
        XCTAssertLessThan(inboxSearch.frame.midY, 150)
        capture("ipad-portrait-inbox", app)
        openSearch(in: app, name: "ipad-portrait-search")
        closeSearch(in: app)
        XCUIDevice.shared.orientation = .landscapeLeft
        let sidebarSearch = app.buttons["Search mail"].firstMatch
        if !sidebarSearch.waitForExistence(timeout: 5) {
            let show = app.buttons["Show sidebar"].firstMatch
            XCTAssertTrue(show.waitForExistence(timeout: 8), app.debugDescription)
            show.tap()
        }
        XCTAssertTrue(sidebarSearch.waitForExistence(timeout: 8), app.debugDescription)
        capture("ipad-landscape-sidebar", app)
        sidebarSearch.tap()
        XCTAssertTrue(app.searchFields["Search mail"].firstMatch.waitForExistence(timeout: 8), app.debugDescription)
        capture("ipad-landscape-search", app)
        closeSearch(in: app)
    }

    @MainActor func testUnfoldedPortrait() {
        let app = launch(appearance: "light", orientation: .landscapeLeft)
        let search = app.buttons["Search"].firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 12), app.debugDescription)
        XCTAssertLessThan(search.frame.midY, 170)
        capture("unfolded-portrait-inbox", app)
        openSearch(in: app, name: "unfolded-portrait-search")
        closeSearch(in: app)
    }

    @MainActor func testUnfoldedLandscape() {
        let app = launch(appearance: "dark")
        let show = app.buttons["Show sidebar"].firstMatch
        XCTAssertTrue(show.waitForExistence(timeout: 12), app.debugDescription)
        show.tap()
        let search = app.buttons["Search mail"].firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 8))
        capture("unfolded-landscape-sidebar", app)
        search.tap()
        XCTAssertTrue(app.searchFields["Search mail"].firstMatch.waitForExistence(timeout: 8))
        capture("unfolded-landscape-search", app)
        closeSearch(in: app)
    }

    @MainActor func testUnfoldedInboxActionsPortrait() {
        checkUnfoldedInboxActions(orientation: .landscapeLeft)
    }

    @MainActor func testUnfoldedInboxActionsLandscape() {
        checkUnfoldedInboxActions(orientation: .portrait)
    }

    @MainActor func testUnfoldedPortraitLightActions() {
        checkUnfoldedInboxActions(orientation: .landscapeLeft, appearances: ["light"])
    }

    @MainActor func testUnfoldedLandscapeLightActions() {
        checkUnfoldedInboxActions(orientation: .portrait, appearances: ["light"])
    }

    @MainActor private func checkUnfoldedInboxActions(orientation: UIDeviceOrientation, appearances: [String] = ["light", "dark"]) {
        let portrait = orientation == .landscapeLeft
        let posture = portrait ? "portrait" : "landscape"
        for appearance in appearances {
            for empty in [false, true] {
                let app = launch(appearance: appearance, empty: empty, orientation: orientation)
                Thread.sleep(forTimeInterval: 2)
                let name = "unfolded-\(posture)-\(appearance)-\(empty ? "zero" : "populated")"
                let screen = XCUIScreen.main.screenshot().image.size
                XCTAssertGreaterThan(min(screen.width, screen.height), 600, "Duo must be unfolded")
                XCTAssertEqual(screen.height > screen.width, portrait)
                capture(name, app)
                let search = app.buttons["Search"].firstMatch
                let more = app.buttons.matching(identifier: "More").allElementsBoundByIndex.first { $0.frame.midY < 175 }
                let hasSearch = search.waitForExistence(timeout: 4)
                XCTAssertTrue(hasSearch, "\(name): Inbox Search missing")
                XCTAssertNotNil(more, "\(name): Inbox More missing")
                if hasSearch, let more {
                    // At landscape Inbox zero, the Inbox column spans the whole screen.
                    if portrait || !empty { XCTAssertLessThan(search.frame.midX, screen.width * 0.5) }
                    XCTAssertLessThan(search.frame.midX, more.frame.midX)
                    XCTAssertLessThan(search.frame.midY, 175)
                    XCTAssertLessThan(more.frame.midY, 175)
                    // Actual presentation and menu actions below verify the controls can be used.
                    print("INBOX_ACTIONS \(name) search=\(search.frame) more=\(more.frame)")
                    openSearch(in: app, name: "\(name)-search")
                    let field = app.searchFields["Search mail"].firstMatch
                    if field.exists, empty {
                        field.tap()
                        field.typeText("launch")
                        XCTAssertTrue(app.staticTexts["CONVERSATIONS"].waitForExistence(timeout: 10))
                        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", "Q4 launch plan")).firstMatch.exists)
                        capture("\(name)-results", app)
                    }
                    if field.exists { closeSearch(in: app) }
                    more.tap()
                    XCTAssertTrue(app.buttons["Mark all as read"].firstMatch.waitForExistence(timeout: 8))
                    XCTAssertEqual(app.buttons["Select"].firstMatch.exists, !empty)
                    capture("\(name)-more", app)
                }
                app.terminate()
            }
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

    @MainActor private func row(_ text: String, in app: XCUIApplication) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", text)).firstMatch
    }

    @MainActor private func verifySideActions(in app: XCUIApplication) -> Bool {
        let search = app.buttons["Search"].firstMatch
        let more = app.buttons["More"].firstMatch
        guard search.waitForExistence(timeout: 5), more.exists else {
            XCTFail("Search and More must both exist on the cover Inbox")
            return false
        }
        print("SIDE_ACTIONS app=\(app.frame) search=\(search.frame) more=\(more.frame)")
        let onSide = search.frame.midX > app.frame.width * 0.85 && more.frame.midX > app.frame.width * 0.85
        XCTAssertTrue(onSide, "Search and More must be on the native right toolbar")
        XCTAssertEqual(search.frame.midX, more.frame.midX, accuracy: 2)
        XCTAssertLessThan(search.frame.midY, more.frame.midY)
        XCTAssertEqual(app.buttons.matching(identifier: "Search").count, 1)
        // The accessibility tree may contain both a Menu and its label button; placement is what matters.
        return onSide
    }

    @MainActor private func openSearch(in app: XCUIApplication, name: String) {
        let search = app.buttons["Search"].firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 8))
        search.tap()
        XCTAssertTrue(app.searchFields["Search mail"].firstMatch.waitForExistence(timeout: 8), app.debugDescription)
        capture(name, app)
    }

    @MainActor private func closeSearch(in app: XCUIApplication) {
        let field = app.searchFields["Search mail"].firstMatch
        let hasQuery = (field.value as? String).map { !$0.isEmpty && $0 != field.placeholderValue } ?? false
        let close = app.buttons["Close"].firstMatch
        XCTAssertTrue(close.waitForExistence(timeout: 8), app.debugDescription)
        close.tap()
        if hasQuery, !field.waitForNonExistence(timeout: 2) {
            let remaining = field.value as? String ?? ""
            XCTAssertTrue(remaining.isEmpty || remaining == field.placeholderValue)
            close.tap()
        }
        XCTAssertTrue(field.waitForNonExistence(timeout: 8))
    }

    @MainActor private func choose(_ title: String, in app: XCUIApplication) {
        let predicate = NSPredicate(format: "label == %@ OR label BEGINSWITH %@", title, title + ",")
        let item = app.buttons.matching(predicate).firstMatch
        for _ in 0..<7 {
            if item.exists && item.isHittable { item.tap(); return }
            let containing = app.scrollViews.containing(predicate).firstMatch
            let scroll = containing.exists ? containing : app.scrollViews.firstMatch
            guard scroll.exists else { break }
            scroll.swipeUp(velocity: .slow)
        }
        XCTFail("Could not choose \(title)")
    }

    @MainActor private func capture(_ name: String, _ app: XCUIApplication) {
        let shot = XCUIScreen.main.screenshot()
        print("COVER EVIDENCE \(name) size=\(shot.image.size)")
        let attachment = XCTAttachment(screenshot: shot)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}

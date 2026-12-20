import XCTest

nonisolated final class RefreshUITests: XCTestCase {
    @MainActor func testEmptyInbox() { checkRefresh(empty: true, appearance: "light") }
    @MainActor func testEmptyInboxDark() { checkRefresh(empty: true, appearance: "dark") }
    @MainActor func testPopulatedInbox() { checkRefresh(empty: false, appearance: "light") }
    @MainActor func testEmptyInboxRotated() { checkRefresh(empty: true, appearance: "light", orientation: .landscapeLeft) }

    @MainActor private func checkRefresh(empty: Bool, appearance: String, orientation: UIDeviceOrientation = .portrait) {
        XCUIDevice.shared.orientation = orientation
        let app = XCUIApplication()
        app.launchArguments = ["-SignedIn", "YES", "-EmptySampleInbox", empty ? "YES" : "NO",
                               "-Appearance", appearance, "-AppleLanguages", "(en)"]
        app.launch()
        XCTAssertTrue(app.buttons["Compose"].firstMatch.waitForExistence(timeout: 20), app.debugDescription)
        Thread.sleep(forTimeInterval: 2)
        capture("initial", app)

        let surface = app.descendants(matching: .any).matching(identifier: "NimbraRefreshSurface").firstMatch
        let screen = app.frame
        let frame = surface.exists && surface.frame.height > 250 ? surface.frame : screen
        let x = frame.midX
        let y = frame.minY + min(180, frame.height * 0.30)
        let start = app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: x, dy: y))
        let end = start.withOffset(CGVector(dx: 0, dy: min(270, frame.maxY - y - 45)))
        print("REFRESH_TEST empty=\(empty) screen=\(screen) surface=\(frame) start=\(x),\(y) value=\(String(describing: surface.exists ? surface.value : nil))")
        let previous = surface.exists ? (surface.value as? String ?? "0") : "0"
        start.press(forDuration: 0.08, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.1)
        capture("released", app)
        let checked = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in
            surface.exists && (surface.value as? String) != previous
        }, object: nil)
        XCTAssertEqual(XCTWaiter.wait(for: [checked], timeout: 6), .completed, "A downward pull must execute the existing refresh action")
        print("REFRESH_TEST after=\(String(describing: surface.exists ? surface.value : nil))")
        capture("completed", app)
        Thread.sleep(forTimeInterval: 2)
        capture("settled", app)
    }

    @MainActor private func capture(_ label: String, _ app: XCUIApplication) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = label
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}

nonisolated final class RefreshIntegrationUITests: XCTestCase {
    @MainActor func testElementSwipe() {
        let app = launch()
        let surface = app.scrollViews["NimbraRefreshSurface"].firstMatch
        XCTAssertTrue(surface.waitForExistence(timeout: 10))
        print("DUO_SURFACE app=\(app.frame) surface=\(surface.frame) screenshot=\(XCUIScreen.main.screenshot().image.size)")
        surface.swipeDown(velocity: .slow)
        Thread.sleep(forTimeInterval: 2)
        capture("element-swipe", app)
        XCTAssertEqual(surface.value as? String, "1")
    }

    @MainActor func testElementDrag() { elementDrag(orientation: .landscapeLeft) }
    @MainActor func testElementDragLandscape() { elementDrag(orientation: .portrait) }
    @MainActor func testElementDragLandscapeDark() { elementDrag(orientation: .portrait, dark: true) }

    @MainActor private func elementDrag(orientation: UIDeviceOrientation, dark: Bool = false) {
        let app = launch(orientation: orientation, dark: dark)
        let surface = app.scrollViews["NimbraRefreshSurface"].firstMatch
        XCTAssertTrue(surface.waitForExistence(timeout: 10))
        print("DUO_SURFACE app=\(app.frame) surface=\(surface.frame) screenshot=\(XCUIScreen.main.screenshot().image.size)")
        surface.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.23))
            .press(forDuration: 0.15, thenDragTo: surface.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.75)),
                   withVelocity: .slow, thenHoldForDuration: 0.3)
        capture("element-checking", app)
        Thread.sleep(forTimeInterval: 2)
        capture("element-drag", app)
        XCTAssertEqual(surface.value as? String, "1")
    }

    @MainActor func testPortraitCanvasRefreshFromCentreAndRight() {
        let app = launch(orientation: .landscapeLeft)
        let surface = app.scrollViews["NimbraRefreshSurface"].firstMatch
        XCTAssertTrue(surface.waitForExistence(timeout: 10))
        XCTAssertEqual(surface.frame.width, XCUIScreen.main.screenshot().image.size.width, accuracy: 1)
        for (index, x) in [0.5, 0.8].enumerated() {
            surface.coordinate(withNormalizedOffset: CGVector(dx: x, dy: 0.23))
                .press(forDuration: 0.15, thenDragTo: surface.coordinate(withNormalizedOffset: CGVector(dx: x, dy: 0.70)),
                       withVelocity: .slow, thenHoldForDuration: 0.3)
            capture("portrait-canvas-\(index + 1)-checking", app)
            Thread.sleep(forTimeInterval: 2.5)
            XCTAssertEqual(surface.value as? String, String(index + 1))
        }
    }

    @MainActor func testPortraitArrivalRestoresListColumn() {
        let app = launch(deliver: true, orientation: .landscapeLeft)
        let surface = app.scrollViews["NimbraRefreshSurface"].firstMatch
        XCTAssertEqual(surface.frame.width, XCUIScreen.main.screenshot().image.size.width, accuracy: 1)
        surface.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.23))
            .press(forDuration: 0.15, thenDragTo: surface.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.70)),
                   withVelocity: .slow, thenHoldForDuration: 0.3)
        let row = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", "November payout")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 8), app.debugDescription)
        XCTAssertEqual(surface.frame.width, 300, accuracy: 1)
        XCTAssertEqual(surface.value as? String, "1")
        capture("portrait-new-mail", app)
        row.tap()
        XCTAssertTrue(app.buttons["Star"].firstMatch.waitForExistence(timeout: 8), app.debugDescription)
        capture("portrait-reader", app)
    }

    @MainActor func testReduceMotionRefresh() {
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
        let app = launch()
        pull(app, expected: "1")
        capture("reduce-motion-refresh", app)
    }

    @MainActor func testRepeatedChecks() {
        let app = launch()
        pull(app, expected: "1")
        Thread.sleep(forTimeInterval: 2)
        pull(app, expected: "2")
    }

    @MainActor func testNewMailArrives() {
        let app = launch(deliver: true)
        pull(app, expected: "1")
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", "November payout")).firstMatch.waitForExistence(timeout: 8), app.debugDescription)
        capture("new-mail", app)
    }

    @MainActor func testNewMailArrivesRegularWidth() {
        let app = launch(deliver: true, orientation: .landscapeLeft)
        pull(app, expected: "1")
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", "November payout")).firstMatch.waitForExistence(timeout: 8), app.debugDescription)
        capture("new-mail-regular", app)
    }

    @MainActor func testAllInboxes() {
        let app = launch()
        if app.frame.width < 900 { app.buttons["Mailboxes"].firstMatch.tap() }
        let row = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", "All inboxes")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 8), app.debugDescription)
        row.tap()
        Thread.sleep(forTimeInterval: 2)
        capture("all-inboxes-empty", app)
        pull(app, expected: "1", mailbox: true)
    }

    @MainActor func testAllInboxesRegularWidth() {
        let app = launch(orientation: .landscapeLeft)
        let row = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", "All inboxes")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 8), app.debugDescription)
        row.tap()
        Thread.sleep(forTimeInterval: 2)
        capture("all-inboxes-empty-regular", app)
        pull(app, expected: "1", mailbox: true)
    }

    @MainActor private func launch(deliver: Bool = false, orientation: UIDeviceOrientation = .portrait, dark: Bool = false) -> XCUIApplication {
        XCUIDevice.shared.orientation = orientation
        let app = XCUIApplication()
        app.launchArguments = ["-SignedIn", "YES", "-EmptySampleInbox", "YES", "-Appearance", dark ? "dark" : "light",
                               "-AppleLanguages", "(en)", "-DeliverOnPull", deliver ? "YES" : "NO"]
        app.launch()
        XCTAssertTrue(app.buttons["Compose"].firstMatch.waitForExistence(timeout: 20))
        Thread.sleep(forTimeInterval: 2)
        return app
    }

    @MainActor private func pull(_ app: XCUIApplication, expected: String, mailbox: Bool = false) {
        let surfaces = app.descendants(matching: .any).matching(identifier: "NimbraRefreshSurface")
        let surface = mailbox
            ? (surfaces.allElementsBoundByIndex.filter { $0.isHittable }.max { $0.frame.midX < $1.frame.midX } ?? surfaces.firstMatch)
            : surfaces.firstMatch
        XCTAssertTrue(surface.exists, app.debugDescription)
        let frame = surface.frame
        XCTAssertGreaterThan(frame.width, 100)
        let start = app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: frame.midX, dy: frame.minY + min(180, frame.height * 0.3)))
        start.press(forDuration: 0.08, thenDragTo: start.withOffset(CGVector(dx: 0, dy: 270)), withVelocity: .slow, thenHoldForDuration: 0.1)
        capture("released-\(expected)", app)
        let finished = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in
            surface.exists && surface.value as? String == expected
        }, object: nil)
        XCTAssertEqual(XCTWaiter.wait(for: [finished], timeout: 8), .completed, app.debugDescription)
        capture("finished-\(expected)", app)
        print("REFRESH_INTEGRATION expected=\(expected) actual=\(String(describing: surface.value)) frame=\(frame)")
    }

    @MainActor private func capture(_ label: String, _ app: XCUIApplication) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = label
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}

nonisolated final class RebasedIntegrationUITests: XCTestCase {
    @MainActor func testEmptySpaceRetainsSidebarAndNoRefreshSurface() {
        let app = launch(args: ["-SampleSpaces", "YES", "-EmptySpaceFixture", "YES", "-EmptySampleInbox", "YES"])
        XCTAssertTrue(app.staticTexts["Make Empty Test yours."].firstMatch.waitForExistence(timeout: 12), app.debugDescription)
        XCTAssertTrue(app.buttons["Add account"].firstMatch.exists, app.debugDescription)
        XCTAssertFalse(app.scrollViews["NimbraRefreshSurface"].firstMatch.exists, app.debugDescription)
        capture("empty-space", app)
        let work = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Work")).firstMatch
        XCTAssertTrue(work.waitForExistence(timeout: 8), app.debugDescription)
        work.tap()
        let surface = app.scrollViews["NimbraRefreshSurface"].firstMatch
        XCTAssertTrue(surface.waitForExistence(timeout: 12), app.debugDescription)
        XCTAssertGreaterThan(surface.frame.width, 500)
        pull(surface)
        XCTAssertEqual(surface.value as? String, "1")
        capture("listed-empty-work-space", app)
    }

    @MainActor func testScopedSpaceRefreshAndSwitch() {
        let app = launch(args: ["-SampleSpaces", "YES", "-EmptySampleInbox", "YES", "-DeliverOnPull", "YES"])
        let surface = app.scrollViews["NimbraRefreshSurface"].firstMatch
        XCTAssertTrue(surface.waitForExistence(timeout: 12), app.debugDescription)
        pull(surface)
        let workMail = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", "November payout")).firstMatch
        XCTAssertTrue(workMail.waitForExistence(timeout: 10), app.debugDescription)
        capture("scoped-work-arrival", app)
        let personal = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Personal")).firstMatch
        XCTAssertTrue(personal.waitForExistence(timeout: 8), app.debugDescription)
        personal.tap()
        Thread.sleep(forTimeInterval: 2)
        XCTAssertFalse(workMail.exists, app.debugDescription)
        XCTAssertGreaterThan(surface.frame.width, 500)
        let before = Int(surface.value as? String ?? "0") ?? 0
        pull(surface)
        XCTAssertEqual(surface.value as? String, String(before + 1))
        XCTAssertFalse(workMail.exists, app.debugDescription)
        capture("scoped-personal-empty", app)
    }

    @MainActor func testRegularReaderAndSearch() {
        let app = launch(args: ["-EmptySampleInbox", "NO"])
        let surface = app.scrollViews["NimbraRefreshSurface"].firstMatch
        XCTAssertTrue(surface.waitForExistence(timeout: 15), app.debugDescription)
        let row = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", "November payout")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 15), app.debugDescription)
        row.tap()
        capture("reader-columns-before", app)
        let hide = toolbarAction("Hide sidebar and list", in: app)
        guard hide.exists else { return }
        hide.tap()
        let back = toolbarAction("Back to Inbox", in: app)
        guard back.exists else { return }
        XCTAssertFalse(surface.exists)
        capture("reader-fullscreen", app)
        back.tap()
        XCTAssertTrue(surface.waitForExistence(timeout: 10), app.debugDescription)
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        capture("reader-columns-restored", app)
        let search = app.buttons["Search mail"].firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 8), app.debugDescription)
        search.tap()
        XCTAssertTrue(app.searchFields["Search mail"].firstMatch.waitForExistence(timeout: 10), app.debugDescription)
        capture("sidebar-search-presented", app)
    }

    @MainActor private func toolbarAction(_ title: String, in app: XCUIApplication) -> XCUIElement {
        let button = app.buttons[title].firstMatch
        if !button.exists {
            let overflow = app.buttons["TopOverflowBarButtonItem"].firstMatch
            if overflow.waitForExistence(timeout: 5) { overflow.tap() }
        }
        XCTAssertTrue(button.waitForExistence(timeout: 8), app.debugDescription)
        return button
    }

    @MainActor private func launch(args: [String]) -> XCUIApplication {
        XCUIDevice.shared.orientation = .landscapeLeft
        let app = XCUIApplication()
        app.launchArguments = ["-SignedIn", "YES", "-Appearance", "light", "-AppleLanguages", "(en)"] + args
        app.launch()
        XCTAssertTrue(app.buttons["Compose"].firstMatch.waitForExistence(timeout: 20), app.debugDescription)
        Thread.sleep(forTimeInterval: 2)
        return app
    }

    @MainActor private func pull(_ surface: XCUIElement) {
        surface.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.25))
            .press(forDuration: 0.15, thenDragTo: surface.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.75)),
                   withVelocity: .slow, thenHoldForDuration: 0.3)
        Thread.sleep(forTimeInterval: 2.2)
    }

    @MainActor private func capture(_ label: String, _ app: XCUIApplication) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = label
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}

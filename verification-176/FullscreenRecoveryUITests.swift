import XCTest

nonisolated final class FullscreenRecoveryUITests: XCTestCase {
    override func setUpWithError() throws { continueAfterFailure = false }

    @MainActor private func capture(_ label: String, _ app: XCUIApplication) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = label
        attachment.lifetime = .keepAlways
        add(attachment)
        print("RECOVERY \(label) frame=\(app.frame) back=\(app.buttons["Back to Inbox"].exists) undo=\(app.buttons["Undo"].exists)")
    }

    @MainActor private func tap(_ element: XCUIElement, _ app: XCUIApplication) {
        if !element.exists { XCTAssertTrue(element.waitForExistence(timeout: 12), app.debugDescription) }
        XCTAssertTrue(element.isHittable, "Cannot tap \(element)")
        element.tap()
    }

    @MainActor private func button(_ app: XCUIApplication, starts: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH[c] %@", starts)).firstMatch
    }

    @MainActor private func row(_ app: XCUIApplication, containing: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", containing)).firstMatch
    }

    @MainActor private func sidebar(_ app: XCUIApplication) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label IN %@", ["Show sidebar", "Hide sidebar"])).firstMatch
    }

    @MainActor private func hideList(_ app: XCUIApplication) {
        tap(app.buttons.matching(NSPredicate(format: "label IN %@", ["Hide list", "Hide sidebar and list"])).firstMatch, app)
        Thread.sleep(forTimeInterval: 1.2)
    }

    @MainActor private func openRegular(_ nativeDuo: Bool = false, appearance: String = "dark", split: Bool = true, all: Bool = false, motion: Bool = false) -> XCUIApplication {
        XCUIDevice.shared.orientation = nativeDuo ? .portrait : .landscapeLeft
        let app = XCUIApplication()
        app.launchArguments = ["-SignedIn", "YES", "-AppleLanguages", "(en)", "-Appearance", appearance]
        if split { app.launchArguments += ["-Split", "updates", "-Sidebar", "hidden"] }
        if motion { app.launchArguments += ["-UIAccessibilityReduceMotionEnabled", "YES"] }
        app.launch()
        if all { tap(button(app, starts: "All inboxes"), app) }
        if !split, app.buttons["Hide sidebar"].firstMatch.exists { tap(app.buttons["Hide sidebar"].firstMatch, app) }
        Thread.sleep(forTimeInterval: 2)
        if split { XCTAssertTrue(app.staticTexts["November payout"].firstMatch.waitForExistence(timeout: 15), app.debugDescription) }
        return app
    }

    @MainActor private func remove(_ action: String, _ app: XCUIApplication) {
        if action == "Snooze" {
            tap(app.buttons["Snooze"].firstMatch, app)
            tap(button(app, starts: "Tomorrow"), app)
        } else if action == "Trash" {
            let direct = app.buttons["Move to trash"].firstMatch
            if direct.exists && direct.isHittable { direct.tap(); Thread.sleep(forTimeInterval: 0.8); return }
            tap(app.buttons["More"].firstMatch, app)
            Thread.sleep(forTimeInterval: 1)
            let trash = app.buttons["Move to trash"].firstMatch
            if trash.exists && trash.isHittable { trash.tap() }
            else {
                let cells = app.collectionViews.firstMatch.cells
                XCTAssertGreaterThan(cells.count, 2, app.debugDescription)
                cells.element(boundBy: cells.count - 2).tap()
            }
        } else { tap(app.buttons["Done"].firstMatch, app) }
        Thread.sleep(forTimeInterval: 0.8)
    }

    @MainActor private func expectRegularList(_ app: XCUIApplication, label: String, checkUndo: Bool = true) {
        capture(label, app)
        if checkUndo { XCTAssertTrue(app.buttons["Undo"].firstMatch.exists, "Confirmation lost its Undo") }
        XCTAssertTrue(sidebar(app).waitForExistence(timeout: 3), "The list and sidebar navigation must return when the reader has no thread")
        XCTAssertFalse(app.buttons["Back to Inbox"].firstMatch.exists, "Reader is still fullscreen")
    }

    @MainActor private func regularCategory(_ nativeDuo: Bool = false, action: String = "Done", full: Bool = true, appearance: String = "dark", motion: Bool = false, undo: Bool = false) {
        let app = openRegular(nativeDuo, appearance: appearance, motion: motion)
        if full { hideList(app); XCTAssertTrue(app.buttons["Back to Inbox"].exists) }
        capture("before", app)
        remove(action, app)
        capture("remaining-thread", app)
        XCTAssertTrue(app.staticTexts["3 issues assigned"].firstMatch.waitForExistence(timeout: 5))
        if full { XCTAssertTrue(app.buttons["Back to Inbox"].exists, "Reader should advance in fullscreen") }
        remove(action, app)
        if undo {
            XCTAssertTrue(app.buttons["Undo"].firstMatch.exists, "Undo must remain available after the last removal")
            app.buttons["Undo"].firstMatch.tap()
            XCTAssertTrue(row(app, containing: "3 issues assigned").waitForExistence(timeout: 6), "Undo should restore the conversation to the list")
            XCTAssertTrue(sidebar(app).exists)
            capture("undo-restored-list", app)
            // Reopen full screen and repeat the action to cover subsequent removals.
            if app.buttons["Hide sidebar"].firstMatch.exists { tap(app.buttons["Hide sidebar"].firstMatch, app) }
            hideList(app)
            remove(action, app)
            expectRegularList(app, label: "repeat-removal")
        } else {
            expectRegularList(app, label: "last-removal")
        }
        Thread.sleep(forTimeInterval: 6)
        expectRegularList(app, label: "after-toast", checkUndo: false)
    }

    @MainActor private func portraitCategory(nativeDuo: Bool, appearance: String = "dark", full: Bool = true, action: String = "Done", undo: Bool = false) {
        XCUIDevice.shared.orientation = nativeDuo ? .landscapeLeft : .portrait
        let app = XCUIApplication()
        app.launchArguments = ["-SignedIn", "YES", "-AppleLanguages", "(en)", "-Appearance", appearance]
        app.launch()
        tap(button(app, starts: "Updates"), app)
        tap(row(app, containing: "November payout"), app)
        if full { hideList(app) }
        capture("before", app)
        remove(action, app)
        XCTAssertTrue(app.buttons["Undo"].firstMatch.exists, "Undo should be available when a thread leaves portrait fullscreen")
        if undo {
            app.buttons["Undo"].firstMatch.tap()
            XCTAssertTrue(row(app, containing: "November payout").waitForExistence(timeout: 5))
            capture("portrait-undo", app)
            tap(row(app, containing: "November payout"), app)
            if full { hideList(app) }
            remove(action, app)
            XCTAssertTrue(row(app, containing: "3 issues assigned").waitForExistence(timeout: 3))
        }
        capture("first-removal", app)
        XCTAssertTrue(row(app, containing: "3 issues assigned").waitForExistence(timeout: 3), "Remaining conversation must be accessible")
        tap(row(app, containing: "3 issues assigned"), app)
        if full { hideList(app) }
        remove(action, app)
        capture("last-removal", app)
        XCTAssertTrue(app.buttons["Undo"].firstMatch.exists, "Undo should be available at Inbox Zero")
        XCTAssertTrue(button(app, starts: "Updates").waitForExistence(timeout: 3), "Category navigation must return")
        Thread.sleep(forTimeInterval: 6)
        XCTAssertTrue(button(app, starts: "Updates").exists)
        capture("after-toast", app)
    }

    @MainActor func testRegularDone() { regularCategory() }
    @MainActor func testRegularUndo() { regularCategory(undo: true) }
    @MainActor func testRegularSnooze() { regularCategory(action: "Snooze") }
    @MainActor func testRegularTrash() { regularCategory(action: "Trash") }
    @MainActor func testRegularListVisible() { regularCategory(full: false) }
    @MainActor func testDuoLandscapeDone() { regularCategory(true) }
    @MainActor func testDuoLandscapeUndo() { regularCategory(true, undo: true) }
    @MainActor func testDuoLandscapeLight() { regularCategory(true, appearance: "light") }
    @MainActor func testIPadReduceMotion() {
        let settings = XCUIApplication(bundleIdentifier: "com.apple.Preferences")
        settings.activate()
        let reduce = settings.switches["Reduce Motion"].firstMatch
        if !reduce.exists {
            tap(settings.staticTexts["Accessibility"].firstMatch, settings)
            tap(settings.staticTexts["Motion"].firstMatch, settings)
        }
        XCTAssertTrue(reduce.waitForExistence(timeout: 5))
        let wasEnabled = reduce.value as? String == "1"
        if !wasEnabled {
            reduce.tap()
            if reduce.value as? String != "1" { reduce.coordinate(withNormalizedOffset: CGVector(dx: 0.94, dy: 0.5)).tap() }
        }
        defer {
            settings.activate()
            if !wasEnabled, reduce.waitForExistence(timeout: 5), reduce.value as? String == "1" {
                reduce.tap()
                if reduce.value as? String == "1" { reduce.coordinate(withNormalizedOffset: CGVector(dx: 0.94, dy: 0.5)).tap() }
            }
        }
        XCTAssertEqual(XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", "1"), object: reduce)], timeout: 5), .completed)
        regularCategory()
        portraitCategory(nativeDuo: false)
    }
    @MainActor func testIPadPortrait() { portraitCategory(nativeDuo: false) }
    @MainActor func testIPadPortraitUndo() { portraitCategory(nativeDuo: false, undo: true) }
    @MainActor func testDuoPortrait() { portraitCategory(nativeDuo: true) }
    @MainActor func testDuoPortraitUndo() { portraitCategory(nativeDuo: true, undo: true) }
    @MainActor func testDuoPortraitListVisible() { portraitCategory(nativeDuo: true, full: false) }
    @MainActor func testDuoPortraitLight() { portraitCategory(nativeDuo: true, appearance: "light") }

    @MainActor func testCompactDone() {
        XCUIDevice.shared.orientation = .portrait
        let app = XCUIApplication()
        app.launchArguments = ["-SignedIn", "YES", "-AppleLanguages", "(en)", "-Appearance", "dark"]
        app.launch()
        tap(button(app, starts: "Updates"), app)
        for subject in ["November payout", "3 issues assigned"] {
            tap(row(app, containing: subject), app)
            capture("compact-before-\(subject)", app)
            remove("Done", app)
            XCTAssertTrue(app.buttons["Undo"].firstMatch.exists)
            XCTAssertTrue(button(app, starts: "Updates").waitForExistence(timeout: 5))
            capture("compact-after-\(subject)", app)
        }
    }

    @MainActor private func drainInbox(all: Bool) {
        let app = openRegular(split: false, all: all)
        hideList(app)
        capture("before", app)
        let expectedCount = all ? 7 : 6
        for index in 1...expectedCount {
            remove("Done", app)
            if index < expectedCount { XCTAssertTrue(app.buttons["Back to Inbox"].exists) }
        }
        expectRegularList(app, label: "last-removal")
        Thread.sleep(forTimeInterval: 6)
        expectRegularList(app, label: "after-toast", checkUndo: false)
    }
    @MainActor func testWholeAccountInbox() { drainInbox(all: false) }
    @MainActor func testAllInboxes() { drainInbox(all: true) }
    @MainActor func testDuoPortraitSnooze() { portraitCategory(nativeDuo: true, action: "Snooze") }
    @MainActor func testDuoPortraitTrash() { portraitCategory(nativeDuo: true, action: "Trash") }
    @MainActor func testIPadLight() { regularCategory(appearance: "light") }
    @MainActor func testStarredTrash() {
        XCUIDevice.shared.orientation = .landscapeLeft
        let app = XCUIApplication()
        app.launchArguments = ["-SignedIn", "YES", "-AppleLanguages", "(en)", "-Appearance", "dark"]
        app.launch()
        tap(button(app, starts: "Starred"), app)
        if app.buttons["Hide sidebar"].firstMatch.exists { tap(app.buttons["Hide sidebar"].firstMatch, app) }
        Thread.sleep(forTimeInterval: 1.5)
        hideList(app)
        capture("starred-before", app)
        remove("Trash", app)
        expectRegularList(app, label: "starred-empty")
        XCTAssertTrue(app.staticTexts["Starred"].firstMatch.exists)
    }
    @MainActor func testUnreadFilterAutoRead() {
        XCUIDevice.shared.orientation = .landscapeLeft
        let app = XCUIApplication()
        app.launchArguments = ["-SignedIn", "YES", "-AppleLanguages", "(en)", "-Appearance", "dark", "-InboxFilter", "unread", "-ThreadFullScreen", "YES", "-Split", "updates", "-Sidebar", "hidden"]
        app.launch()
        XCTAssertTrue(app.staticTexts["No unread mail"].firstMatch.waitForExistence(timeout: 15), app.debugDescription)
        capture("unread-filter-exhausted", app)
        XCTAssertTrue(sidebar(app).exists)
    }

}

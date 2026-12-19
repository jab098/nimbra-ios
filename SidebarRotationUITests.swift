import XCTest

nonisolated final class SidebarRotationUITests: XCTestCase {
    @MainActor private func launch(_ appearance: String = "light") -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-SignedIn", "YES", "-Appearance", appearance, "-AppleLanguages", "(en)"]
        XCUIDevice.shared.orientation = .portrait
        app.launch()
        XCTAssertTrue(app.buttons["Compose"].firstMatch.waitForExistence(timeout: 20))
        return app
    }

    @MainActor private func capture(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    @MainActor private func row(_ title: String, in app: XCUIApplication) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label == %@ OR label BEGINSWITH %@", title, title + ",")).firstMatch
    }

    @MainActor private func select(_ title: String, in app: XCUIApplication) -> Bool {
        let show = app.buttons["Show sidebar"].firstMatch
        if show.exists && show.isHittable { show.tap() }
        else if !app.buttons["Hide sidebar"].firstMatch.exists {
            let tabBarButton = app.tabBars.buttons["Mailboxes"].firstMatch
            let tab = tabBarButton.exists ? tabBarButton : app.buttons["Mailboxes"].firstMatch
            guard tab.waitForExistence(timeout: 5) else { print("Missing Mailboxes tab: \(app.debugDescription)"); return false }
            tab.tap()
        }
        let button = row(title, in: app)
        let matchingLabel = NSPredicate(format: "label == %@ OR label BEGINSWITH %@", title, title + ",")
        for _ in 0..<8 {
            if button.exists && button.isHittable { button.tap(); return true }
            let containing = app.scrollViews.containing(matchingLabel).firstMatch
            let scroll = containing.exists ? containing : app.scrollViews.firstMatch
            guard scroll.exists else { break }
            if button.exists && button.frame.midY < scroll.frame.midY {
                scroll.swipeDown(velocity: .slow)
            } else {
                scroll.swipeUp(velocity: .slow)
            }
        }
        print("Missing \(title): \(app.debugDescription)")
        return false
    }

    @MainActor private func hasList(_ title: String, in app: XCUIApplication) -> Bool {
        let predicate = NSPredicate(format: "label == %@ OR label BEGINSWITH %@", title, title + ",")
        let heading = app.staticTexts.matching(predicate).allElementsBoundByIndex.first { $0.frame.minY < 160 && $0.frame.width > 0 }
        return heading != nil || app.navigationBars[title].firstMatch.exists
    }

    @MainActor private func check(_ title: String, from: UIDeviceOrientation, to: UIDeviceOrientation, app: XCUIApplication) {
        XCUIDevice.shared.orientation = from
        Thread.sleep(forTimeInterval: 1.5)
        let beforeFrame = XCUIScreen.main.screenshot().image.size
        guard select(title, in: app) else { XCTFail("Could not choose \(title)"); return }
        Thread.sleep(forTimeInterval: 1.5)
        let before = hasList(title, in: app)
        capture("\(title)-\(from.rawValue)-before")
        XCUIDevice.shared.orientation = to
        Thread.sleep(forTimeInterval: 2)
        let after = hasList(title, in: app)
        capture("\(title)-\(from.rawValue)-after")
        print("ROTATION \(title) \(from.rawValue)->\(to.rawValue) screen \(beforeFrame) -> \(XCUIScreen.main.screenshot().image.size) before=\(before) after=\(after)")
        if !before || !after { print("AFTER TREE \(app.debugDescription)") }
        XCTAssertTrue(before, "Initial selection \(title) did not show")
        XCTAssertTrue(after, "\(title) disappeared after rotation")
    }

    @MainActor private func runRotation(_ appearance: String) {
        continueAfterFailure = true
        let app = launch(appearance)
        check("Starred", from: .portrait, to: .landscapeLeft, app: app)
        app.terminate()
        _ = launch(appearance)
        check("Done", from: .landscapeLeft, to: .portrait, app: app)
        app.terminate()
        _ = launch(appearance)
        check("Starred", from: .landscapeRight, to: .portrait, app: app)
    }

    @MainActor func testRotation() { runRotation("light") }
    @MainActor func testRotationDark() { runRotation("dark") }

    @MainActor func testDarkStarred() {
        let app = launch("dark")
        check("Starred", from: .portrait, to: .landscapeLeft, app: app)
    }

    @MainActor func testRoundTrip() {
        let app = launch()
        XCTAssertTrue(select("Sent", in: app))
        Thread.sleep(forTimeInterval: 1.2)
        XCTAssertTrue(hasList("Sent", in: app))
        capture("Sent-roundtrip-start")
        for (name, orientation) in [("left", UIDeviceOrientation.landscapeLeft), ("right", .landscapeRight), ("return", .portrait)] {
            XCUIDevice.shared.orientation = orientation
            Thread.sleep(forTimeInterval: 2)
            XCTAssertTrue(hasList("Sent", in: app), "Sent disappeared at \(name)")
            capture("Sent-roundtrip-\(name)")
        }
        app.terminate()
        _ = launch()
        XCTAssertTrue(select("All inboxes", in: app))
        Thread.sleep(forTimeInterval: 1.5)
        XCTAssertTrue(hasList("All inboxes", in: app))
        XCUIDevice.shared.orientation = .landscapeLeft
        Thread.sleep(forTimeInterval: 2)
        XCTAssertTrue(hasList("All inboxes", in: app))
        capture("All-inboxes-after-rotation")
        XCUIDevice.shared.orientation = .portrait
        Thread.sleep(forTimeInterval: 2)
        XCTAssertTrue(hasList("All inboxes", in: app))
        capture("All-inboxes-roundtrip")
    }

    @MainActor func testCompactNavigation() {
        let app = launch()
        XCTAssertTrue(select("Starred", in: app))
        Thread.sleep(forTimeInterval: 1.2)
        XCTAssertTrue(hasList("Starred", in: app))
        let mailboxes = app.tabBars.buttons["Mailboxes"].firstMatch
        XCTAssertTrue(mailboxes.waitForExistence(timeout: 5))
        mailboxes.tap()
        Thread.sleep(forTimeInterval: 1.2)
        XCTAssertTrue(select("Done", in: app))
        Thread.sleep(forTimeInterval: 1.2)
        XCTAssertTrue(hasList("Done", in: app))
        capture("Done-before-Compose")
        let compose = app.buttons["Compose"].firstMatch
        if compose.exists && compose.isHittable {
            compose.tap()
        } else {
            // The minimized system tab bar draws the Compose icon at the trailing edge,
            // but does not always expose it as an accessibility button on this simulator.
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.865, dy: 0.938)).tap()
        }
        let close = app.buttons["Close"].firstMatch
        XCTAssertTrue(close.waitForExistence(timeout: 10))
        capture("Compose-from-Done")
        close.tap()
        Thread.sleep(forTimeInterval: 1.5)
        XCTAssertTrue(hasList("Done", in: app))
        capture("Done-after-Compose")
        let back = app.navigationBars["Done"].buttons["Mailboxes"].firstMatch
        XCTAssertTrue(back.waitForExistence(timeout: 5))
        back.tap()
        Thread.sleep(forTimeInterval: 1.2)
        XCTAssertTrue(app.staticTexts["Mailboxes"].firstMatch.exists || app.navigationBars["Mailboxes"].firstMatch.exists)
        capture("Mailboxes-after-Back")
    }
}

import XCTest

nonisolated final class BadgeIconUITests: XCTestCase {
    @MainActor private func capture(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    @MainActor private func wait(_ timeout: TimeInterval = 10, for condition: () -> Bool) -> Bool {
        let until = Date().addingTimeInterval(timeout)
        repeat {
            if condition() { return true }
            Thread.sleep(forTimeInterval: 0.2)
        } while Date() < until
        return condition()
    }

    @MainActor private func perform(_ orientation: UIDeviceOrientation) {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = orientation
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(en)"]
        app.launch()
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        _ = wait(10) {
            let allow = springboard.buttons["Allow"].firstMatch
            if allow.exists && allow.isHittable { allow.tap() }
            let allowInApp = app.alerts.buttons["Allow"].firstMatch
            if allowInApp.exists && allowInApp.isHittable { allowInApp.tap() }
            return app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", "Badge sample 1")).firstMatch.exists
                || app.staticTexts["Badge sample 1"].firstMatch.exists
        }
        let displayName = "__DISPLAY_NAME__"
        let startRow = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", "Badge sample 1")).firstMatch
        XCTAssertTrue(startRow.waitForExistence(timeout: 10) || app.staticTexts["Badge sample 1"].firstMatch.exists, app.debugDescription)
        capture("01-inbox-six")
        XCUIDevice.shared.press(.home)
        let icon = springboard.icons.matching(NSPredicate(format: "label CONTAINS[c] %@", displayName)).firstMatch
        XCTAssertTrue(icon.waitForExistence(timeout: 10), springboard.debugDescription)
        let initialSix = wait(10) { String(describing: icon.value).contains("6") || icon.label.contains("6") }
        capture("02-home-initial-six")
        print("BADGE initial label=\(icon.label) value=\(String(describing: icon.value))")
        XCTAssertTrue(initialSix, icon.debugDescription)
        app.activate()
        let rows = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", "Badge sample "))
        for index in 1...6 {
            let done = app.buttons.matching(identifier: "Done")
            if wait(3, for: { rows.allElementsBoundByIndex.contains { $0.isHittable } }) {
                let row = rows.allElementsBoundByIndex.first { $0.isHittable }!
                row.tap()
            }
            XCTAssertTrue(wait(10) { done.allElementsBoundByIndex.contains { $0.isHittable } }, app.debugDescription)
            print("BADGE reader \(index) — \(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH[c] %@", "Badge sample ")).allElementsBoundByIndex.map(\.label))")
            let button = done.allElementsBoundByIndex.first { $0.isHittable }!
            button.tap()
            Thread.sleep(forTimeInterval: 0.65)
            if index == 1 { capture("03-after-first-done") }
        }
        XCTAssertTrue(wait(10) { app.staticTexts.containing(NSPredicate(format: "label CONTAINS[c] %@", "Inbox zero")).firstMatch.exists || !app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", "Badge sample")).firstMatch.exists }, app.debugDescription)
        capture("04-inbox-zero")
        XCUIDevice.shared.press(.home)
        XCTAssertTrue(icon.waitForExistence(timeout: 10), springboard.debugDescription)
        let result = wait(5) { let value = String(describing: icon.value); return __EXPECTATION__ }
        capture("05-home-after-done")
        print("BADGE after all Done: label=\(icon.label) value=\(String(describing: icon.value)) expected=__EXPECTED_LABEL__")
        XCTAssertTrue(result, icon.debugDescription)
    }

    @MainActor func testPortrait() { perform(.portrait) }
    @MainActor func testLandscape() { perform(.landscapeLeft) }
}

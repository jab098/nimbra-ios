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

    @MainActor private func perform(_ orientation: UIDeviceOrientation, manualSpringBoard: Bool = false) {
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
        let displayName = "Badge Fixed"
        let startRow = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", "Badge sample 1")).firstMatch
        XCTAssertTrue(startRow.waitForExistence(timeout: 10) || app.staticTexts["Badge sample 1"].firstMatch.exists, app.debugDescription)
        capture("01-inbox-six")
        XCUIDevice.shared.press(.home)
        let icon = springboard.icons.matching(NSPredicate(format: "label CONTAINS[c] %@", displayName)).firstMatch
        if icon.waitForExistence(timeout: manualSpringBoard ? 2 : 10) {
            let initialSix = wait(10) {
                let value = String(describing: icon.value)
                return value.contains("6 new item") || (orientation.isLandscape && app.frame.width > 700 && value.contains("5 new item"))
            }
            capture("02-home-initial-six")
            print("BADGE initial label=\(icon.label) value=\(String(describing: icon.value))")
            XCTAssertTrue(initialSix, icon.debugDescription)
        } else {
            XCTAssertTrue(manualSpringBoard, springboard.debugDescription)
            Thread.sleep(forTimeInterval: 2)
            capture("02-home-initial-six")
            print("BADGE initial — inspect recorded Home Screen: Duo SpringBoard does not expose icons to XCTest")
        }
        app.activate()
        let rows = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", "Badge sample "))
        let ipadLandscape = orientation.isLandscape && UIDevice.current.userInterfaceIdiom == .pad
        for index in 1...6 {
            if ipadLandscape {
                // The three-column iPad can collapse the reader's native toolbar into
                // overflow. Open the row, then use its standard right-swipe Done action.
                let subject = "Badge sample \(index)"
                let candidates = app.staticTexts.matching(identifier: subject)
                let row = candidates.allElementsBoundByIndex.first { el in
                    el.isHittable && el.frame.midX < app.frame.width * 0.62
                }
                guard let row else { XCTFail("Missing list row \(subject): \(app.debugDescription)"); return }
                row.tap()
                let origin = app.coordinate(withNormalizedOffset: .zero)
                let y = row.frame.midY
                let from = origin.withOffset(CGVector(dx: app.frame.width * 0.30, dy: y))
                let to = origin.withOffset(CGVector(dx: app.frame.width * 0.57, dy: y))
                from.press(forDuration: 0.04, thenDragTo: to)
                let done = app.buttons["Mark done"].firstMatch
                if done.exists && done.isHittable { done.tap() }
                XCTAssertTrue(wait(5) { !candidates.allElementsBoundByIndex.contains { $0.isHittable && $0.frame.midX < app.frame.width * 0.62 } }, "The row remained in Inbox: \(subject)")
                print("BADGE reader then row Done \(index): \(subject)")
            } else {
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
            }
            if index == 1 { capture("03-after-first-done") }
        }
        XCTAssertTrue(wait(10) { !app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH[c] %@", "Badge sample ")).allElementsBoundByIndex.contains { $0.isHittable } && !rows.allElementsBoundByIndex.contains { $0.isHittable } }, app.debugDescription)
        capture("04-inbox-zero")
        XCUIDevice.shared.press(.home)
        guard icon.waitForExistence(timeout: manualSpringBoard ? 2 : 10) else {
            XCTAssertTrue(manualSpringBoard, springboard.debugDescription)
            Thread.sleep(forTimeInterval: 3)
            capture("05-home-after-done")
            print("BADGE after all Done — inspect recorded Home Screen: Duo SpringBoard icon unavailable to XCTest")
            return
        }
        let result = wait(5) { let value = String(describing: icon.value); return icon.exists && (value == "nil" || value == "Optional()" || value == "Optional(\"\")" || value == "Optional(0)" || value == "Optional(\"0\")") }
        capture("05-home-after-done")
        print("BADGE after all Done: label=\(icon.label) value=\(String(describing: icon.value)) expected=0")
        XCTAssertTrue(result, icon.debugDescription)
    }

    @MainActor func testPortrait() { perform(.portrait) }
    @MainActor func testDuoPortrait() { perform(.portrait, manualSpringBoard: true) }
    @MainActor func testDuoLandscape() { perform(.landscapeLeft, manualSpringBoard: true) }
    @MainActor func testLandscape() { perform(.landscapeLeft) }
}

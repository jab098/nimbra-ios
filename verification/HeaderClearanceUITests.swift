import XCTest

nonisolated final class HeaderClearanceUITests: XCTestCase {
    override func setUpWithError() throws { continueAfterFailure = false }

    @MainActor private func launch(_ appearance: String) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-SignedIn", "YES", "-Appearance", appearance, "-AppleLanguages", "(en)"]
        app.launch()
        XCUIDevice.shared.orientation = .portrait
        return app
    }

    @MainActor private func capture(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    @MainActor private func check(_ app: XCUIApplication, labels: [String], name: String) {
        var controls: [XCUIElement] = []
        for label in labels {
            let button = app.buttons.matching(NSPredicate(format: "label == %@", label)).firstMatch
            XCTAssertTrue(button.waitForExistence(timeout: 15), "Missing \(label)")
            controls.append(button)
        }
        capture(name)
        print("HEADER_GEOMETRY app=\(app.frame) \(controls.map { "\($0.label)=\($0.frame)" })")
        for button in controls {
            XCTAssertGreaterThanOrEqual(button.frame.minY - app.frame.minY, 15.5, "\(name): \(button.label) must clear the top edge by 16 pt")
        }
        if let sidebar = controls.first(where: { $0.label == "Show sidebar" }) {
            XCTAssertEqual(sidebar.frame.minX - app.frame.minX, 16, accuracy: 0.5, "\(name): match the top clearance at the leading corner")
        }
    }

    @MainActor private func cover(_ appearance: String) {
        let app = launch(appearance)
        XCTAssertTrue(app.buttons["Accounts"].waitForExistence(timeout: 15))
        XCTAssertEqual(app.frame.width, 466, accuracy: 1)
        XCTAssertEqual(app.frame.height, 678, accuracy: 1)
        check(app, labels: ["Accounts", "Search", "More"], name: "cover-\(appearance)")
    }

    @MainActor private func landscape(_ appearance: String) {
        let app = launch(appearance)
        let sidebar = app.buttons["Show sidebar"].firstMatch
        XCTAssertTrue(sidebar.waitForExistence(timeout: 15))
        XCTAssertTrue(app.buttons["Hide list"].waitForExistence(timeout: 10))
        print("INNER_LANDSCAPE screenshot=\(XCUIScreen.main.screenshot().image.size)")
        check(app, labels: ["Show sidebar", "More", "Compose"], name: "landscape-\(appearance)")
    }

    @MainActor func testCoverDark() { cover("dark") }
    @MainActor func testCoverLight() { cover("light") }
    @MainActor func testLandscapeDark() { landscape("dark") }
    @MainActor func testLandscapeLight() { landscape("light") }

    @MainActor func testInnerRotation() {
        let app = launch("dark")
        XCTAssertTrue(app.buttons["Show sidebar"].waitForExistence(timeout: 15))
        check(app, labels: ["Show sidebar", "More", "Compose"], name: "landscape-before-rotation")
        XCUIDevice.shared.orientation = .landscapeLeft
        XCTAssertTrue(app.buttons["Accounts"].waitForExistence(timeout: 10))
        check(app, labels: ["Accounts", "Search"], name: "portrait-after-rotation")
        let category = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Primary")).firstMatch
        XCTAssertTrue(category.waitForExistence(timeout: 10))
        XCTAssertGreaterThan(category.frame.minY, app.buttons["Search"].frame.maxY)
        XCUIDevice.shared.orientation = .portrait
        XCTAssertTrue(app.buttons["Show sidebar"].waitForExistence(timeout: 10))
        check(app, labels: ["Show sidebar", "More", "Compose"], name: "landscape-after-rotation")
    }

    @MainActor func testStandardPhone() {
        let app = launch("light")
        XCTAssertLessThan(app.frame.width, 600)
        check(app, labels: ["Accounts", "Search", "More"], name: "standard-phone-light")
    }

    @MainActor func testIPad() {
        let app = launch("light")
        XCUIDevice.shared.orientation = .landscapeLeft
        XCTAssertTrue(app.buttons["Compose"].waitForExistence(timeout: 15))
        XCTAssertGreaterThan(app.frame.width, 1100)
        check(app, labels: ["More", "Compose"], name: "ipad-landscape-light")
        let hide = app.buttons["Hide sidebar"].firstMatch
        XCTAssertTrue(hide.waitForExistence(timeout: 10))
        hide.tap()
        let show = app.buttons["Show sidebar"].firstMatch
        XCTAssertTrue(show.waitForExistence(timeout: 10))
        print("IPAD_HIDDEN_SIDEBAR_GEOMETRY app=\(app.frame) button=\(show.frame)")
        XCTAssertEqual(show.frame.minX - app.frame.minX, 12, accuracy: 0.5)
        capture("ipad-sidebar-hidden-light")
    }
}

import XCTest

final class OmerUITests: XCTestCase {
    private var app = XCUIApplication()

    override func setUp() { continueAfterFailure = false }

    private func launch(_ now: String, guide: Bool = false, reset: Bool = true) {
        app.launchEnvironment = ["UITEST_NOW": now, "UITEST_RESET": reset ? "1" : "0"]
        app.launchArguments = ["-AppleLanguages", "(he)", "-AppleLocale", "he_IL"]
        if !guide { app.launchArguments += ["-seenGuide", "YES"] }
        app.launch()
    }

    private func shot(_ name: String) {
        Thread.sleep(forTimeInterval: 1) // שהמעבר בין מסכים יסתיים לפני הצילום
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        a.name = name
        a.lifetime = .keepAlways
        add(a)
        do {
            try app.performAccessibilityAudit { issue in
                print("AUDIT \(name): \(issue.compactDescription) | \(issue.element?.label ?? "-")")
                return true
            }
        } catch { print("AUDIT \(name): failed to run \(error)") }
    }

    private func has(_ part: String, _ wait: TimeInterval = 10) -> Bool {
        app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", part))
            .firstMatch.waitForExistence(timeout: wait)
    }

    @discardableResult
    private func reach(_ element: XCUIElement) -> XCUIElement {
        XCTAssertTrue(element.waitForExistence(timeout: 15), "missing \(element)")
        for _ in 0..<12 where !element.isHittable { app.swipeUp(velocity: .slow) }
        for _ in 0..<12 where !element.isHittable { app.swipeDown(velocity: .slow) }
        XCTAssertTrue(element.isHittable, "not hittable \(element)")
        return element
    }

    func testGuideThenHomeAndBackToGuide() {
        launch("2026-12-25 12:00", guide: true)
        XCTAssertTrue(has("49 לילות"))
        shot("guide-1")
        app.buttons["הבא"].tap()
        app.buttons["הבא"].tap()
        shot("guide-3")
        app.buttons["מתחילים"].tap()
        XCTAssertTrue(has("עד ליל הספירה הראשון"))
        app.buttons["איך זה עובד"].tap()
        XCTAssertTrue(has("49 לילות"))
        app.buttons["דלג"].tap()
        XCTAssertTrue(has("עד ליל הספירה הראשון"))
    }

    func testWinterCountdownAndPreviewNight() {
        launch("2026-12-25 12:00")
        XCTAssertTrue(has("118"))
        shot("winter-home")
        reach(app.buttons["preview"]).tap()
        XCTAssertTrue(has("תצוגה לדוגמה"))
        XCTAssertTrue(app.staticTexts["count-line"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["mark"].exists)
        shot("winter-preview")
        app.buttons["עדות המזרח"].tap()
        shot("winter-preview-mizrach")
        app.buttons["סגור"].tap()
        reach(app.buttons["day-49"]).tap()
        XCTAssertTrue(has("יום 49 לעומר"))
        app.buttons["סגור"].tap()
        shot("winter-board")
    }

    func testCountingNightIsSaved() {
        launch("2027-05-09 21:00")
        XCTAssertTrue(has("יום 18 לעומר"))
        XCTAssertTrue(has("עכשיו זמן הספירה"))
        shot("season-home")
        reach(app.buttons["tonight"]).tap()
        shot("season-night")
        reach(app.buttons["mark"]).tap()
        XCTAssertTrue(has("סומן שספרתי"))
        shot("season-marked")
        app.buttons["סגור"].tap()
        XCTAssertTrue(has("ספרתם את הלילה הזה"))
        app.terminate()
        launch("2027-05-09 22:00", reset: false)
        XCTAssertTrue(has("ספרתם את הלילה הזה"))
        XCTAssertEqual(reach(app.buttons["day-18"]).value as? String, "נספר")
        XCTAssertEqual(app.buttons["day-17"].value as? String, "לא סומן")
        shot("season-board")
    }

    func testBeforeNightfallCannotMark() {
        launch("2027-04-22 19:30")
        XCTAssertTrue(has("עוד לא לילה"))
        reach(app.buttons["tonight"]).tap()
        XCTAssertTrue(has("עדיין לא לילה"))
        XCTAssertFalse(app.buttons["mark"].exists)
        shot("twilight-night")
    }

    func testRemindersAllowed() {
        launch("2026-12-25 12:00")
        let toggle = reach(app.switches["reminders"])
        toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.08, dy: 0.5)).tap()
        let allow = XCUIApplication(bundleIdentifier: "com.apple.springboard")
            .buttons.matching(NSPredicate(format: "label IN {'Allow', 'אפשר', 'אישור'}")).firstMatch
        if allow.waitForExistence(timeout: 8) { allow.tap() }
        XCTAssertTrue(has("פועלת"))
        shot("reminders-on")
    }

    func testSettingsCityAndNusach() {
        launch("2027-05-09 21:00")
        app.buttons["הגדרות"].tap()
        XCTAssertTrue(has("המקום"))
        shot("settings")
        app.buttons.matching(NSPredicate(format: "label CONTAINS 'עיר'")).firstMatch.tap()
        let city = app.buttons.matching(NSPredicate(format: "label CONTAINS 'חיפה'")).firstMatch
        XCTAssertTrue(city.waitForExistence(timeout: 10))
        city.tap()
        // בשורת הבחירה העיר שנבחרה יושבת ב-value ולא ב-label
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "value CONTAINS 'חיפה'")).firstMatch.waitForExistence(timeout: 10))
        app.buttons["סגור"].tap()
        XCTAssertTrue(has("יום 18 לעומר"))
    }
}

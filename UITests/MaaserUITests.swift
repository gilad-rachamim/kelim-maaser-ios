import XCTest

final class MaaserUITests: XCTestCase {
    private var app = XCUIApplication()

    override func setUp() { continueAfterFailure = false }

    private func launch(reset: Bool = true, guide: Bool = false, widget: Bool = false) {
        app = XCUIApplication()
        app.launchEnvironment = [:]
        if reset { app.launchEnvironment["UITEST_RESET"] = "1" }
        if widget { app.launchEnvironment["UITEST_WIDGET"] = "1" }
        app.launchArguments = ["-seenGuide", guide ? "NO" : "YES"]
        app.launch()
    }

    private func shot(_ name: String) {
        Thread.sleep(forTimeInterval: 1)
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        a.name = name
        a.lifetime = .keepAlways
        add(a)
    }

    private func audit(_ name: String) {
        shot(name)
        do {
            try app.performAccessibilityAudit { issue in
                print("AUDIT \(name): \(issue.compactDescription) | \(issue.element?.label ?? "-")")
                return true // מדווחים, לא מפילים
            }
        } catch { print("AUDIT \(name): failed to run \(error)") }
    }

    private func clean(_ s: String) -> String {
        s.filter { !"\u{2066}\u{2067}\u{2068}\u{2069}\u{200E}\u{200F}".contains($0) }
    }

    /// מחכה לאלמנט ואם צריך גולל אליו (רשימה עצלה, טקסט ענק)
    private func reach(_ el: XCUIElement, _ name: String) -> XCUIElement {
        _ = el.waitForExistence(timeout: 8)
        var tries = 0
        while !(el.exists && el.isHittable) && tries < 8 { app.swipeUp(); tries += 1 }
        while !(el.exists && el.isHittable) && tries < 18 { app.swipeDown(); tries += 1 }
        XCTAssertTrue(el.exists && el.isHittable, "missing \(name)")
        return el
    }

    private func button(_ id: String) -> XCUIElement { reach(app.buttons[id].firstMatch, id) }

    private func row(_ part: String) -> XCUIElement {
        reach(app.buttons.matching(NSPredicate(format: "label CONTAINS %@", part)).firstMatch, part)
    }

    private func balanceIs(_ expected: String, file: StaticString = #filePath, line: UInt = #line) {
        let el = app.staticTexts["balance"].firstMatch
        for _ in 0..<6 where !el.exists { app.swipeDown() }
        XCTAssertTrue(el.waitForExistence(timeout: 10), "no balance", file: file, line: line)
        XCTAssertEqual(clean(el.label), expected, file: file, line: line)
    }

    private func see(_ part: String) {
        let el = app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", part)).firstMatch
        XCTAssertTrue(el.waitForExistence(timeout: 10), "missing text \(part)")
    }

    private func type(_ id: String, _ text: String) {
        // קודם סוגרים את המקלדת של השדה הקודם, כדי שלא תסתיר את הבא
        let done = app.buttons["סיום"].firstMatch
        if id != "amount" && done.exists && done.isHittable { done.tap() }
        Thread.sleep(forTimeInterval: 1) // הגיליון עוד זז
        let field = app.textFields[id].firstMatch
        _ = reach(field, id)
        field.tap()
        if !app.keyboards.firstMatch.waitForExistence(timeout: 5) { field.tap() }
        Thread.sleep(forTimeInterval: 0.5)
        field.typeText(text)
        if id != "note" {
            XCTAssertEqual(field.value as? String, text, "the typed text is not in the field \(id)")
        }
    }

    private func add(_ kind: String, _ amount: String, note: String = "", percent: String? = nil) {
        button(kind).tap()
        XCTAssertTrue(app.textFields["amount"].waitForExistence(timeout: 10))
        Thread.sleep(forTimeInterval: 1)
        // הגיליון נפתח על שדה הסכום, בלי גלילה
        XCTAssertTrue(app.textFields["amount"].isHittable, "sheet did not open on amount")
        type("amount", amount)
        if let percent { button(percent).tap() }
        if !note.isEmpty { type("note", note) }
        // הכפתור הראשי נשאר נגיש גם כשהמקלדת פתוחה
        let save = app.buttons["save"]
        XCTAssertTrue(save.isHittable, "save hidden behind keyboard")
        save.tap()
    }

    func testFirstRunGuide() {
        launch(guide: true)
        see("צנצנת אחת")
        audit("0-guide-1")
        app.buttons["הבא"].tap()
        shot("0-guide-2")
        app.buttons["הבא"].tap()
        shot("0-guide-3")
        app.buttons["מתחילים"].tap()
        see("עוד אין רישומים")
        audit("1-empty")
        app.buttons["הדרכה"].tap()
        app.buttons["דלג"].tap()
        see("עוד אין רישומים")
    }

    func testFullFlow() {
        launch()
        add("addIncome", "1000", note: "משכורת")
        balanceIs("₪100")
        add("addIncome", "500", note: "עבודה", percent: "חומש 20%")
        balanceIs("₪200")
        add("addGiven", "150", note: "קופה")
        balanceIs("₪50")
        audit("2-balance")
        app.swipeUp()
        shot("3-ledger")

        // עריכה
        row("עבודה").tap()
        shot("4-edit")
        button("מעשר 10%").tap()
        button("saveBottom").tap()
        balanceIs("₪0")

        // מחיקה
        row("קופה").tap()
        button("מחיקת הרישום").tap()
        app.buttons["מחיקה"].firstMatch.tap()
        balanceIs("₪150")

        // כל היתרה, וחגיגה באפס
        button("addGiven").tap()
        button("allBalance").tap()
        button("save").tap()
        see("סגרתם את היתרה")
        audit("5-zero")
        app.buttons["המשך"].tap()
        balanceIs("₪0")

        // הנתונים נשארים אחרי סגירה
        app.terminate()
        launch(reset: false)
        balanceIs("₪0")
        _ = row("משכורת")
    }

    func testBadInputAndDeduction() {
        launch()
        button("addIncome").tap()
        XCTAssertTrue(app.buttons["save"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["save"].isEnabled, "אין שמירה בלי סכום")
        type("amount", "2000")
        shot("6a-typing-amount")
        type("deduction", "500")
        see("להפרשה")
        shot("6-entry-keyboard")
        XCTAssertTrue(app.buttons["save"].isHittable)
        app.buttons["save"].tap()
        balanceIs("₪150")
        add("addGiven", "200")
        see("סגרתם את היתרה")
        app.buttons["המשך"].tap()
        balanceIs("₪50")
        see("ניתן מעבר")
        shot("7-ahead")
    }

    func testSettingsExportAndWidget() {
        launch()
        add("addIncome", "3600", note: "משכורת")
        add("addGiven", "90", note: "קופה")
        balanceIs("₪270")

        app.buttons["הגדרות ויצוא"].tap()
        audit("8-settings")
        let toggle = app.switches.matching(NSPredicate(format: "label CONTAINS %@", "חודשים עבריים")).firstMatch
        _ = reach(toggle, "hebrew toggle")
        toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.08, dy: 0.5)).tap()
        XCTAssertEqual(toggle.value as? String, "1")
        button("export").tap()
        XCTAssertTrue(app.otherElements["ActivityListView"].waitForExistence(timeout: 20), "share sheet")
        shot("9-export")

        // מה שהווידג'ט קורא מה-Keychain
        app.terminate()
        launch(reset: false, widget: true)
        see("270")
        shot("10-widget")

        app.terminate()
        launch(reset: false)
        balanceIs("₪270")
        shot("11-hebrew-months")
    }
}

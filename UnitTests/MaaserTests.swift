import XCTest
@testable import Maaser

final class MaaserTests: XCTestCase {
    private let utc = TimeZone(identifier: "UTC")!

    private func date(_ s: String) -> Date {
        ISO8601DateFormatter().date(from: s + "T12:00:00Z")!
    }

    private func income(_ shekels: Int, _ percent: Int = 10, day: String = "2026-12-01") -> Entry {
        Entry(kind: .income, amount: shekels * 100, percent: percent, date: date(day))
    }

    private func given(_ shekels: Int, day: String = "2026-12-02") -> Entry {
        Entry(kind: .given, amount: shekels * 100, date: date(day))
    }

    // MARK: חישוב

    func testTenPercent() {
        XCTAssertEqual(Money.due(amount: 1_000_000, percent: 10), 100_000)   // ₪10,000 -> ₪1,000
        XCTAssertEqual(Money.due(amount: 123_45, percent: 10), 12_35)        // 12.345 מתעגל למעלה
        XCTAssertEqual(Money.due(amount: 123_44, percent: 10), 12_34)
        XCTAssertEqual(Money.due(amount: 4, percent: 10), 0)
        XCTAssertEqual(Money.due(amount: 5, percent: 10), 1)
    }

    func testTwentyPercent() {
        XCTAssertEqual(Money.due(amount: 1_000_000, percent: 20), 200_000)   // ₪10,000 -> ₪2,000
        XCTAssertEqual(Money.due(amount: 123_45, percent: 20), 24_69)
        XCTAssertEqual(Money.due(amount: 1, percent: 20), 0)
        XCTAssertEqual(Money.due(amount: 3, percent: 20), 1)
    }

    func testDeduction() {
        XCTAssertEqual(Money.due(amount: 5000_00, deduction: 1200_00, percent: 10), 380_00)
        XCTAssertEqual(Money.due(amount: 5000_00, deduction: 1200_00, percent: 20), 760_00)
        XCTAssertEqual(Money.due(amount: 100_00, deduction: 500_00, percent: 10), 0, "לא יוצאים במינוס")
        XCTAssertEqual(Money.due(amount: 100_00, deduction: -500_00, percent: 10), 10_00)
    }

    func testSumOfManySmallAmountsIsExact() {
        let entries = (0..<1000).map { _ in Entry(kind: .income, amount: 10, percent: 10) }
        XCTAssertEqual(Summary(entries).owed, 1000)
    }

    func testBalanceMixedRates() {
        let s = Summary([income(1000, 10), income(500, 20), given(150, day: "2026-12-05")])
        XCTAssertEqual(s.income, 1500_00)
        XCTAssertEqual(s.owed, 200_00)
        XCTAssertEqual(s.given, 150_00)
        XCTAssertEqual(s.balance, 50_00)
        XCTAssertEqual(s.percentFilled, 75)
    }

    func testJarResetsAfterZero() {
        let s = Summary([income(1000), given(100), income(2000, day: "2026-12-03"), given(50, day: "2026-12-04")])
        XCTAssertEqual(s.balance, 150_00)
        XCTAssertEqual(s.percentFilled, 25, "הצנצנת נמדדת מאז האפס האחרון")
    }

    func testGivingAhead() {
        let ahead = Summary([given(300, day: "2026-11-01")])
        XCTAssertEqual(ahead.balance, -300_00)
        XCTAssertEqual(ahead.fill, 1)
        let after = Summary([given(30, day: "2026-11-01"), income(1000)])
        XCTAssertEqual(after.balance, 70_00)
        XCTAssertEqual(after.percentFilled, 30, "מה שניתן מראש כבר בצנצנת")
    }

    func testOrderOfTypingDoesNotMatter() {
        let a = [income(1000), given(40), income(500, 20, day: "2026-12-09")]
        XCTAssertEqual(Summary(a), Summary(a.reversed()))
    }

    func testEmpty() {
        XCTAssertEqual(Summary([]).balance, 0)
        XCTAssertEqual(Summary([]).fill, 0)
    }

    // MARK: קלט

    func testParse() {
        XCTAssertEqual(Money.parse("1500"), 1500_00)
        XCTAssertEqual(Money.parse("1,500"), 1500_00)
        XCTAssertEqual(Money.parse("1,234,567.8"), 123_456_780)
        XCTAssertEqual(Money.parse("99.90"), 99_90)
        XCTAssertEqual(Money.parse("12,50"), 12_50)
        XCTAssertEqual(Money.parse(" ₪ 300 "), 300_00)
        XCTAssertEqual(Money.parse(".5"), 50)
        for bad in ["", "0", "-5", "abc", "1.2.3", "1.234", ".", "1234567890", "١٢"] {
            XCTAssertNil(Money.parse(bad), bad)
        }
    }

    func testShow() {
        let clean = { (s: String) in s.filter { !"\u{2066}\u{2069}".contains($0) } }
        XCTAssertEqual(clean(Money.show(1234_00)), "₪1,234")
        XCTAssertEqual(clean(Money.show(1234_50)), "₪1,234.50")
        XCTAssertEqual(clean(Money.show(-5_00)), "₪5")
    }

    // MARK: חודשים ויצוא

    func testMonthsGregorianAndHebrew() {
        let entries = [income(100, day: "2026-11-30"), income(100, day: "2026-12-05"), given(5, day: "2026-12-20")]
        let greg = Money.months(entries, hebrew: false, timeZone: utc)
        XCTAssertEqual(greg.map { $0.entries.count }, [2, 1])
        XCTAssertTrue(greg[0].title.contains("דצמבר"), greg[0].title)
        XCTAssertEqual(greg[0].owed, 10_00)
        XCTAssertEqual(greg[0].given, 5_00)
        // ר״ח טבת תשפ״ז חל ב-10.12.2026
        let heb = Money.months(entries, hebrew: true, timeZone: utc)
        XCTAssertEqual(heb.map { $0.entries.count }, [1, 2])
        XCTAssertTrue(heb[0].title.contains("טבת"), heb[0].title)
        XCTAssertTrue(heb[1].title.contains("כסלו"), heb[1].title)
    }

    func testCSV() {
        var risky = income(1000, 20)
        risky.note = "=HYPERLINK(\"x\"), שורה\nשנייה"
        let csv = Money.csv([risky, given(50)], timeZone: utc)
        XCTAssertTrue(csv.hasPrefix("\u{FEFF}תאריך,"))
        XCTAssertTrue(csv.contains("2026-12-01,"))
        XCTAssertTrue(csv.contains("נכנס,1000,0,20,200,"))
        XCTAssertTrue(csv.contains("ניתן,50,,,,"))
        XCTAssertTrue(csv.contains("\"'=HYPERLINK(\"\"x\"\"), שורה שנייה\""))
        XCTAssertTrue(csv.contains("יתרה,150"))
    }

    // MARK: שמירה

    @MainActor func testStorePersistsAndCloses() {
        let file = URL.temporaryDirectory.appending(path: UUID().uuidString + ".json")
        let store = Store(file: file)
        XCTAssertFalse(store.upsert(income(1000)))
        XCTAssertFalse(store.upsert(given(40)))
        var edited = store.entries[0]
        edited.percent = 20
        store.upsert(edited)
        XCTAssertEqual(Store(file: file).summary.balance, 160_00)
        XCTAssertTrue(store.upsert(given(160)), "סגירת היתרה מפעילה חגיגה")
        store.delete(edited)
        XCTAssertEqual(Store(file: file).entries.count, 2)
        store.deleteAll()
        XCTAssertTrue(Store(file: file).entries.isEmpty)
    }

    @MainActor func testBrokenFileIsNotLost() throws {
        let dir = URL.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let file = dir.appending(path: "ledger.json")
        try Data("not json".utf8).write(to: file)
        let store = Store(file: file)
        XCTAssertNotNil(store.problem)
        store.upsert(income(10))
        let backups = try FileManager.default.contentsOfDirectory(atPath: dir.path).filter { $0.hasPrefix("ledger-backup") }
        XCTAssertEqual(backups.count, 1)
    }

    // הווידג'ט קורא מכאן: אם ה-entitlements שבורים, זה ייכשל
    func testSharedKeychainSnapshot() {
        let snap = Snapshot(balance: 12_345, percentFilled: 40, hasData: true, hideAmounts: true)
        XCTAssertEqual(snap.save(), errSecSuccess)
        XCTAssertEqual(Snapshot.load(), snap)
        XCTAssertEqual(Snapshot.empty.save(), errSecSuccess)
        XCTAssertEqual(Snapshot.load(), .empty)
    }

    func testStoreRequirements() {
        let info = Bundle.main.infoDictionary ?? [:]
        XCTAssertFalse((info["CFBundleDisplayName"] as? String ?? "").isEmpty)
        // אפל דוחה העלאה בלי ארבעת הכיוונים
        XCTAssertEqual((info["UISupportedInterfaceOrientations"] as? [String])?.count, 4)
        let plugins = Bundle.main.builtInPlugInsURL.flatMap { try? FileManager.default.contentsOfDirectory(atPath: $0.path) } ?? []
        XCTAssertTrue(plugins.contains("MaaserWidget.appex"), "\(plugins)")
    }
}

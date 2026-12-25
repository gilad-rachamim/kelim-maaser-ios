import Foundation

/// כל הסכומים באגורות (מספר שלם), כדי שלא יהיו טעויות עיגול של שברים.
enum EntryKind: String, Codable {
    case income, given
}

struct Entry: Identifiable, Codable, Equatable {
    var id = UUID()
    var kind: EntryKind
    var amount: Int
    var deduction: Int = 0
    var percent: Int = 10
    var date: Date = .now
    var note: String = ""

    /// כמה להפריש מהרישום הזה (נתינה אינה יוצרת חיוב)
    var due: Int {
        kind == .income ? Money.due(amount: amount, deduction: deduction, percent: percent) : 0
    }
}

struct Summary: Equatable {
    var income = 0
    var owed = 0
    var given = 0
    var cycleOwed = 0
    var cycleGiven = 0

    /// חיובי: נשאר להפריש. שלילי: ניתן מעבר.
    var balance: Int { owed - given }

    /// כמה מלאה הצנצנת, מאז הפעם האחרונה שהיתרה הייתה אפס
    var fill: Double {
        if owed == 0 && given == 0 { return 0 }
        if balance <= 0 { return 1 }
        return cycleOwed > 0 ? min(1, max(0, Double(cycleGiven) / Double(cycleOwed))) : 0
    }

    var percentFilled: Int { Int((fill * 100).rounded(.down)) }

    init(_ entries: [Entry] = []) {
        var running = 0
        for e in entries.sorted(by: { $0.date < $1.date }) {
            if e.kind == .income {
                if running <= 0 {
                    // מחזור חדש; מה שניתן מראש כבר בתוך הצנצנת
                    cycleOwed = 0
                    cycleGiven = -running
                }
                income += e.amount
                owed += e.due
                cycleOwed += e.due
                running += e.due
            } else {
                given += e.amount
                cycleGiven += e.amount
                running -= e.amount
            }
        }
    }
}

struct MonthSection: Identifiable {
    var id: String
    var title: String
    var entries: [Entry]
    var owed: Int { entries.reduce(0) { $0 + $1.due } }
    var given: Int { entries.reduce(0) { $0 + ($1.kind == .given ? $1.amount : 0) } }
}

enum Money {
    static let maxAgorot = 99_999_999_999

    /// עשירית או חומש, בעיגול רגיל לאגורה
    static func due(amount: Int, deduction: Int = 0, percent: Int) -> Int {
        let base = max(0, min(amount, maxAgorot) - max(0, deduction))
        return (base * percent + 50) / 100
    }

    /// קולט "1,234.5", "₪ 300", "12,50". מחזיר nil לקלט לא תקין, לשלילי ולאפס.
    static func parse(_ text: String) -> Int? {
        var t = text.filter { !$0.isWhitespace && !"₪\u{200E}\u{200F}\u{2066}\u{2067}\u{2068}\u{2069}".contains($0) }
        let commas = t.filter { $0 == "," }.count
        if commas == 1, !t.contains("."), let i = t.firstIndex(of: ","), (1...2).contains(t[t.index(after: i)...].count) {
            t = t.replacingOccurrences(of: ",", with: ".")
        } else {
            t = t.replacingOccurrences(of: ",", with: "")
        }
        let parts = t.split(separator: ".", omittingEmptySubsequences: false)
        guard parts.count <= 2 else { return nil }
        let whole = String(parts[0])
        let frac = parts.count == 2 ? String(parts[1]) : ""
        guard !(whole.isEmpty && frac.isEmpty), whole.count <= 9, frac.count <= 2,
              (whole + frac).allSatisfy({ $0.isASCII && $0.isNumber }) else { return nil }
        let value = (Int(whole) ?? 0) * 100 + (Int((frac + "00").prefix(2)) ?? 0)
        return value > 0 ? value : nil
    }

    /// סכום כמספר פשוט, לשדה עריכה ולקובץ
    static func plain(_ agorot: Int) -> String {
        let a = abs(agorot)
        let sign = agorot < 0 ? "-" : ""
        return a % 100 == 0 ? "\(sign)\(a / 100)" : String(format: "%@%d.%02d", sign, a / 100, a % 100)
    }

    /// לתצוגה: ₪1,234 או ₪1,234.50
    static func show(_ agorot: Int) -> String {
        let f = NumberFormatter()
        f.locale = Locale(identifier: "en_US")
        f.numberStyle = .decimal
        f.minimumFractionDigits = agorot % 100 == 0 ? 0 : 2
        f.maximumFractionDigits = f.minimumFractionDigits
        let number = f.string(from: NSNumber(value: Double(abs(agorot)) / 100)) ?? plain(abs(agorot))
        // LTR isolate כדי שהסימן יישאר צמוד למספר גם בתוך עברית
        return "\u{2066}₪\(number)\u{2069}"
    }

    static func months(_ entries: [Entry], hebrew: Bool, timeZone: TimeZone = .current) -> [MonthSection] {
        var cal = Calendar(identifier: hebrew ? .hebrew : .gregorian)
        cal.timeZone = timeZone
        let title = DateFormatter()
        title.calendar = cal
        title.timeZone = timeZone
        title.locale = Locale(identifier: "he_IL")
        title.dateFormat = "LLLL y"
        var sections: [MonthSection] = []
        for e in entries.sorted(by: { $0.date > $1.date }) {
            let c = cal.dateComponents([.year, .month], from: e.date)
            let key = "\(c.year ?? 0)-\(c.month ?? 0)"
            if sections.last?.id == key {
                sections[sections.count - 1].entries.append(e)
            } else {
                sections.append(MonthSection(id: key, title: title.string(from: e.date), entries: [e]))
            }
        }
        return sections
    }

    static func dayText(_ date: Date, hebrew: Bool, timeZone: TimeZone = .current) -> String {
        let f = DateFormatter()
        var cal = Calendar(identifier: hebrew ? .hebrew : .gregorian)
        cal.timeZone = timeZone
        f.calendar = cal
        f.timeZone = timeZone
        f.locale = Locale(identifier: "he_IL")
        f.dateFormat = hebrew ? "d בMMMM" : "d.M.yy"
        return f.string(from: date)
    }

    /// קובץ CSV שנפתח באקסל בעברית (עם BOM)
    static func csv(_ entries: [Entry], timeZone: TimeZone = .current) -> String {
        func cell(_ s: String) -> String {
            var v = s.replacingOccurrences(of: "\r", with: " ").replacingOccurrences(of: "\n", with: " ")
            // שלא ייפתח כנוסחה בגיליון
            if let first = v.first, "=+-@\t".contains(first) { v = "'" + v }
            return "\"" + v.replacingOccurrences(of: "\"", with: "\"\"") + "\""
        }
        let day = DateFormatter()
        day.locale = Locale(identifier: "en_US_POSIX")
        day.timeZone = timeZone
        day.dateFormat = "yyyy-MM-dd"
        let heb = DateFormatter()
        var cal = Calendar(identifier: .hebrew)
        cal.timeZone = timeZone
        heb.calendar = cal
        heb.timeZone = timeZone
        heb.locale = Locale(identifier: "he_IL")
        heb.dateStyle = .long
        var lines = ["תאריך,תאריך עברי,סוג,סכום,ניכוי,אחוז,להפרשה,הערה"]
        for e in entries.sorted(by: { $0.date < $1.date }) {
            let income = e.kind == .income
            lines.append([day.string(from: e.date), cell(heb.string(from: e.date)), income ? "נכנס" : "ניתן",
                          plain(e.amount), income ? plain(e.deduction) : "", income ? "\(e.percent)" : "",
                          income ? plain(e.due) : "", cell(e.note)].joined(separator: ","))
        }
        let s = Summary(entries)
        lines.append("")
        lines.append("סה\"כ להפרשה,\(plain(s.owed))")
        lines.append("סה\"כ ניתן,\(plain(s.given))")
        lines.append("יתרה,\(plain(s.balance))")
        return "\u{FEFF}" + lines.joined(separator: "\r\n") + "\r\n"
    }
}

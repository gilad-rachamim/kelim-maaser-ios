import Foundation
import WidgetKit

@MainActor
final class Store: ObservableObject {
    @Published private(set) var entries: [Entry] = []
    @Published var problem: String?
    let file: URL

    var summary: Summary { Summary(entries) }

    nonisolated static var defaultFile: URL {
        URL.applicationSupportDirectory.appending(path: "ledger.json")
    }

    init(file: URL = Store.defaultFile) {
        self.file = file
        load()
    }

    private func load() {
        guard FileManager.default.fileExists(atPath: file.path) else { return }
        do {
            entries = try JSONDecoder().decode([Entry].self, from: Data(contentsOf: file))
        } catch {
            // לא דורסים קובץ שלא הצלחנו לקרוא
            let backup = file.deletingLastPathComponent().appending(path: "ledger-backup-\(Int(Date.now.timeIntervalSince1970)).json")
            try? FileManager.default.copyItem(at: file, to: backup)
            problem = "לא הצלחנו לקרוא את הפנקס. עותק שלו נשמר במכשיר, ואפשר להמשיך לרשום."
        }
    }

    /// מחזיר true כשהרישום הזה סגר את היתרה (לחגיגה)
    @discardableResult
    func upsert(_ entry: Entry) -> Bool {
        let before = summary.balance
        if let i = entries.firstIndex(where: { $0.id == entry.id }) {
            entries[i] = entry
        } else {
            entries.append(entry)
        }
        save()
        return entry.kind == .given && before > 0 && summary.balance <= 0
    }

    func delete(_ entry: Entry) {
        entries.removeAll { $0.id == entry.id }
        save()
    }

    func deleteAll() {
        entries = []
        save()
    }

    private func save() {
        do {
            try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
            try JSONEncoder().encode(entries).write(to: file, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        } catch {
            problem = "השמירה נכשלה. כדאי לפנות מקום בטלפון ולנסות שוב."
        }
        publish()
    }

    /// מעדכן את הווידג'ט
    func publish() {
        let s = summary
        Snapshot(balance: s.balance, percentFilled: s.percentFilled, hasData: !entries.isEmpty,
                 hideAmounts: UserDefaults.standard.bool(forKey: "hideWidgetAmounts")).save()
        WidgetCenter.shared.reloadAllTimelines()
    }

    func exportFile() -> URL {
        let url = URL.temporaryDirectory.appending(path: "maaser.csv")
        try? Money.csv(entries).write(to: url, atomically: true, encoding: .utf8)
        return url
    }
}

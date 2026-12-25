#if DEBUG
import SwiftUI

/// ווי בדיקה. לא נכנסים לגרסה שמופצת.
enum TestHooks {
    static func prepare() {
        let env = ProcessInfo.processInfo.environment
        if env["UITEST_RESET"] != nil {
            try? FileManager.default.removeItem(at: URL.applicationSupportDirectory.appending(path: "ledger.json"))
            for key in ["defaultPercent", "hebrewMonths", "hideWidgetAmounts"] {
                UserDefaults.standard.removeObject(forKey: key)
            }
            Snapshot.empty.save()
        }
    }

    /// מציג את הווידג'ט בגדלים שלו, עם מה שנשמר באמת ב-Keychain
    static var widgetGallery: some View {
        let snap = Snapshot.load()
        return VStack(spacing: 20) {
            WidgetFace(snap: snap, size: .small).padding().frame(width: 170, height: 170).background(Palette.plum, in: RoundedRectangle(cornerRadius: 24))
            WidgetFace(snap: snap, size: .medium).padding().frame(width: 340, height: 170).background(Palette.plum, in: RoundedRectangle(cornerRadius: 24))
            WidgetFace(snap: snap, size: .lock).padding().frame(width: 200, height: 100).background(.black, in: RoundedRectangle(cornerRadius: 12))
        }
        .dynamicTypeSize(.large)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Palette.night)
    }
}
#endif

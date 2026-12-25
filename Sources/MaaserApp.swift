import SwiftUI

@main
struct MaaserApp: App {
    @StateObject private var store: Store

    init() {
        #if DEBUG
        TestHooks.prepare()
        #endif
        _store = StateObject(wrappedValue: Store())
    }

    var body: some Scene {
        WindowGroup {
            root
                .environmentObject(store)
                .environment(\.layoutDirection, .rightToLeft)
                .environment(\.locale, Locale(identifier: "he_IL"))
                .preferredColorScheme(.dark)
                .tint(Palette.mint)
        }
    }

    @ViewBuilder private var root: some View {
        #if DEBUG
        if ProcessInfo.processInfo.environment["UITEST_WIDGET"] != nil {
            TestHooks.widgetGallery
        } else {
            BalanceScreen()
        }
        #else
        BalanceScreen()
        #endif
    }
}

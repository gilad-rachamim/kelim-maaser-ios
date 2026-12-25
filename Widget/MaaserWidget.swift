import SwiftUI
import WidgetKit

struct BalanceEntry: TimelineEntry {
    let date: Date
    let snap: Snapshot
}

struct BalanceProvider: TimelineProvider {
    private static let sample = Snapshot(balance: 36000, percentFilled: 60, hasData: true, hideAmounts: false)

    func placeholder(in context: Context) -> BalanceEntry { BalanceEntry(date: .now, snap: Self.sample) }

    func getSnapshot(in context: Context, completion: @escaping (BalanceEntry) -> Void) {
        completion(BalanceEntry(date: .now, snap: context.isPreview ? Self.sample : Snapshot.load()))
    }

    // האפליקציה מרעננת בכל שינוי, אין צורך ברענון לפי שעון
    func getTimeline(in context: Context, completion: @escaping (Timeline<BalanceEntry>) -> Void) {
        completion(Timeline(entries: [BalanceEntry(date: .now, snap: Snapshot.load())], policy: .never))
    }
}

struct BalanceWidgetView: View {
    @Environment(\.widgetFamily) private var family
    var entry: BalanceEntry

    var body: some View {
        WidgetFace(snap: entry.snap, size: family == .systemSmall ? .small : family == .systemMedium ? .medium : .lock)
            .environment(\.layoutDirection, .rightToLeft)
            .containerBackground(Palette.night, for: .widget)
    }
}

@main
struct MaaserWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "balance", provider: BalanceProvider()) { entry in
            BalanceWidgetView(entry: entry)
        }
        .configurationDisplayName("יתרת מעשר")
        .description("כמה נשאר להפריש, במבט אחד")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular])
    }
}

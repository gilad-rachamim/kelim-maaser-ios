import SwiftUI

/// הפנים של הווידג'ט (נמצא כאן כדי שאפשר לצלם אותו גם בבדיקות)
struct WidgetFace: View {
    enum Size { case small, medium, lock }
    var snap: Snapshot
    var size: Size

    private var title: String {
        if !snap.hasData { return "מעשר" }
        if snap.balance > 0 { return "נשאר להפריש" }
        return snap.balance == 0 ? "הכול הופרש" : "ניתן מעבר"
    }

    private var amount: String {
        if !snap.hasData { return "נגיעה להתחלה" }
        if snap.hideAmounts { return "\(snap.percentFilled)% בצנצנת" }
        return Money.show(snap.balance)
    }

    var body: some View {
        switch size {
        case .lock:
            VStack(alignment: .leading) {
                Text(title).font(.headline)
                Text(amount).font(.title3.bold()).privacySensitive()
                ProgressView(value: Double(snap.percentFilled), total: 100)
            }
        case .small:
            VStack(spacing: 4) {
                JarView(fill: Double(snap.percentFilled) / 100).accessibilityHidden(true)
                Text(title).font(.caption).foregroundStyle(Palette.lilac)
                Text(amount).font(.title3.bold()).foregroundStyle(Palette.cream)
                    .minimumScaleFactor(0.5).lineLimit(1).privacySensitive()
            }
        case .medium:
            HStack(spacing: 16) {
                JarView(fill: Double(snap.percentFilled) / 100).accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 6) {
                    Text(title).font(.headline).foregroundStyle(Palette.lilac)
                    Text(amount).font(.title.bold()).foregroundStyle(Palette.mint)
                        .minimumScaleFactor(0.5).lineLimit(1).privacySensitive()
                    HStack {
                        Link(destination: URL(string: "maaser://income")!) { chip("נכנס") }
                        Link(destination: URL(string: "maaser://given")!) { chip("יצא") }
                    }
                }
                Spacer(minLength: 0)
            }
        }
    }

    private func chip(_ text: String) -> some View {
        Text(text).font(.subheadline.bold())
            .padding(.horizontal, 14).padding(.vertical, 6)
            .background(Palette.mint, in: Capsule())
            .foregroundStyle(Palette.night)
    }
}

import SwiftUI

struct GuideView: View {
    var finish: () -> Void
    @State private var step = 0

    private let steps: [(title: String, text: String, fill: Double)] = [
        ("צנצנת אחת, חשבון ברור", "המסך מראה כמה עוד נשאר להפריש. ככל שנותנים, הצנצנת מתמלאת.", 0.25),
        ("שני כפתורים בלבד", "״נכנס״ כשמגיע כסף, ״יצא לצדקה״ כשנותנים. מעשר או חומש, לבחירתכם.", 0.6),
        ("גם בלי לפתוח", "אפשר לשים את היתרה בווידג'ט במסך הבית. הכול נשמר בטלפון, בלי הרשמה ובלי פרסומות.", 1)
    ]

    var body: some View {
        VStack(spacing: 16) {
            HStack {
                Spacer()
                Button("דלג", action: finish).font(.title3)
            }
            ScrollView {
                VStack(spacing: 18) {
                    JarView(fill: steps[step].fill).frame(height: 180).accessibilityHidden(true)
                    Text(steps[step].title).font(.title.bold()).foregroundStyle(Palette.cream)
                    Text(steps[step].text).font(.title3).foregroundStyle(Palette.lilac)
                }
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
            }
            Text("\(step + 1) מתוך \(steps.count)").font(.footnote).foregroundStyle(Palette.lilac)
            Button {
                if step + 1 < steps.count { step += 1 } else { finish() }
            } label: {
                Text(step + 1 < steps.count ? "הבא" : "מתחילים")
                    .font(.title3.bold()).foregroundStyle(Palette.night)
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .background(Palette.mint, in: Capsule())
            }
        }
        .padding(24)
        .background(Palette.night)
    }
}

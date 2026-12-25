import SwiftUI

private enum SheetKind: Identifiable {
    case new(EntryKind), edit(Entry), settings, guide
    var id: String {
        switch self {
        case .new(let k): return "new-" + k.rawValue
        case .edit(let e): return e.id.uuidString
        case .settings: return "settings"
        case .guide: return "guide"
        }
    }
}

struct BalanceScreen: View {
    @EnvironmentObject private var store: Store
    @AppStorage("seenGuide") private var seenGuide = false
    @AppStorage("hebrewMonths") private var hebrewMonths = false
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var sheet: SheetKind?
    @State private var celebrating = false

    var body: some View {
        let summary = store.summary
        NavigationStack {
            List {
                Section {
                    hero(summary)
                    buttons
                }
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)

                ForEach(Money.months(store.entries, hebrew: hebrewMonths)) { month in
                    Section {
                        ForEach(month.entries) { entry in
                            row(entry)
                        }
                    } header: {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(month.title).font(.headline).foregroundStyle(Palette.cream)
                            Text("להפרשה \(Money.show(month.owed)) · ניתן \(Money.show(month.given))")
                                .font(.subheadline).foregroundStyle(Palette.lilac)
                        }
                        .textCase(nil)
                        .accessibilityElement(children: .combine)
                    }
                    .listRowBackground(Palette.plum)
                }

                Section {
                    Text("מיזם הכלים של גילעד רחמים\nבחינם, בלי הרשמה ובלי פרסומות")
                        .font(.footnote)
                        .multilineTextAlignment(.center)
                        .foregroundStyle(Palette.lilac)
                        .frame(maxWidth: .infinity)
                }
                .listRowBackground(Color.clear)
            }
            .scrollContentBackground(.hidden)
            .background(Palette.night)
            .navigationTitle("מעשר כספים")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { sheet = .guide } label: { Image(systemName: "questionmark.circle") }
                        .accessibilityLabel("הדרכה")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { sheet = .settings } label: { Image(systemName: "gearshape") }
                        .accessibilityLabel("הגדרות ויצוא")
                }
            }
        }
        .overlay { if celebrating { Celebration(still: reduceMotion) { celebrating = false } } }
        .sheet(item: $sheet) { kind in
            Group {
                switch kind {
                case .new(let k): EntrySheet(kind: k, onSaved: saved)
                case .edit(let e): EntrySheet(editing: e, onSaved: saved)
                case .settings: SettingsSheet()
                case .guide: GuideView { sheet = nil }
                }
            }
            .environment(\.layoutDirection, .rightToLeft)
            .environment(\.locale, Locale(identifier: "he_IL"))
            .preferredColorScheme(.dark)
            .tint(Palette.mint)
        }
        .alert("שימו לב", isPresented: Binding(get: { store.problem != nil }, set: { if !$0 { store.problem = nil } })) {
            Button("הבנתי", role: .cancel) {}
        } message: {
            Text(store.problem ?? "")
        }
        .onAppear {
            store.publish()
            if !seenGuide { sheet = .guide; seenGuide = true }
        }
        .onOpenURL { url in
            if let kind = EntryKind(rawValue: url.host() ?? "") { sheet = .new(kind) }
        }
    }

    private func saved(_ closedBalance: Bool) {
        sheet = nil
        if closedBalance {
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            celebrating = true
        }
    }

    private func hero(_ s: Summary) -> some View {
        VStack(spacing: 10) {
            JarView(fill: s.fill)
                .frame(height: typeSize.isAccessibilitySize ? 130 : 210)
                .animation(reduceMotion ? nil : .spring(duration: 0.9), value: s.fill)
                .accessibilityElement()
                .accessibilityLabel("צנצנת צדקה")
                .accessibilityValue("מלאה ב-\(s.percentFilled) אחוז")
            if store.entries.isEmpty {
                Text("עוד אין רישומים").font(.title2.bold()).foregroundStyle(Palette.cream)
                Text("רושמים כסף שנכנס, ומיד רואים כמה להפריש.")
                    .foregroundStyle(Palette.lilac).multilineTextAlignment(.center)
            } else {
                Text(s.balance > 0 ? "נשאר להפריש" : s.balance == 0 ? "הכול הופרש" : "ניתן מעבר")
                    .font(.title3.weight(.semibold)).foregroundStyle(Palette.lilac)
                Text(Money.show(s.balance))
                    .font(.system(.largeTitle, design: .rounded).weight(.heavy))
                    .foregroundStyle(Palette.mint)
                    .lineLimit(1).minimumScaleFactor(0.4)
                    .accessibilityIdentifier("balance")
                VStack(spacing: 2) {
                    Text("סה״כ להפרשה \(Money.show(s.owed))")
                    Text("סה״כ ניתן \(Money.show(s.given))")
                }
                .font(.footnote).foregroundStyle(Palette.lilac).multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var buttons: some View {
        let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 10)) : AnyLayout(HStackLayout(spacing: 12))
        return layout {
            Button { sheet = .new(.income) } label: {
                Label("נכנס", systemImage: "arrow.down.circle.fill")
                    .font(.title3.bold()).foregroundStyle(Palette.night)
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .background(Palette.mint, in: Capsule())
            }
            .accessibilityHint("רישום כסף שנכנס")
            .accessibilityIdentifier("addIncome")
            Button { sheet = .new(.given) } label: {
                Label("יצא לצדקה", systemImage: "arrow.up.heart.fill")
                    .font(.title3.bold()).foregroundStyle(Palette.cream)
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .overlay(Capsule().stroke(Palette.mint, lineWidth: 2))
                    .contentShape(Capsule())
            }
            .accessibilityHint("רישום צדקה שניתנה")
            .accessibilityIdentifier("addGiven")
        }
        // בלי זה כל השורה ברשימה נהפכת לכפתור אחד
        .buttonStyle(.borderless)
    }

    private func row(_ e: Entry) -> some View {
        let income = e.kind == .income
        let title = e.note.isEmpty ? (income ? "נכנס" : "צדקה") : e.note
        let detail = Money.dayText(e.date, hebrew: hebrewMonths) + (income ? " · \(e.percent)% = \(Money.show(e.due))" : " · ניתן")
        let amount = Text(Money.show(e.amount)).font(.headline).foregroundStyle(income ? Palette.cream : Palette.mint)
        let text = VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.body).foregroundStyle(Palette.cream)
            Text(detail).font(.subheadline).foregroundStyle(Palette.lilac)
        }
        return Button { sheet = .edit(e) } label: {
            if typeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 4) { text; amount }
                    .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                HStack(spacing: 10) {
                    Image(systemName: income ? "arrow.down.circle" : "heart.fill")
                        .foregroundStyle(income ? Palette.lilac : Palette.mint).accessibilityHidden(true)
                    text
                    Spacer()
                    amount
                }
            }
        }
        .accessibilityHint("עריכה או מחיקה")
        .swipeActions {
            Button("מחיקה", role: .destructive) { store.delete(e) }
        }
    }
}

/// מטבעות שנופלים כשהיתרה מגיעה לאפס
struct Celebration: View {
    var still: Bool
    var done: () -> Void
    @State private var falling = false

    var body: some View {
        GeometryReader { geo in
            ZStack {
                Color.black.opacity(0.55)
                if !still {
                    ForEach(0..<18, id: \.self) { i in
                        Circle()
                            .fill(Palette.mint)
                            .overlay(Text("₪").font(.system(size: 14, weight: .bold)).foregroundStyle(Palette.night))
                            .frame(width: 28, height: 28)
                            .position(x: geo.size.width * CGFloat((i * 37) % 100) / 100,
                                      y: falling ? geo.size.height + 40 : -40 - CGFloat((i * 53) % 260))
                    }
                    .accessibilityHidden(true)
                }
                VStack(spacing: 12) {
                    Text("סגרתם את היתרה!").font(.largeTitle.bold())
                    Text("הכול הופרש. תזכו למצוות.").font(.title3)
                    Button("המשך", action: done)
                        .font(.title3.bold())
                        .foregroundStyle(Palette.night)
                        .padding(.horizontal, 36).padding(.vertical, 12)
                        .background(Palette.mint, in: Capsule())
                }
                .foregroundStyle(Palette.cream)
                .multilineTextAlignment(.center)
                .padding(24)
                .background(Palette.plum, in: RoundedRectangle(cornerRadius: 24))
                .padding()
            }
        }
        .ignoresSafeArea()
        .accessibilityAddTraits(.isModal)
        .onAppear { withAnimation(.easeIn(duration: 2.2)) { falling = true } }
    }
}

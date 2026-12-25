import SwiftUI

struct EntrySheet: View {
    @EnvironmentObject private var store: Store
    @Environment(\.dismiss) private var dismiss
    // מצב מיקוד נפרד לכל שדה: Bool משותף העביר את המקלדת לשדה הלא נכון
    private enum Field { case amount, deduction, note }
    @FocusState private var focus: Field?
    @State private var entry: Entry
    @State private var amountText: String
    @State private var deductionText: String
    @State private var confirmDelete = false
    private let isNew: Bool
    private let onSaved: (Bool) -> Void

    init(kind: EntryKind, onSaved: @escaping (Bool) -> Void) {
        let percent = UserDefaults.standard.integer(forKey: "defaultPercent")
        _entry = State(initialValue: Entry(kind: kind, amount: 0, percent: percent == 20 ? 20 : 10))
        _amountText = State(initialValue: "")
        _deductionText = State(initialValue: "")
        isNew = true
        self.onSaved = onSaved
    }

    init(editing: Entry, onSaved: @escaping (Bool) -> Void) {
        _entry = State(initialValue: editing)
        _amountText = State(initialValue: Money.plain(editing.amount))
        _deductionText = State(initialValue: editing.deduction > 0 ? Money.plain(editing.deduction) : "")
        isNew = false
        self.onSaved = onSaved
    }

    private var income: Bool { entry.kind == .income }
    private var amount: Int? { Money.parse(amountText) }
    private var deduction: Int? { deductionText.isEmpty ? 0 : Money.parse(deductionText) ?? (deductionText == "0" ? 0 : nil) }
    private var valid: Bool {
        guard let amount else { return false }
        guard income else { return true }
        guard let deduction else { return false }
        return deduction <= amount
    }

    var body: some View {
        NavigationStack {
            Form {
                Section(income ? "כמה נכנס? (בשקלים)" : "כמה נתתם? (בשקלים)") {
                    TextField("0", text: $amountText)
                        .keyboardType(.decimalPad)
                        .font(.system(.largeTitle, design: .rounded).bold())
                        .focused($focus, equals: .amount)
                        // בעברית הספרות נעלמו מהשדה בזמן ההקלדה: השדה משמאל לימין, מיושר לימין
                        .multilineTextAlignment(.trailing)
                        .environment(\.layoutDirection, .leftToRight)
                        .accessibilityLabel("סכום בשקלים")
                        .accessibilityIdentifier("amount")
                    if !amountText.isEmpty && amount == nil {
                        Text("יש לכתוב מספר חיובי, למשל 1500 או 99.90").foregroundStyle(.orange)
                    }
                    if !income && store.summary.balance > 0 && isNew {
                        Button("כל היתרה: \(Money.show(store.summary.balance))") {
                            amountText = Money.plain(store.summary.balance)
                        }
                        .accessibilityIdentifier("allBalance")
                    }
                }
                if income {
                    Section("כמה מפרישים") {
                        Picker("אחוז", selection: $entry.percent) {
                            Text("מעשר 10%").tag(10)
                            Text("חומש 20%").tag(20)
                        }
                        .pickerStyle(.segmented)
                        VStack(alignment: .leading, spacing: 4) {
                            Text("ניכוי הוצאות (לא חובה)").font(.subheadline).foregroundStyle(Palette.lilac)
                            TextField("0", text: $deductionText)
                                .keyboardType(.decimalPad)
                                .focused($focus, equals: .deduction)
                                // בעברית הספרות נעלמו מהשדה בזמן ההקלדה: השדה משמאל לימין, מיושר לימין
                                .multilineTextAlignment(.trailing)
                                .environment(\.layoutDirection, .leftToRight)
                                .font(.title3)
                                .accessibilityLabel("ניכוי הוצאות בשקלים")
                                .accessibilityIdentifier("deduction")
                        }
                        if !valid && amount != nil {
                            Text("הניכוי צריך להיות מספר שאינו גדול מהסכום").foregroundStyle(.orange)
                        }
                        if valid, let amount, let deduction {
                            Text("להפרשה: \(Money.show(Money.due(amount: amount, deduction: deduction, percent: entry.percent)))")
                                .font(.title3.bold()).foregroundStyle(Palette.mint)
                                .accessibilityIdentifier("duePreview")
                        }
                    }
                }
                Section("פרטים") {
                    TextField(income ? "ממה? למשל משכורת" : "למי? למשל קופת צדקה", text: $entry.note)
                        .focused($focus, equals: .note)
                        .accessibilityIdentifier("note")
                    DatePicker("תאריך", selection: $entry.date, displayedComponents: .date)
                }
                Section {
                    Button(action: save) {
                        Text("שמירה")
                            .font(.title3.bold()).foregroundStyle(Palette.night)
                            .frame(maxWidth: .infinity, minHeight: 48)
                            .background(Palette.mint.opacity(valid ? 1 : 0.45), in: Capsule())
                    }
                    .buttonStyle(.borderless)
                    .disabled(!valid)
                    .accessibilityIdentifier("saveBottom")
                }
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
                if !isNew {
                    Section {
                        Button("מחיקת הרישום", role: .destructive) { confirmDelete = true }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Palette.night)
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(income ? "נכנס כסף" : "יצא לצדקה")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("סגור") { dismiss() }
                }
                // שמירה תמיד בהישג יד, גם כשהמקלדת פתוחה
                ToolbarItem(placement: .confirmationAction) {
                    Button("שמירה", action: save)
                        .disabled(!valid)
                        .accessibilityIdentifier("save")
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("סיום") { focus = nil }
                }
            }
            .confirmationDialog("למחוק את הרישום?", isPresented: $confirmDelete, titleVisibility: .visible) {
                Button("מחיקה", role: .destructive) {
                    store.delete(entry)
                    dismiss()
                }
                Button("ביטול", role: .cancel) {}
            }
        }
        .onAppear { if isNew { focus = .amount } }
    }

    private func save() {
        guard valid, let amount else { return }
        var e = entry
        e.amount = amount
        e.deduction = income ? (deduction ?? 0) : 0
        e.note = e.note.trimmingCharacters(in: .whitespacesAndNewlines)
        onSaved(store.upsert(e))
    }
}

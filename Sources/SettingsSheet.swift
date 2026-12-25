import SwiftUI

struct SettingsSheet: View {
    @EnvironmentObject private var store: Store
    @Environment(\.dismiss) private var dismiss
    @AppStorage("defaultPercent") private var defaultPercent = 10
    @AppStorage("hebrewMonths") private var hebrewMonths = false
    @AppStorage("hideWidgetAmounts") private var hideWidgetAmounts = false
    @State private var confirmDelete = false

    var body: some View {
        NavigationStack {
            Form {
                Section("ברירת מחדל להכנסה חדשה") {
                    Picker("אחוז", selection: $defaultPercent) {
                        Text("מעשר 10%").tag(10)
                        Text("חומש 20%").tag(20)
                    }
                    .pickerStyle(.segmented)
                }
                Section("פנקס") {
                    Toggle("חודשים עבריים", isOn: $hebrewMonths)
                    ShareLink(item: store.exportFile()) {
                        Label("יצוא הפנקס לקובץ (CSV)", systemImage: "square.and.arrow.up")
                    }
                    .disabled(store.entries.isEmpty)
                    .accessibilityIdentifier("export")
                }
                Section("ווידג'ט") {
                    Text("להוספה למסך הבית: לחיצה ארוכה על מקום ריק, עריכה, הוספת ווידג'ט, ובוחרים מעשר.")
                    Toggle("להסתיר סכומים בווידג'ט", isOn: $hideWidgetAmounts)
                }
                Section("חשוב לדעת") {
                    Text("האפליקציה עושה חשבון בלבד ואינה פוסקת הלכה. מה חייב במעשר, מה מותר לנכות ולמי לתת: שואלים רב.")
                    Text("הפנקס נשמר רק בטלפון הזה (ובגיבוי של אפל, אם הפעלתם). שום דבר לא נשלח אלינו.")
                }
                Section {
                    Button("מחיקת כל הפנקס", role: .destructive) { confirmDelete = true }
                        .disabled(store.entries.isEmpty)
                } footer: {
                    Text("מיזם הכלים של גילעד רחמים · מיזם חסד, בלי כוונת רווח")
                        .foregroundStyle(Palette.lilac)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Palette.night)
            .navigationTitle("הגדרות")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("סגור") { dismiss() }
                }
            }
            .onChange(of: hideWidgetAmounts) { store.publish() }
            .confirmationDialog("למחוק את כל הרישומים? אי אפשר לשחזר.", isPresented: $confirmDelete, titleVisibility: .visible) {
                Button("מחיקת הכול", role: .destructive) { store.deleteAll() }
                Button("ביטול", role: .cancel) {}
            }
        }
    }
}

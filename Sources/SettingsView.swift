import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("המקום (לזמן צאת הכוכבים)") {
                    Picker("עיר", selection: Binding(
                        get: { store.place.name },
                        set: { name in if let c = Place.cities.first(where: { $0.name == name }) { store.place = c } })) {
                        if !Place.cities.contains(where: { $0.name == store.place.name }) {
                            Text(store.place.name).tag(store.place.name)
                        }
                        ForEach(Place.cities, id: \.name) { Text($0.name).tag($0.name) }
                    }
                    .pickerStyle(.navigationLink)
                    Button { store.useMyLocation() } label: {
                        Label(store.locating ? "מאתר..." : "לפי המיקום שלי", systemImage: "location")
                    }
                    if store.locationError {
                        Text("לא הצלחנו לקבל מיקום. בחרו עיר מהרשימה.").foregroundStyle(Theme.pomegranate)
                    }
                }
                Section("תזכורת") {
                    Picker("מתי, אחרי צאת הכוכבים", selection: $store.delay) {
                        Text("מיד").tag(0)
                        Text("15 דקות").tag(15)
                        Text("30 דקות").tag(30)
                        Text("שעה").tag(60)
                    }
                    Button("שלחו תזכורת לדוגמה") {
                        if !store.reminders { store.setReminders(true) }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1) { store.sample() }
                    }
                }
                Section("נוסח") {
                    Picker("נוסח", selection: $store.nusachID) {
                        ForEach(Texts.shared.nusachim) { Text($0.name).tag($0.id) }
                    }
                }
                Section("על האפליקציה") {
                    Text("בחינם, בלי פרסומות ובלי הרשמה. הכול נשמר בטלפון בלבד.")
                    Text("האפליקציה היא עזר ואינה פוסקת הלכה. בכל שאלה פנו לרב.")
                    Text("הנוסח מתוך ספריא: סידור מצודה 1981 (CC-BY) ו-Shaliehsaboo Edition (CC0).")
                    Text("מיזם הכלים של גילעד רחמים")
                    Link("עוד כלים בחינם", destination: URL(string: "https://hakelim.com/kelim/")!)
                }
            }
            .navigationTitle("הגדרות")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("סגור") { dismiss() } }
            }
        }
        .tint(Theme.pomegranate)
    }
}

import SwiftUI

/// איזה לילה פתוח בגיליון
struct OpenNight: Identifiable {
    let day: Int
    let preview: Bool
    var id: Int { preview ? -day : day }
}

/// מה המסך הראשי מציג עכשיו
struct Season {
    let moment: Moment
    let cal: OmerCalendar
    /// שנת הספירה המוצגת בלוח
    let year: Int
    /// הלילה הנוכחי או הקרוב, אם הוא בתוך הספירה
    let tonight: Night?
    let finishedToday: Bool

    init(now: Date, place: Place) {
        moment = Moment.at(now, place)
        cal = place.calendar
        tonight = cal.night(of: moment.nightDate)
        finishedToday = tonight == nil && cal.omerDay(of: now) == 49
        year = tonight?.year ?? (finishedToday ? cal.hebrewYear(now) : cal.seasonYear(moment.nightDate))
    }

    var active: Bool { tonight != nil || finishedToday }

    /// כמה ימים עד הערב של ליל הספירה הראשון
    func daysToStart(_ now: Date) -> Int {
        let evening = cal.add(-1, cal.date(of: Night(year: year, day: 1)))
        return cal.greg.dateComponents([.day], from: cal.noon(now), to: evening).day ?? 0
    }
}

struct HomeView: View {
    @EnvironmentObject var store: Store
    @Environment(\.scenePhase) private var phase
    @AppStorage("seenGuide") private var seenGuide = false
    @State private var open: OpenNight?
    @State private var settings = false
    @State private var sampleDay = 25.0
    @State private var tick = Date()
    private let timer = Timer.publish(every: 30, on: .main, in: .common).autoconnect()

    var body: some View {
        let now = store.now
        let season = Season(now: now, place: store.place)
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    header(season, now)
                    if season.active { tonightCard(season) } else { previewCard() }
                    reminderCard
                    board(season)
                    Text("מיזם הכלים של גילעד רחמים")
                        .font(.footnote).foregroundStyle(Theme.ink)
                }
                .padding(16)
            }
            .background(Theme.sand.ignoresSafeArea())
            .navigationTitle("ספירת העומר")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { seenGuide = false } label: { Image(systemName: "questionmark.circle") }
                        .accessibilityLabel("איך זה עובד")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { settings = true } label: { Image(systemName: "gearshape") }
                        .accessibilityLabel("הגדרות")
                }
            }
        }
        .sheet(item: $open) { NightSheet(open: $0).environmentObject(store).rtl() }
        .sheet(isPresented: $settings) { SettingsView().environmentObject(store).rtl() }
        .onReceive(timer) { tick = $0 }
        .onChange(of: phase) { _, p in if p == .active { tick = Date(); store.schedule() } }
        .onChange(of: store.openTonight) { _, go in openFromNotification(go) }
        .onAppear { openFromNotification(store.openTonight) }
    }

    private func openFromNotification(_ go: Bool) {
        guard go else { return }
        store.openTonight = false
        if let night = Season(now: store.now, place: store.place).tonight { open = OpenNight(day: night.day, preview: false) }
    }

    // MARK: שדה וכותרת

    private func header(_ s: Season, _ now: Date) -> some View {
        let progress = s.active ? Double(s.tonight?.day ?? 49) / 49 : sampleDay / 49
        return VStack(spacing: 6) {
            Group {
                if let night = s.tonight {
                    Text(s.moment.isNight ? "הלילה" : "הלילה הקרוב").font(.title3)
                    Text("יום \(night.day) לעומר").font(.largeTitle.bold())
                    Text(weeks(night.day)).font(.headline)
                } else if s.finishedToday {
                    Text("השלמנו את הספירה").font(.largeTitle.bold())
                    Text("היום יום 49 לעומר. חג שבועות שמח").font(.headline)
                } else {
                    let days = s.daysToStart(now)
                    Text("עד ליל הספירה הראשון").font(.title3)
                    Text(days == 0 ? "הלילה מתחילים" : days == 1 ? "מחר בערב" : "עוד \(days) ימים")
                        .font(.largeTitle.bold())
                    Text("בערב \(dateText(s.cal.add(-1, s.cal.date(of: Night(year: s.year, day: 1))), s.cal))")
                        .font(.headline)
                }
            }
            .multilineTextAlignment(.center)
            .foregroundStyle(Theme.ink)
            FieldView(progress: progress).frame(height: 96)
        }
        .padding(.top, 14)
        .frame(maxWidth: .infinity)
        .background(Theme.card)
        .clipShape(RoundedRectangle(cornerRadius: 22))
        .accessibilityElement(children: .combine)
    }

    private func dateText(_ date: Date, _ cal: OmerCalendar) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "he_IL")
        f.calendar = cal.greg
        f.timeZone = cal.zone
        f.setLocalizedDateFormatFromTemplate("EEEEdMMMMy")
        return f.string(from: date)
    }

    // MARK: הלילה / תצוגה מקדימה

    private func tonightCard(_ s: Season) -> some View {
        VStack(spacing: 10) {
            if let night = s.tonight {
                Text(status(s, night))
                    .multilineTextAlignment(.center).foregroundStyle(Theme.ink)
                Button { open = OpenNight(day: night.day, preview: false) } label: {
                    Label("לנוסח הספירה", systemImage: "book")
                        .font(.title2.bold()).foregroundStyle(.white)
                        .frame(maxWidth: .infinity).padding(.vertical, 8)
                }
                .buttonStyle(.borderedProminent).tint(Theme.button)
                .accessibilityIdentifier("tonight")
            }
        }
    }

    private func status(_ s: Season, _ night: Night) -> String {
        if store.counted.contains(night.key) { return "ספרתם את הלילה הזה ✓" }
        if s.moment.isNight { return "עכשיו זמן הספירה" }
        let time = s.moment.tzet.map { t -> String in
            let f = DateFormatter()
            f.dateFormat = "HH:mm"
            f.timeZone = s.cal.zone
            return f.string(from: t)
        } ?? ""
        return s.moment.twilight ? "עוד לא לילה. צאת הכוכבים ב-\(time)" : "סופרים הלילה אחרי צאת הכוכבים, ב-\(time)"
    }

    private func previewCard() -> some View {
        VStack(spacing: 10) {
            Text("לילה לדוגמה: גררו וראו את השדה מבשיל")
                .font(.headline).multilineTextAlignment(.center)
            Slider(value: $sampleDay, in: 1...49, step: 1)
                .tint(Theme.button)
                .accessibilityLabel("יום לדוגמה")
                .accessibilityValue("יום \(Int(sampleDay))")
            Button { open = OpenNight(day: Int(sampleDay), preview: true) } label: {
                Text("פתחו את יום \(Int(sampleDay))")
                    .font(.title3.bold()).foregroundStyle(.white)
                    .frame(maxWidth: .infinity).padding(.vertical, 6)
            }
            .buttonStyle(.borderedProminent).tint(Theme.button)
            .accessibilityIdentifier("preview")
        }
        .foregroundStyle(Theme.ink)
        .padding(14)
        .background(Theme.card)
        .clipShape(RoundedRectangle(cornerRadius: 18))
    }

    private var reminderCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            Toggle(isOn: Binding(get: { store.reminders }, set: { store.setReminders($0) })) {
                Text("תזכורת בכל ערב של הספירה").font(.headline)
            }
            .tint(Theme.button)
            .accessibilityIdentifier("reminders")
            Text(store.reminders
                 ? "פועלת, אחרי צאת הכוכבים ב\(store.place.name). בערב שבת וחג תגיע שעה לפני השקיעה."
                 : "אפשר להפעיל כבר עכשיו, והיא תחכה לספירה.")
                .font(.subheadline)
            if store.denied {
                Text("ההתראות חסומות. אפשר לאשר אותן בהגדרות האייפון, בשורה של האפליקציה.")
                    .font(.subheadline).foregroundStyle(Theme.pomegranate)
            }
        }
        .foregroundStyle(Theme.ink)
        .padding(14)
        .background(Theme.card)
        .clipShape(RoundedRectangle(cornerRadius: 18))
    }

    // MARK: לוח 49

    private func board(_ s: Season) -> some View {
        let current = s.tonight?.day ?? (s.finishedToday ? 50 : 0)
        return VStack(spacing: 5) {
            Text("שבעה שבועות").font(.headline).foregroundStyle(Theme.ink)
                .accessibilityAddTraits(.isHeader)
            ForEach(0..<7, id: \.self) { week in
                HStack(spacing: 5) {
                    ForEach(1...7, id: \.self) { d in
                        square(week * 7 + d, current: current, year: s.year, active: s.active)
                    }
                }
            }
            if s.active && (1..<current).contains(where: { !store.counted.contains(Night(year: s.year, day: $0).key) }) {
                Text("יש לילה שלא סומן. אם לא ספרתם בו, שאלו רב איך להמשיך.")
                    .font(.footnote).foregroundStyle(Theme.pomegranate).multilineTextAlignment(.center)
            }
        }
        // כדי ששבעה ריבועים ייכנסו בשורה גם בטלפון קטן; הגיליון עצמו גדל בלי הגבלה
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
    }

    private func square(_ day: Int, current: Int, year: Int, active: Bool) -> some View {
        let done = active && store.counted.contains(Night(year: year, day: day).key)
        let passed = day < current
        let isTonight = day == current
        let fill: Color = done || isTonight ? Theme.ripe(Double(day) / 49)
            : passed ? Theme.card : Theme.ripe(Double(day) / 49).opacity(0.28)
        return Button {
            open = OpenNight(day: day, preview: !active)
        } label: {
            VStack(spacing: 0) {
                Text("\(day)").font(.callout.bold()).minimumScaleFactor(0.6).lineLimit(1)
                Image(systemName: "checkmark").font(.system(size: 9, weight: .heavy))
                    .opacity(done ? 1 : 0)
            }
            .foregroundStyle(done || isTonight ? Color.black : Theme.ink)
            .frame(maxWidth: .infinity, minHeight: 44)
            .background(fill)
            .clipShape(RoundedRectangle(cornerRadius: 9))
            .overlay(RoundedRectangle(cornerRadius: 9)
                .strokeBorder(isTonight ? Theme.pomegranate : passed && !done ? Theme.ink.opacity(0.5) : .clear,
                              style: StrokeStyle(lineWidth: isTonight ? 3 : 1, dash: isTonight ? [] : [4])))
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("day-\(day)")
        .accessibilityLabel("יום \(day), \(Texts.shared.sefirot[day - 1])")
        .accessibilityValue(done ? "נספר" : isTonight ? "הלילה" : passed ? "לא סומן" : "")
    }
}

func weeks(_ day: Int) -> String {
    let w = day / 7, d = day % 7
    let sefira = Texts.shared.sefirot[day - 1]
    if w == 0 { return sefira }
    let weekText = w == 1 ? "שבוע אחד" : "\(w) שבועות"
    let dayText = d == 0 ? "" : d == 1 ? " ויום אחד" : " ו-\(d) ימים"
    return "\(weekText)\(dayText) · \(sefira)"
}

extension View {
    func rtl() -> some View {
        environment(\.layoutDirection, .rightToLeft).environment(\.locale, Locale(identifier: "he_IL"))
    }
}

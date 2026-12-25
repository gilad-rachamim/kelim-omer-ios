import SwiftUI

/// הנוסח של לילה אחד
struct NightSheet: View {
    let open: OpenNight
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    @AppStorage("textScale") private var scale = 1.0
    @ScaledMetric(relativeTo: .body) private var base = 24.0
    @State private var marked = 0
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let season = Season(now: store.now, place: store.place)
        let text = Texts.shared.nusach(store.nusachID)
        let night = Night(year: season.year, day: open.day)
        let current = season.tonight?.day ?? (season.finishedToday ? 50 : 0)
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    nusachPicker

                    notice(season, current: current)

                    if !text.before.isEmpty {
                        more("לפני הספירה", text.before)
                    }
                    sacred(text.blessing, scale: 1)
                    sacred(text.days[open.day - 1], scale: 1.15)
                        .fontWeight(.bold)
                        .accessibilityIdentifier("count-line")
                    Text(Texts.shared.sefirot[open.day - 1])
                        .font(.title3).foregroundStyle(Theme.pomegranate)

                    if !open.preview { markButton(season, night, current: current) }

                    more("אחרי הספירה", text.after)

                    HStack {
                        Button { scale = max(0.8, scale - 0.15) } label: { Image(systemName: "textformat.size.smaller").frame(minWidth: 48, minHeight: 48).contentShape(Rectangle()) }
                            .accessibilityLabel("להקטין את הנוסח")
                        Spacer()
                        ShareLink(item: "\(text.days[open.day - 1])\n\nמתוך ספירת העומר, מיזם הכלים של גילעד רחמים") {
                            Label("שיתוף", systemImage: "square.and.arrow.up")
                        }
                        Spacer()
                        Button { scale = min(1.9, scale + 0.15) } label: { Image(systemName: "textformat.size.larger").frame(minWidth: 48, minHeight: 48).contentShape(Rectangle()) }
                            .accessibilityLabel("להגדיל את הנוסח")
                    }
                    .font(.title3)
                    .padding(.horizontal, 6)

                    Text("מקור הנוסח: \(text.source)")
                        .font(.footnote).foregroundStyle(Theme.ink)
                        .environment(\.layoutDirection, .leftToRight)
                }
                .padding(18)
            }
            .background(Theme.sand.ignoresSafeArea())
            .navigationTitle("יום \(open.day) לעומר")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("סגור") { dismiss() } }
            }
        }
        .tint(Theme.pomegranate)
        .sensoryFeedback(.success, trigger: marked)
    }

    /// הבורר המקוטע של המערכת לא גדל עם אותיות ענק, ולכן שם מוצגים כפתורים זה מתחת לזה
    @ViewBuilder
    private var nusachPicker: some View {
        if typeSize.isAccessibilitySize {
            VStack(spacing: 8) {
                ForEach(Texts.shared.nusachim) { n in
                    let chosen = n.id == store.nusachID
                    Button { store.nusachID = n.id } label: {
                        Text(n.name)
                            .font(.headline)
                            .foregroundStyle(chosen ? .white : Theme.ink)
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .background(chosen ? Theme.button : Theme.card)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(chosen ? .isSelected : [])
                }
            }
        } else {
            Picker("נוסח", selection: $store.nusachID) {
                ForEach(Texts.shared.nusachim) { Text($0.name).tag($0.id) }
            }
            .pickerStyle(.segmented)
        }
    }

    @ViewBuilder
    private func notice(_ s: Season, current: Int) -> some View {
        if let message = noticeText(s, current: current) {
            Text(message)
                .font(.headline).multilineTextAlignment(.center)
                .foregroundStyle(Theme.pomegranate)
                .frame(maxWidth: .infinity)
                .padding(10)
                .background(Theme.card)
                .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }

    private func noticeText(_ s: Season, current: Int) -> String? {
        if open.preview { return "תצוגה לדוגמה. לא סופרים עכשיו." }
        if open.day > current { return "הלילה הזה עוד לא הגיע. זו תצוגה בלבד." }
        if open.day < current { return "הלילה הזה כבר עבר. כאן אפשר רק לסמן אם ספרתם." }
        if !s.moment.isNight { return "עדיין לא לילה. סופרים אחרי צאת הכוכבים." }
        return nil
    }

    @ViewBuilder
    private func markButton(_ s: Season, _ night: Night, current: Int) -> some View {
        let done = store.counted.contains(night.key)
        if open.day < current || (open.day == current && s.moment.isNight) {
            Button {
                if done { store.counted.remove(night.key) } else { store.counted.insert(night.key); marked += 1 }
            } label: {
                Label(done ? "סומן שספרתי (לביטול)" : "ספרתי", systemImage: done ? "checkmark.circle.fill" : "circle")
                    .font(.title2.bold()).foregroundStyle(.white)
                    .frame(maxWidth: .infinity).padding(.vertical, 8)
            }
            .buttonStyle(.borderedProminent).tint(Theme.button)
            .accessibilityIdentifier("mark")
        }
    }

    private func sacred(_ value: String, scale factor: Double) -> some View {
        Text(value)
            .font(.system(size: base * scale * factor, design: .serif))
            .multilineTextAlignment(.center)
            .lineSpacing(6)
            .foregroundStyle(Theme.ink)
            .frame(maxWidth: .infinity)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func more(_ title: String, _ lines: [String]) -> some View {
        DisclosureGroup {
            VStack(spacing: 12) {
                ForEach(Array(lines.enumerated()), id: \.offset) { sacred($0.element, scale: 0.85) }
            }
            .padding(.top, 10)
        } label: {
            Text(title).font(.headline)
        }
        .padding(12)
        .background(Theme.card)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

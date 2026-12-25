import SwiftUI

/// מדריך פתיחה: שלושה מסכים
struct GuideView: View {
    let done: () -> Void
    @State private var page = 0

    private let pages: [(title: String, text: String, progress: Double)] = [
        ("49 לילות, לוח אחד", "כל ריבוע הוא לילה. נוגעים בו ונפתח הנוסח, בנוסח אשכנז, ספרד או עדות המזרח.", 0.05),
        ("לא מפספסים לילה", "אפשר להפעיל תזכורת אחרי צאת הכוכבים לפי המקום שלכם. את הרשאת ההתראות נבקש רק כשתפעילו.", 0.5),
        ("השדה מבשיל איתכם", "אחרי שספרתם מסמנים \"ספרתי\". הלוח והשדה הולכים ומזהיבים עד חג השבועות. לפני העומר אפשר לנסות לילה לדוגמה.", 1)
    ]

    var body: some View {
        let p = pages[page]
        ScrollView {
            VStack(spacing: 22) {
                FieldView(progress: p.progress).frame(height: 130)
                Text(p.title).font(.title.bold()).accessibilityAddTraits(.isHeader)
                Text(p.text).font(.title3)
                Text("\(page + 1) מתוך \(pages.count)").font(.footnote)
            }
            .multilineTextAlignment(.center)
            .foregroundStyle(Theme.ink)
            .padding(24)
        }
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 8) {
                Button { if page < pages.count - 1 { page += 1 } else { done() } } label: {
                    Text(page < pages.count - 1 ? "הבא" : "מתחילים")
                        .font(.title2.bold()).foregroundStyle(.white)
                        .frame(maxWidth: .infinity).padding(.vertical, 8)
                }
                .buttonStyle(.borderedProminent).tint(Theme.button)
                Button("דלג", action: done).font(.title3).tint(Theme.pomegranate)
            }
            .padding(.horizontal, 24).padding(.bottom, 8)
            .background(Theme.sand)
        }
        .background(Theme.sand.ignoresSafeArea())
    }
}

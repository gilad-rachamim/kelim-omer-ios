import Foundation
import UserNotifications

#if DEBUG
/// ווים לבדיקות אוטומטיות בלבד; בבנייה של אפל (Release) הם לא קיימים.
enum TestHooks {
    private static var env: [String: String] { ProcessInfo.processInfo.environment }

    /// שעה קבועה: UITEST_NOW = "yyyy-MM-dd HH:mm" בשעון ישראל
    static var now: Date? {
        guard let text = env["UITEST_NOW"] else { return nil }
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone(identifier: "Asia/Jerusalem")
        f.dateFormat = "yyyy-MM-dd HH:mm"
        return f.date(from: text)
    }

    static func reset() {
        guard env["UITEST_RESET"] == "1", let id = Bundle.main.bundleIdentifier else { return }
        UserDefaults.standard.removePersistentDomain(forName: id)
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
    }
}
#endif

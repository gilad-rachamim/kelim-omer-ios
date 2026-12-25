import Foundation
import UserNotifications
import CoreLocation

/// תזכורת מתוכננת אחת
struct Reminder: Equatable {
    let night: Night
    let at: Date
    let title: String
    let body: String
}

enum Planner {
    /// תזכורות ללילות הקרובים של הספירה (של השנה הזאת או הבאה), בלי לילות שכבר סומנו.
    static func plan(now: Date, place: Place, delay: Int, counted: Set<String>, limit: Int = 49) -> [Reminder] {
        let cal = place.calendar
        let moment = Moment.at(now, place)
        var year = cal.seasonYear(cal.noon(now))
        var out: [Reminder] = []
        // שנתיים קדימה מכסות גם את המקרה שבו כל לילות השנה כבר עברו
        for _ in 0..<2 where out.isEmpty {
            for day in 1...49 {
                let night = Night(year: year, day: day)
                let date = cal.date(of: night)
                guard date >= cal.noon(moment.nightDate), !counted.contains(night.key) else { continue }
                let evening = cal.add(-1, date)
                let sun = Sun(day: evening, lat: place.lat, lon: place.lon, calendar: cal.greg)
                let holy = cal.isHoly(date, diaspora: !place.inIsrael)
                let at: Date?
                if holy {
                    at = sun.sunset?.addingTimeInterval(-60 * 60)
                } else {
                    at = sun.tzet?.addingTimeInterval(Double(delay * 60))
                }
                guard let at, at > now else { continue }
                out.append(Reminder(
                    night: night, at: at,
                    title: holy ? "לפני כניסת שבת וחג: ספירת העומר" : "זמן לספור את העומר",
                    body: holy ? "הלילה, אחרי צאת הכוכבים, סופרים יום \(day) לעומר. התזכורת הגיעה מוקדם כדי לא לצלצל בשבת ובחג."
                               : "הלילה סופרים יום \(day) לעומר. נוגעים כאן לפתיחת הנוסח."))
                if out.count == limit { break }
            }
            year += 1
        }
        return out
    }
}

final class Store: NSObject, ObservableObject, UNUserNotificationCenterDelegate, CLLocationManagerDelegate {
    private let defaults = UserDefaults.standard
    private let location = CLLocationManager()

    @Published var counted: Set<String> { didSet { defaults.set(Array(counted), forKey: "counted"); schedule() } }
    @Published var place: Place { didSet { savePlace(); schedule() } }
    @Published var nusachID: String { didSet { defaults.set(nusachID, forKey: "nusach") } }
    @Published var reminders: Bool { didSet { defaults.set(reminders, forKey: "reminders") } }
    @Published var delay: Int { didSet { defaults.set(delay, forKey: "delay"); schedule() } }
    @Published var denied = false
    @Published var locating = false
    @Published var locationError = false
    /// לילה שנפתח מתוך התראה
    @Published var openTonight = false

    override init() {
        counted = Set(defaults.stringArray(forKey: "counted") ?? [])
        nusachID = defaults.string(forKey: "nusach") ?? "ashkenaz"
        reminders = defaults.bool(forKey: "reminders")
        delay = defaults.integer(forKey: "delay")
        if let name = defaults.string(forKey: "placeName") {
            place = Place(name: name, lat: defaults.double(forKey: "lat"), lon: defaults.double(forKey: "lon"))
        } else {
            place = Place.cities[0]
        }
        super.init()
        location.delegate = self
        location.desiredAccuracy = kCLLocationAccuracyKilometer
        let center = UNUserNotificationCenter.current()
        center.delegate = self
        let done = UNNotificationAction(identifier: "counted", title: "ספרתי", options: [])
        center.setNotificationCategories([UNNotificationCategory(identifier: "omer", actions: [done], intentIdentifiers: [])])
        schedule()
    }

    var now: Date {
#if DEBUG
        if let fixed = TestHooks.now { return fixed }
#endif
        return Date()
    }

    private func savePlace() {
        defaults.set(place.name, forKey: "placeName")
        defaults.set(place.lat, forKey: "lat")
        defaults.set(place.lon, forKey: "lon")
    }

    // MARK: תזכורות

    func setReminders(_ on: Bool) {
        guard on else { reminders = false; schedule(); return }
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { granted, _ in
            DispatchQueue.main.async {
                self.reminders = granted
                self.denied = !granted
                self.schedule()
            }
        }
    }

    func schedule() {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        guard reminders else { return }
        for r in Planner.plan(now: now, place: place, delay: delay, counted: counted) {
            let content = UNMutableNotificationContent()
            content.title = r.title
            content.body = r.body
            content.sound = .default
            content.categoryIdentifier = "omer"
            content.userInfo = ["night": r.night.key]
            var when = place.calendar.greg.dateComponents([.year, .month, .day, .hour, .minute], from: r.at)
            when.timeZone = place.zone
            center.add(UNNotificationRequest(identifier: r.night.key, content: content,
                                             trigger: UNCalendarNotificationTrigger(dateMatching: when, repeats: false)))
        }
    }

    func sample() {
        let content = UNMutableNotificationContent()
        content.title = "זמן לספור את העומר"
        content.body = "כך תיראה התזכורת בכל ערב של הספירה."
        content.sound = .default
        UNUserNotificationCenter.current().add(UNNotificationRequest(
            identifier: "sample", content: content,
            trigger: UNTimeIntervalNotificationTrigger(timeInterval: 5, repeats: false)))
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                                withCompletionHandler done: @escaping (UNNotificationPresentationOptions) -> Void) {
        done([.banner, .sound])
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
                                withCompletionHandler done: @escaping () -> Void) {
        let key = response.notification.request.content.userInfo["night"] as? String
        DispatchQueue.main.async {
            if response.actionIdentifier == "counted", let key { self.counted.insert(key) }
            else if response.actionIdentifier == UNNotificationDefaultActionIdentifier, key != nil { self.openTonight = true }
            done()
        }
    }

    // MARK: מיקום

    func useMyLocation() {
        locating = true
        locationError = false
        if location.authorizationStatus == .notDetermined { location.requestWhenInUseAuthorization() }
        else { location.requestLocation() }
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        guard locating else { return }
        switch manager.authorizationStatus {
        case .authorizedWhenInUse, .authorizedAlways: manager.requestLocation()
        case .denied, .restricted: locating = false; locationError = true
        default: break
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard locating, let c = locations.last?.coordinate else { return }
        locating = false
        // שומרים בטלפון בלבד, בדיוק של כקילומטר
        place = Place(name: "המיקום שלי", lat: (c.latitude * 100).rounded() / 100, lon: (c.longitude * 100).rounded() / 100)
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        locating = false
        locationError = true
    }
}

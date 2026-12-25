import Foundation

/// לילה אחד של ספירה: השנה העברית ומספר היום בעומר (1-49)
struct Night: Hashable {
    let year: Int
    let day: Int
    var key: String { "\(year)-\(day)" }
}

/// לוח הספירה. כל התאריכים בשעון של המקום.
/// "התאריך של הלילה" הוא התאריך האזרחי של היום שאחריו: ליל כ"ג באפריל מתחיל בערב 22 באפריל.
struct OmerCalendar {
    let zone: TimeZone
    var greg: Calendar
    var heb: Calendar

    init(zone: TimeZone) {
        self.zone = zone
        greg = Calendar(identifier: .gregorian)
        greg.timeZone = zone
        heb = Calendar(identifier: .hebrew)
        heb.timeZone = zone
    }

    // מספרי החודשים של Foundation: ניסן=8, אייר=9, סיוון=10 (גם בשנה מעוברת)
    private static let nisan = 8, iyar = 9, sivan = 10

    func noon(_ date: Date) -> Date { greg.date(bySettingHour: 12, minute: 0, second: 0, of: date)! }
    func add(_ days: Int, _ date: Date) -> Date { greg.date(byAdding: .day, value: days, to: noon(date))! }
    func hebrewYear(_ date: Date) -> Int { heb.component(.year, from: noon(date)) }

    /// היום בעומר של התאריך העברי שחל ביום האזרחי הזה, או nil מחוץ לספירה.
    func omerDay(of date: Date) -> Int? {
        let c = heb.dateComponents([.month, .day], from: noon(date))
        switch (c.month!, c.day!) {
        case (Self.nisan, 16...30): return c.day! - 15
        case (Self.iyar, _): return 15 + c.day!
        case (Self.sivan, 1...5): return 44 + c.day!
        default: return nil
        }
    }

    func night(of date: Date) -> Night? {
        omerDay(of: date).map { Night(year: hebrewYear(date), day: $0) }
    }

    /// התאריך (צהרי היום שאחרי הלילה) של יום מסוים בספירה
    func date(of night: Night) -> Date {
        let first = heb.date(from: DateComponents(year: night.year, month: Self.nisan, day: 16, hour: 12))!
        return add(night.day - 1, first)
    }

    /// שנת הספירה הבאה (או הנוכחית) ביחס לתאריך של לילה
    func seasonYear(_ nightDate: Date) -> Int {
        let y = hebrewYear(nightDate)
        return noon(nightDate) <= date(of: Night(year: y, day: 49)) ? y : y + 1
    }

    /// האם הערב שלפני התאריך הזה הוא כניסת שבת או יום טוב (אז אין להתריע אחרי צאת הכוכבים)
    func isHoly(_ nightDate: Date, diaspora: Bool) -> Bool {
        if greg.component(.weekday, from: noon(nightDate)) == 7 { return true }
        let c = heb.dateComponents([.month, .day], from: noon(nightDate))
        switch (c.month!, c.day!) {
        case (Self.nisan, 15), (Self.nisan, 21), (Self.sivan, 6): return true
        case (Self.nisan, 16), (Self.nisan, 22), (Self.sivan, 7): return diaspora
        default: return false
        }
    }
}

struct Place: Equatable {
    var name: String
    var lat: Double
    var lon: Double

    var inIsrael: Bool { (29.4...33.4).contains(lat) && (34.2...35.9).contains(lon) }
    var zone: TimeZone { inIsrael ? TimeZone(identifier: "Asia/Jerusalem")! : .current }
    var calendar: OmerCalendar { OmerCalendar(zone: zone) }
}

/// מה קורה עכשיו
struct Moment {
    /// התאריך של הלילה הנוכחי (אם עכשיו לילה) או של הלילה הקרוב
    let nightDate: Date
    let isNight: Bool
    /// אחרי השקיעה ולפני צאת הכוכבים
    let twilight: Bool
    let tzet: Date?

    static func at(_ now: Date, _ place: Place) -> Moment {
        let cal = place.calendar
        let today = cal.noon(now)
        let sun = Sun(day: today, lat: place.lat, lon: place.lon, calendar: cal.greg)
        let tzet = sun.tzet ?? cal.greg.date(bySettingHour: 20, minute: 0, second: 0, of: today)!
        let alot = sun.alot ?? cal.greg.date(bySettingHour: 4, minute: 30, second: 0, of: today)!
        if now >= tzet { return Moment(nightDate: cal.add(1, today), isNight: true, twilight: false, tzet: tzet) }
        if now < alot { return Moment(nightDate: today, isNight: true, twilight: false, tzet: tzet) }
        let twilight = sun.sunset.map { now >= $0 } ?? false
        return Moment(nightDate: cal.add(1, today), isNight: false, twilight: twilight, tzet: tzet)
    }
}

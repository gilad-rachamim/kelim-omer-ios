import XCTest
@testable import Omer

/// התאריכים כאן אומתו מול Hebcal (לוח ארץ ישראל), לא מול הקוד של האפליקציה.
final class OmerTests: XCTestCase {
    private let jerusalem = Place.cities[0]
    private var cal: OmerCalendar { jerusalem.calendar }

    private func at(_ text: String) -> Date {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone(identifier: "Asia/Jerusalem")
        f.dateFormat = "yyyy-MM-dd HH:mm"
        return f.date(from: text)!
    }

    private func omer(_ day: String) -> Int? { cal.omerDay(of: at("\(day) 12:00")) }

    private func night(_ time: String) -> (day: Int?, isNight: Bool) {
        let m = Moment.at(at(time), jerusalem)
        return (cal.omerDay(of: m.nightDate), m.isNight)
    }

    // MARK: תאריך עברי -> יום בעומר

    func testDaytimeMapping5787() {
        XCTAssertNil(omer("2027-04-22"))              // ט"ו בניסן
        XCTAssertEqual(omer("2027-04-23"), 1)         // ט"ז בניסן
        XCTAssertEqual(omer("2027-04-29"), 7)         // כ"ב בניסן
        XCTAssertEqual(omer("2027-05-07"), 15)        // ל' בניסן
        XCTAssertEqual(omer("2027-05-08"), 16)        // א' באייר
        XCTAssertEqual(omer("2027-05-10"), 18)        // ג' באייר
        XCTAssertEqual(omer("2027-05-25"), 33)        // ל"ג בעומר
        XCTAssertEqual(omer("2027-06-10"), 49)        // ה' בסיוון
        XCTAssertNil(omer("2027-06-11"))              // שבועות
        XCTAssertEqual(cal.hebrewYear(at("2027-05-25 12:00")), 5787)
    }

    func testDaytimeMapping5788() {
        XCTAssertNil(omer("2028-04-11"))
        XCTAssertEqual(omer("2028-04-12"), 1)
        XCTAssertEqual(omer("2028-04-18"), 7)
        XCTAssertEqual(omer("2028-04-29"), 18)
        XCTAssertEqual(omer("2028-05-14"), 33)
        XCTAssertEqual(omer("2028-05-30"), 49)
        XCTAssertNil(omer("2028-05-31"))
        XCTAssertEqual(cal.hebrewYear(at("2028-05-14 12:00")), 5788)
    }

    func testAll49DaysAreConsecutive() {
        for year in [5787, 5788] {
            let first = cal.date(of: Night(year: year, day: 1))
            for day in 1...49 {
                XCTAssertEqual(cal.omerDay(of: cal.add(day - 1, first)), day, "\(year) day \(day)")
                XCTAssertEqual(cal.date(of: Night(year: year, day: day)), cal.add(day - 1, first))
            }
        }
    }

    // MARK: אחרי צאת הכוכבים

    func testNightfall5787() {
        // ערב פסח ב': צאת הכוכבים בירושלים 19:51
        XCTAssertEqual(night("2027-04-22 19:00").day, 1)
        XCTAssertFalse(night("2027-04-22 19:00").isNight)
        XCTAssertFalse(night("2027-04-22 19:45").isNight)
        XCTAssertTrue(night("2027-04-22 19:57").isNight)
        XCTAssertEqual(night("2027-04-22 19:57").day, 1)
        XCTAssertEqual(night("2027-04-23 01:00").day, 1)    // אחרי חצות, אותו לילה
        XCTAssertTrue(night("2027-04-23 01:00").isNight)
        XCTAssertEqual(night("2027-04-23 12:00").day, 2)    // ביום: הלילה הקרוב
        XCTAssertEqual(night("2027-04-23 20:30").day, 2)
        XCTAssertEqual(night("2027-06-09 21:00").day, 49)
        XCTAssertNil(night("2027-06-10 12:00").day)         // אחרי הלילה האחרון
    }

    func testNightfall5788() {
        XCTAssertEqual(night("2028-04-11 19:00").day, 1)
        XCTAssertFalse(night("2028-04-11 19:00").isNight)
        XCTAssertEqual(night("2028-04-11 19:50").day, 1)
        XCTAssertTrue(night("2028-04-11 19:50").isNight)
        XCTAssertEqual(night("2028-04-12 21:00").day, 2)
        XCTAssertEqual(night("2028-05-13 21:00").day, 33)   // ליל ל"ג בעומר
        XCTAssertEqual(night("2028-05-29 21:00").day, 49)
        XCTAssertNil(night("2028-05-30 21:00").day)
    }

    func testSunTimesMatchHebcal() {
        let rows = [("2027-04-22", "19:13", "19:51", "04:47"),
                    ("2027-06-10", "19:44", "20:26", "04:06"),
                    ("2028-04-11", "19:06", "19:43", "05:00")]
        for (day, sunset, tzet, alot) in rows {
            let sun = Sun(day: at("\(day) 12:00"), lat: 31.778, lon: 35.235, calendar: cal.greg)
            XCTAssertEqual(sun.sunset!.timeIntervalSince(at("\(day) \(sunset)")), 0, accuracy: 120, "sunset \(day)")
            XCTAssertEqual(sun.tzet!.timeIntervalSince(at("\(day) \(tzet)")), 0, accuracy: 120, "tzet \(day)")
            XCTAssertEqual(sun.alot!.timeIntervalSince(at("\(day) \(alot)")), 0, accuracy: 150, "alot \(day)")
        }
    }

    // MARK: ספירה לאחור ותזכורות

    func testCountdownInWinter() {
        let now = at("2026-12-25 12:00")
        let season = Season(now: now, place: jerusalem)
        XCTAssertFalse(season.active)
        XCTAssertEqual(season.year, 5787)
        XCTAssertEqual(season.daysToStart(now), 118)        // 25.12.2026 עד ערב 22.4.2027
        XCTAssertEqual(Season(now: at("2027-07-01 12:00"), place: jerusalem).year, 5788)
        XCTAssertTrue(Season(now: at("2027-06-10 12:00"), place: jerusalem).finishedToday)
    }

    func testPlanFromWinter() {
        let plan = Planner.plan(now: at("2026-12-25 12:00"), place: jerusalem, delay: 0, counted: [])
        XCTAssertEqual(plan.count, 49)
        XCTAssertEqual(plan.first?.night, Night(year: 5787, day: 1))
        XCTAssertEqual(plan.first!.at.timeIntervalSince(at("2027-04-22 19:51")), 0, accuracy: 120)
        XCTAssertEqual(plan.last?.night, Night(year: 5787, day: 49))
    }

    func testNoReminderDuringShabbat() {
        for start in ["2026-12-25 12:00", "2027-12-25 12:00"] {
            for delay in [0, 60] {
                for r in Planner.plan(now: at(start), place: jerusalem, delay: delay, counted: []) {
                    let sun = Sun(day: r.at, lat: 31.778, lon: 35.235, calendar: cal.greg)
                    let weekday = cal.greg.component(.weekday, from: r.at)
                    if weekday == 6 { XCTAssertLessThan(r.at, sun.sunset!.addingTimeInterval(-40 * 60), "\(r.at)") }
                    if weekday == 7 { XCTAssertGreaterThanOrEqual(r.at, sun.tzet!, "\(r.at)") }
                }
            }
        }
    }

    func testHolyEvenings() {
        XCTAssertFalse(cal.isHoly(at("2027-04-23 12:00"), diaspora: false))  // ערב 22.4: מוצאי יום טוב
        XCTAssertTrue(cal.isHoly(at("2027-04-23 12:00"), diaspora: true))    // יום טוב שני
        XCTAssertTrue(cal.isHoly(at("2027-04-24 12:00"), diaspora: false))   // ליל שבת
        XCTAssertTrue(cal.isHoly(at("2027-04-28 12:00"), diaspora: false))   // ליל שביעי של פסח
        XCTAssertTrue(cal.isHoly(at("2028-04-17 12:00"), diaspora: false))
        XCTAssertFalse(cal.isHoly(at("2027-05-10 12:00"), diaspora: false))
    }

    func testPlanSkipsCountedAndPast() {
        let plan = Planner.plan(now: at("2027-05-09 21:00"), place: jerusalem, delay: 0,
                                counted: [Night(year: 5787, day: 20).key])
        XCTAssertEqual(plan.first?.night.day, 19)
        XCTAssertFalse(plan.contains { $0.night.day == 20 })
        let after = Planner.plan(now: at("2027-07-01 12:00"), place: jerusalem, delay: 0, counted: [])
        XCTAssertEqual(after.first?.night, Night(year: 5788, day: 1))
    }

    // MARK: נוסח

    func testTextsAreComplete() {
        let texts = Texts.shared
        XCTAssertEqual(texts.nusachim.map(\.id), ["ashkenaz", "sfard", "mizrach"])
        XCTAssertEqual(texts.sefirot.count, 49)
        for n in texts.nusachim {
            XCTAssertEqual(n.days.count, 49, n.id)
            XCTAssertEqual(Set(n.days).count, 49, n.id)
            XCTAssertFalse(n.blessing.isEmpty)
            XCTAssertFalse(n.days.joined().contains("<"), "HTML in \(n.id)")
        }
    }

    func testStoreRequirements() {
        let info = Bundle.main.infoDictionary ?? [:]
        XCTAssertEqual(info["CFBundleDisplayName"] as? String, "ספירת העומר")
        XCTAssertNotNil(info["NSLocationWhenInUseUsageDescription"])
        XCTAssertEqual((info["UISupportedInterfaceOrientations"] as? [String])?.count, 4)
    }
}

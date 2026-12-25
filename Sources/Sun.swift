import Foundation

/// שקיעה, צאת הכוכבים ועלות השחר לפי נוסחאות השמש של NOAA. הכול מחושב בטלפון.
struct Sun {
    let day: Date
    let lat: Double
    let lon: Double
    let calendar: Calendar

    /// השקיעה (מרכז השמש 0.833 מעלות מתחת לאופק)
    var sunset: Date? { time(below: 0.833, evening: true) }
    /// צאת הכוכבים: השמש 8.5 מעלות מתחת לאופק
    var tzet: Date? { time(below: 8.5, evening: true) }
    /// עלות השחר: 16.1 מעלות
    var alot: Date? { time(below: 16.1, evening: false) }

    private func time(below degrees: Double, evening: Bool) -> Date? {
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(identifier: "UTC")!
        let parts = calendar.dateComponents([.year, .month, .day], from: day)
        guard let midnight = utc.date(from: parts) else { return nil }
        let julianMidnight = midnight.timeIntervalSince1970 / 86400 + 2440587.5
        let k = Double.pi / 180
        // ניחוש ראשון: צהרי המקום, ואז חידוד לפי מצב השמש באותו רגע
        var minutes = 720 - 4 * lon + (evening ? 360 : -360)
        for _ in 0..<3 {
            let t = (julianMidnight + minutes / 1440 - 2451545) / 36525
            let meanLong = (280.46646 + t * (36000.76983 + t * 0.0003032)).truncatingRemainder(dividingBy: 360) * k
            let anomaly = (357.52911 + t * (35999.05029 - 0.0001537 * t)) * k
            let ecc = 0.016708634 - t * (0.000042037 + 0.0000001267 * t)
            let center = sin(anomaly) * (1.914602 - t * (0.004817 + 0.000014 * t))
                + sin(2 * anomaly) * (0.019993 - 0.000101 * t) + sin(3 * anomaly) * 0.000289
            let node = (125.04 - 1934.136 * t) * k
            let apparent = meanLong + (center - 0.00569 - 0.00478 * sin(node)) * k
            let tilt = (23 + (26 + (21.448 - t * (46.815 + t * (0.00059 - t * 0.001813))) / 60) / 60
                + 0.00256 * cos(node)) * k
            let declination = asin(sin(tilt) * sin(apparent))
            let y = pow(tan(tilt / 2), 2)
            let equation = 4 / k * (y * sin(2 * meanLong) - 2 * ecc * sin(anomaly)
                + 4 * ecc * y * sin(anomaly) * cos(2 * meanLong)
                - 0.5 * y * y * sin(4 * meanLong) - 1.25 * ecc * ecc * sin(2 * anomaly))
            let cosHour = (-sin(degrees * k) - sin(lat * k) * sin(declination)) / (cos(lat * k) * cos(declination))
            guard abs(cosHour) <= 1 else { return nil }
            let hour = acos(cosHour) / k
            minutes = 720 - 4 * lon - equation + (evening ? 4 : -4) * hour
        }
        return midnight.addingTimeInterval(minutes * 60)
    }
}

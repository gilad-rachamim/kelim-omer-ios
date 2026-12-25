import SwiftUI
import UIKit

private func dynamic(_ light: UInt, _ dark: UInt) -> Color {
    Color(UIColor { trait in
        let hex = trait.userInterfaceStyle == .dark ? dark : light
        return UIColor(red: CGFloat((hex >> 16) & 255) / 255, green: CGFloat((hex >> 8) & 255) / 255,
                       blue: CGFloat(hex & 255) / 255, alpha: 1)
    })
}

/// אדום רימון על צהוב חול
enum Theme {
    static let pomegranate = dynamic(0x8E1B2C, 0xF2A0A8)
    static let button = dynamic(0x8E1B2C, 0xA3283A)
    static let sand = dynamic(0xF6E9C4, 0x1E170F)
    static let card = dynamic(0xFFF8E3, 0x2D2418)
    static let ink = dynamic(0x33230F, 0xF6EBCF)

    /// גוון ההבשלה: ירוק בתחילת הספירה, זהב של חיטה בסופה
    static func ripe(_ progress: Double) -> Color {
        let p = min(max(progress, 0), 1)
        return Color(red: 0.36 + 0.53 * p, green: 0.60 + 0.10 * p, blue: 0.24 - 0.06 * p)
    }
}

import SwiftUI

/// שדה השעורה/החיטה: ככל שהספירה מתקדמת השיבולים מתמלאות, מתכופפות ומזהיבות.
struct FieldView: View {
    /// 0 = לפני הספירה, 1 = יום 49
    let progress: Double

    var body: some View {
        Canvas { ctx, size in
            let count = Int(size.width / 17)
            for i in 0..<count {
                let seed = Double((i * 37) % 17) / 17
                let x = (Double(i) + 0.5) * size.width / Double(count)
                let height = size.height * (0.45 + 0.25 * progress + 0.25 * seed)
                let lean = (seed - 0.5) * 10 + 9 * progress
                let top = CGPoint(x: x + lean, y: size.height - height)
                var stalk = Path()
                stalk.move(to: CGPoint(x: x, y: size.height))
                stalk.addQuadCurve(to: top, control: CGPoint(x: x, y: size.height - height * 0.6))
                let color = Theme.ripe(progress * (0.85 + 0.3 * seed))
                ctx.stroke(stalk, with: .color(color), lineWidth: 2)
                for grain in 0..<(3 + Int(progress * 3)) {
                    for side in [-1.0, 1.0] {
                        var kernel = Path(ellipseIn: CGRect(x: -2.5, y: -5.5, width: 5, height: 11))
                        kernel = kernel.applying(CGAffineTransform(rotationAngle: side * 0.55))
                        kernel = kernel.applying(CGAffineTransform(
                            translationX: top.x + side * 3.5, y: top.y + Double(grain) * 6))
                        ctx.fill(kernel, with: .color(color))
                    }
                }
            }
        }
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityHidden(true)
    }
}

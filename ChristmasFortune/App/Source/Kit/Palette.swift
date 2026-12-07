import UIKit

enum Palette {
    static let night = UIColor(red: 0.12, green: 0.04, blue: 0.24, alpha: 1)
    static let wine = UIColor(red: 0.34, green: 0.04, blue: 0.12, alpha: 1)
    static let ruby = UIColor(red: 0.82, green: 0.08, blue: 0.14, alpha: 1)
    static let plum = UIColor(red: 0.24, green: 0.08, blue: 0.42, alpha: 1)
    static let frost = UIColor(red: 0.18, green: 0.38, blue: 0.72, alpha: 1)
    static let gold = UIColor(red: 1.00, green: 0.84, blue: 0.28, alpha: 1)
    static let amber = UIColor(red: 0.96, green: 0.58, blue: 0.10, alpha: 1)
    static let cream = UIColor(red: 1.00, green: 0.96, blue: 0.88, alpha: 1)
    static let mist = UIColor(white: 1, alpha: 0.76)
    static let green = UIColor(red: 0.32, green: 0.88, blue: 0.42, alpha: 1)
    static let ink = UIColor(red: 0.08, green: 0.02, blue: 0.16, alpha: 1)

    static func font(_ size: CGFloat, _ weight: UIFont.Weight = .heavy) -> UIFont {
        let base = UIFont.systemFont(ofSize: size, weight: weight)
        guard let rounded = base.fontDescriptor.withDesign(.rounded) else { return base }
        return UIFont(descriptor: rounded, size: size)
    }

    /// Scale factor relative to a 390 pt wide phone, capped for iPad.
    static func unit(_ width: CGFloat) -> CGFloat {
        min(max(width, 320), 560) / 390
    }
}

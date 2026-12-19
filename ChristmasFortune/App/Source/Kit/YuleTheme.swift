import UIKit

/// Winter Solstice Emerald, Arctic Sapphire & Warm Gold colour system.
enum Palette {
    static let night = UIColor(red: 0.04, green: 0.13, blue: 0.19, alpha: 1)
    static let wine = UIColor(red: 0.06, green: 0.27, blue: 0.22, alpha: 1)
    static let ruby = UIColor(red: 0.78, green: 0.14, blue: 0.20, alpha: 1)
    static let plum = UIColor(red: 0.08, green: 0.22, blue: 0.34, alpha: 1)
    static let frost = UIColor(red: 0.18, green: 0.56, blue: 0.78, alpha: 1)
    static let gold = UIColor(red: 1.00, green: 0.86, blue: 0.34, alpha: 1)
    static let amber = UIColor(red: 0.96, green: 0.62, blue: 0.14, alpha: 1)
    static let cream = UIColor(red: 0.95, green: 0.99, blue: 1.00, alpha: 1)
    static let mist = UIColor(red: 0.80, green: 0.92, blue: 0.98, alpha: 0.84)
    static let green = UIColor(red: 0.24, green: 0.90, blue: 0.52, alpha: 1)
    static let ink = UIColor(red: 0.02, green: 0.08, blue: 0.13, alpha: 1)

    static func font(_ size: CGFloat, _ weight: UIFont.Weight = .heavy) -> UIFont {
        let base = UIFont.systemFont(ofSize: size, weight: weight)
        guard let rounded = base.fontDescriptor.withDesign(.rounded) else { return base }
        return UIFont(descriptor: rounded, size: size)
    }

    static func unit(_ width: CGFloat) -> CGFloat {
        min(max(width, 320), 560) / 390
    }
}

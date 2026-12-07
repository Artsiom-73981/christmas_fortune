import UIKit

/// Interface icon indices for `Lingo.icon`. Independent of reel symbols.
enum Icon {
    static let crown = 0
    static let flag = 1
    static let shield = 2
    static let clock = 3
    static let cup = 4
    static let medal = 5
    static let paper = 6
    static let chest = 7
    static let gem = 8
}

/// Text, resource names and number formatting. Copy is fetched from the engine
/// by phrase id; resource names are unmasked from `Prop`.
enum Lingo {
    private static var lines = [UInt16: String]()
    private static var names = [Int: String]()
    private static var pictures = [Int: UIImage]()

    static func line(_ id: UInt16) -> String {
        if let cached = lines[id] { return cached }
        var reply = Croupier.shared.send(Call.text, Chit.word(id))
        let text = String(decoding: reply.blob(), as: UTF8.self)
        if !text.isEmpty { lines[id] = text }
        return text
    }

    /// `{n}` in the source table becomes the control character 0x10 + n.
    static func put(_ id: UInt16, _ values: String...) -> String {
        values.enumerated().reduce(line(id)) { text, item in
            let mark = Character(Unicode.Scalar(UInt8(0x11 + item.offset)))
            return text.replacingOccurrences(of: String(mark), with: item.element)
        }
    }

    static func preload() {
        var reply = Croupier.shared.send(Call.textCount)
        let total = reply.u32()
        lines.reserveCapacity(Int(total))
        var id: UInt16 = 0
        while UInt32(id) < total {
            _ = line(id)
            id += 1
        }
    }

    static func unmask(_ row: Int) -> String {
        if let cached = names[row] { return cached }
        guard row >= 0, row < Prop.masked.count else { return String() }
        var k = UInt8(truncatingIfNeeded: UInt32(row) &* 0x6B &+ 0xA7)
        let plain = Prop.masked[row].map { c -> UInt8 in
            let p = c &- k
            k = ((k << 3) | (k >> 5)) ^ c ^ 0x5D
            return p
        }
        let text = String(decoding: plain, as: UTF8.self)
        names[row] = text
        return text
    }

    static func image(_ row: Int) -> UIImage? {
        if let cached = pictures[row] { return cached }
        let found = UIImage(named: unmask(row))
        if let found { pictures[row] = found }
        return found
    }

    /// Reel art for an engine symbol id (`sym` in the core, 0..23).
    static func reel(_ symbol: Int) -> UIImage? {
        let list = Prop.artReelList
        return image(list[min(list.count - 1, max(0, symbol))])
    }

    /// Interface art, see `Icon`.
    static func icon(_ index: Int) -> UIImage? {
        let list = Prop.artIconList
        return image(list[min(list.count - 1, max(0, index))])
    }

    /// Festive level medallion from `lvls_buttons.webp` (0..9).
    static func levelBadge(_ index: Int) -> UIImage? {
        let list = Prop.artLvlList
        return image(list[min(list.count - 1, max(0, index))])
    }

    /// Decodes images on a background queue so first appearance does not hitch.
    static func prefetch(_ rows: [Int], then done: @escaping () -> Void = {}) {
        let wanted = rows.map { (row: $0, name: unmask($0)) }
        DispatchQueue.global(qos: .userInitiated).async {
            var ready = [(Int, UIImage)]()
            for item in wanted {
                guard let picture = UIImage(named: item.name) else { continue }
                ready.append((item.row, picture.preparingForDisplay() ?? picture))
            }
            DispatchQueue.main.async {
                ready.forEach { pictures[$0.0] = $0.1 }
                done()
            }
        }
    }

    static func money(_ amount: UInt64) -> String {
        let digits = Array(String(amount))
        let separator = line(Ph.fmtGroup)
        var out = String()
        for (i, digit) in digits.enumerated() {
            if i > 0, (digits.count - i) % 3 == 0 { out += separator }
            out.append(digit)
        }
        return out
    }

    static func compact(_ amount: UInt64) -> String {
        let scales: [(UInt64, UInt64, UInt16)] = [
            (1_000_000_000, 1_000_000_000, Ph.fmtB),
            (1_000_000, 1_000_000, Ph.fmtM),
            (10_000, 1_000, Ph.fmtK),
        ]
        guard let scale = scales.first(where: { amount >= $0.0 }) else { return money(amount) }
        let tenths = (amount * 10 + scale.1 / 2) / scale.1
        var figure = String(tenths / 10)
        if tenths % 10 != 0, tenths < 1000 { figure += line(Ph.fmtDot) + String(tenths % 10) }
        return put(scale.2, figure)
    }

    static func timer(_ seconds: Int) -> String {
        let s = max(0, seconds)
        let pad = { (n: Int) -> String in (n < 10 ? String(0) : String()) + String(n) }
        if s >= 3600 { return put(Ph.fmtHms, String(s / 3600), pad(s / 60 % 60), pad(s % 60)) }
        return put(Ph.fmtMs, pad(s / 60), pad(s % 60))
    }

    static func mult(_ value: UInt32) -> String { put(Ph.fmtX, String(value)) }
}

import UIKit

/// The 5×4 reel window that sits inside the Christmas Fortune frame art.
final class ReelMatrix: UIView {
    private var columns: [UIView] = []
    private var cells: [[UIImageView]] = []
    private(set) var grid: [Int] = Array(repeating: 0, count: Matrix.cells)
    private let lineLayer = CALayer()
    private var spinning = false
    /// Symbols that may appear on the blurred part of a spinning strip.
    var pool: [Int] = Array(0...7)

    override init(frame: CGRect) {
        super.init(frame: frame)
        for _ in 0..<Matrix.cols {
            let column = UIView()
            column.clipsToBounds = true
            addSubview(column)
            columns.append(column)
            var stack: [UIImageView] = []
            for _ in 0..<Matrix.rows {
                let picture = UIImageView()
                picture.contentMode = .scaleAspectFit
                column.addSubview(picture)
                stack.append(picture)
            }
            cells.append(stack)
        }
        layer.addSublayer(lineLayer)
    }

    required init?(coder: NSCoder) { nil }

    private var cellSize: CGSize {
        CGSize(width: bounds.width / CGFloat(Matrix.cols), height: bounds.height / CGFloat(Matrix.rows))
    }

    private func slot(_ row: Int) -> CGRect {
        let size = cellSize
        return CGRect(x: 0, y: CGFloat(row) * size.height, width: size.width, height: size.height)
            .insetBy(dx: size.width * 0.06, dy: size.height * 0.06)
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        guard !spinning else { return }
        let size = cellSize
        for reel in 0..<Matrix.cols {
            columns[reel].frame = CGRect(x: CGFloat(reel) * size.width, y: 0, width: size.width, height: bounds.height)
            for row in 0..<Matrix.rows {
                cells[reel][row].transform = .identity
                cells[reel][row].frame = slot(row)
            }
        }
        lineLayer.frame = bounds
    }

    func show(_ next: [Int]) {
        grid = next
        for reel in 0..<Matrix.cols {
            for row in 0..<Matrix.rows {
                cells[reel][row].image = Lingo.reel(next[Matrix.cell(reel, row)])
                cells[reel][row].alpha = 1
            }
        }
    }

    func randomize() {
        show((0..<Matrix.cells).map { _ in pool.randomElement() ?? 0 })
    }

    // --- spinning ----------------------------------------------------------

    enum Pace { case normal, quick, turbo }

    func spin(to next: [Int], pace: Pace = .normal, landed: @escaping () -> Void) {
        clearMarks()
        spinning = true
        let size = cellSize
        var stopped = 0
        for reel in 0..<Matrix.cols {
            let column = columns[reel]
            let extra: Int
            switch pace {
            case .normal: extra = 12 + reel * 4
            case .quick: extra = 6 + reel * 2
            case .turbo: extra = 3 + reel
            }
            let finalSymbols = (0..<Matrix.rows).map { next[Matrix.cell(reel, $0)] }
            let current = (0..<Matrix.rows).map { grid[Matrix.cell(reel, $0)] }
            let filler = (0..<extra).map { _ in pool.randomElement() ?? 0 }
            let ribbon = finalSymbols + filler + current

            let strip = UIView(frame: CGRect(
                x: 0, y: -CGFloat(extra + Matrix.rows) * size.height,
                width: size.width, height: CGFloat(ribbon.count) * size.height
            ))
            for (index, symbol) in ribbon.enumerated() {
                let picture = UIImageView(image: Lingo.reel(symbol))
                picture.contentMode = .scaleAspectFit
                picture.frame = slot(index)
                if index >= Matrix.rows && index < Matrix.rows + extra { picture.alpha = 0.85 }
                strip.addSubview(picture)
            }
            column.addSubview(strip)
            cells[reel].forEach { $0.isHidden = true }

            let duration: Double
            switch pace {
            case .normal: duration = 0.78 + Double(reel) * 0.16
            case .quick: duration = 0.42 + Double(reel) * 0.09
            case .turbo: duration = 0.20 + Double(reel) * 0.045
            }
            let settle = pace == .turbo ? 0.11 : 0.20
            UIView.animate(withDuration: duration, delay: 0, options: [.curveEaseIn], animations: {
                strip.frame.origin.y = size.height * 0.16
            }, completion: { _ in
                UIView.animate(
                    withDuration: settle, delay: 0, usingSpringWithDamping: 0.45, initialSpringVelocity: 0.6,
                    options: [], animations: { strip.frame.origin.y = 0 },
                    completion: { _ in
                        for row in 0..<Matrix.rows {
                            self.cells[reel][row].image = Lingo.reel(finalSymbols[row])
                            self.cells[reel][row].isHidden = false
                            self.cells[reel][row].alpha = 1
                        }
                        strip.removeFromSuperview()
                        Audio.shared.play(.stop, volume: 0.55)
                        stopped += 1
                        if stopped == Matrix.cols {
                            self.grid = next
                            self.spinning = false
                            self.setNeedsLayout()
                            landed()
                        }
                    }
                )
            })
        }
    }

    // --- marking wins ------------------------------------------------------

    func clearMarks() {
        lineLayer.sublayers?.forEach { $0.removeFromSuperlayer() }
        for reel in 0..<Matrix.cols {
            for row in 0..<Matrix.rows {
                let picture = cells[reel][row]
                picture.layer.removeAllAnimations()
                picture.alpha = 1
                picture.layer.shadowOpacity = 0
            }
        }
    }

    func mark(_ mask: UInt32, dimOthers: Bool = true) {
        let key = Lingo.unmask(Prop.keyScale)
        for reel in 0..<Matrix.cols {
            for row in 0..<Matrix.rows {
                let picture = cells[reel][row]
                let hit = mask & (1 << UInt32(Matrix.cell(reel, row))) != 0
                if hit {
                    picture.alpha = 1
                    picture.layer.shadowColor = Palette.gold.cgColor
                    picture.layer.shadowRadius = 10
                    picture.layer.shadowOpacity = 0.95
                    picture.layer.shadowOffset = .zero
                    let beat = CABasicAnimation(keyPath: key)
                    beat.fromValue = 1
                    beat.toValue = 1.14
                    beat.duration = 0.32
                    beat.autoreverses = true
                    beat.repeatCount = 3
                    picture.layer.add(beat, forKey: key)
                } else if dimOthers {
                    picture.alpha = 0.42
                }
            }
        }
    }

    func center(_ reel: Int, _ row: Int) -> CGPoint {
        let size = cellSize
        return CGPoint(x: (CGFloat(reel) + 0.5) * size.width, y: (CGFloat(row) + 0.5) * size.height)
    }

    func drawLine(_ rows: [Int], color: UIColor = Palette.gold) {
        guard rows.count == Matrix.cols else { return }
        let path = UIBezierPath()
        path.move(to: CGPoint(x: 2, y: center(0, rows[0]).y))
        for reel in 0..<Matrix.cols { path.addLine(to: center(reel, rows[reel])) }
        path.addLine(to: CGPoint(x: bounds.width - 2, y: center(Matrix.cols - 1, rows[Matrix.cols - 1]).y))
        let stroke = CAShapeLayer()
        stroke.path = path.cgPath
        stroke.strokeColor = color.cgColor
        stroke.fillColor = UIColor.clear.cgColor
        stroke.lineWidth = 4.5
        stroke.lineJoin = .round
        stroke.lineCap = .round
        stroke.shadowColor = Palette.ruby.cgColor
        stroke.shadowOpacity = 1
        stroke.shadowRadius = 4
        stroke.shadowOffset = .zero
        lineLayer.addSublayer(stroke)
        let draw = CABasicAnimation(keyPath: Lingo.unmask(Prop.keyStroke))
        draw.fromValue = 0
        draw.toValue = 1
        draw.duration = 0.35
        stroke.add(draw, forKey: nil)
    }

    // --- cascades ----------------------------------------------------------

    func cascade(cleared: UInt32, to next: [Int], done: @escaping () -> Void) {
        lineLayer.sublayers?.forEach { $0.removeFromSuperlayer() }
        var vanishing: [UIImageView] = []
        for reel in 0..<Matrix.cols {
            for row in 0..<Matrix.rows where cleared & (1 << UInt32(Matrix.cell(reel, row))) != 0 {
                vanishing.append(cells[reel][row])
            }
        }
        UIView.animate(withDuration: 0.26, animations: {
            vanishing.forEach {
                $0.transform = CGAffineTransform(scaleX: 0.2, y: 0.2)
                $0.alpha = 0
            }
        }, completion: { _ in
            self.drop(cleared: cleared, to: next, done: done)
        })
    }

    private func drop(cleared: UInt32, to next: [Int], done: @escaping () -> Void) {
        let size = cellSize
        for reel in 0..<Matrix.cols {
            let kept = (0..<Matrix.rows).filter { cleared & (1 << UInt32(Matrix.cell(reel, $0))) == 0 }
            let fresh = Matrix.rows - kept.count
            for row in 0..<Matrix.rows {
                let picture = cells[reel][row]
                picture.layer.removeAllAnimations()
                picture.layer.shadowOpacity = 0
                picture.image = Lingo.reel(next[Matrix.cell(reel, row)])
                picture.alpha = 1
                let shift = row < fresh ? fresh : row - kept[row - fresh]
                picture.transform = CGAffineTransform(translationX: 0, y: -CGFloat(shift) * size.height)
            }
        }
        grid = next
        UIView.animate(
            withDuration: 0.38, delay: 0, usingSpringWithDamping: 0.7, initialSpringVelocity: 0.4,
            options: [], animations: {
                self.cells.flatMap { $0 }.forEach { $0.transform = .identity }
            }, completion: { _ in
                Audio.shared.play(.stop, volume: 0.5)
                done()
            }
        )
    }
}

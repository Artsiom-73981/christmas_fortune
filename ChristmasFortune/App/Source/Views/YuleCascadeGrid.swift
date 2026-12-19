import UIKit

@objc(YuleCascadeGridView)
final class CascadeGridView: UIView {
    private var cells: [UIImageView] = []
    private var borders: [UIView] = []
    private let lineCanvas = CAShapeLayer()
    private var currentGrid: [Int] = (0..<Matrix.cells).map { $0 % 9 }
    private var spinCompletion: (() -> Void)?
    private var spinning = false
    private var generation = 0

    override init(frame: CGRect) {
        super.init(frame: frame)
        clipsToBounds = true
        for idx in 0..<Matrix.cells {
            let box = UIView()
            box.backgroundColor = Palette.night.withAlphaComponent(0.42)
            box.layer.cornerRadius = 11
            box.layer.borderWidth = 1.5
            box.layer.borderColor = Palette.frost.withAlphaComponent(0.32).cgColor
            addSubview(box)
            borders.append(box)

            let iv = UIImageView(image: TextVault.reel(currentGrid[idx]))
            iv.contentMode = .scaleAspectFit
            box.addSubview(iv)
            cells.append(iv)
        }
        lineCanvas.fillColor = UIColor.clear.cgColor
        lineCanvas.strokeColor = Palette.gold.cgColor
        lineCanvas.lineWidth = 3.5
        lineCanvas.lineCap = .round
        lineCanvas.lineJoin = .round
        lineCanvas.shadowColor = Palette.gold.cgColor
        lineCanvas.shadowOpacity = 0.9
        lineCanvas.shadowRadius = 6
        lineCanvas.shadowOffset = .zero
        layer.addSublayer(lineCanvas)
    }

    required init?(coder: NSCoder) { nil }

    var isSpinning: Bool { spinning }

    override func layoutSubviews() {
        super.layoutSubviews()
        lineCanvas.frame = bounds
        let gap: CGFloat = 5
        let cw = (bounds.width - gap * CGFloat(Matrix.cols - 1)) / CGFloat(Matrix.cols)
        let ch = (bounds.height - gap * CGFloat(Matrix.rows - 1)) / CGFloat(Matrix.rows)
        for c in 0..<Matrix.cols {
            for r in 0..<Matrix.rows {
                let idx = Matrix.cell(c, r)
                let rect = CGRect(
                    x: CGFloat(c) * (cw + gap),
                    y: CGFloat(r) * (ch + gap),
                    width: cw, height: ch
                )
                borders[idx].frame = rect
                cells[idx].frame = borders[idx].bounds.insetBy(dx: 3, dy: 3)
            }
        }
    }

    func showGrid(_ grid: [Int]) {
        guard grid.count == Matrix.cells else { return }
        currentGrid = grid
        clearHighlights()
        for idx in 0..<Matrix.cells {
            cells[idx].image = TextVault.reel(grid[idx])
            cells[idx].transform = .identity
            cells[idx].alpha = 1
        }
    }

    func clearHighlights() {
        lineCanvas.path = nil
        for box in borders {
            box.layer.borderColor = Palette.frost.withAlphaComponent(0.32).cgColor
            box.layer.borderWidth = 1.5
            box.backgroundColor = Palette.night.withAlphaComponent(0.42)
        }
    }

    func spin(to grid: [Int], turbo: Bool, completion: @escaping () -> Void) {
        clearHighlights()
        currentGrid = grid
        spinning = true
        spinCompletion = completion
        generation &+= 1
        let gen = generation

        let baseDelay = turbo ? 0.04 : 0.08
        let dropDur = turbo ? 0.18 : 0.30

        for c in 0..<Matrix.cols {
            let colDelay = Double(c) * baseDelay
            for r in 0..<Matrix.rows {
                let idx = Matrix.cell(c, r)
                let box = borders[idx]
                let iv = cells[idx]
                UIView.animate(withDuration: 0.10, delay: colDelay, options: [.curveEaseIn], animations: {
                    box.transform = CGAffineTransform(translationX: 0, y: 24)
                    box.alpha = 0.25
                }, completion: { _ in
                    guard self.generation == gen else { return }
                    iv.image = TextVault.reel(grid[idx])
                    box.transform = CGAffineTransform(translationX: 0, y: -38)
                    UIView.animate(
                        withDuration: dropDur, delay: Double(r) * 0.02,
                        usingSpringWithDamping: 0.68, initialSpringVelocity: 0.9,
                        options: [.allowUserInteraction],
                        animations: {
                            box.transform = .identity
                            box.alpha = 1
                        }
                    )
                })
            }
            after(colDelay + dropDur * 0.65) { [weak self] in
                guard let self, self.generation == gen else { return }
                Audio.shared.play(.stop, volume: 0.65)
            }
        }

        let total = Double(Matrix.cols - 1) * baseDelay + dropDur + 0.08
        after(total) { [weak self] in
            guard let self, self.generation == gen, self.spinning else { return }
            self.spinning = false
            let done = self.spinCompletion
            self.spinCompletion = nil
            done?()
        }
    }

    func slamStop() {
        guard spinning else { return }
        generation &+= 1
        spinning = false
        for idx in 0..<Matrix.cells {
            let box = borders[idx]
            box.layer.removeAllAnimations()
            cells[idx].layer.removeAllAnimations()
            cells[idx].image = TextVault.reel(currentGrid[idx])
            box.transform = .identity
            box.alpha = 1
        }
        Audio.shared.play(.stop, volume: 0.85)
        Audio.shared.buzz(true)
        let done = spinCompletion
        spinCompletion = nil
        done?()
    }

    func highlightAndCascade(
        cleared: UInt32, wins: [Win], nextGrid: [Int], turbo: Bool, completion: @escaping () -> Void
    ) {
        clearHighlights()
        drawWinLines(wins)

        for idx in 0..<Matrix.cells where (cleared & (1 << idx)) != 0 {
            let box = borders[idx]
            box.layer.borderColor = Palette.gold.cgColor
            box.layer.borderWidth = 2.6
            box.backgroundColor = Palette.gold.withAlphaComponent(0.24)
            cells[idx].pop(0.75)
        }

        let hold = turbo ? 0.24 : 0.44
        after(hold) { [weak self] in
            guard let self else { return }
            self.lineCanvas.path = nil
            for idx in 0..<Matrix.cells where (cleared & (1 << idx)) != 0 {
                let iv = self.cells[idx]
                UIView.animate(withDuration: 0.14, animations: {
                    iv.transform = CGAffineTransform(scaleX: 0.1, y: 0.1)
                    iv.alpha = 0
                })
            }
            after(0.16) { [weak self] in
                guard let self else { return }
                self.currentGrid = nextGrid
                for idx in 0..<Matrix.cells {
                    let box = self.borders[idx]
                    box.layer.borderColor = Palette.frost.withAlphaComponent(0.32).cgColor
                    box.layer.borderWidth = 1.5
                    box.backgroundColor = Palette.night.withAlphaComponent(0.42)
                    let iv = self.cells[idx]
                    iv.image = TextVault.reel(nextGrid[idx])
                    if (cleared & (1 << idx)) != 0 {
                        iv.transform = CGAffineTransform(translationX: 0, y: -26)
                        iv.alpha = 0
                        UIView.animate(
                            withDuration: turbo ? 0.18 : 0.28, delay: 0,
                            usingSpringWithDamping: 0.68, initialSpringVelocity: 0.8,
                            options: [], animations: {
                                iv.transform = .identity
                                iv.alpha = 1
                            }
                        )
                    } else {
                        iv.transform = .identity
                        iv.alpha = 1
                    }
                }
                Audio.shared.play(.tick, volume: 0.6)
                after(turbo ? 0.22 : 0.34, completion)
            }
        }
    }

    func flashMask(_ mask: UInt32, color: UIColor = Palette.green) {
        for idx in 0..<Matrix.cells where (mask & (1 << idx)) != 0 {
            let box = borders[idx]
            box.layer.borderColor = color.cgColor
            box.layer.borderWidth = 2.6
            box.backgroundColor = color.withAlphaComponent(0.25)
            cells[idx].pop(0.72)
        }
    }

    private func drawWinLines(_ wins: [Win]) {
        let bezier = UIBezierPath()
        for win in wins.prefix(6) {
            var pts: [CGPoint] = []
            for c in 0..<Matrix.cols {
                for r in 0..<Matrix.rows {
                    let idx = Matrix.cell(c, r)
                    if (win.mask & (1 << idx)) != 0 {
                        let f = borders[idx].frame
                        pts.append(CGPoint(x: f.midX, y: f.midY))
                        break
                    }
                }
            }
            guard pts.count >= 2 else { continue }
            bezier.move(to: pts[0])
            for pt in pts.dropFirst() { bezier.addLine(to: pt) }
        }
        lineCanvas.path = bezier.cgPath
    }
}

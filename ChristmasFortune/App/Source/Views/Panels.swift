import UIKit

/// Shared frame for secondary screens: backdrop, top bar, a scrolling column
/// and a one-second clock for countdowns.
class PanelScreen: Screen {
    let bar: HeaderBar
    let slider = UIScrollView()
    let column = UIStackView()
    private var clock: Timer?
    private(set) var stamp = Date()

    init(_ heading: String) {
        bar = HeaderBar(heading)
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { nil }

    override func build() {
        Wallpaper(dim: 0.42).cover(view)
        bar.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(bar)
        slider.translatesAutoresizingMaskIntoConstraints = false
        slider.showsVerticalScrollIndicator = false
        slider.alwaysBounceVertical = true
        view.addSubview(slider)
        column.axis = .vertical
        column.spacing = 14
        column.alignment = .fill
        column.translatesAutoresizingMaskIntoConstraints = false
        slider.addSubview(column)
        let guide = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            bar.topAnchor.constraint(equalTo: guide.topAnchor, constant: 6),
            bar.leadingAnchor.constraint(equalTo: guide.leadingAnchor, constant: 12),
            bar.trailingAnchor.constraint(equalTo: guide.trailingAnchor, constant: -12),
            slider.topAnchor.constraint(equalTo: bar.bottomAnchor, constant: 8),
            slider.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            slider.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            slider.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            column.topAnchor.constraint(equalTo: slider.contentLayoutGuide.topAnchor, constant: 6),
            column.bottomAnchor.constraint(equalTo: slider.contentLayoutGuide.bottomAnchor, constant: -30),
            column.centerXAnchor.constraint(equalTo: slider.centerXAnchor),
            column.widthAnchor.constraint(equalTo: slider.widthAnchor, constant: -28).withPriority(UILayoutPriority(999)),
            column.widthAnchor.constraint(lessThanOrEqualToConstant: 480),
        ])
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        clock?.invalidate()
        clock = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in self?.tick() }
    }

    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        clock?.invalidate()
        clock = nil
    }

    func restamp() { stamp = Date() }

    /// Seconds left of a wait that the core reported at the last restamp.
    func left(_ secs: Int) -> Int { max(0, secs - Int(Date().timeIntervalSince(stamp))) }

    func tick() {}

    func banked(_ wallet: Wallet, animated: Bool = false) {
        bar.pill.set(wallet.coins, animated: animated)
    }

    func hint(_ text: String) -> UILabel {
        Ink.make(text, 15, Palette.cream, weight: .semibold, lines: 0)
    }
}

// MARK: - Santa's Gift Pick / Holiday Gift Vault

final class ChestScreen: PanelScreen {
    private var tiles: [ArtButton] = []
    private var prizes: [UILabel] = []
    private let hintLabel = UILabel()
    private let picksLabel = Ink.goldLabel(String(), 20)
    private let total = Ink.goldLabel(String(), 26)
    private var frame = PickFrame()
    private var busy = false

    init() { super.init(Lingo.line(Ph.pickTitleList[0])) }

    required init?(coder: NSCoder) { nil }

    override func build() {
        super.build()
        let grid = UIStackView()
        grid.axis = .vertical
        grid.spacing = 10
        grid.distribution = .fillEqually
        for row in 0..<3 {
            let line = UIStackView()
            line.axis = .horizontal
            line.spacing = 10
            line.distribution = .fillEqually
            for seat in 0..<3 {
                let index = row * 3 + seat
                let holder = Card(tint: Palette.wine, radius: 16)
                // Use Christmas Gift Box symbol (23) for festive gift boxes
                let chest = ArtButton(Lingo.reel(23))
                chest.cue = nil
                chest.cover(holder, margin: 10)
                let prize = Ink.make(String(), 17, Palette.gold)
                prize.isHidden = true
                prize.translatesAutoresizingMaskIntoConstraints = false
                holder.addSubview(prize)
                NSLayoutConstraint.activate([
                    prize.leadingAnchor.constraint(equalTo: holder.leadingAnchor, constant: 4),
                    prize.trailingAnchor.constraint(equalTo: holder.trailingAnchor, constant: -4),
                    prize.bottomAnchor.constraint(equalTo: holder.bottomAnchor, constant: -8),
                ])
                holder.heightAnchor.constraint(equalTo: holder.widthAnchor).isActive = true
                chest.onTap = { [weak self] in self?.choose(index) }
                tiles.append(chest)
                prizes.append(prize)
                line.addArrangedSubview(holder)
            }
            grid.addArrangedSubview(line)
        }
        hintLabel.font = Palette.font(15, .semibold)
        hintLabel.textColor = Palette.cream
        hintLabel.numberOfLines = 0
        hintLabel.textAlignment = .center
        column.addArrangedSubview(hintLabel)
        column.addArrangedSubview(total)
        column.addArrangedSubview(picksLabel)
        column.addArrangedSubview(grid)
    }

    override func reload() {
        var reply = Croupier.shared.send(Call.pickView)
        frame = PickFrame(&reply)
        banked(frame.wallet)
        guard frame.active else {
            after(0.1) { Pitboss.shared.pop() }
            return
        }
        bar.title.attributedText = Ink.goldText(Lingo.line(Ph.pickTitleList[min(frame.source, 1)]), 22)
        hintLabel.text = Lingo.line(Ph.pickHintList[min(frame.source, 1)])
        render(reveal: false)
    }

    private func render(reveal: Bool) {
        total.attributedText = Ink.goldText(Lingo.put(Ph.pickTotal, Lingo.money(frame.total)), 26)
        picksLabel.attributedText = Ink.goldText(Lingo.put(Ph.pickLeft, String(frame.picksLeft)), 20, color: Palette.cream)
        picksLabel.isHidden = frame.source == 0
        for index in 0..<min(tiles.count, frame.opened.count) {
            let open = frame.opened[index]
            if open || reveal {
                show(index, prize: frame.prizes[index], dim: !open)
            }
            tiles[index].isEnabled = !open && !reveal
        }
    }

    private func show(_ index: Int, prize: UInt64, dim: Bool) {
        let label = prizes[index]
        label.isHidden = false
        label.text = prize > 0 ? Lingo.compact(prize) : Lingo.line(Ph.pickEmpty)
        label.textColor = prize > 0 ? Palette.gold : Palette.mist
        tiles[index].art.image = prize > 0 ? Lingo.icon(Icon.gem) : Lingo.reel(23)
        tiles[index].art.alpha = prize > 0 ? 1 : 0.35
        tiles[index].superview?.alpha = dim ? 0.55 : 1
    }

    private func choose(_ index: Int) {
        guard !busy, frame.active else { return }
        busy = true
        var reply = Croupier.shared.send(Call.pickChoose, Chit.one(UInt8(index)))
        let opened = reply.bit()
        let prize = reply.u64()
        frame = PickFrame(&reply)
        Croupier.shared.persist(force: frame.finished)
        guard opened else {
            busy = false
            return
        }
        let chest = tiles[index]
        UIView.transition(with: chest, duration: 0.35, options: .transitionFlipFromLeft, animations: {
            self.show(index, prize: prize, dim: false)
        }, completion: { _ in
            self.busy = false
            if self.frame.finished { self.finish() }
        })
        if prize > 0 {
            Audio.shared.play(.coin)
            Audio.shared.buzz()
            prizes[index].pop(0.4)
        } else {
            Audio.shared.play(.lose)
        }
        render(reveal: false)
        if frame.finished {
            for tile in tiles { tile.isEnabled = false }
        }
    }

    private func finish() {
        render(reveal: true)
        banked(frame.wallet, animated: true)
        Audio.shared.play(.big)
        Audio.shared.celebrate()
        after(0.7) { [weak self] in
            guard let self else { return }
            Dialog.message(Lingo.line(Ph.pickTitleList[min(self.frame.source, 1)]),
                          Lingo.put(Ph.pickWon, Lingo.money(self.frame.total)),
                          art: Lingo.reel(23), in: self.view, button: Lingo.line(Ph.btnCollect)) {
                Pitboss.shared.pop()
            }
        }
    }
}

// MARK: - Holiday Fortune Wheel

final class WheelFace: UIView {
    private let disc = UIView()
    private var labels: [UILabel] = []
    private let hub = UIImageView(image: Lingo.icon(Icon.gem))
    private let pointer = CAShapeLayer()
    private var prizes: [UInt64] = []
    private var painted: (CGFloat, [UInt64])?
    private(set) var turned: CGFloat = 0

    init() {
        super.init(frame: .zero)
        addSubview(disc)
        hub.contentMode = .scaleAspectFit
        addSubview(hub)
        pointer.fillColor = Palette.gold.cgColor
        pointer.strokeColor = Palette.ink.cgColor
        pointer.lineWidth = 2
        pointer.shadowOpacity = 0.6
        pointer.shadowRadius = 3
        layer.addSublayer(pointer)
    }

    required init?(coder: NSCoder) { nil }

    func show(_ prizes: [UInt64]) {
        guard prizes != self.prizes else { return }
        self.prizes = prizes
        setNeedsLayout()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let side = min(bounds.width, bounds.height)
        disc.bounds = CGRect(x: 0, y: 0, width: side, height: side)
        disc.center = CGPoint(x: bounds.midX, y: bounds.midY)
        hub.frame = CGRect(x: 0, y: 0, width: side * 0.22, height: side * 0.22)
        hub.center = disc.center
        let tip = CGPoint(x: bounds.midX, y: disc.frame.minY + side * 0.07)
        let path = UIBezierPath()
        path.move(to: tip)
        path.addLine(to: CGPoint(x: tip.x - side * 0.05, y: disc.frame.minY - side * 0.03))
        path.addLine(to: CGPoint(x: tip.x + side * 0.05, y: disc.frame.minY - side * 0.03))
        path.close()
        pointer.path = path.cgPath
        paint(side)
    }

    private func paint(_ side: CGFloat) {
        if let painted, painted.0 == side, painted.1 == prizes { return }
        painted = (side, prizes)
        let saved = disc.transform
        disc.transform = .identity
        disc.layer.sublayers?.forEach { $0.removeFromSuperlayer() }
        labels.forEach { $0.removeFromSuperview() }
        labels.removeAll()
        guard !prizes.isEmpty, side > 0 else { return }
        let center = CGPoint(x: side / 2, y: side / 2)
        let radius = side / 2 - 4
        let step = 2 * CGFloat.pi / CGFloat(prizes.count)
        let colors = [Palette.ruby, Palette.plum, Palette.frost, Palette.wine]
        let rim = CAShapeLayer()
        rim.path = UIBezierPath(ovalIn: CGRect(x: 0, y: 0, width: side, height: side)).cgPath
        rim.fillColor = Palette.gold.cgColor
        disc.layer.addSublayer(rim)
        for (index, prize) in prizes.enumerated() {
            let middle = -CGFloat.pi / 2 + CGFloat(index) * step
            let slice = UIBezierPath()
            slice.move(to: center)
            slice.addArc(withCenter: center, radius: radius, startAngle: middle - step / 2, endAngle: middle + step / 2, clockwise: true)
            slice.close()
            let shape = CAShapeLayer()
            shape.path = slice.cgPath
            shape.fillColor = (prize >= prizes.max() ?? 0 ? Palette.amber : colors[index % colors.count]).cgColor
            shape.strokeColor = Palette.gold.cgColor
            shape.lineWidth = 2
            disc.layer.addSublayer(shape)

            let label = Ink.make(Lingo.compact(prize), side * 0.055, Palette.cream)
            label.bounds = CGRect(x: 0, y: 0, width: radius * 0.6, height: side * 0.08)
            let distance = radius * 0.64
            label.center = CGPoint(x: center.x + cos(middle) * distance, y: center.y + sin(middle) * distance)
            label.transform = CGAffineTransform(rotationAngle: middle)
            disc.addSubview(label)
            labels.append(label)
        }
        disc.transform = saved
    }

    /// Spins so that `slice` stops under the pointer at the top.
    func spin(to slice: Int, done: @escaping () -> Void) {
        guard !prizes.isEmpty else { return done() }
        let step = 2 * CGFloat.pi / CGFloat(prizes.count)
        let jitter = CGFloat.random(in: -0.3...0.3) * step
        let current = turned.truncatingRemainder(dividingBy: 2 * .pi)
        var target = -CGFloat(slice) * step + jitter
        while target <= current { target += 2 * .pi }
        let final = turned - current + target + 2 * .pi * 6
        let spin = CABasicAnimation(keyPath: Lingo.unmask(Prop.keyRotation))
        spin.fromValue = turned
        spin.toValue = final
        spin.duration = 4.4
        spin.timingFunction = CAMediaTimingFunction(controlPoints: 0.15, 0.6, 0.15, 1)
        CATransaction.begin()
        CATransaction.setCompletionBlock(done)
        disc.layer.add(spin, forKey: nil)
        disc.transform = CGAffineTransform(rotationAngle: final)
        CATransaction.commit()
        turned = final
    }
}

final class WheelScreen: PanelScreen {
    private let face = WheelFace()
    private let spinButton = PillButton(Lingo.line(Ph.wheelSpin), size: 24)
    private let wait = Ink.make(String(), 17, Palette.gold)
    private var view0 = WheelFrame()
    private var spinning = false

    init() { super.init(Lingo.line(Ph.wheelTitle)) }

    required init?(coder: NSCoder) { nil }

    override func build() {
        super.build()
        column.addArrangedSubview(hint(Lingo.line(Ph.wheelHint)))
        face.heightAnchor.constraint(equalTo: face.widthAnchor).isActive = true
        column.addArrangedSubview(face)
        spinButton.heightAnchor.constraint(equalToConstant: 62).isActive = true
        spinButton.onTap = { [weak self] in self?.spin() }
        column.addArrangedSubview(spinButton)
        column.addArrangedSubview(wait)
    }

    override func reload() {
        var reply = Croupier.shared.send(Call.wheelView)
        view0 = WheelFrame(&reply)
        restamp()
        banked(view0.wallet)
        face.show(view0.prizes)
        tick()
    }

    override func tick() {
        guard !spinning else { return }
        let secs = left(view0.secs)
        spinButton.isEnabled = secs == 0
        wait.text = secs > 0 ? Lingo.put(Ph.wheelWait, Lingo.timer(secs)) : String()
        if secs == 0 { spinButton.pulse(1.04, duration: 0.6) } else { spinButton.stopPulse() }
    }

    private func spin() {
        guard !spinning else { return }
        var reply = Croupier.shared.send(Call.wheelSpin)
        let ok = reply.bit()
        let slice = reply.small()
        let prize = reply.u64()
        let after0 = WheelFrame(&reply)
        guard ok else {
            view0 = after0
            restamp()
            tick()
            return
        }
        Croupier.shared.persist(force: true)
        spinning = true
        spinButton.isEnabled = false
        spinButton.stopPulse()
        Audio.shared.play(.spin)
        face.spin(to: slice) { [weak self] in
            guard let self else { return }
            self.spinning = false
            self.view0 = after0
            self.restamp()
            self.banked(after0.wallet, animated: true)
            Audio.shared.play(.big)
            Audio.shared.celebrate()
            let prizes = after0.prizes
            let lowest = max(1, prizes.min() ?? 1)
            var pause = 0.0
            if prize >= (prizes.max() ?? .max) {
                Shout.show(Lingo.line(Ph.shoutTop), look: .rainbow, in: self.view, at: self.view.convert(self.face.center, from: self.face.superview), size: 54, hold: 1.1)
                pause = 1.6
            } else if prize / lowest >= 4 {
                Shout.show(Lingo.line(Ph.shoutHuge), look: .fire, in: self.view, at: self.view.convert(self.face.center, from: self.face.superview), size: 52)
                pause = 1.4
            }
            after(pause) { [weak self] in
                guard let self else { return }
                Dialog.message(Lingo.line(Ph.wheelTitle), Lingo.put(Ph.wheelWon, Lingo.money(prize)),
                              art: Lingo.icon(Icon.gem), in: self.view, button: Lingo.line(Ph.btnCollect))
            }
            self.tick()
            Reminders.reschedule(Bank.hub())
        }
    }
}

// MARK: - Frost Scratch Card

/// One cell of the card: a symbol under a golden snow foil the finger wipes away.
final class ScratchCell: UIView {
    let picture = UIImageView()
    private let foil = UIImageView()
    private var foilImage: UIImage?
    private var wiped = Set<Int>()
    private(set) var revealed = false
    var onReveal: (() -> Void)?

    init() {
        super.init(frame: .zero)
        backgroundColor = Palette.cream.withAlphaComponent(0.92)
        layer.cornerRadius = 12
        layer.borderColor = Palette.gold.cgColor
        layer.borderWidth = 2
        clipsToBounds = true
        picture.contentMode = .scaleAspectFit
        addSubview(picture)
        addSubview(foil)
        isUserInteractionEnabled = false
    }

    required init?(coder: NSCoder) { nil }

    override func layoutSubviews() {
        super.layoutSubviews()
        picture.frame = bounds.insetBy(dx: bounds.width * 0.12, dy: bounds.height * 0.12)
        foil.frame = bounds
        if foilImage == nil, bounds.width > 0, !revealed { cover() }
    }

    func cover() {
        revealed = false
        wiped.removeAll()
        picture.image = nil
        foil.alpha = 1
        guard bounds.width > 0 else { return }
        let renderer = UIGraphicsImageRenderer(size: bounds.size)
        foilImage = renderer.image { context in
            let colors = [Palette.gold.cgColor, Palette.amber.cgColor, Palette.gold.cgColor] as CFArray
            if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0, 0.5, 1]) {
                context.cgContext.drawLinearGradient(gradient, start: .zero, end: CGPoint(x: bounds.width, y: bounds.height), options: [])
            }
            if let gem = Lingo.icon(Icon.gem) {
                let side = bounds.width * 0.42
                gem.draw(in: CGRect(x: (bounds.width - side) / 2, y: (bounds.height - side) / 2, width: side, height: side),
                         blendMode: .normal, alpha: 0.35)
            }
        }
        foil.image = foilImage
    }

    func load(_ symbol: Int) {
        picture.image = Lingo.icon(symbol)
    }

    func scratch(at point: CGPoint) {
        guard !revealed, let image = foilImage, bounds.contains(point) else { return }
        let radius = bounds.width * 0.16
        let renderer = UIGraphicsImageRenderer(size: bounds.size)
        foilImage = renderer.image { context in
            image.draw(at: .zero)
            context.cgContext.setBlendMode(.clear)
            context.cgContext.fillEllipse(in: CGRect(x: point.x - radius, y: point.y - radius, width: radius * 2, height: radius * 2))
        }
        foil.image = foilImage
        let column = Int(point.x / bounds.width * 4)
        let row = Int(point.y / bounds.height * 4)
        wiped.insert(row * 4 + column)
        if wiped.count >= 7 { reveal() }
    }

    func reveal() {
        guard !revealed else { return }
        revealed = true
        UIView.animate(withDuration: 0.25) { self.foil.alpha = 0 }
        onReveal?()
    }
}

final class ScratchScreen: PanelScreen {
    private let card = Card(tint: Palette.wine, radius: 22)
    private var cells: [ScratchCell] = []
    private let action = PillButton(Lingo.line(Ph.scratchGet), size: 21)
    private let wait = Ink.make(String(), 17, Palette.gold)
    private let table = UIStackView()
    private var frame0 = ScratchFrame()
    private var round: (cells: [Int], symbol: Int, won: Bool, prize: UInt64)?
    private var settled = true

    init() { super.init(Lingo.line(Ph.scratchTitle)) }

    required init?(coder: NSCoder) { nil }

    override func build() {
        super.build()
        column.addArrangedSubview(hint(Lingo.line(Ph.scratchHint)))
        let grid = UIStackView()
        grid.axis = .vertical
        grid.spacing = 8
        grid.distribution = .fillEqually
        for _ in 0..<3 {
            let line = UIStackView()
            line.axis = .horizontal
            line.spacing = 8
            line.distribution = .fillEqually
            for _ in 0..<3 {
                let cell = ScratchCell()
                cell.onReveal = { [weak self] in self?.checkDone() }
                cells.append(cell)
                line.addArrangedSubview(cell)
            }
            grid.addArrangedSubview(line)
        }
        grid.cover(card, margin: 14)
        card.heightAnchor.constraint(equalTo: card.widthAnchor).isActive = true
        column.addArrangedSubview(card)
        let pan = UIPanGestureRecognizer(target: self, action: #selector(rub(_:)))
        pan.maximumNumberOfTouches = 1
        card.addGestureRecognizer(pan)
        card.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(rub(_:))))

        action.heightAnchor.constraint(equalToConstant: 58).isActive = true
        action.onTap = { [weak self] in self?.press() }
        column.addArrangedSubview(action)
        column.addArrangedSubview(wait)
        column.addArrangedSubview(Ink.make(Lingo.line(Ph.scratchPrizes), 16, Palette.gold))
        table.axis = .vertical
        table.spacing = 6
        column.addArrangedSubview(table)
    }

    override func reload() {
        var reply = Croupier.shared.send(Call.scratchView)
        frame0 = ScratchFrame(&reply)
        restamp()
        banked(frame0.wallet)
        buildTable()
        if round == nil {
            cells.forEach { $0.cover() }
        }
        tick()
    }

    private func buildTable() {
        table.arrangedSubviews.forEach { $0.removeFromSuperview() }
        let order = frame0.prizes.indices.sorted { frame0.prizes[$0] > frame0.prizes[$1] }
        var line: UIStackView?
        for (seat, symbol) in order.enumerated() {
            if seat % 3 == 0 {
                let next = UIStackView()
                next.axis = .horizontal
                next.distribution = .fillEqually
                next.spacing = 6
                table.addArrangedSubview(next)
                line = next
            }
            let row = UIStackView()
            row.axis = .horizontal
            row.spacing = 4
            row.alignment = .center
            let picture = UIImageView(image: Lingo.icon(symbol))
            picture.contentMode = .scaleAspectFit
            picture.widthAnchor.constraint(equalToConstant: 34).isActive = true
            picture.heightAnchor.constraint(equalToConstant: 34).isActive = true
            row.addArrangedSubview(picture)
            row.addArrangedSubview(Ink.make(Lingo.compact(frame0.prizes[symbol]), 15, Palette.cream, align: .left))
            line?.addArrangedSubview(row)
        }
    }

    override func tick() {
        guard settled else { return }
        let secs = left(frame0.secs)
        action.isEnabled = secs == 0
        action.retitle(Lingo.line(Ph.scratchGet), size: 21)
        wait.text = secs > 0 ? Lingo.put(Ph.scratchWait, Lingo.timer(secs)) : String()
    }

    private func press() {
        if round != nil {
            cells.forEach { $0.reveal() }
            return
        }
        var reply = Croupier.shared.send(Call.scratchPlay)
        let ok = reply.bit()
        let symbols = reply.chunk(9).map { Int($0) }
        let symbol = reply.small()
        let won = reply.bit()
        let prize = reply.u64()
        frame0 = ScratchFrame(&reply)
        restamp()
        guard ok else { return tick() }
        Croupier.shared.persist(force: true)
        round = (symbols, symbol, won, prize)
        settled = false
        wait.text = String()
        action.retitle(Lingo.line(Ph.scratchReveal), size: 21)
        for (index, cell) in cells.enumerated() {
            cell.cover()
            cell.load(symbols[index])
            cell.transform = CGAffineTransform(scaleX: 0.6, y: 0.6)
            UIView.animate(withDuration: 0.4, delay: Double(index) * 0.04, usingSpringWithDamping: 0.6,
                           initialSpringVelocity: 0.8, options: [], animations: { cell.transform = .identity })
        }
        Audio.shared.play(.bonus)
    }

    @objc private func rub(_ gesture: UIGestureRecognizer) {
        guard round != nil else { return }
        for cell in cells {
            let point = gesture.location(in: cell)
            if cell.bounds.contains(point) {
                cell.scratch(at: point)
                if gesture.state == .began || gesture is UITapGestureRecognizer {
                    Audio.shared.play(.tick, volume: 0.35)
                }
            }
        }
    }

    private func checkDone() {
        guard let round, cells.allSatisfy({ $0.revealed }) else { return }
        self.round = nil
        banked(frame0.wallet, animated: true)
        if round.won {
            for (index, cell) in cells.enumerated() where round.cells[index] == round.symbol {
                cell.layer.borderColor = Palette.green.cgColor
                cell.layer.borderWidth = 4
                cell.pulse(1.06, duration: 0.4)
            }
            if let grid = cells.first?.superview {
                Shout.show(Lingo.line(Ph.shoutWinner), look: .gold, in: view, at: view.convert(grid.center, from: grid.superview), size: 54)
            }
            Audio.shared.play(.big)
            Audio.shared.celebrate()
        } else {
            Audio.shared.play(.coin)
        }
        let body = round.won ? Lingo.put(Ph.scratchWon, Lingo.money(round.prize))
            : Lingo.put(Ph.scratchLost, Lingo.money(round.prize))
        after(round.won ? 1.5 : 0.9) { [weak self] in
            guard let self else { return }
            Dialog.message(Lingo.line(Ph.scratchTitle), body, art: Lingo.icon(round.won ? round.symbol : Icon.gem),
                          in: self.view, button: Lingo.line(Ph.btnCollect)) { [weak self] in
                guard let self else { return }
                for cell in self.cells {
                    cell.stopPulse()
                    cell.layer.borderColor = Palette.gold.cgColor
                    cell.layer.borderWidth = 2
                }
                self.settled = true
                self.tick()
            }
        }
    }
}

// MARK: - 7-Day Advent Bonus

final class StreakScreen: PanelScreen {
    private var days: [Card] = []
    private var prizeLabels: [UILabel] = []
    private var marks: [UILabel] = []
    private let claim = PillButton(Lingo.line(Ph.btnClaim), size: 22)
    private let wait = Ink.make(String(), 17, Palette.gold)
    private var frame0 = StreakFrame()

    init() { super.init(Lingo.line(Ph.streakTitle)) }

    required init?(coder: NSCoder) { nil }

    override func build() {
        super.build()
        column.addArrangedSubview(hint(Lingo.line(Ph.streakHint)))
        let grid = UIStackView()
        grid.axis = .vertical
        grid.spacing = 10
        let rows = [[0, 1, 2], [3, 4, 5], [6]]
        let art = [8, 8, 5, 5, 4, 4, 7]
        for row in rows {
            let line = UIStackView()
            line.axis = .horizontal
            line.spacing = 10
            line.distribution = .fillEqually
            for day in row {
                let card = Card(tint: day == 6 ? Palette.ruby : Palette.plum, radius: 16)
                let stack = UIStackView()
                stack.axis = .vertical
                stack.spacing = 2
                stack.alignment = .center
                stack.cover(card, margin: 8)
                stack.addArrangedSubview(Ink.make(Lingo.put(Ph.streakDay, String(day + 1)), 15, Palette.cream))
                let picture = UIImageView(image: day == 6 ? Lingo.reel(23) : Lingo.icon(art[day]))
                picture.contentMode = .scaleAspectFit
                picture.heightAnchor.constraint(equalToConstant: day == 6 ? 86 : 62).isActive = true
                stack.addArrangedSubview(picture)
                let prize = Ink.make(String(), 17, Palette.gold)
                stack.addArrangedSubview(prize)
                let mark = Ink.make(Lingo.line(Ph.btnClaimed), 12, Palette.green)
                stack.addArrangedSubview(mark)
                days.append(card)
                prizeLabels.append(prize)
                marks.append(mark)
                line.addArrangedSubview(card)
            }
            grid.addArrangedSubview(line)
        }
        column.addArrangedSubview(grid)
        claim.heightAnchor.constraint(equalToConstant: 60).isActive = true
        claim.onTap = { [weak self] in self?.take() }
        column.addArrangedSubview(claim)
        column.addArrangedSubview(wait)
    }

    override func reload() {
        var reply = Croupier.shared.send(Call.dailyView)
        frame0 = StreakFrame(&reply)
        restamp()
        render()
    }

    private func render() {
        banked(frame0.wallet)
        for (day, card) in days.enumerated() {
            if frame0.prizes.indices.contains(day) {
                prizeLabels[day].text = Lingo.compact(frame0.prizes[day])
            }
            let done = day < frame0.claimed
            let current = frame0.ready && day == frame0.claimed % 7
            marks[day].alpha = done ? 1 : 0
            card.alpha = done ? 0.55 : 1
            card.layer.borderWidth = current ? 4 : 2
            card.layer.borderColor = (current ? Palette.green : Palette.gold).cgColor
            if current { card.pulse(1.04, duration: 0.6) } else { card.stopPulse() }
        }
        tick()
    }

    override func tick() {
        claim.isEnabled = frame0.ready
        let secs = left(frame0.secs)
        wait.text = frame0.ready ? String() : Lingo.put(Ph.streakWait, Lingo.timer(secs))
        if !frame0.ready, secs == 0, Date().timeIntervalSince(stamp) > 1 { reload() }
    }

    private func take() {
        let seat = frame0.claimed % 7
        var reply = Croupier.shared.send(Call.dailyClaim)
        let ok = reply.bit()
        let prize = reply.u64()
        frame0 = StreakFrame(&reply)
        restamp()
        guard ok else { return render() }
        Croupier.shared.persist(force: true)
        if days.indices.contains(seat) {
            CoinBurst.fly(from: days[seat], to: bar.pill, in: view, count: 10)
        }
        Audio.shared.play(.big)
        Audio.shared.celebrate()
        render()
        bar.pill.set(frame0.wallet.coins - prize)
        bar.pill.set(frame0.wallet.coins, animated: true)
        Ribbon.show(Lingo.put(Ph.streakWon, Lingo.money(prize)), in: view)
        Reminders.reschedule(Bank.hub())
    }
}

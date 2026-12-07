import UIKit

/// Big-win celebration; the title climbs tiers while the amount counts up.
final class BigWin: UIView {
    /// Win-to-bet ratios where each tier starts; index 0 is tier 1.
    static let ladder: [UInt64] = [10, 25, 50, 100, 250]
    private static let looks: [Lettering.Look] = [.gold, .fire, .emerald, .royal, .rainbow]

    private let tier: Int
    private let amount: UInt64
    private let bet: UInt64
    private let rays = CAShapeLayer()
    private let title = UIImageView()
    private let figure = UILabel()
    private let rain = CAEmitterLayer()
    private var shownTier = 0
    private var then: (() -> Void)?
    private var counting = true
    private var closed = false
    private lazy var ticker = Ticker { [weak self] value in self?.counted(value) }

    init(tier: Int, amount: UInt64, bet: UInt64) {
        self.tier = max(1, min(tier, BigWin.ladder.count))
        self.amount = amount
        self.bet = max(1, bet)
        super.init(frame: .zero)
        backgroundColor = UIColor.black.withAlphaComponent(0.76)

        rays.fillColor = Palette.gold.withAlphaComponent(0.18).cgColor
        layer.addSublayer(rays)

        let coin = CAEmitterCell()
        coin.contents = Lingo.icon(Icon.gem)?.cgImage
        coin.birthRate = 9
        coin.lifetime = 4
        coin.velocity = 260
        coin.velocityRange = 120
        coin.emissionLongitude = .pi
        coin.emissionRange = .pi / 5
        coin.yAcceleration = 260
        coin.spin = 2
        coin.spinRange = 4
        coin.scale = 0.16
        coin.scaleRange = 0.06
        rain.emitterCells = [coin]
        rain.emitterShape = .line
        layer.addSublayer(rain)

        title.contentMode = .scaleAspectFit
        figure.textAlignment = .center
        figure.adjustsFontSizeToFitWidth = true
        figure.minimumScaleFactor = 0.4
        addSubview(title)
        addSubview(figure)
        addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(tapped)))
    }

    required init?(coder: NSCoder) { nil }

    override func layoutSubviews() {
        super.layoutSubviews()
        let center = CGPoint(x: bounds.midX, y: bounds.midY - 50)
        rays.frame = bounds
        rays.path = BigWin.rayPath(center: CGPoint(x: bounds.midX, y: bounds.midY - 50), radius: max(bounds.width, bounds.height))
        title.bounds = CGRect(x: 0, y: 0, width: bounds.width - 24, height: 150)
        title.center = center
        figure.frame = CGRect(x: 20, y: center.y + 70, width: bounds.width - 40, height: 64)
        rain.emitterPosition = CGPoint(x: bounds.midX, y: -20)
        rain.emitterSize = CGSize(width: bounds.width, height: 1)
    }

    private static func rayPath(center: CGPoint, radius: CGFloat) -> CGPath {
        let path = UIBezierPath()
        let count = 16
        for i in 0..<count {
            let a = CGFloat(i) / CGFloat(count) * .pi * 2
            let half = CGFloat.pi / CGFloat(count) * 0.45
            path.move(to: center)
            path.addLine(to: CGPoint(x: center.x + cos(a - half) * radius, y: center.y + sin(a - half) * radius))
            path.addLine(to: CGPoint(x: center.x + cos(a + half) * radius, y: center.y + sin(a + half) * radius))
            path.close()
        }
        return path.cgPath
    }

    func show(in host: UIView, then: @escaping () -> Void) {
        self.then = then
        frame = host.bounds
        host.addSubview(self)
        layoutIfNeeded()
        alpha = 0
        UIView.animate(withDuration: 0.25) { self.alpha = 1 }

        let turn = CABasicAnimation(keyPath: Lingo.unmask(Prop.keyRotation))
        turn.fromValue = 0
        turn.toValue = CGFloat.pi * 2
        turn.duration = 14
        turn.repeatCount = .greatestFiniteMagnitude
        rays.anchorPoint = CGPoint(x: bounds.midX / bounds.width, y: (bounds.midY - 50) / bounds.height)
        rays.frame = bounds
        rays.add(turn, forKey: nil)

        promote(to: 1)
        Audio.shared.celebrate()
        ticker.set(0)
        let duration = 1.4 + Double(tier) * 0.7
        ticker.set(amount, over: duration)
        after(duration) { [weak self] in self?.landed() }
    }

    private func counted(_ value: UInt64) {
        figure.attributedText = Ink.goldText(Lingo.money(value), 46, color: Palette.cream)
        guard counting else { return }
        let reached = BigWin.ladder.lastIndex { value / bet >= $0 }.map { $0 + 1 } ?? 1
        if reached > shownTier && reached <= tier { promote(to: reached) }
    }

    private func promote(to level: Int) {
        shownTier = level
        let text = Lingo.line(Ph.slotBigList[min(level, Ph.slotBigList.count - 1)])
        let look = BigWin.looks[level - 1]
        title.image = Lettering.image(text, size: 64 + CGFloat(level) * 4, look: look, maxWidth: bounds.width - 24)
        title.layer.removeAllAnimations()
        title.transform = CGAffineTransform(scaleX: 2.2, y: 2.2).rotated(by: level % 2 == 0 ? 0.12 : -0.12)
        UIView.animate(withDuration: 0.45, delay: 0, usingSpringWithDamping: 0.5, initialSpringVelocity: 1, options: [.allowUserInteraction]) {
            self.title.transform = .identity
        } completion: { _ in
            self.title.pulse(1.06, duration: 0.42)
        }
        rays.fillColor = look.glow.withAlphaComponent(0.2).cgColor
        rain.birthRate = 0.7 + Float(level) * 0.45
        Shout.sparkle(around: title.center, width: title.bounds.width, color: look.glow, in: self, amount: 90 + Float(level) * 30)
        flash(look.glow)
        Audio.shared.play(.big)
        Audio.shared.buzz(true)
    }

    private func flash(_ color: UIColor) {
        let veil = UIView(frame: bounds)
        veil.backgroundColor = color.withAlphaComponent(0.35)
        veil.isUserInteractionEnabled = false
        insertSubview(veil, belowSubview: title)
        UIView.animate(withDuration: 0.35, animations: { veil.alpha = 0 }, completion: { _ in veil.removeFromSuperview() })
    }

    private func landed() {
        guard counting else { return }
        counting = false
        ticker.set(amount)
        if shownTier < tier { promote(to: tier) }
        after(1.9) { [weak self] in self?.dismiss() }
    }

    @objc private func tapped() {
        if counting { landed() } else { dismiss() }
    }

    private func dismiss() {
        guard !closed else { return }
        closed = true
        rain.birthRate = 0
        UIView.animate(withDuration: 0.3, delay: 0.1, options: [], animations: { self.alpha = 0 }, completion: { _ in
            self.removeFromSuperview()
            self.then?()
        })
    }
}

/// Volatility / Difficulty modal selector (`Low / Medium / High / Extreme`).
final class VolatilityDialog {
    private let sheet = Dialog(title: Lingo.line(Ph.slotVolTitle), width: 344)
    private var selected: Int
    private var buttons: [PillButton] = []

    init(current: Int, pick: @escaping (Int) -> Void) {
        selected = min(3, max(0, current))
        let column = sheet.column
        column.spacing = 10

        for idx in 0..<4 {
            let holder = Card(tint: Palette.ink, radius: 14)
            let stack = UIStackView()
            stack.axis = .vertical
            stack.spacing = 4
            stack.cover(holder, margin: 10)

            let btn = PillButton(Lingo.line(Ph.slotVolList[idx]), size: 17)
            btn.heightAnchor.constraint(equalToConstant: 42).isActive = true
            btn.onTap = { [weak self] in
                guard let self else { return }
                self.selected = idx
                self.render()
                self.sheet.close()
                pick(idx)
            }
            buttons.append(btn)
            stack.addArrangedSubview(btn)
            stack.addArrangedSubview(Ink.make(Lingo.line(Ph.slotVolDescList[idx]), 12, Palette.cream, weight: .semibold, lines: 2))
            column.addArrangedSubview(holder)
        }
        sheet.button(Lingo.line(Ph.btnClose), style: .purple)
        render()
    }

    private func render() {
        let colors = [Palette.frost, Palette.plum, Palette.wine, Palette.ruby]
        for (idx, btn) in buttons.enumerated() {
            btn.tint(idx == selected ? colors[idx] : UIColor(white: 0.22, alpha: 1))
        }
    }

    func show(in host: UIView) {
        sheet.show(in: host) { [self] in _ = self }
    }
}

/// Double-or-nothing on a crown/shield coin toss, decided by the core.
final class GambleDialog: UIView {
    private var pot: UInt64
    private let card = Card()
    private let potLabel = Ink.make(String(), 22, Palette.gold)
    private let roundLabel = Ink.make(String(), 14, Palette.mist)
    private let note = Ink.make(String(), 18, Palette.cream)
    private let coin = UIImageView(image: Lingo.icon(Icon.crown))
    private let crown = ArtButton(Lingo.icon(Icon.crown))
    private let shield = ArtButton(Lingo.icon(Icon.shield))
    private let take = PillButton(String(), size: 18)
    private let done: (Wallet) -> Void
    private var wallet = Wallet()
    private var tossing = false

    init(pot: UInt64, done: @escaping (Wallet) -> Void) {
        self.pot = pot
        self.done = done
        super.init(frame: .zero)
        backgroundColor = UIColor.black.withAlphaComponent(0.7)
        card.translatesAutoresizingMaskIntoConstraints = false
        addSubview(card)
        let column = UIStackView()
        column.axis = .vertical
        column.spacing = 12
        column.cover(card, margin: 18)
        column.addArrangedSubview(Ink.goldLabel(Lingo.line(Ph.gambleTitle), 28))
        column.addArrangedSubview(Ink.make(Lingo.line(Ph.gambleBody), 15, Palette.cream, weight: .semibold, lines: 0))
        column.addArrangedSubview(potLabel)
        column.addArrangedSubview(roundLabel)
        coin.contentMode = .scaleAspectFit
        coin.heightAnchor.constraint(equalToConstant: 96).isActive = true
        column.addArrangedSubview(coin)
        column.addArrangedSubview(note)

        let choices = UIStackView()
        choices.axis = .horizontal
        choices.distribution = .fillEqually
        choices.spacing = 16
        for (button, phraseId) in [(crown, Ph.gambleCrown), (shield, Ph.gambleShield)] {
            let holder = UIStackView()
            holder.axis = .vertical
            holder.spacing = 2
            button.heightAnchor.constraint(equalToConstant: 76).isActive = true
            holder.addArrangedSubview(button)
            holder.addArrangedSubview(Ink.make(Lingo.line(phraseId), 15, Palette.gold))
            choices.addArrangedSubview(holder)
        }
        column.addArrangedSubview(choices)
        take.heightAnchor.constraint(equalToConstant: 54).isActive = true
        column.addArrangedSubview(take)

        NSLayoutConstraint.activate([
            card.centerXAnchor.constraint(equalTo: centerXAnchor),
            card.centerYAnchor.constraint(equalTo: centerYAnchor),
            card.widthAnchor.constraint(equalToConstant: 330),
        ])
        crown.onTap = { [weak self] in self?.toss(0) }
        shield.onTap = { [weak self] in self?.toss(1) }
        take.onTap = { [weak self] in self?.collect() }
        render(rounds: 0)
    }

    required init?(coder: NSCoder) { nil }

    private func render(rounds: Int) {
        potLabel.text = Lingo.put(Ph.gamblePot, Lingo.money(pot))
        roundLabel.text = Lingo.put(Ph.gambleRound, String(rounds + 1), String(5))
        take.retitle(Lingo.put(Ph.gambleTake, Lingo.money(pot)), size: 18)
    }

    func show(in host: UIView) {
        frame = host.bounds
        host.addSubview(self)
        alpha = 0
        UIView.animate(withDuration: 0.2) { self.alpha = 1 }
        card.pop(0.7)
        wallet = Bank.hub().wallet
    }

    private func toss(_ choice: UInt8) {
        guard !tossing else { return }
        tossing = true
        var reply = Croupier.shared.send(Call.gamble, Chit.one(choice))
        let result = GambleFrame(&reply)
        wallet = result.wallet
        guard result.ok else {
            close()
            return
        }
        note.text = String()
        flip(times: 7, landing: result.face) { [weak self] in
            guard let self else { return }
            if result.won {
                self.pot = result.pot
                Shout.show(Lingo.line(Ph.shoutDoubled), look: .emerald, in: self, size: 52)
                self.note.text = Lingo.put(Ph.gambleWon, Lingo.money(result.pot))
                self.note.textColor = Palette.green
                Audio.shared.play(.win)
                Audio.shared.celebrate()
                self.render(rounds: result.rounds)
                self.tossing = false
                if !result.more { after(1.1) { self.close() } }
            } else {
                self.pot = 0
                self.note.text = Lingo.line(Ph.gambleLost)
                self.note.textColor = Palette.cream
                Audio.shared.play(.lose)
                after(1.2) { self.close() }
            }
        }
    }

    private func flip(times: Int, landing: Int, done: @escaping () -> Void) {
        guard times > 0 else {
            coin.image = Lingo.icon(landing == 0 ? Icon.crown : Icon.shield)
            coin.pop(0.8)
            done()
            return
        }
        UIView.animate(withDuration: 0.07, animations: {
            self.coin.transform = CGAffineTransform(scaleX: 0.05, y: 1)
        }, completion: { _ in
            self.coin.image = Lingo.icon(times % 2 == 0 ? Icon.crown : Icon.shield)
            Audio.shared.play(.tick, volume: 0.5)
            UIView.animate(withDuration: 0.07, animations: {
                self.coin.transform = .identity
            }, completion: { _ in self.flip(times: times - 1, landing: landing, done: done) })
        })
    }

    private func collect() {
        guard !tossing else { return }
        var reply = Croupier.shared.send(Call.gambleEnd)
        wallet = Wallet(&reply)
        close()
    }

    private func close() {
        UIView.animate(withDuration: 0.2, animations: { self.alpha = 0 }, completion: { _ in
            self.removeFromSuperview()
            self.done(self.wallet)
        })
    }
}

/// Hold & Win: Amethyst Gems stick, three respins, every new gem resets them.
/// Uses the dedicated Hold & Win frame art (`cf_frame_hold_back` + `cf_frame_hold`, 1106x796).
final class HoldBoard: UIView {
    private let frameBack = UIImageView(image: Lingo.image(Prop.artFrameHoldBack))
    private let frameArt = UIImageView(image: Lingo.image(Prop.artFrameHold))
    private var cells: [UIView] = []
    private var pictures: [UIImageView] = []
    private var labels: [UILabel] = []
    private let header = UIView()
    private let respins = Ink.goldLabel(String(), 20)
    private let total = Ink.make(String(), 16, Palette.cream)
    private var jackpotLabels: [UILabel] = []
    private var grandShown = false
    private let jackpotLeft = UIStackView()
    private let jackpotRight = UIStackView()
    private var done: ((UInt64, Wallet) -> Void)?
    private var gridRect = CGRect.zero

    init() {
        super.init(frame: .zero)
        backgroundColor = UIColor.black.withAlphaComponent(0.58)
        frameBack.contentMode = .scaleAspectFit
        frameBack.isUserInteractionEnabled = false
        addSubview(frameBack)

        for _ in 0..<Matrix.cells {
            let cell = UIView()
            cell.backgroundColor = UIColor.black.withAlphaComponent(0.52)
            cell.layer.cornerRadius = 10
            // Symbol 9 is `OLYMPUS_GEM` (`cf_reel_olympus_gem`)
            let picture = UIImageView(image: Lingo.reel(9))
            picture.contentMode = .scaleAspectFit
            picture.isHidden = true
            let label = Ink.make(String(), 13, Palette.cream)
            label.adjustsFontSizeToFitWidth = true
            cell.addSubview(picture)
            cell.addSubview(label)
            addSubview(cell)
            cells.append(cell)
            pictures.append(picture)
            labels.append(label)
        }
        for row in [jackpotLeft, jackpotRight] {
            row.axis = .horizontal
            row.distribution = .fillEqually
            row.spacing = 4
        }
        let colors = [Palette.green, UIColor(red: 0.4, green: 0.7, blue: 1, alpha: 1), Palette.amber, Palette.gold]
        for seat in 0..<4 {
            let label = UILabel()
            label.numberOfLines = 2
            label.textAlignment = .center
            label.backgroundColor = Palette.ink.withAlphaComponent(0.88)
            label.layer.cornerRadius = 8
            label.layer.masksToBounds = true
            label.layer.borderColor = colors[seat].cgColor
            label.layer.borderWidth = 1.5
            label.adjustsFontSizeToFitWidth = true
            label.textColor = colors[seat]
            jackpotLabels.append(label)
            (seat < 2 ? jackpotLeft : jackpotRight).addArrangedSubview(label)
        }
        addSubview(frameArt)
        addSubview(header)
        header.addSubview(respins)
        header.addSubview(total)
        frameArt.contentMode = .scaleAspectFit
        frameArt.isUserInteractionEnabled = false
        cells.forEach { bringSubviewToFront($0) }
        bringSubviewToFront(frameArt)
        addSubview(jackpotLeft)
        addSubview(jackpotRight)
        header.backgroundColor = Palette.ink.withAlphaComponent(0.92)
        header.layer.cornerRadius = 14
        header.layer.borderColor = Palette.gold.cgColor
        header.layer.borderWidth = 1.5
    }

    required init?(coder: NSCoder) { nil }

    func place(over grid: CGRect, header plaque: CGRect) {
        guard let host = superview else { return }
        frame = host.bounds
        gridRect = grid
        // Hold frame `game_frame_asset.webp` is 1106x796 with reel box at x: 108..998, y: 164..666.
        let winX = 108.0 / 1106.0
        let winW = (998.0 - 108.0) / 1106.0
        let winY = 164.0 / 796.0
        let winH = (666.0 - 164.0) / 796.0
        let art = CGRect(
            x: grid.minX - grid.width / winW * winX,
            y: grid.minY - grid.height / winH * winY,
            width: grid.width / winW,
            height: grid.height / winH
        )
        frameBack.frame = art
        frameArt.frame = art
        let w = grid.width / CGFloat(Matrix.cols)
        let h = grid.height / CGFloat(Matrix.rows)
        for reel in 0..<Matrix.cols {
            for row in 0..<Matrix.rows {
                let index = Matrix.cell(reel, row)
                let rect = CGRect(x: grid.minX + CGFloat(reel) * w, y: grid.minY + CGFloat(row) * h, width: w, height: h)
                    .insetBy(dx: 3, dy: 3)
                cells[index].frame = rect
                pictures[index].frame = CGRect(x: rect.width * 0.12, y: 2, width: rect.width * 0.76, height: rect.height * 0.7)
                labels[index].frame = CGRect(x: 2, y: rect.height * 0.66, width: rect.width - 4, height: rect.height * 0.32)
            }
        }
        header.frame = plaque
        respins.frame = CGRect(x: 0, y: 0, width: plaque.width, height: plaque.height * 0.62)
        total.frame = CGRect(x: 0, y: plaque.height * 0.58, width: plaque.width, height: plaque.height * 0.42)
        let jackpotY = max(plaque.maxY + 4, art.minY + art.height * 0.04)
        let jackpotHeight = min(40, art.height * 0.14)
        jackpotLeft.frame = CGRect(x: art.minX + art.width * 0.07, y: jackpotY, width: art.width * 0.38, height: jackpotHeight)
        jackpotRight.frame = CGRect(x: art.minX + art.width * 0.55, y: jackpotY, width: art.width * 0.38, height: jackpotHeight)
    }

    func start(done: @escaping (UInt64, Wallet) -> Void) {
        self.done = done
        alpha = 0
        UIView.animate(withDuration: 0.3) { self.alpha = 1 }
        var reply = Croupier.shared.send(Call.holdView)
        let frame = HoldFrame(&reply)
        guard frame.active else {
            removeFromSuperview()
            done(0, frame.wallet)
            return
        }
        render(frame, fresh: frame.fresh)
        Audio.shared.play(.bonus)
        after(1.2) { [weak self] in self?.step() }
    }

    func startShowcase() {
        var fake = HoldFrame()
        fake.active = true
        fake.bet = 1_000
        fake.respins = 3
        fake.total = 48_500
        fake.jackpots = [15_000, 40_000, 150_000, 1_000_000]
        fake.values = [
            2_000, 0, 5_000, 0,
            0, 15_000, 0, 3_500,
            4_000, 0, 40_000, 0,
            0, 2_500, 0, 0,
            5_000, 0, 3_500, 0,
        ]
        fake.tags = [
            1, 0, 1, 0,
            0, 2, 0, 1,
            1, 0, 3, 0,
            0, 1, 0, 0,
            1, 0, 1, 0,
        ]
        fake.fresh = (1 << 5) | (1 << 10)
        alpha = 1
        render(fake, fresh: fake.fresh)
    }

    private func render(_ frame: HoldFrame, fresh: UInt32) {
        let names = Ph.jpList.map { Lingo.line($0) }
        for seat in 0..<4 where frame.jackpots.indices.contains(seat) {
            let text = NSMutableAttributedString(string: names[seat], attributes: [.font: Palette.font(11, .black)])
            text.append(NSAttributedString(string: String(Character(Unicode.Scalar(10))), attributes: [:]))
            text.append(NSAttributedString(string: Lingo.compact(frame.jackpots[seat]), attributes: [.font: Palette.font(13, .heavy)]))
            jackpotLabels[seat].attributedText = text
        }
        respins.attributedText = Ink.goldText(Lingo.put(Ph.holdRespins, String(frame.respins)), 19)
        total.text = Lingo.put(Ph.holdTotal, Lingo.money(frame.total))
        for index in 0..<min(Matrix.cells, frame.tags.count) {
            let tag = frame.tags[index]
            let filled = tag != 0
            pictures[index].isHidden = !filled
            cells[index].backgroundColor = filled ? Palette.wine.withAlphaComponent(0.9) : UIColor.black.withAlphaComponent(0.55)
            if tag >= 2 {
                labels[index].text = names[min(3, tag - 2)]
                labels[index].textColor = Palette.gold
            } else {
                labels[index].text = filled ? Lingo.compact(frame.values[index]) : String()
                labels[index].textColor = Palette.cream
            }
            if fresh & (1 << UInt32(index)) != 0 {
                cells[index].pop(0.3)
                cells[index].layer.borderColor = Palette.gold.cgColor
                cells[index].layer.borderWidth = 2
            }
        }
    }

    private func step() {
        var reply = Croupier.shared.send(Call.holdStep)
        let frame = HoldFrame(&reply)
        render(frame, fresh: frame.fresh)
        announceJackpots(frame)
        if frame.fresh != 0 {
            Audio.shared.play(.coin)
            Audio.shared.buzz()
        } else {
            Audio.shared.play(.tick)
        }
        if frame.paid > 0 || frame.done || !frame.active {
            Croupier.shared.persist(force: true)
            after(0.9) { [weak self] in self?.finish(frame) }
        } else {
            after(0.85) { [weak self] in self?.step() }
        }
    }

    private func announceJackpots(_ frame: HoldFrame) {
        let names = Ph.jpList.map { Lingo.line($0) }
        let host = superview ?? self
        for index in 0..<min(Matrix.cells, frame.tags.count) where frame.fresh & (1 << UInt32(index)) != 0 {
            let tag = frame.tags[index]
            guard tag >= 2 else { continue }
            Shout.show(Lingo.put(Ph.shoutJackpot, names[min(names.count - 1, tag - 2)]),
                       look: tag >= 4 ? .royal : .fire, in: host, at: center, size: 48)
            return
        }
    }

    private func finish(_ frame: HoldFrame) {
        if frame.grand && !grandShown {
            grandShown = true
            Shout.show(Lingo.line(Ph.shoutGrand), look: .rainbow, in: superview ?? self, at: center, size: 56, hold: 1.3)
            after(1.9) { [weak self] in self?.finish(frame) }
            return
        }
        let paid = frame.paid
        let title = frame.grand ? Lingo.line(Ph.holdGrand) : Lingo.line(Ph.holdTitle)
        Audio.shared.play(.big)
        Audio.shared.celebrate()
        let host = superview ?? self
        Dialog.message(title, Lingo.put(Ph.holdDone, Lingo.money(paid)), art: Lingo.icon(Icon.gem), in: host,
                      button: Lingo.line(Ph.btnCollect)) { [weak self] in
            guard let self else { return }
            UIView.animate(withDuration: 0.3, animations: { self.alpha = 0 }, completion: { _ in
                self.removeFromSuperview()
                self.done?(paid, frame.wallet)
            })
        }
    }
}

/// Paytable and rules for one machine, with pays for the current bet and volatility.
final class Paytable {
    private let sheet: Dialog

    init(_ table: PaytableFrame, machine: Int) {
        sheet = Dialog(title: Lingo.line(Ph.machineNameList[machine]), width: 350)
        let slider = UIScrollView()
        slider.showsVerticalScrollIndicator = false
        let column = UIStackView()
        column.axis = .vertical
        column.spacing = 10
        column.translatesAutoresizingMaskIntoConstraints = false
        slider.addSubview(column)
        NSLayoutConstraint.activate([
            column.topAnchor.constraint(equalTo: slider.contentLayoutGuide.topAnchor),
            column.bottomAnchor.constraint(equalTo: slider.contentLayoutGuide.bottomAnchor),
            column.leadingAnchor.constraint(equalTo: slider.frameLayoutGuide.leadingAnchor),
            column.trailingAnchor.constraint(equalTo: slider.frameLayoutGuide.trailingAnchor),
        ])
        let height = slider.heightAnchor.constraint(equalTo: column.heightAnchor)
        height.priority = .defaultLow
        height.isActive = true
        slider.heightAnchor.constraint(lessThanOrEqualToConstant: 460).isActive = true
        sheet.column.addArrangedSubview(slider)

        column.addArrangedSubview(Ink.make(Lingo.line(Ph.infoSymbols), 16, Palette.gold))
        for entry in table.symbols {
            let pays = entry.pays
            guard pays.contains(where: { $0 > 0 }) else { continue }
            let row = UIStackView()
            row.axis = .horizontal
            row.spacing = 8
            row.alignment = .center
            let picture = UIImageView(image: Lingo.reel(entry.symbol))
            picture.contentMode = .scaleAspectFit
            picture.widthAnchor.constraint(equalToConstant: 46).isActive = true
            picture.heightAnchor.constraint(equalToConstant: 46).isActive = true
            row.addArrangedSubview(picture)
            let cells = UIStackView()
            cells.axis = .horizontal
            cells.distribution = .fillEqually
            cells.spacing = 4
            row.addArrangedSubview(cells)
            for (seat, pay) in pays.enumerated() {
                let cell = UILabel()
                let text = NSMutableAttributedString(string: String(seat + 3) + String(Character(Unicode.Scalar(32))),
                                                     attributes: [.font: Palette.font(13, .heavy), .foregroundColor: Palette.mist])
                text.append(NSAttributedString(string: Lingo.compact(pay), attributes: [.font: Palette.font(15, .heavy), .foregroundColor: Palette.gold]))
                cell.attributedText = text
                cell.textAlignment = .center
                cell.adjustsFontSizeToFitWidth = true
                cells.addArrangedSubview(cell)
            }
            column.addArrangedSubview(row)
        }
        column.addArrangedSubview(Ink.make(Lingo.line(Ph.infoNote), 12, Palette.mist, weight: .semibold, lines: 0))

        column.addArrangedSubview(Ink.make(Lingo.line(Ph.infoRules), 16, Palette.gold))
        var rules: [String] = []
        switch table.mode {
        case 0:
            rules.append(Lingo.line(Ph.infoLinesRule))
            rules.append(Lingo.line(Ph.infoWildList[table.mode]))
            rules.append(Lingo.put(Ph.infoFree, String(table.freeAward[0]), String(table.freeAward[1]),
                                    String(table.freeAward[2]), String(table.retrigger)))
            if let chest = table.symbols.first(where: { $0.role == .scatter }) {
                rules.append(Lingo.put(Ph.infoScatter, Lingo.compact(chest.pays[0]), Lingo.compact(chest.pays[1]), Lingo.compact(chest.pays[2])))
            }
        case 1:
            rules.append(Lingo.line(Ph.infoLinesRule))
            rules.append(Lingo.line(Ph.infoWildList[table.mode]))
            rules.append(Lingo.line(Ph.infoHold))
        default:
            let ladder = table.cascades.map { Lingo.mult($0) }.joined(separator: String(Character(Unicode.Scalar(32))))
            rules.append(Lingo.put(Ph.infoWays, ladder))
            rules.append(Lingo.line(Ph.infoWildList[table.mode]))
            rules.append(Lingo.line(Ph.infoPick))
        }
        for rule in rules {
            column.addArrangedSubview(Ink.make(rule, 14, Palette.cream, weight: .semibold, align: .left, lines: 0))
        }

        if table.mode != 2 {
            column.addArrangedSubview(Ink.make(Lingo.line(Ph.infoLines), 16, Palette.gold))
            let grid = UIStackView()
            grid.axis = .vertical
            grid.spacing = 6
            var line: UIStackView?
            for (index, rows) in table.lines.enumerated() {
                if index % 4 == 0 {
                    let next = UIStackView()
                    next.axis = .horizontal
                    next.distribution = .fillEqually
                    next.spacing = 6
                    grid.addArrangedSubview(next)
                    line = next
                }
                line?.addArrangedSubview(Paytable.diagram(index + 1, rows))
            }
            column.addArrangedSubview(grid)
        }
        sheet.button(Lingo.line(Ph.btnClose))
    }

    private static func diagram(_ number: Int, _ rows: [Int]) -> UIView {
        let box = UIView()
        box.heightAnchor.constraint(equalToConstant: 52).isActive = true
        let caption = Ink.make(String(number), 10, Palette.mist)
        caption.frame = CGRect(x: 0, y: 0, width: 70, height: 12)
        box.addSubview(caption)
        for reel in 0..<Matrix.cols {
            for row in 0..<Matrix.rows {
                let dot = UIView(frame: CGRect(x: 4 + CGFloat(reel) * 13, y: 14 + CGFloat(row) * 9.5, width: 11, height: 8))
                dot.layer.cornerRadius = 2
                dot.backgroundColor = rows.indices.contains(reel) && rows[reel] == row ? Palette.gold : UIColor.white.withAlphaComponent(0.15)
                box.addSubview(dot)
            }
        }
        return box
    }

    func show(in host: UIView) {
        sheet.show(in: host)
    }
}

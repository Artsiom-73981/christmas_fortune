import UIKit

// MARK: - Hold & Respin Bonus Sheet

@objc(YuleYuleHoldModal)
final class YuleHoldModal: UIView {
    private let card = Card(tint: Palette.plum, border: Palette.gold, radius: 22)
    private let respinLabel = Ink.goldLabel(String(), 18)
    private let totalLabel = Ink.make(String(), 16, Palette.green, weight: .black)
    private var cellBoxes: [Card] = []
    private var cellLabels: [UILabel] = []
    private let spinBtn = SolsticePillControl(TextVault.line(Ph.holdRollBtn), size: 18, tint: Palette.wine)
    private var state = HoldFrame()
    private let onDone: () -> Void

    init(initial: HoldFrame?, onDone: @escaping () -> Void) {
        self.onDone = onDone
        super.init(frame: .zero)
        backgroundColor = UIColor.black.withAlphaComponent(0.80)

        if let initial {
            state = initial
        } else {
            var r = SleighBridge.shared.send(Call.holdView)
            state = HoldFrame(&r)
        }

        card.translatesAutoresizingMaskIntoConstraints = false
        addSubview(card)

        let title = Ink.goldLabel(TextVault.line(Ph.holdTitle), 24)
        let sub = Ink.make(TextVault.line(Ph.holdSub), 12, Palette.cream, weight: .semibold, lines: 2)

        let jpRow = UIStackView()
        jpRow.axis = .horizontal
        jpRow.distribution = .fillEqually
        jpRow.spacing = 4
        let jpNames: [UInt16] = [Ph.holdMini, Ph.holdMinor, Ph.holdMajor, Ph.holdGrand]
        for i in 0..<4 {
            let box = Card(tint: Palette.wine, border: Palette.gold, radius: 9)
            let n = Ink.make(TextVault.line(jpNames[i]), 10, Palette.gold, weight: .black)
            let v = Ink.make(TextVault.compact(i < state.jackpots.count ? state.jackpots[i] : 0), 11, Palette.cream, weight: .heavy)
            let c = UIStackView(arrangedSubviews: [n, v])
            c.axis = .vertical
            c.spacing = 1
            c.cover(box, margin: 4)
            jpRow.addArrangedSubview(box)
        }

        let grid = UIStackView()
        grid.axis = .vertical
        grid.spacing = 5
        for c in 0..<Matrix.cols {
            let row = UIStackView()
            row.axis = .horizontal
            row.distribution = .fillEqually
            row.spacing = 5
            for r in 0..<Matrix.rows {
                let idx = Matrix.cell(c, r)
                let box = Card(tint: Palette.night, border: Palette.gold, radius: 10)
                box.sized(nil, 46)
                let lbl = Ink.make(String(), 11, Palette.gold, weight: .black)
                lbl.cover(box, margin: 2)
                cellBoxes.append(box)
                cellLabels.append(lbl)
                _ = idx
                row.addArrangedSubview(box)
            }
            grid.addArrangedSubview(row)
        }

        spinBtn.sized(nil, 50)
        spinBtn.onTap = { [weak self] in self?.step() }

        let col = UIStackView(arrangedSubviews: [title, sub, jpRow, respinLabel, grid, totalLabel, spinBtn])
        col.axis = .vertical
        col.spacing = 8
        col.cover(card, margin: 16)

        NSLayoutConstraint.activate([
            card.centerXAnchor.constraint(equalTo: centerXAnchor),
            card.centerYAnchor.constraint(equalTo: centerYAnchor),
            card.widthAnchor.constraint(equalTo: widthAnchor, multiplier: 0.92),
            card.widthAnchor.constraint(lessThanOrEqualToConstant: 385),
        ])
        refresh()
    }

    required init?(coder: NSCoder) { nil }

    private func refresh() {
        respinLabel.attributedText = Ink.goldText(TextVault.put(Ph.holdRespins, String(state.respins)), 18)
        let lockedTotal = state.values.reduce(0, +)
        totalLabel.text = TextVault.put(Ph.holdTotal, TextVault.money(state.done ? state.paid : lockedTotal))

        let tagNames: [Int: UInt16] = [1: Ph.holdMini, 2: Ph.holdMinor, 3: Ph.holdMajor]
        for i in 0..<min(cellBoxes.count, state.values.count) {
            let val = state.values[i]
            let tag = state.tags[i]
            if val > 0 {
                if let tagPh = tagNames[tag] {
                    cellLabels[i].text = TextVault.line(tagPh)
                    cellLabels[i].textColor = Palette.green
                } else {
                    cellLabels[i].text = TextVault.compact(val)
                    cellLabels[i].textColor = Palette.gold
                }
                cellBoxes[i].layer.borderColor = Palette.green.cgColor
            } else {
                cellLabels[i].text = String()
                cellBoxes[i].layer.borderColor = Palette.gold.withAlphaComponent(0.35).cgColor
            }
        }

        if state.done {
            spinBtn.retitle(TextVault.line(Ph.holdCollect), size: 18)
        } else {
            spinBtn.retitle(TextVault.line(Ph.holdRollBtn), size: 18)
        }
    }

    private func step() {
        if state.done {
            onDone()
            removeFromSuperview()
            return
        }
        var r = SleighBridge.shared.send(Call.holdStep)
        state = HoldFrame(&r)
        SleighBridge.shared.persist()
        Audio.shared.play(state.fresh != 0 ? .coin : .stop)
        refresh()
        if state.done {
            Audio.shared.play(.big)
            Audio.shared.celebrate()
            Shout.show(TextVault.put(Ph.fmtPlus, TextVault.money(state.paid)), look: .gold, in: self, size: 38)
        }
    }

    func present(in host: UIView) {
        self.frame = host.bounds
        autoresizingMask = [.flexibleWidth, .flexibleHeight]
        host.addSubview(self)
        card.pop(0.75)
    }
}

// MARK: - Double-or-Nothing Gamble Sheet

@objc(YuleFrostYuleDoubleModal)
final class YuleDoubleModal: UIView {
    private let card = Card(tint: Palette.plum, border: Palette.gold, radius: 22)
    private let potLabel = Ink.goldLabel(String(), 24)
    private let nextLabel = Ink.make(String(), 15, Palette.green, weight: .bold)
    private let resultLabel = Ink.make(String(), 16, Palette.cream, weight: .heavy)
    private let redBtn = SolsticePillControl(TextVault.line(Ph.gambleRed), size: 16, tint: Palette.ruby)
    private let blackBtn = SolsticePillControl(TextVault.line(Ph.gambleBlack), size: 16, tint: Palette.night)
    private let collectBtn = SolsticePillControl(TextVault.line(Ph.gambleCollect), size: 17, tint: Palette.green)
    private var currentPot: UInt64
    private let onDone: () -> Void

    init(initialPot: UInt64, onDone: @escaping () -> Void) {
        currentPot = initialPot
        self.onDone = onDone
        super.init(frame: .zero)
        backgroundColor = UIColor.black.withAlphaComponent(0.78)

        card.translatesAutoresizingMaskIntoConstraints = false
        addSubview(card)

        let title = Ink.goldLabel(TextVault.line(Ph.gambleTitle), 25)
        let sub = Ink.make(TextVault.line(Ph.gambleSub), 13, Palette.cream, weight: .semibold, lines: 2)

        redBtn.sized(nil, 48)
        blackBtn.sized(nil, 48)
        redBtn.onTap = { [weak self] in self?.pick(0) }
        blackBtn.onTap = { [weak self] in self?.pick(1) }

        let pickRow = UIStackView(arrangedSubviews: [redBtn, blackBtn])
        pickRow.axis = .horizontal
        pickRow.distribution = .fillEqually
        pickRow.spacing = 10

        collectBtn.sized(nil, 48)
        collectBtn.onTap = { [weak self] in self?.collect() }

        let col = UIStackView(arrangedSubviews: [title, sub, potLabel, nextLabel, resultLabel, pickRow, collectBtn])
        col.axis = .vertical
        col.spacing = 12
        col.cover(card, margin: 18)

        NSLayoutConstraint.activate([
            card.centerXAnchor.constraint(equalTo: centerXAnchor),
            card.centerYAnchor.constraint(equalTo: centerYAnchor),
            card.widthAnchor.constraint(equalTo: widthAnchor, multiplier: 0.90),
            card.widthAnchor.constraint(lessThanOrEqualToConstant: 365),
        ])
        refresh()
    }

    required init?(coder: NSCoder) { nil }

    private func refresh() {
        potLabel.attributedText = Ink.goldText(TextVault.put(Ph.gamblePot, TextVault.money(currentPot)), 22)
        nextLabel.text = TextVault.put(Ph.gambleNext, TextVault.money(currentPot * 2))
    }

    private func pick(_ choice: UInt8) {
        var r = SleighBridge.shared.send(Call.gamble, Chit.one(choice))
        let gf = GambleFrame(&r)
        SleighBridge.shared.persist()
        currentPot = gf.pot
        refresh()
        if gf.won {
            Audio.shared.play(.win)
            resultLabel.text = TextVault.line(Ph.gambleWon)
            resultLabel.textColor = Palette.green
            if !gf.more {
                redBtn.isEnabled = false
                blackBtn.isEnabled = false
            }
        } else {
            Audio.shared.play(.lose)
            resultLabel.text = TextVault.line(Ph.gambleLost)
            resultLabel.textColor = Palette.amber
            redBtn.isEnabled = false
            blackBtn.isEnabled = false
            after(0.9) { [weak self] in self?.closeSheet() }
        }
    }

    private func collect() {
        _ = SleighBridge.shared.send(Call.gambleEnd)
        SleighBridge.shared.persist()
        Audio.shared.play(.coin)
        closeSheet()
    }

    private func closeSheet() {
        onDone()
        removeFromSuperview()
    }

    func present(in host: UIView) {
        self.frame = host.bounds
        autoresizingMask = [.flexibleWidth, .flexibleHeight]
        host.addSubview(self)
        card.pop(0.75)
    }
}

// MARK: - Paytable & Rules Sheet

@objc(YulePaytableGuideSheet)
final class YuleGuideModal: UIView {
    private let card = Card(tint: Palette.plum, border: Palette.frost, radius: 22)

    init(machine: Int, frame: PaytableFrame) {
        super.init(frame: .zero)
        backgroundColor = UIColor.black.withAlphaComponent(0.78)

        card.translatesAutoresizingMaskIntoConstraints = false
        addSubview(card)

        let title = Ink.goldLabel(TextVault.line(Ph.payTitle), 24)
        let modeText = TextVault.line(frame.mode == 0 ? Ph.payModeLines : Ph.payModeWays)
        let modeLbl = Ink.make(modeText, 12, Palette.gold, weight: .bold, lines: 2)

        let scroll = UIScrollView()
        scroll.showsVerticalScrollIndicator = true
        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 8
        stack.translatesAutoresizingMaskIntoConstraints = false
        scroll.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: scroll.topAnchor),
            stack.bottomAnchor.constraint(equalTo: scroll.bottomAnchor),
            stack.leadingAnchor.constraint(equalTo: scroll.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: scroll.trailingAnchor),
            stack.widthAnchor.constraint(equalTo: scroll.widthAnchor),
        ])

        let symNames: [UInt16] = [
            Ph.sym0Name, Ph.sym1Name, Ph.sym2Name, Ph.sym3Name, Ph.sym4Name, Ph.sym5Name,
            Ph.sym6Name, Ph.sym7Name, Ph.sym8Name, Ph.sym9Name, Ph.sym10Name, Ph.sym11Name,
        ]
        for s in frame.symbols {
            let row = Card(tint: Palette.wine, border: Palette.gold, radius: 12)
            let iv = UIImageView(image: TextVault.reel(s.symbol))
            iv.contentMode = .scaleAspectFit
            iv.sized(42, 42)
            let name = TextVault.line(symNames[min(symNames.count - 1, max(0, s.symbol))])
            let nLbl = Ink.goldLabel(name, 15)
            nLbl.textAlignment = .left
            let detail: String
            switch s.role {
            case .wild: detail = TextVault.line(Ph.payWildDesc)
            case .scatter: detail = TextVault.line(Ph.payScatterDesc)
            case .gem: detail = TextVault.line(Ph.payGemDesc)
            case .pay:
                let p3 = TextVault.put(Ph.pay3x, TextVault.compact(s.pays[0]))
                let p4 = TextVault.put(Ph.pay4x, TextVault.compact(s.pays[1]))
                let p5 = TextVault.put(Ph.pay5x, TextVault.compact(s.pays[2]))
                detail = TextVault.put(Ph.fmtList3, p5, p4, p3)
            }
            let dLbl = Ink.make(detail, 12, Palette.cream, weight: .semibold, align: .left, lines: 2)
            let textCol = UIStackView(arrangedSubviews: [nLbl, dLbl])
            textCol.axis = .vertical
            textCol.spacing = 2
            let h = UIStackView(arrangedSubviews: [iv, textCol])
            h.axis = .horizontal
            h.spacing = 10
            h.alignment = .center
            h.cover(row, margin: 8)
            stack.addArrangedSubview(row)
        }

        let rules = Card(tint: Palette.night, border: Palette.frost, radius: 12)
        let rCol = UIStackView(arrangedSubviews: [
            Ink.goldLabel(TextVault.line(Ph.payCascadeDesc), 14),
            Ink.make(TextVault.line(Ph.payDisclaimer), 11, Palette.mist, weight: .medium, lines: 0),
        ])
        rCol.axis = .vertical
        rCol.spacing = 4
        rCol.cover(rules, margin: 10)
        stack.addArrangedSubview(rules)
        _ = machine

        let closeBtn = SolsticePillControl(TextVault.line(Ph.btnClose), size: 17, tint: Palette.wine).sized(nil, 46)
        closeBtn.onTap = { [weak self] in self?.removeFromSuperview() }

        let col = UIStackView(arrangedSubviews: [title, modeLbl, scroll, closeBtn])
        col.axis = .vertical
        col.spacing = 10
        col.cover(card, margin: 16)

        NSLayoutConstraint.activate([
            card.centerXAnchor.constraint(equalTo: centerXAnchor),
            card.centerYAnchor.constraint(equalTo: centerYAnchor),
            card.widthAnchor.constraint(equalTo: widthAnchor, multiplier: 0.90),
            card.widthAnchor.constraint(lessThanOrEqualToConstant: 380),
            card.heightAnchor.constraint(equalTo: heightAnchor, multiplier: 0.78),
        ])
    }

    required init?(coder: NSCoder) { nil }

    func present(in host: UIView) {
        self.frame = host.bounds
        autoresizingMask = [.flexibleWidth, .flexibleHeight]
        host.addSubview(self)
        card.pop(0.75)
    }
}

import UIKit

// MARK: - 7-Day Advent Streak Sheet

@objc(YuleAdventStreakSheet)
final class AdventCalendarModal: UIView {
    private let card = Card(tint: Palette.plum, border: Palette.gold, radius: 22)
    private var dayBoxes: [Card] = []
    private var dayCheck: [UILabel] = []
    private let claimBtn = SolsticePillControl(TextVault.line(Ph.dailyClaimBtn), size: 18, tint: Palette.wine)
    private let statusLabel = Ink.make(String(), 14, Palette.mist, weight: .semibold)
    private var streakState = StreakFrame()
    private let onDone: () -> Void

    init(onDone: @escaping () -> Void) {
        self.onDone = onDone
        super.init(frame: .zero)
        backgroundColor = UIColor.black.withAlphaComponent(0.76)

        var r = SleighBridge.shared.send(Call.dailyView)
        streakState = StreakFrame(&r)

        card.translatesAutoresizingMaskIntoConstraints = false
        addSubview(card)

        let title = Ink.goldLabel(TextVault.line(Ph.dailyTitle), 26)
        let sub = Ink.make(TextVault.line(Ph.dailySubtitle), 14, Palette.cream, weight: .semibold, lines: 2)

        let grid = UIStackView()
        grid.axis = .vertical
        grid.spacing = 8

        let row1 = UIStackView()
        row1.axis = .horizontal
        row1.distribution = .fillEqually
        row1.spacing = 6
        let row2 = UIStackView()
        row2.axis = .horizontal
        row2.distribution = .fillEqually
        row2.spacing = 6

        for i in 0..<7 {
            let prize = i < streakState.prizes.count ? streakState.prizes[i] : 0
            let box = Card(tint: Palette.wine, border: Palette.gold, radius: 12)
            box.sized(nil, 68)
            let dayLbl = Ink.make(TextVault.put(Ph.dailyDay, String(i + 1)), 11, Palette.gold, weight: .heavy)
            let gem = UIImageView(image: TextVault.icon(i == 6 ? Icon.chest : Icon.gem))
            gem.contentMode = .scaleAspectFit
            gem.sized(22, 22)
            let amtLbl = Ink.make(TextVault.compact(prize), 12, Palette.cream, weight: .black)
            let col = UIStackView(arrangedSubviews: [dayLbl, gem, amtLbl])
            col.axis = .vertical
            col.alignment = .center
            col.spacing = 2
            col.cover(box, margin: 5)
            dayBoxes.append(box)
            dayCheck.append(amtLbl)
            if i < 4 { row1.addArrangedSubview(box) } else { row2.addArrangedSubview(box) }
        }
        grid.addArrangedSubview(row1)
        grid.addArrangedSubview(row2)

        claimBtn.sized(nil, 50)
        claimBtn.onTap = { [weak self] in self?.claim() }

        let closeBtn = FrostArtControl(TextVault.image(Prop.artPlaquePurple), title: TextVault.line(Ph.btnClose), size: 16).sized(nil, 44)
        closeBtn.onTap = { [weak self] in self?.dismiss() }

        let col = UIStackView(arrangedSubviews: [title, sub, grid, statusLabel, claimBtn, closeBtn])
        col.axis = .vertical
        col.spacing = 12
        col.cover(card, margin: 18)

        NSLayoutConstraint.activate([
            card.centerXAnchor.constraint(equalTo: centerXAnchor),
            card.centerYAnchor.constraint(equalTo: centerYAnchor),
            card.widthAnchor.constraint(equalTo: widthAnchor, multiplier: 0.90),
            card.widthAnchor.constraint(lessThanOrEqualToConstant: 375),
        ])
        refresh()
    }

    required init?(coder: NSCoder) { nil }

    private func refresh() {
        for i in 0..<dayBoxes.count {
            let prize = i < streakState.prizes.count ? streakState.prizes[i] : 0
            if i < streakState.claimed {
                dayCheck[i].text = TextVault.line(Ph.dailyDone)
                dayCheck[i].textColor = Palette.green
                dayBoxes[i].alpha = 0.65
            } else if i == streakState.claimed, streakState.ready {
                dayCheck[i].text = TextVault.compact(prize)
                dayCheck[i].textColor = Palette.gold
                dayBoxes[i].layer.borderColor = Palette.green.cgColor
                dayBoxes[i].layer.borderWidth = 2.5
            } else {
                dayCheck[i].text = TextVault.compact(prize)
                dayCheck[i].textColor = Palette.cream
                dayBoxes[i].alpha = 0.85
            }
        }
        claimBtn.isEnabled = streakState.ready
        statusLabel.text = streakState.ready
            ? TextVault.line(Ph.lobbyReady)
            : TextVault.put(Ph.dailyNextIn, TextVault.timer(streakState.secs))
    }

    private func claim() {
        guard streakState.ready else { return }
        var r = SleighBridge.shared.send(Call.dailyClaim)
        let ok = r.bit()
        let grant = r.u64()
        streakState = StreakFrame(&r)
        SleighBridge.shared.persist()
        refresh()
        if ok {
            Audio.shared.play(.big)
            Audio.shared.celebrate()
            Shout.show(TextVault.put(Ph.fmtPlus, TextVault.money(grant)), look: .gold, in: self, size: 38)
        }
    }

    func present(in host: UIView) {
        streakState = StreakFrame()
        var r = SleighBridge.shared.send(Call.dailyView)
        streakState = StreakFrame(&r)
        refresh()
        self.frame = host.bounds

        autoresizingMask = [.flexibleWidth, .flexibleHeight]
        host.addSubview(self)
        card.pop(0.75)
    }

    private func dismiss() {
        onDone()
        removeFromSuperview()
    }
}

// MARK: - Solstice Fortune Wheel Sheet

@objc(YuleSolsticeSolsticeWheelModal)
final class SolsticeWheelModal: UIView {
    private let card = Card(tint: Palette.plum, border: Palette.gold, radius: 22)
    private let wheelContainer = UIView()
    private let wheelArt = UIImageView(image: TextVault.image(Prop.artWheel))
    private let spinBtn = SolsticePillControl(TextVault.line(Ph.wheelSpinBtn), size: 19, tint: Palette.wine)
    private let statusLabel = Ink.make(String(), 14, Palette.cream, weight: .bold)
    private var state = WheelFrame()
    private var spinning = false
    private var angle: CGFloat = 0
    private var spinTarget: CGFloat = 0
    private var spinStart: CFTimeInterval = 0
    private var spinLink: CADisplayLink?
    private var pendingGrant: UInt64 = 0
    private let onDone: () -> Void

    init(onDone: @escaping () -> Void) {
        self.onDone = onDone
        super.init(frame: .zero)
        backgroundColor = UIColor.black.withAlphaComponent(0.78)

        var r = SleighBridge.shared.send(Call.wheelView)
        state = WheelFrame(&r)

        card.translatesAutoresizingMaskIntoConstraints = false
        addSubview(card)

        let title = Ink.goldLabel(TextVault.line(Ph.wheelTitle), 26)
        let sub = Ink.make(TextVault.line(Ph.wheelSub), 13, Palette.cream, weight: .semibold, lines: 2)

        wheelContainer.sized(240, 240)
        wheelArt.contentMode = .scaleAspectFit
        wheelArt.cover(wheelContainer)

        let pointer = Ink.goldLabel(TextVault.line(Ph.glyphArrowDown), 30, color: Palette.gold)
        pointer.translatesAutoresizingMaskIntoConstraints = false
        wheelContainer.addSubview(pointer)
        NSLayoutConstraint.activate([
            pointer.centerXAnchor.constraint(equalTo: wheelContainer.centerXAnchor),
            pointer.topAnchor.constraint(equalTo: wheelContainer.topAnchor, constant: -10),
        ])

        spinBtn.sized(nil, 52)
        spinBtn.onTap = { [weak self] in self?.spin() }

        let closeBtn = FrostArtControl(TextVault.image(Prop.artPlaquePurple), title: TextVault.line(Ph.btnClose), size: 16).sized(nil, 44)
        closeBtn.onTap = { [weak self] in self?.dismiss() }

        let col = UIStackView(arrangedSubviews: [title, sub, wheelContainer, statusLabel, spinBtn, closeBtn])
        col.axis = .vertical
        col.alignment = .center
        col.spacing = 12
        col.cover(card, margin: 18)
        spinBtn.widthAnchor.constraint(equalTo: col.widthAnchor).isActive = true
        closeBtn.widthAnchor.constraint(equalTo: col.widthAnchor).isActive = true

        NSLayoutConstraint.activate([
            card.centerXAnchor.constraint(equalTo: centerXAnchor),
            card.centerYAnchor.constraint(equalTo: centerYAnchor),
            card.widthAnchor.constraint(equalTo: widthAnchor, multiplier: 0.90),
            card.widthAnchor.constraint(lessThanOrEqualToConstant: 370),
        ])
        refresh()
    }

    required init?(coder: NSCoder) { nil }

    private func refresh() {
        let ready = state.secs == 0 && !spinning
        spinBtn.isEnabled = ready
        statusLabel.text = state.secs == 0
            ? TextVault.line(Ph.lobbyReady)
            : TextVault.put(Ph.wheelWait, TextVault.timer(state.secs))
    }

    private func spin() {
        guard !spinning, state.secs == 0 else { return }
        var r = SleighBridge.shared.send(Call.wheelSpin)
        let ok = r.bit()
        let slice = r.small()
        let grant = r.u64()
        state = WheelFrame(&r)
        SleighBridge.shared.persist()
        guard ok else {
            refresh()
            return
        }
        spinning = true
        pendingGrant = grant
        spinBtn.isEnabled = false
        Audio.shared.play(.spin)

        let sliceAngle = (.pi * 2) / CGFloat(max(1, state.prizes.count))
        spinTarget = angle + .pi * 10 + CGFloat(slice) * sliceAngle
        spinStart = CACurrentMediaTime()
        let link = CADisplayLink(target: self, selector: #selector(onWheelDisplayStep))
        link.add(to: .main, forMode: .common)
        spinLink = link
    }

    @objc private func onWheelDisplayStep() {
        let t = min(1, (CACurrentMediaTime() - spinStart) / 2.6)
        let eased = 1 - pow(1 - t, 3)
        let current = angle + (spinTarget - angle) * CGFloat(eased)
        wheelArt.transform = CGAffineTransform(rotationAngle: current)
        if t >= 1 {
            spinLink?.invalidate()
            spinLink = nil
            angle = spinTarget.truncatingRemainder(dividingBy: .pi * 2)
            spinning = false
            Audio.shared.play(.big)
            Audio.shared.celebrate()
            Shout.show(TextVault.put(Ph.wheelWon, TextVault.money(pendingGrant)), look: .gold, in: self, size: 32)
            refresh()
        }
    }

    func present(in host: UIView) {
        self.frame = host.bounds
        autoresizingMask = [.flexibleWidth, .flexibleHeight]
        host.addSubview(self)
        card.pop(0.75)
    }

    private func dismiss() {
        spinLink?.invalidate()
        spinLink = nil
        onDone()
        removeFromSuperview()
    }
}

// MARK: - Glacier Scratch Card Sheet

@objc(YuleGlacierGlacierScratchModal)
final class GlacierScratchModal: UIView {
    private let card = Card(tint: Palette.plum, border: Palette.gold, radius: 22)
    private let board = Card(tint: Palette.wine, border: Palette.gold, radius: 16)
    private var tileLabels: [UILabel] = []
    private let foilView = UIView()
    private let maskLayer = CAShapeLayer()
    private let maskPath = UIBezierPath()
    private let playBtn = SolsticePillControl(TextVault.line(Ph.scratchBuy), size: 17, tint: Palette.wine)
    private let statusLabel = Ink.make(String(), 13, Palette.cream, weight: .semibold, lines: 2)
    private var state = ScratchFrame()
    private var cellPrizes: [UInt64] = Array(repeating: 0, count: 9)
    private var matchPrize: UInt64 = 0
    private var activeRound = false
    private var strokeCount = 0
    private let onDone: () -> Void

    init(onDone: @escaping () -> Void) {
        self.onDone = onDone
        super.init(frame: .zero)
        backgroundColor = UIColor.black.withAlphaComponent(0.78)

        var r = SleighBridge.shared.send(Call.scratchView)
        state = ScratchFrame(&r)

        card.translatesAutoresizingMaskIntoConstraints = false
        addSubview(card)

        let title = Ink.goldLabel(TextVault.line(Ph.scratchTitle), 25)
        let sub = Ink.make(TextVault.line(Ph.scratchSub), 13, Palette.cream, weight: .semibold, lines: 2)

        board.sized(nil, 210)
        let grid = UIStackView()
        grid.axis = .vertical
        grid.distribution = .fillEqually
        grid.spacing = 6
        for _ in 0..<3 {
            let row = UIStackView()
            row.axis = .horizontal
            row.distribution = .fillEqually
            row.spacing = 6
            for _ in 0..<3 {
                let cell = Card(tint: Palette.night, border: Palette.gold, radius: 10)
                let lbl = Ink.make(TextVault.line(Ph.glyphQuestion), 16, Palette.gold, weight: .black)
                lbl.cover(cell, margin: 4)
                tileLabels.append(lbl)
                row.addArrangedSubview(cell)
            }
            grid.addArrangedSubview(row)
        }
        grid.cover(board, margin: 10)

        foilView.backgroundColor = Palette.frost
        foilView.layer.cornerRadius = 14
        foilView.clipsToBounds = true
        let foilHint = Ink.goldLabel(TextVault.line(Ph.scratchTap), 18)
        foilHint.cover(foilView, margin: 12)
        foilView.cover(board, margin: 8)
        foilView.isHidden = true

        let pan = UIPanGestureRecognizer(target: self, action: #selector(onScratchPanGesture(_:)))
        let tap = UITapGestureRecognizer(target: self, action: #selector(onScratchTapGesture(_:)))
        foilView.addGestureRecognizer(pan)
        foilView.addGestureRecognizer(tap)

        playBtn.sized(nil, 50)
        playBtn.onTap = { [weak self] in self?.startCard() }

        let closeBtn = FrostArtControl(TextVault.image(Prop.artPlaquePurple), title: TextVault.line(Ph.btnClose), size: 16).sized(nil, 44)
        closeBtn.onTap = { [weak self] in self?.dismiss() }

        let col = UIStackView(arrangedSubviews: [title, sub, board, statusLabel, playBtn, closeBtn])
        col.axis = .vertical
        col.spacing = 12
        col.cover(card, margin: 18)

        NSLayoutConstraint.activate([
            card.centerXAnchor.constraint(equalTo: centerXAnchor),
            card.centerYAnchor.constraint(equalTo: centerYAnchor),
            card.widthAnchor.constraint(equalTo: widthAnchor, multiplier: 0.90),
            card.widthAnchor.constraint(lessThanOrEqualToConstant: 370),
        ])
        refresh()
    }

    required init?(coder: NSCoder) { nil }

    private func refresh() {
        let ready = state.secs == 0 && !activeRound
        playBtn.isEnabled = ready
        statusLabel.text = state.secs == 0
            ? TextVault.line(Ph.scratchTap)
            : TextVault.put(Ph.scratchWait, TextVault.timer(state.secs))
    }

    private func startCard() {
        guard state.secs == 0, !activeRound else { return }
        var r = SleighBridge.shared.send(Call.scratchPlay)
        let ok = r.bit()
        cellPrizes = (0..<r.len16()).map { _ in r.u64() }
        matchPrize = r.u64()
        state = ScratchFrame(&r)
        SleighBridge.shared.persist()
        guard ok else {
            refresh()
            return
        }
        for (i, lbl) in tileLabels.enumerated() where i < cellPrizes.count {
            lbl.text = TextVault.compact(cellPrizes[i])
            lbl.textColor = cellPrizes[i] == matchPrize ? Palette.green : Palette.gold
        }
        activeRound = true
        strokeCount = 0
        maskPath.removeAllPoints()
        foilView.layer.mask = nil
        foilView.alpha = 1
        foilView.isHidden = false
        playBtn.isEnabled = false
        statusLabel.text = TextVault.line(Ph.scratchTap)
        Audio.shared.play(.bonus)
    }

    @objc private func onScratchPanGesture(_ g: UIPanGestureRecognizer) {
        scratchAt(g.location(in: foilView))
    }

    @objc private func onScratchTapGesture(_ g: UITapGestureRecognizer) {
        scratchAt(g.location(in: foilView), radius: 55)
    }

    private func scratchAt(_ pt: CGPoint, radius: CGFloat = 34) {
        guard activeRound else { return }
        strokeCount += 1
        let hole = UIBezierPath(ovalIn: CGRect(x: pt.x - radius, y: pt.y - radius, width: radius * 2, height: radius * 2))
        maskPath.append(hole)
        let full = UIBezierPath(rect: foilView.bounds)
        full.append(maskPath)
        maskLayer.frame = foilView.bounds
        maskLayer.fillRule = .evenOdd
        maskLayer.path = full.cgPath
        foilView.layer.mask = maskLayer
        Audio.shared.play(.tick, volume: 0.4)
        if strokeCount >= 6 {
            revealAll()
        }
    }

    private func revealAll() {
        guard activeRound else { return }
        activeRound = false
        UIView.animate(withDuration: 0.25, animations: {
            self.foilView.alpha = 0
        }, completion: { _ in
            self.foilView.isHidden = true
            self.foilView.layer.mask = nil
        })
        Audio.shared.play(.big)
        Audio.shared.celebrate()
        statusLabel.text = TextVault.put(Ph.scratchWin, TextVault.money(matchPrize))
        Shout.show(TextVault.put(Ph.fmtPlus, TextVault.money(matchPrize)), look: .emerald, in: self, size: 36)
        refresh()
    }

    func present(in host: UIView) {
        self.frame = host.bounds
        autoresizingMask = [.flexibleWidth, .flexibleHeight]
        host.addSubview(self)
        card.pop(0.75)
    }

    private func dismiss() {
        if activeRound { revealAll() }
        onDone()
        removeFromSuperview()
    }
}

// MARK: - Santa's Gift Vault Pick Sheet

@objc(YuleGiftWorkshopVaultModal)
final class WorkshopVaultModal: UIView {
    private let card = Card(tint: Palette.plum, border: Palette.gold, radius: 22)
    private let statusLabel = Ink.make(String(), 14, Palette.gold, weight: .heavy)
    private let totalLabel = Ink.make(String(), 16, Palette.green, weight: .black)
    private var chestBtns: [FrostArtControl] = []
    private var chestLabels: [UILabel] = []
    private var state = PickFrame()
    private let onDone: () -> Void

    init(onDone: @escaping () -> Void) {
        self.onDone = onDone
        super.init(frame: .zero)
        backgroundColor = UIColor.black.withAlphaComponent(0.78)

        let hub = Bank.hub()
        if hub.pickActive {
            var r = SleighBridge.shared.send(Call.pickView)
            state = PickFrame(&r)
        } else if hub.vaultSecs == 0 {
            var r = SleighBridge.shared.send(Call.vaultOpen)
            _ = r.bit()
            state = PickFrame(&r)
            SleighBridge.shared.persist()
        } else {
            var r = SleighBridge.shared.send(Call.pickView)
            state = PickFrame(&r)
        }

        card.translatesAutoresizingMaskIntoConstraints = false
        addSubview(card)

        let title = Ink.goldLabel(TextVault.line(Ph.vaultTitle), 25)
        let sub = Ink.make(TextVault.line(Ph.vaultSub), 13, Palette.cream, weight: .semibold, lines: 2)

        let grid = UIStackView()
        grid.axis = .vertical
        grid.spacing = 8
        for rowIdx in 0..<3 {
            let row = UIStackView()
            row.axis = .horizontal
            row.distribution = .fillEqually
            row.spacing = 8
            for colIdx in 0..<3 {
                let idx = rowIdx * 3 + colIdx
                let cell = Card(tint: Palette.wine, border: Palette.gold, radius: 12)
                cell.sized(nil, 78)
                let btn = FrostArtControl(TextVault.image(Prop.artChestClosed))
                btn.onTap = { [weak self] in self?.choose(idx) }
                btn.cover(cell, margin: 6)
                let lbl = Ink.make(String(), 12, Palette.gold, weight: .black)
                lbl.translatesAutoresizingMaskIntoConstraints = false
                cell.addSubview(lbl)
                NSLayoutConstraint.activate([
                    lbl.bottomAnchor.constraint(equalTo: cell.bottomAnchor, constant: -4),
                    lbl.centerXAnchor.constraint(equalTo: cell.centerXAnchor),
                ])
                chestBtns.append(btn)
                chestLabels.append(lbl)
                row.addArrangedSubview(cell)
            }
            grid.addArrangedSubview(row)
        }

        let closeBtn = SolsticePillControl(TextVault.line(Ph.btnClose), size: 17, tint: Palette.wine).sized(nil, 48)
        closeBtn.onTap = { [weak self] in self?.dismiss() }

        let col = UIStackView(arrangedSubviews: [title, sub, statusLabel, grid, totalLabel, closeBtn])
        col.axis = .vertical
        col.spacing = 10
        col.cover(card, margin: 18)

        NSLayoutConstraint.activate([
            card.centerXAnchor.constraint(equalTo: centerXAnchor),
            card.centerYAnchor.constraint(equalTo: centerYAnchor),
            card.widthAnchor.constraint(equalTo: widthAnchor, multiplier: 0.90),
            card.widthAnchor.constraint(lessThanOrEqualToConstant: 370),
        ])
        refresh()
    }

    required init?(coder: NSCoder) { nil }

    private func refresh() {
        let hub = Bank.hub()
        if !state.active, !state.done, hub.vaultSecs > 0 {
            statusLabel.text = TextVault.put(Ph.vaultWait, TextVault.timer(hub.vaultSecs))
        } else {
            statusLabel.text = TextVault.put(Ph.pickPicksLeft, String(state.picksLeft))
        }
        totalLabel.text = TextVault.put(Ph.pickTotal, TextVault.money(state.total))
        for i in 0..<chestBtns.count {
            let opened = i < state.opened.count ? state.opened[i] : false
            let prize = i < state.prizes.count ? state.prizes[i] : 0
            chestBtns[i].art.image = TextVault.image(opened ? Prop.artChestOpen : Prop.artChestClosed)
            chestBtns[i].isEnabled = state.active && !opened && state.picksLeft > 0
            if opened {
                chestLabels[i].text = prize == 0 ? TextVault.line(Ph.pickEmpty) : TextVault.compact(prize)
                chestLabels[i].textColor = prize == 0 ? Palette.mist : Palette.gold
            } else {
                chestLabels[i].text = String()
            }
        }
    }

    private func choose(_ idx: Int) {
        guard state.active, state.picksLeft > 0 else { return }
        var r = SleighBridge.shared.send(Call.pickChoose, Chit.one(UInt8(idx)))
        state = PickFrame(&r)
        SleighBridge.shared.persist()
        Audio.shared.play(.coin)
        refresh()
        if state.finished {
            Audio.shared.play(.big)
            Audio.shared.celebrate()
            Shout.show(TextVault.put(Ph.fmtPlus, TextVault.money(state.total)), look: .gold, in: self, size: 36)
        }
    }

    func present(in host: UIView) {
        self.frame = host.bounds
        autoresizingMask = [.flexibleWidth, .flexibleHeight]
        host.addSubview(self)
        card.pop(0.75)
    }

    private func dismiss() {
        onDone()
        removeFromSuperview()
    }
}

// MARK: - North Pole Cup, Timed Blitz Trials & 10-Stage Polar Expedition Screen

@objc(YuleNorthCupArenaController)
final class NorthPoleCupPane: Screen {
    private let header = StageHeaderView(TextVault.line(Ph.arenaTitle))
    private let tabCup = SolsticePillControl(TextVault.line(Ph.arenaTabTourney), size: 13, tint: Palette.wine)
    private let tabBlitz = SolsticePillControl(TextVault.line(Ph.arenaTabChallenge), size: 13, tint: Palette.plum)
    private let tabRoad = SolsticePillControl(TextVault.line(Ph.arenaTabRoad), size: 13, tint: Palette.plum)
    private let scroll = UIScrollView()
    private let stack = UIStackView()
    private var currentTab: Int
    private var clock: Timer?

    init(tab: Int = 0) {
        currentTab = tab
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { nil }

    override func viewDidLoad() {
        super.viewDidLoad()
        SnowfallBackdropView(dim: 0.44).cover(view)

        let tabs = UIStackView(arrangedSubviews: [tabCup, tabBlitz, tabRoad])
        tabs.axis = .horizontal
        tabs.distribution = .fillEqually
        tabs.spacing = 8

        tabCup.onTap = { [weak self] in self?.switchTab(0) }
        tabBlitz.onTap = { [weak self] in self?.switchTab(1) }
        tabRoad.onTap = { [weak self] in self?.switchTab(2) }

        scroll.showsVerticalScrollIndicator = false
        stack.axis = .vertical
        stack.spacing = 10

        for v in [header, tabs, scroll] as [UIView] {
            v.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview(v)
        }
        stack.translatesAutoresizingMaskIntoConstraints = false
        scroll.addSubview(stack)

        let g = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            header.topAnchor.constraint(equalTo: g.topAnchor, constant: 4),
            header.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 14),
            header.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -14),
            tabs.topAnchor.constraint(equalTo: header.bottomAnchor, constant: 8),
            tabs.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 14),
            tabs.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -14),
            tabs.heightAnchor.constraint(equalToConstant: 42),
            scroll.topAnchor.constraint(equalTo: tabs.bottomAnchor, constant: 10),
            scroll.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scroll.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scroll.bottomAnchor.constraint(equalTo: g.bottomAnchor),
            stack.topAnchor.constraint(equalTo: scroll.topAnchor, constant: 4),
            stack.bottomAnchor.constraint(equalTo: scroll.bottomAnchor, constant: -20),
            stack.centerXAnchor.constraint(equalTo: scroll.centerXAnchor),
            stack.widthAnchor.constraint(equalTo: scroll.widthAnchor, constant: -28),
            stack.widthAnchor.constraint(lessThanOrEqualToConstant: 430),
        ])
        switchTab(currentTab)
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        clock?.invalidate()
        clock = Timer.scheduledTimer(withTimeInterval: 3, repeats: true) { [weak self] _ in
            guard let self, self.currentTab != 2 else { return }
            self.reload()
        }
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        clock?.invalidate()
        clock = nil
    }

    private func switchTab(_ idx: Int) {
        currentTab = idx
        tabCup.tint(idx == 0 ? Palette.wine : Palette.plum)
        tabBlitz.tint(idx == 1 ? Palette.wine : Palette.plum)
        tabRoad.tint(idx == 2 ? Palette.wine : Palette.plum)
        reload()
    }

    private func reload() {
        stack.arrangedSubviews.forEach {
            stack.removeArrangedSubview($0)
            $0.removeFromSuperview()
        }
        switch currentTab {
        case 0: buildTourney()
        case 1: buildChallenges()
        default: buildRoad()
        }
    }

    private func buildTourney() {
        var r = SleighBridge.shared.send(Call.tourneyView)
        let tf = TourneyFrame(&r)
        header.pill.set(tf.wallet.coins)

        let hero = Card(tint: Palette.wine, border: Palette.gold, radius: 16)
        let sub = Ink.make(TextVault.line(Ph.tourneySub), 13, Palette.cream, weight: .semibold, lines: 2)
        let timerText = tf.secs > 0
            ? TextVault.put(Ph.tourneyEndsIn, TextVault.timer(tf.secs))
            : TextVault.line(Ph.tourneyEnded)
        let timerLbl = Ink.goldLabel(timerText, 18)
        let myRow = Ink.make(
            TextVault.put(Ph.fmtScorePair, TextVault.put(Ph.tourneyRankLabel, String(tf.playerRank)), TextVault.put(Ph.tourneyPoints, TextVault.compact(tf.playerScore))),
            15, Palette.gold, weight: .black
        )
        let hCol = UIStackView(arrangedSubviews: [sub, timerLbl, myRow])
        hCol.axis = .vertical
        hCol.spacing = 6

        if tf.canClaim {
            let claim = SolsticePillControl(
                TextVault.put(Ph.fmtSpacePair, TextVault.line(Ph.tourneyClaimBtn), TextVault.put(Ph.fmtPlus, TextVault.compact(tf.reward))),
                size: 16, tint: Palette.green
            ).sized(nil, 44)
            claim.onTap = { [weak self] in
                guard let self else { return }
                var cr = SleighBridge.shared.send(Call.tourneyClaim)
                let ok = cr.bit()
                let prize = cr.u64()
                SleighBridge.shared.persist()
                if ok {
                    Audio.shared.play(.big)
                    Audio.shared.celebrate()
                    Shout.show(TextVault.put(Ph.fmtPlus, TextVault.money(prize)), look: .gold, in: self.view, size: 36)
                }
                self.reload()
            }
            hCol.addArrangedSubview(claim)
        } else if tf.secs == 0 {
            let nextBtn = SolsticePillControl(TextVault.line(Ph.tourneyNewBtn), size: 15, tint: Palette.plum).sized(nil, 42)
            nextBtn.onTap = { [weak self] in
                _ = SleighBridge.shared.send(Call.tourneyNew)
                SleighBridge.shared.persist()
                self?.reload()
            }
            hCol.addArrangedSubview(nextBtn)
        }
        hCol.cover(hero, margin: 14)
        stack.addArrangedSubview(hero)

        let rivalNames: [UInt16] = [
            Ph.rival0, Ph.rival1, Ph.rival2, Ph.rival3, Ph.rival4, Ph.rival5, Ph.rival6, Ph.rival7,
            Ph.rival8, Ph.rival9, Ph.rival10, Ph.rival11, Ph.rival12, Ph.rival13, Ph.rival14, Ph.rival15,
        ]
        for entry in tf.board {
            let row = Card(tint: entry.isPlayer ? Palette.wine : Palette.plum, border: entry.isPlayer ? Palette.green : Palette.gold, radius: 13)
            let rankLbl = Ink.goldLabel(TextVault.put(Ph.tourneyRankLabel, String(entry.rank)), 18).sized(54, nil)
            let name = entry.isPlayer
                ? TextVault.line(Ph.tourneyYou)
                : TextVault.line(rivalNames[entry.rivalIndex % rivalNames.count])
            let nameLbl = Ink.make(name, 15, entry.isPlayer ? Palette.green : Palette.cream, weight: .heavy, align: .left)
            let scoreLbl = Ink.make(TextVault.put(Ph.tourneyPoints, TextVault.compact(entry.score)), 13, Palette.gold, weight: .bold, align: .left)
            let mid = UIStackView(arrangedSubviews: [nameLbl, scoreLbl])
            mid.axis = .vertical
            mid.spacing = 2
            let prizeLbl = Ink.make(
                entry.prize > 0 ? TextVault.put(Ph.fmtPlus, TextVault.compact(entry.prize)) : String(),
                13, Palette.gold, weight: .black, align: .right
            ).sized(76, nil)
            let h = UIStackView(arrangedSubviews: [rankLbl, mid, prizeLbl])
            h.axis = .horizontal
            h.spacing = 8
            h.alignment = .center
            h.cover(row, margin: 10)
            stack.addArrangedSubview(row)
        }
    }

    private func buildChallenges() {
        var r = SleighBridge.shared.send(Call.challengeView)
        let cf = ChallengesFrame(&r)
        header.pill.set(cf.wallet.coins)

        let intro = Card(tint: Palette.plum, border: Palette.gold, radius: 14)
        let sub = Ink.make(TextVault.line(Ph.challengeSub), 13, Palette.cream, weight: .semibold, lines: 2)
        sub.cover(intro, margin: 12)
        stack.addArrangedSubview(intro)

        let titles: [UInt16] = [Ph.challenge0Title, Ph.challenge1Title, Ph.challenge2Title, Ph.challenge3Title]
        let descs: [UInt16] = [Ph.challenge0Desc, Ph.challenge1Desc, Ph.challenge2Desc, Ph.challenge3Desc]

        for (idx, item) in cf.list.enumerated() {
            let card = Card(tint: item.active ? Palette.wine : Palette.plum, border: item.done ? Palette.green : Palette.gold, radius: 15)
            let tId = titles[min(titles.count - 1, max(0, item.kind))]
            let dId = descs[min(descs.count - 1, max(0, item.kind))]
            let titleLbl = Ink.goldLabel(TextVault.line(tId), 18)
            titleLbl.textAlignment = .left
            let bodyLbl = Ink.make(
                TextVault.put(dId, TextVault.money(item.target), TextVault.timer(item.duration)),
                13, Palette.cream, weight: .semibold, align: .left, lines: 2
            )
            let bar = GlacierGaugeBar().sized(nil, 12)
            bar.set(Float(Double(item.progress) / Double(max(1, item.target))))
            let progText = item.active
                ? TextVault.put(Ph.fmtScorePair, TextVault.put(Ph.fmtSlash, TextVault.compact(item.progress), TextVault.compact(item.target)), TextVault.put(Ph.challengeTimeLeft, TextVault.timer(item.secs)))
                : TextVault.put(Ph.fmtPlus, TextVault.money(item.reward))
            let progLbl = Ink.make(progText, 12, Palette.gold, weight: .bold, align: .left)

            let actionTitle: String
            let actionTint: UIColor
            if item.done, !item.claimed {
                actionTitle = TextVault.line(Ph.challengeClaimBtn)
                actionTint = Palette.green
            } else if item.active {
                actionTitle = TextVault.line(Ph.challengeActiveBadge)
                actionTint = Palette.amber
            } else {
                actionTitle = TextVault.line(Ph.challengeStartBtn)
                actionTint = Palette.wine
            }
            let btn = SolsticePillControl(actionTitle, size: 13, tint: actionTint).sized(96, 38)
            btn.isEnabled = !item.active || (item.done && !item.claimed)
            btn.onTap = { [weak self] in
                guard let self else { return }
                if item.done, !item.claimed {
                    var cr = SleighBridge.shared.send(Call.challengeClaim)
                    let ok = cr.bit()
                    let grant = cr.u64()
                    SleighBridge.shared.persist()
                    if ok {
                        Audio.shared.play(.big)
                        Audio.shared.celebrate()
                        Shout.show(TextVault.put(Ph.fmtPlus, TextVault.money(grant)), look: .emerald, in: self.view, size: 36)
                    }
                    self.reload()
                } else {
                    _ = SleighBridge.shared.send(Call.challengeStart, Chit.one(UInt8(idx)))
                    SleighBridge.shared.persist()
                    self.reload()
                }
            }

            let left = UIStackView(arrangedSubviews: [titleLbl, bodyLbl, bar, progLbl])
            left.axis = .vertical
            left.spacing = 5
            let row = UIStackView(arrangedSubviews: [left, btn])
            row.axis = .horizontal
            row.spacing = 10
            row.alignment = .center
            row.cover(card, margin: 12)
            stack.addArrangedSubview(card)
        }
    }

    private func buildRoad() {
        var r = SleighBridge.shared.send(Call.roadView)
        let rf = RoadFrame(&r)
        header.pill.set(rf.wallet.coins)

        let intro = Card(tint: Palette.wine, border: Palette.gold, radius: 15)
        let sub = Ink.make(TextVault.line(Ph.roadSub), 13, Palette.cream, weight: .semibold, lines: 2)
        let totalSpins = Ink.goldLabel(TextVault.put(Ph.roadSpinsCount, TextVault.money(rf.spins)), 18)
        let iCol = UIStackView(arrangedSubviews: [sub, totalSpins])
        iCol.axis = .vertical
        iCol.spacing = 4
        iCol.cover(intro, margin: 12)
        stack.addArrangedSubview(intro)

        let stageNames: [UInt16] = [
            Ph.roadStage0, Ph.roadStage1, Ph.roadStage2, Ph.roadStage3, Ph.roadStage4,
            Ph.roadStage5, Ph.roadStage6, Ph.roadStage7, Ph.roadStage8, Ph.roadStage9,
        ]
        for st in rf.stages {
            let card = Card(tint: st.unlocked ? Palette.wine : Palette.plum, border: st.ready ? Palette.green : Palette.gold, radius: 15)
            let medal = UIImageView(image: TextVault.levelBadge(st.stage))
            medal.contentMode = .scaleAspectFit
            medal.sized(50, 50)

            let nameId = stageNames[min(stageNames.count - 1, max(0, st.stage))]
            let titleLbl = Ink.goldLabel(TextVault.line(nameId), 16)
            titleLbl.textAlignment = .left
            let needLbl = Ink.make(
                TextVault.put(Ph.fmtScorePair, TextVault.put(Ph.roadNeedSpins, TextVault.money(st.needSpins)), TextVault.put(Ph.fmtPlus, TextVault.compact(st.reward))),
                12, Palette.gold, weight: .bold, align: .left
            )
            let bar = GlacierGaugeBar().sized(nil, 10)
            bar.set(Float(Double(st.haveSpins) / Double(max(1, st.needSpins))))

            let mid = UIStackView(arrangedSubviews: [titleLbl, needLbl, bar])
            mid.axis = .vertical
            mid.spacing = 4

            let btnTitle = st.claimed
                ? TextVault.line(Ph.roadDone)
                : (st.ready ? TextVault.line(Ph.roadClaimBtn) : TextVault.line(Ph.roadLocked))
            let btn = SolsticePillControl(btnTitle, size: 12, tint: st.ready ? Palette.green : Palette.plum).sized(82, 36)
            btn.isEnabled = st.ready
            let stageIndex = st.stage
            btn.onTap = { [weak self] in
                guard let self else { return }
                var cr = SleighBridge.shared.send(Call.roadClaim, Chit.one(UInt8(stageIndex)))
                let ok = cr.bit()
                let grant = cr.u64()
                SleighBridge.shared.persist()
                if ok {
                    Audio.shared.play(.big)
                    Audio.shared.celebrate()
                    Shout.show(TextVault.put(Ph.fmtPlus, TextVault.money(grant)), look: .gold, in: self.view, size: 36)
                }
                self.reload()
            }

            let row = UIStackView(arrangedSubviews: [medal, mid, btn])
            row.axis = .horizontal
            row.spacing = 10
            row.alignment = .center
            row.cover(card, margin: 11)
            stack.addArrangedSubview(card)
        }
    }
}

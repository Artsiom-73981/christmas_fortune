import UIKit

/// Runs a list of asynchronous steps one after another.
final class Chain {
    private var steps: [(@escaping () -> Void) -> Void] = []

    @discardableResult
    func then(_ step: @escaping (@escaping () -> Void) -> Void) -> Chain {
        steps.append(step)
        return self
    }

    func run(_ finished: @escaping () -> Void = {}) {
        guard !steps.isEmpty else {
            finished()
            return
        }
        let step = steps.removeFirst()
        step { [self] in self.run(finished) }
    }
}

func after(_ seconds: Double, _ work: @escaping () -> Void) {
    DispatchQueue.main.asyncAfter(deadline: .now() + seconds, execute: work)
}

final class ReelScreen: Screen {
    let machine: Int

    private let backdrop = Wallpaper(dim: 0.22)
    private let home = ArtButton(Lingo.image(Prop.artHome))
    private let info = ArtButton(Lingo.image(Prop.artInfo))
    private let pill = CoinPill()
    private let badge = LevelBadge()
    private let volButton = PillButton(String(), size: 12, tint: Palette.plum)
    private let practiceButton = PillButton(String(), size: 12, tint: Palette.frost)
    private let arenaButton = PillButton(String(), size: 12, tint: Palette.wine)
    private let plaque = UIImageView(image: Lingo.image(Prop.artPlaquePurple))
    private let status = Ink.goldLabel(String(), 20)
    private let frameBack = UIImageView(image: Lingo.image(Prop.artFrameBack))
    private let reels = ReelMatrix()
    private let frameArt = UIImageView(image: Lingo.image(Prop.artFrame))
    private let winField = UIImageView(image: Lingo.image(Prop.artField))
    private let winCaption = Ink.make(String(), 13, Palette.mist)
    private let winAmount = Ink.make(String(), 22, Palette.gold)
    private let gamble = ArtButton(Lingo.image(Prop.artPlaquePurple))
    private let minus = ArtButton(Lingo.image(Prop.artMinus))
    private let plus = ArtButton(Lingo.image(Prop.artPlus))
    private let betField = UIImageView(image: Lingo.image(Prop.artField))
    private let betCaption = Ink.make(String(), 12, Palette.mist)
    private let betAmount = Ink.make(String(), 20, Palette.cream)
    private let spinButton = ArtButton(Lingo.image(Prop.artSpin))
    private let autoButton = ArtButton(Lingo.image(Prop.artAuto))
    private let soundButton = ArtButton(Lingo.image(Prop.artSound))
    private let turboButton = ArtButton(Lingo.image(Prop.artTurbo))
    private let autoBadge = Ink.make(String(), 12, Palette.cream)

    private var hub = Hub()
    private var textScale: CGFloat = 1
    private var busy = false
    private var auto = false
    private var autoLeft: Int?
    private var autoPlan = AutoPlan()
    private var autoStartCoins: UInt64 = 0
    private var turbo: Bool { hub.has(Pref.turbo) }
    private var practice: Bool { hub.has(Pref.practice) }
    /// Multiplier for pauses between presentation steps.
    private var tempo: Double { turbo ? 0.42 : 1 }
    private var freeLeft = 0
    private var freeTotal = 0
    private var holdBoard: HoldBoard?
    private var lastWin: UInt64 = 0
    private lazy var winTicker = Ticker { [weak self] value in
        self?.winAmount.text = value == 0 ? String() : Lingo.money(value)
    }

    init(machine: Int) {
        self.machine = machine
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { nil }

    override func build() {
        backdrop.frame = view.bounds
        backdrop.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(backdrop)
        plaque.contentMode = .scaleToFill
        frameBack.contentMode = .scaleAspectFit
        frameArt.contentMode = .scaleAspectFit
        frameArt.isUserInteractionEnabled = false
        frameBack.isUserInteractionEnabled = false
        winField.contentMode = .scaleToFill
        betField.contentMode = .scaleToFill
        winCaption.text = Lingo.line(Ph.slotWin)
        betCaption.text = Lingo.line(Ph.slotBet)
        gamble.retitle(Lingo.line(Ph.slotGamble), size: 15)
        gamble.isHidden = true
        autoButton.cue = .click
        autoBadge.backgroundColor = Palette.ruby
        autoBadge.layer.borderColor = Palette.gold.cgColor
        autoBadge.layer.borderWidth = 1.5
        autoBadge.layer.masksToBounds = true
        autoBadge.isHidden = true
        autoBadge.isUserInteractionEnabled = false
        spinButton.cue = nil

        for piece in [home, info, pill, badge, volButton, practiceButton, arenaButton, plaque, status,
                      frameBack, reels, frameArt, winField, winCaption, winAmount, gamble, minus, plus,
                      betField, betCaption, betAmount, soundButton, spinButton, autoButton, turboButton,
                      autoBadge] as [UIView] {
            view.addSubview(piece)
        }
        reels.pool = PaytableFrame.fetch(machine).symbols.map(\.symbol)
        reels.randomize()
        PaylineMap.learn()

        home.onTap = { [weak self] in
            guard let self, !self.busy else { return }
            self.stopAuto()
            Pitboss.shared.pop()
        }
        info.onTap = { [weak self] in self?.showPaytable() }
        volButton.onTap = { [weak self] in self?.showVolatilityPicker() }
        practiceButton.onTap = { [weak self] in self?.practiceTapped() }
        arenaButton.onTap = { [weak self] in
            guard let self, !self.busy else { return }
            self.stopAuto()
            Pitboss.shared.push(ArenaScreen(tab: self.hub.challengeActive ? 1 : 0))
        }
        minus.onTap = { [weak self] in self?.shiftBet(-1) }
        plus.onTap = { [weak self] in self?.shiftBet(1) }
        spinButton.onTap = { [weak self] in self?.spinTapped() }
        autoButton.onTap = { [weak self] in self?.autoTapped() }
        soundButton.onTap = { [weak self] in self?.soundTapped() }
        turboButton.onTap = { [weak self] in self?.turboTapped() }
        gamble.onTap = { [weak self] in self?.openGamble() }
        spinButton.addTarget(self, action: #selector(spinPressed), for: .touchDown)
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        layout()
    }

    private func layout() {
        let size = view.bounds.size
        let safe = view.safeAreaInsets
        let fit = (size.height - safe.top - max(safe.bottom, 12) - 8) / 1.82
        let width = min(size.width, max(560, fit))
        let left = (size.width - width) / 2
        let u = max(width, 320) / 390
        let scale = max(1, width / 560)
        if scale != textScale {
            textScale = scale
            winCaption.font = Palette.font(13 * scale, .heavy)
            winAmount.font = Palette.font(22 * scale, .heavy)
            betCaption.font = Palette.font(12 * scale, .heavy)
            betAmount.font = Palette.font(20 * scale, .heavy)
            status.attributedText = Ink.goldText(status.attributedText?.string ?? String(), 20 * scale)
        }
        var y = safe.top + 4

        let icon = 46 * u
        home.frame = CGRect(x: left + 10, y: y, width: icon, height: icon)
        let pillWidth = min(185 * u, width - icon - 40)
        pill.frame = CGRect(x: left + width - 10 - pillWidth, y: y + 3 * u, width: pillWidth, height: 40 * u)
        badge.frame = CGRect(x: home.frame.maxX + 6, y: y + 5 * u, width: pill.frame.minX - home.frame.maxX - 12, height: 34 * u)
        badge.isHidden = badge.frame.width < 60
        y += icon + 4 * u

        // Tactical mode strip: Volatility | Practice (No-Bet) | Tournament / Blitz
        let chipHeight = 30 * u
        let gap = 6 * u
        let stripW = width - 20
        let chipW = (stripW - gap * 2) / 3
        volButton.frame = CGRect(x: left + 10, y: y, width: chipW, height: chipHeight)
        practiceButton.frame = CGRect(x: volButton.frame.maxX + gap, y: y, width: chipW, height: chipHeight)
        arenaButton.frame = CGRect(x: practiceButton.frame.maxX + gap, y: y, width: chipW, height: chipHeight)
        y += chipHeight + 4 * u

        let plaqueHeight = 44 * u
        plaque.frame = CGRect(x: left + width * 0.12, y: y, width: width * 0.76, height: plaqueHeight)
        status.frame = plaque.frame.insetBy(dx: plaque.frame.width * 0.1, dy: 5)
        y += plaqueHeight + 2 * u

        // Composite Christmas frame: `game_frame_asset_3` (back) + reels + `game_frame_asset_4` (front with Santa & Jester).
        // Image size is 1106 x 1179; transparent reel box is x: 108..998, y: 398..900.
        let bottomBlock = (46 + 8 + 50 + 8 + 100) * u + max(safe.bottom, 10)
        let spare = max(180, size.height - y - bottomBlock)
        let aspect: CGFloat = 1179.0 / 1106.0
        let frameWidth = min(width * 0.98, spare / aspect)
        let frameHeight = frameWidth * aspect
        let artRect = CGRect(x: left + (width - frameWidth) / 2, y: y, width: frameWidth, height: frameHeight)
        frameBack.frame = artRect
        frameArt.frame = artRect
        reels.frame = CGRect(
            x: artRect.minX + artRect.width * (108.0 / 1106.0),
            y: artRect.minY + artRect.height * (398.0 / 1179.0),
            width: artRect.width * ((998.0 - 108.0) / 1106.0),
            height: artRect.height * ((900.0 - 398.0) / 1179.0)
        )
        holdBoard?.place(over: reels.frame, header: plaque.frame)
        y = artRect.maxY + 4 * u

        let winHeight = 46 * u
        let gambleWidth = width * 0.3
        let showGamble = !gamble.isHidden
        let winWidth = width * (showGamble ? 0.56 : 0.7)
        let winX = showGamble ? left + width * 0.05 : left + (width - winWidth) / 2
        winField.frame = CGRect(x: winX, y: y, width: winWidth, height: winHeight)
        winCaption.frame = CGRect(x: winField.frame.minX + 14, y: y, width: 44 * u, height: winHeight)
        winAmount.frame = CGRect(
            x: winCaption.frame.maxX, y: y, width: winField.frame.maxX - winCaption.frame.maxX - 14, height: winHeight
        )
        gamble.frame = CGRect(x: left + width * 0.95 - gambleWidth, y: y - 2, width: gambleWidth, height: winHeight + 4)
        y += winHeight + 8 * u

        let rowHeight = 50 * u
        let fieldWidth = width * 0.44
        betField.frame = CGRect(x: left + (width - fieldWidth) / 2, y: y, width: fieldWidth, height: rowHeight)
        betCaption.frame = CGRect(x: betField.frame.minX, y: y + 3, width: fieldWidth, height: 15 * u)
        betAmount.frame = CGRect(x: betField.frame.minX + 8, y: y + 13 * u, width: fieldWidth - 16, height: rowHeight - 16 * u)
        minus.frame = CGRect(x: betField.frame.minX - rowHeight - 4, y: y, width: rowHeight, height: rowHeight)
        plus.frame = CGRect(x: betField.frame.maxX + 4, y: y, width: rowHeight, height: rowHeight)
        y += rowHeight + 8 * u

        let spinSide = 100 * u
        spinButton.frame = CGRect(x: left + (width - spinSide) / 2, y: y, width: spinSide, height: spinSide)
        let small = 54 * u
        let rowY = y + (spinSide - small) / 2
        let inner = 12 * u
        let outer = 8 * u
        turboButton.frame = CGRect(x: spinButton.frame.minX - inner - small, y: rowY, width: small, height: small)
        soundButton.frame = CGRect(x: turboButton.frame.minX - outer - small, y: rowY, width: small, height: small)
        autoButton.frame = CGRect(x: spinButton.frame.maxX + inner, y: rowY, width: small, height: small)
        info.frame = CGRect(x: autoButton.frame.maxX + outer, y: rowY, width: small, height: small)
        autoBadge.sizeToFit()
        let badgeSize = CGSize(width: max(24, autoBadge.bounds.width + 12), height: 20)
        autoBadge.frame = CGRect(x: autoButton.frame.maxX - badgeSize.width + 6, y: autoButton.frame.minY - 8,
                                 width: badgeSize.width, height: badgeSize.height)
        autoBadge.layer.cornerRadius = badgeSize.height / 2
    }

    override func reload() {
        hub = Bank.hub()
        freeLeft = hub.freeLeft
        Audio.shared.follow(hub.switches)
        pill.set(hub.wallet.coins)
        badge.set(hub.wallet)
        showBet()
        showTacticalStrip()
        showStatus()
        soundButton.art.image = Lingo.image(hub.has(Pref.sound) ? Prop.artSound : Prop.artMute)
        showTurbo()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        guard !busy else { return }
        if machine == 1 && hub.holdActive {
            openHold()
        } else if hub.pickActive {
            Pitboss.shared.push(ChestScreen())
        } else if machine == 0 && freeLeft > 0 {
            if freeTotal == 0 {
                var reply = Croupier.shared.send(Call.freeView)
                freeLeft = Int(reply.u32())
                freeTotal = Int(reply.u32())
            }
            showStatus()
            after(0.6) { [weak self] in self?.spinOnce() }
        }
    }

    private func showBet() {
        betCaption.text = practice ? Lingo.line(Ph.slotPracticeTag) : Lingo.line(Ph.slotBet)
        betCaption.textColor = practice ? Palette.green : Palette.mist
        betAmount.text = Lingo.money(hub.bet)
        let free = freeLeft > 0
        minus.isEnabled = !free && hub.betSeat > 0
        plus.isEnabled = !free
    }

    private func showTacticalStrip() {
        let volIdx = min(3, max(0, hub.volatility))
        let volName = Lingo.line(Ph.slotVolList[volIdx])
        volButton.retitle(Lingo.put(Ph.slotVolPrefix, volName), size: 11, color: Palette.gold)
        let volColors = [Palette.frost, Palette.plum, Palette.wine, Palette.ruby]
        volButton.tint(volColors[volIdx])

        practiceButton.retitle(
            Lingo.line(practice ? Ph.slotPracticeTag : Ph.slotPracticeReal),
            size: 11, color: practice ? Palette.green : Palette.cream
        )
        practiceButton.tint(practice ? UIColor(red: 0.1, green: 0.48, blue: 0.22, alpha: 1) : UIColor(white: 0.22, alpha: 1))

        if hub.challengeReady > 0 {
            arenaButton.retitle(Lingo.line(Ph.blitzReady), size: 11, color: Palette.green)
            arenaButton.tint(Palette.ruby)
        } else if hub.challengeActive {
            arenaButton.retitle(Lingo.put(Ph.fmtMs, Lingo.line(Ph.tileBlitz), Lingo.timer(hub.challengeSecs)), size: 11, color: Palette.gold)
            arenaButton.tint(Palette.ruby)
        } else {
            arenaButton.retitle(
                Lingo.put(Ph.fmtOf, Lingo.put(Ph.fmtRank, String(hub.tourneyRank)), Lingo.put(Ph.fmtPts, Lingo.compact(hub.tourneyScore))),
                size: 11, color: Palette.gold
            )
            arenaButton.tint(Palette.wine)
        }
    }

    private func showStatus(_ text: String? = nil) {
        let line: String
        if let text {
            line = text
        } else if freeLeft > 0 {
            line = Lingo.put(Ph.slotFreeLeft, String(max(0, freeTotal - freeLeft + 1)), String(max(freeTotal, freeLeft)))
        } else if practice {
            line = Lingo.line(Ph.slotPracticeOn)
        } else {
            line = Lingo.line(Ph.machineNameList[machine])
        }
        status.attributedText = Ink.goldText(line, 20 * textScale)
    }

    // --- controls ----------------------------------------------------------

    @objc private func spinPressed() {
        guard !busy else { return }
        Audio.shared.buzz(true)
    }

    private func spinTapped() {
        if auto {
            stopAuto(Ph.slotStop)
            return
        }
        guard !busy else { return }
        spinOnce()
    }

    private func autoTapped() {
        if auto {
            stopAuto(Ph.slotStop)
            return
        }
        AutoSpinDialog { [weak self] plan in self?.startAuto(plan) }.show(in: view)
    }

    private func startAuto(_ plan: AutoPlan) {
        autoPlan = plan
        autoLeft = plan.spins
        autoStartCoins = hub.wallet.coins
        auto = true
        autoButton.pulse(1.1, duration: 0.5)
        showAutoBadge()
        Ribbon.show(Lingo.line(Ph.slotAuto), in: view)
        if !busy { spinOnce() }
    }

    private func stopAuto(_ reason: UInt16? = nil) {
        guard auto else { return }
        auto = false
        autoLeft = nil
        autoButton.stopPulse()
        autoBadge.isHidden = true
        if let reason { Ribbon.show(Lingo.line(reason), in: view, warn: reason != Ph.autoDone && reason != Ph.slotStop) }
    }

    private func showAutoBadge() {
        autoBadge.isHidden = !auto
        autoBadge.text = autoLeft.map(String.init) ?? Lingo.line(Ph.autoEndless)
        layout()
    }

    /// Returns the reason auto spin has to end after this result, if any.
    private func autoStopReason(_ result: SpinFrame) -> UInt16? {
        if autoPlan.stopOnAnyWin && result.total > 0 { return Ph.autoHitAny }
        if autoPlan.stopOnBig && result.tier > 0 { return Ph.autoHitBig }
        if autoPlan.winTimes > 0 && result.total >= autoPlan.winTimes &* max(1, result.bet) { return Ph.autoHitWin }
        if !result.practice && autoPlan.lossTimes > 0 {
            let limit = autoPlan.lossTimes &* hub.bet
            let now = result.wallet.coins
            if autoStartCoins > now && autoStartCoins - now >= limit { return Ph.autoHitLoss }
        }
        if let left = autoLeft, left <= 0, freeLeft == 0 { return Ph.autoDone }
        return nil
    }

    private func turboTapped() {
        hub = Bank.toggle(Pref.turbo, !turbo)
        showTurbo()
        Ribbon.show(Lingo.line(turbo ? Ph.slotTurboOn : Ph.slotTurboOff), in: view)
    }

    private func showTurbo() {
        turboButton.art.alpha = turbo ? 1 : 0.55
        turboButton.layer.shadowColor = Palette.gold.cgColor
        turboButton.layer.shadowRadius = 10
        turboButton.layer.shadowOffset = .zero
        turboButton.layer.shadowOpacity = turbo ? 0.95 : 0
    }

    private func practiceTapped() {
        guard !busy else { return }
        if freeLeft > 0 {
            Ribbon.show(Lingo.line(Ph.slotBusy), in: view, warn: true)
            return
        }
        hub = Bank.toggle(Pref.practice, !practice)
        showBet()
        showTacticalStrip()
        showStatus()
        Ribbon.show(Lingo.line(practice ? Ph.slotPracticeOn : Ph.slotPracticeOff), in: view)
    }

    private func showVolatilityPicker() {
        guard !busy else { return }
        VolatilityDialog(current: hub.volatility) { [weak self] chosen in
            guard let self else { return }
            self.hub = Bank.setVolatility(chosen)
            self.showTacticalStrip()
            let volName = Lingo.line(Ph.slotVolList[min(3, max(0, chosen))])
            Ribbon.show(Lingo.put(Ph.slotVolPrefix, volName), in: self.view)
        }.show(in: view)
    }

    private func soundTapped() {
        let on = !hub.has(Pref.sound)
        _ = Bank.toggle(Pref.sound, on)
        hub = Bank.toggle(Pref.music, on)
        Audio.shared.follow(hub.switches)
        soundButton.art.image = Lingo.image(on ? Prop.artSound : Prop.artMute)
    }

    private func shiftBet(_ delta: Int) {
        guard !busy else { return }
        if freeLeft > 0 {
            Ribbon.show(Lingo.line(Ph.slotBetLocked), in: view, warn: true)
            return
        }
        let seat = hub.betSeat + delta
        if seat > hub.maxSeat {
            Ribbon.show(Lingo.line(Ph.slotMaxBet), in: view)
            return
        }
        guard seat >= 0 else { return }
        var reply = Croupier.shared.send(Call.setBet, Chit.one(UInt8(seat)))
        hub = Hub(&reply)
        showBet()
        betAmount.pop(0.85)
    }

    private func showPaytable() {
        guard !busy else { return }
        Paytable(PaytableFrame.fetch(machine), machine: machine).show(in: view)
    }

    // --- the spin ----------------------------------------------------------

    private func spinOnce() {
        guard !busy else { return }
        var reply = Croupier.shared.send(Call.spin, Chit.one(UInt8(machine)))
        let result = SpinFrame(&reply)
        guard result.ok else {
            refuse(result)
            return
        }
        Croupier.shared.persist(force: result.feature != Feature.none || result.freeOver)
        if auto && !result.free, let left = autoLeft {
            autoLeft = left - 1
            showAutoBadge()
        }
        busy = true
        hideGamble()
        lastWin = result.gambleOK ? result.total : 0
        winTicker.set(0)
        spinButton.isEnabled = false
        spinButton.alpha = 1
        if !result.practice {
            pill.set(result.wallet.coins &- min(result.wallet.coins, result.total &+ result.levelBonus))
        }
        if result.free {
            freeLeft = result.freeLeft + 1
            freeTotal = max(freeTotal, result.freeTotal)
            showStatus()
        } else {
            showStatus(Lingo.line(result.practice ? Ph.slotPracticeOn : Ph.slotGoodluck))
        }
        Audio.shared.play(.spin, volume: 0.6)
        let pace: ReelMatrix.Pace = turbo ? .turbo : (result.free || auto ? .quick : .normal)
        reels.spin(to: result.steps.first?.grid ?? reels.grid, pace: pace) { [weak self] in
            self?.present(result)
        }
    }

    private func refuse(_ result: SpinFrame) {
        stopAuto()
        switch result.refusal {
        case Refusal.coins:
            hub = Bank.hub()
            if hub.refillOK {
                let sheet = Dialog(title: nil, body: Lingo.put(Ph.lobbyRefill, Lingo.money(10_000)), art: Lingo.icon(Icon.gem))
                sheet.button(Lingo.line(Ph.btnCollect)) { [weak self] in self?.takeRefill() }
                sheet.button(Lingo.line(Ph.btnCancel), style: .purple)
                sheet.show(in: view)
            } else {
                Ribbon.show(Lingo.line(Ph.slotNoCoins), in: view, warn: true)
            }
        case Refusal.busy:
            Ribbon.show(Lingo.line(Ph.slotBusy), in: view, warn: true)
            reload()
            viewDidAppear(false)
        default:
            Ribbon.show(Lingo.put(Ph.slotLocked, String(hub.machines.indices.contains(machine) ? hub.machines[machine].unlock : 1)), in: view, warn: true)
        }
    }

    private func takeRefill() {
        var reply = Croupier.shared.send(Call.refill)
        _ = reply.bit()
        _ = reply.u64()
        hub = Hub(&reply)
        Croupier.shared.persist(force: true)
        Audio.shared.play(.coin)
        pill.set(hub.wallet.coins, animated: true)
    }

    private func present(_ result: SpinFrame) {
        let chain = Chain()
        var shown: UInt64 = 0
        var shouted = false
        for (index, step) in result.steps.enumerated() {
            if index > 0 {
                let previous = result.steps[index - 1]
                chain.then { [weak self] next in
                    self?.reels.cascade(cleared: previous.cleared, to: step.grid, done: next)
                }
            }
            if !step.wins.isEmpty {
                chain.then { [weak self] next in
                    guard let self else { return }
                    shown += step.pay
                    self.celebrate(step, cascadeIndex: index)
                    if index > 0 && step.mult >= 2 {
                        self.shout(Lingo.put(Ph.shoutCombo, String(step.mult)), look: index >= 3 ? .royal : .fire)
                        shouted = true
                    } else if step.wins.contains(where: { $0.count >= 5 }) {
                        self.shout(Lingo.line(Ph.shoutFive), look: .gold)
                        shouted = true
                    }
                    self.winTicker.set(shown, over: 0.5)
                    after((index < result.steps.count - 1 ? 0.95 : 0.8) * self.tempo, next)
                }
            }
        }
        if result.scatterPay > 0 || result.scatters >= 3 {
            chain.then { [weak self] next in
                guard let self else { return }
                shown += result.scatterPay
                self.reels.clearMarks()
                self.reels.mark(result.scatterMask)
                if result.scatters >= 3 {
                    let line: UInt16
                    switch result.feature {
                    case Feature.free: line = result.free ? Ph.shoutRetrigger : Ph.shoutFree
                    case Feature.pick: line = Ph.shoutPick
                    default: line = Ph.shoutBonus
                    }
                    self.shout(Lingo.line(line), look: .emerald)
                    shouted = true
                }
                if result.scatterPay > 0 {
                    self.showStatus(Lingo.put(Ph.slotScatterWin, Lingo.money(result.scatterPay)))
                    self.winTicker.set(shown, over: 0.4)
                }
                Audio.shared.play(.bonus)
                after(1.0 * self.tempo, next)
            }
        }
        if result.feature == Feature.hold {
            chain.then { [weak self] next in
                guard let self else { return }
                self.reels.clearMarks()
                self.reels.mark(result.gemMask)
                self.shout(Lingo.line(Ph.shoutHold), look: .royal)
                shouted = true
                Audio.shared.play(.bonus)
                after(1.0, next)
            }
        }
        chain.then { [weak self] next in
            guard let self else { return }
            self.pill.set(result.wallet.coins &- min(result.wallet.coins, result.levelBonus), animated: true)
            self.badge.set(result.wallet, animated: true)
            if result.total > 0 && result.tier == 0 && result.steps.allSatisfy({ $0.wins.isEmpty }) == false {
                Audio.shared.play(.win, volume: 0.8)
            }
            let ratio = result.total / max(1, result.bet)
            if result.tier == 0 && !shouted && ratio >= 5 {
                self.shout(Lingo.line(ratio >= 8 ? Ph.shoutGreat : Ph.shoutNice), look: ratio >= 8 ? .fire : .gold)
            }
            if result.challengeDone {
                Ribbon.show(Lingo.line(Ph.blitzReady), in: self.view)
            }
            next()
        }
        if result.tier > 0 {
            chain.then { [weak self] next in
                guard let self else { return }
                BigWin(tier: result.tier, amount: result.total, bet: result.bet).show(in: self.view, then: next)
            }
        }
        if result.levelUps > 0 {
            chain.then { [weak self] next in
                guard let self else { return }
                Audio.shared.play(.bonus)
                Audio.shared.celebrate()
                self.pill.set(result.wallet.coins, animated: true)
                if self.auto {
                    let note = Lingo.put(Ph.slotLevelupBody, String(result.wallet.level), Lingo.money(result.levelBonus))
                    Ribbon.show(note.replacingOccurrences(of: String(Character(Unicode.Scalar(10))), with: String(Character(Unicode.Scalar(32)))), in: self.view)
                    after(1.2 * self.tempo, next)
                    return
                }
                Dialog.message(
                    Lingo.line(Ph.slotLevelup),
                    Lingo.put(Ph.slotLevelupBody, String(result.wallet.level), Lingo.money(result.levelBonus)),
                    art: Lingo.levelBadge(min(9, max(0, result.wallet.level - 1))), in: self.view, then: next
                )
            }
        }
        chain.run { [weak self] in self?.finish(result) }
    }

    private func shout(_ text: String, look: Lettering.Look) {
        Shout.show(text, look: look, in: view, at: reels.center, size: 50, hold: 0.8 * tempo)
        Audio.shared.play(.bonus, volume: 0.6)
    }

    private func celebrate(_ step: Step, cascadeIndex: Int) {
        reels.clearMarks()
        let union = step.wins.reduce(UInt32(0)) { $0 | $1.mask }
        reels.mark(union)
        let lines = PaylineMap.rows
        for win in step.wins where win.kind == 0 && lines.indices.contains(win.line) {
            reels.drawLine(lines[win.line])
        }
        if let best = step.wins.max(by: { $0.amount < $1.amount }) {
            let text: String
            if best.kind == 0 {
                text = Lingo.put(Ph.slotLineWin, String(best.line + 1), Lingo.money(best.amount))
            } else if cascadeIndex > 0 {
                text = Lingo.put(Ph.slotCascade, String(step.mult))
            } else {
                text = Lingo.put(Ph.slotWaysWin, String(best.ways), Lingo.money(best.amount))
            }
            showStatus(text)
        }
        Audio.shared.play(cascadeIndex > 0 ? .coin : .win, volume: 0.7)
    }

    private func finish(_ result: SpinFrame) {
        freeLeft = result.freeLeft
        if result.free || result.feature == Feature.free { freeTotal = result.freeTotal }
        let chain = Chain()
        if result.feature == Feature.free {
            chain.then { [weak self] next in
                guard let self else { return }
                Audio.shared.play(.bonus)
                if result.free {
                    Ribbon.show(Lingo.put(Ph.slotRetrigger, String(result.freeAward)), in: self.view)
                    next()
                } else {
                    self.stopAuto()
                    Dialog.message(
                        Lingo.put(Ph.slotFreeAward, String(result.freeAward)),
                        Lingo.line(Ph.slotFreeBody), art: Lingo.icon(Icon.chest), in: self.view,
                        button: Lingo.line(Ph.btnPlay), then: next
                    )
                }
            }
        }
        if result.freeOver {
            chain.then { [weak self] next in
                guard let self else { return }
                self.freeTotal = 0
                Audio.shared.play(.big)
                Dialog.message(
                    Lingo.line(Ph.slotFreeTitle),
                    Lingo.put(Ph.slotFreeWon, Lingo.money(result.freeWin)),
                    art: Lingo.icon(Icon.cup), in: self.view, button: Lingo.line(Ph.btnCollect), then: next
                )
            }
        }
        if result.feature == Feature.hold {
            chain.then { [weak self] next in
                guard let self else { return }
                self.stopAuto()
                Dialog.message(
                    Lingo.line(Ph.slotHoldTrigger), Lingo.line(Ph.holdHint), art: Lingo.icon(Icon.gem),
                    in: self.view, button: Lingo.line(Ph.btnPlay)
                ) {
                    self.openHold(then: next)
                }
            }
        }
        if result.feature == Feature.pick {
            chain.then { [weak self] next in
                guard let self else { return }
                self.stopAuto()
                Dialog.message(
                    Lingo.line(Ph.slotPickTrigger), Lingo.line(Ph.pickHint0), art: Lingo.icon(Icon.chest),
                    in: self.view, button: Lingo.line(Ph.btnPlay)
                ) {
                    Pitboss.shared.push(ChestScreen())
                    next()
                }
            }
        }
        chain.run { [weak self] in
            guard let self else { return }
            self.busy = false
            self.spinButton.isEnabled = true
            self.hub = Bank.hub()
            self.showBet()
            self.showTacticalStrip()
            if self.freeLeft > 0 || result.total == 0 { self.showStatus() }
            Croupier.shared.persist()
            if self.auto, let reason = self.autoStopReason(result) {
                self.stopAuto(reason)
            }
            if result.gambleOK && !self.auto {
                self.showGamble()
            }
            let blocked = result.feature == Feature.hold || result.feature == Feature.pick
            if !blocked && (self.freeLeft > 0 || self.auto) && Pitboss.shared.top === self {
                after((self.freeLeft > 0 ? 0.65 : 0.45) * self.tempo) { [weak self] in self?.spinOnce() }
            }
        }
    }

    // --- side features -----------------------------------------------------

    private func showGamble() {
        gamble.isHidden = false
        gamble.pulse(1.06, duration: 0.5)
        UIView.animate(withDuration: 0.2) { self.layout() }
    }

    private func hideGamble() {
        guard !gamble.isHidden else { return }
        gamble.stopPulse()
        gamble.isHidden = true
        layout()
        _ = Croupier.shared.send(Call.gambleEnd)
    }

    private func openGamble() {
        guard !busy, let pot = currentWin() else { return }
        gamble.stopPulse()
        gamble.isHidden = true
        layout()
        busy = true
        GambleDialog(pot: pot) { [weak self] wallet in
            guard let self else { return }
            self.pill.set(wallet.coins, animated: true)
            self.winTicker.set(0)
            self.lastWin = 0
            self.busy = false
            Croupier.shared.persist(force: true)
        }.show(in: view)
    }

    private func currentWin() -> UInt64? {
        lastWin > 0 ? lastWin : nil
    }

    private func openHold(then: (() -> Void)? = nil) {
        busy = true
        let board = HoldBoard()
        holdBoard = board
        view.addSubview(board)
        board.place(over: reels.frame, header: plaque.frame)
        board.start { [weak self] paid, wallet in
            guard let self else { return }
            self.holdBoard = nil
            self.pill.set(wallet.coins, animated: true)
            self.winTicker.set(paid, over: 0.6)
            self.busy = false
            Croupier.shared.persist(force: true)
            then?()
        }
    }

    func loadShowcase(_ mode: Int) {
        view.layoutIfNeeded()
        switch mode {
        case 1:
            let grid = [
                1, 0, 3, 5,
                4, 0, 1, 6,
                2, 0, 1, 7,
                5, 0, 2, 4,
                3, 1, 6, 2,
            ]
            reels.show(grid)
            reels.mark(0b0010_0010_0010_0010_0010)
            reels.drawLine([1, 1, 1, 1, 1])
            reels.drawLine([0, 1, 2, 1, 0])
            winTicker.set(24_500)
            showGamble()
            showStatus(Lingo.put(Ph.slotLineWin, String(1), Lingo.money(24_500)))
            after(0.15) { [weak self] in
                guard let self else { return }
                Shout.show(Lingo.line(Ph.shoutFive), look: .gold, in: self.view, at: self.reels.center, size: 52, hold: 12)
            }
        case 2:
            let board = HoldBoard()
            holdBoard = board
            view.addSubview(board)
            board.place(over: reels.frame, header: plaque.frame)
            board.startShowcase()
            after(0.15) { [weak self] in
                guard let self else { return }
                Shout.show(Lingo.line(Ph.shoutHold), look: .royal, in: self.view, at: self.reels.center, size: 50, hold: 12)
            }
        case 3:
            let grid = [
                22, 17, 18, 20,
                22, 16, 19, 21,
                22, 16, 22, 18,
                20, 16, 22, 19,
                23, 22, 17, 21,
            ]
            reels.show(grid)
            winTicker.set(128_000)
            after(0.1) { [weak self] in
                guard let self else { return }
                BigWin(tier: 4, amount: 128_000, bet: 1_000).show(in: self.view) {}
            }
        case 4:
            after(0.1) { [weak self] in
                guard let self else { return }
                AutoSpinDialog { _ in }.show(in: self.view)
            }
        default:
            break
        }
    }
}

/// Payline shapes, mirrored from the core's table for drawing only.
enum PaylineMap {
    static var rows: [[Int]] = []

    static func learn() {
        guard rows.isEmpty else { return }
        rows = PaytableFrame.fetch(0).lines
    }
}

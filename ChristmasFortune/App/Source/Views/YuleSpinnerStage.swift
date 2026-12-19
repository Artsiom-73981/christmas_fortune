import UIKit

@objc(YuleFestiveSpinnerController)
final class FestiveSpinnerPane: Screen {
    private let machine: Int
    private var hub = Hub()
    private var paytable: PaytableFrame

    private let homeBtn = FrostArtControl(TextVault.image(Prop.artHome))
    private let badge = PolarCrestBadge()
    private let hallTitleLabel = Ink.goldLabel(String(), 17)
    private let coins = GlacierCoinBar()
    private let soundBtn = FrostArtControl(TextVault.image(Prop.artSoundOn))
    private let infoBtn = SolsticePillControl(TextVault.line(Ph.glyphInfo), size: 15, tint: Palette.plum)

    // Frost Charge Meter & Tactical Pod
    private let frostPod = Card(tint: Palette.plum, border: Palette.frost, radius: 14)
    private let frostTitleLabel = Ink.make(String(), 12, Palette.cream, weight: .black, align: .left)
    private let frostBonusHint = Ink.make(TextVault.line(Ph.slotFrostReady), 11, Palette.gold, weight: .bold, align: .right)
    private let frostBar = GlacierGaugeBar(colors: [Palette.frost, Palette.green, Palette.gold])

    private let volBtn = SolsticePillControl(String(), size: 11, tint: Palette.plum)
    private let practiceBtn = SolsticePillControl(TextVault.line(Ph.slotPracticeToggle), size: 11, tint: Palette.plum)
    private let challengePod = Card(tint: Palette.wine, border: Palette.gold, radius: 10)
    private let challengeLabel = Ink.make(String(), 10, Palette.gold, weight: .heavy)
    private let challengeBar = GlacierGaugeBar()

    private let freeBanner = Card(tint: Palette.wine, border: Palette.green, radius: 12)
    private let freeBannerLabel = Ink.goldLabel(String(), 15, color: Palette.green)
    private let multPill = Card(tint: Palette.ruby, border: Palette.gold, radius: 12)
    private let multLabel = Ink.goldLabel(String(), 15)

    private let matrix = CascadeGridView()
    private let winBanner = Card(tint: Palette.plum, border: Palette.frost, radius: 14)
    private let winCaption = Ink.make(TextVault.line(Ph.slotTapSpin), 13, Palette.cream, weight: .bold)
    private let winAmount = Ink.goldLabel(String(), 22)
    private lazy var winTicker = Ticker { [weak self] v in
        self?.winAmount.attributedText = Ink.goldText(TextVault.money(v), 22)
    }

    private let minusBtn = FrostArtControl(TextVault.image(Prop.artMinus))
    private let plusBtn = FrostArtControl(TextVault.image(Prop.artPlus))
    private let betValue = Ink.goldLabel(String(), 17)
    private let spinBtn = FrostArtControl(TextVault.image(Prop.artSpin))
    private let turboBtn = SolsticePillControl(TextVault.line(Ph.slotTurbo), size: 12, tint: Palette.plum)
    private let autoBtn = SolsticePillControl(TextVault.line(Ph.slotAuto), size: 12, tint: Palette.plum)
    private let gambleBtn = SolsticePillControl(TextVault.line(Ph.slotGamble), size: 13, tint: Palette.green)

    private var busy = false
    private let autoEngine = YuleAutoPlanner()
    private var lastGambleAllowed = false
    private var spinToken = 0

    init(machine: Int) {
        self.machine = machine
        paytable = PaytableFrame.fetch(machine)
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { nil }

    override func viewDidLoad() {
        super.viewDidLoad()

        let bg = UIImageView(image: TextVault.image(Prop.artSlotBg))
        bg.contentMode = .scaleAspectFill
        bg.clipsToBounds = true
        bg.cover(view)
        let shade = UIView()
        shade.backgroundColor = Palette.night.withAlphaComponent(0.32)
        shade.cover(view)

        let topBar = buildTopBar()
        let frostSection = buildFrostSection()
        let modeStrip = buildModeStrip()
        let stageFrame = buildStageFrame()
        let winPod = buildWinPod()
        let deck = buildControlDeck()

        for v in [topBar, frostSection, modeStrip, freeBanner, stageFrame, winPod, deck] as [UIView] {
            v.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview(v)
        }

        freeBannerLabel.cover(freeBanner, margin: 6)
        freeBanner.isHidden = true

        let g = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            topBar.topAnchor.constraint(equalTo: g.topAnchor, constant: 2),
            topBar.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 10),
            topBar.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -10),
            topBar.heightAnchor.constraint(equalToConstant: 46),

            frostSection.topAnchor.constraint(equalTo: topBar.bottomAnchor, constant: 4),
            frostSection.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 12),
            frostSection.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -12),
            frostSection.heightAnchor.constraint(equalToConstant: 44),

            modeStrip.topAnchor.constraint(equalTo: frostSection.bottomAnchor, constant: 4),
            modeStrip.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 12),
            modeStrip.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -12),
            modeStrip.heightAnchor.constraint(equalToConstant: 30),

            freeBanner.topAnchor.constraint(equalTo: modeStrip.bottomAnchor, constant: 3),
            freeBanner.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            freeBanner.widthAnchor.constraint(equalTo: view.widthAnchor, multiplier: 0.88),
            freeBanner.heightAnchor.constraint(equalToConstant: 28),

            deck.bottomAnchor.constraint(equalTo: g.bottomAnchor, constant: -4),
            deck.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 10),
            deck.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -10),
            deck.heightAnchor.constraint(equalToConstant: 96),

            winPod.bottomAnchor.constraint(equalTo: deck.topAnchor, constant: -6),
            winPod.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            winPod.widthAnchor.constraint(equalTo: view.widthAnchor, multiplier: 0.92),
            winPod.heightAnchor.constraint(equalToConstant: 48),

            stageFrame.topAnchor.constraint(equalTo: modeStrip.bottomAnchor, constant: 6),
            stageFrame.bottomAnchor.constraint(equalTo: winPod.topAnchor, constant: -6),
            stageFrame.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            stageFrame.widthAnchor.constraint(equalTo: view.widthAnchor, multiplier: 0.95),
            stageFrame.widthAnchor.constraint(lessThanOrEqualToConstant: 440),
        ])

        reloadHub(animated: false)
        checkPendingFeatures()
    }

    private func buildTopBar() -> UIView {
        let bar = UIView()
        let titles: [UInt16] = [Ph.mach0Title, Ph.mach1Title, Ph.mach2Title]
        hallTitleLabel.attributedText = Ink.goldText(TextVault.line(titles[min(2, max(0, machine))]), 15)

        homeBtn.onTap = { [weak self] in
            self?.autoEngine.stop()
            StageNavigator.shared.pop()
        }
        soundBtn.onTap = { [weak self] in
            guard let self else { return }
            let on = !self.hub.has(Pref.sound)
            _ = Bank.toggle(Pref.sound, on)
            self.hub = Bank.toggle(Pref.music, on)
            self.reloadHub(animated: false)
        }
        infoBtn.onTap = { [weak self] in
            guard let self else { return }
            YuleGuideModal(machine: self.machine, frame: self.paytable).present(in: self.view)
        }

        for v in [homeBtn, badge, coins, infoBtn, soundBtn] as [UIView] {
            v.translatesAutoresizingMaskIntoConstraints = false
            bar.addSubview(v)
        }
        NSLayoutConstraint.activate([
            homeBtn.leadingAnchor.constraint(equalTo: bar.leadingAnchor),
            homeBtn.centerYAnchor.constraint(equalTo: bar.centerYAnchor),
            homeBtn.widthAnchor.constraint(equalToConstant: 42),
            homeBtn.heightAnchor.constraint(equalToConstant: 42),

            badge.leadingAnchor.constraint(equalTo: homeBtn.trailingAnchor, constant: 4),
            badge.centerYAnchor.constraint(equalTo: bar.centerYAnchor),
            badge.widthAnchor.constraint(equalToConstant: 108),
            badge.heightAnchor.constraint(equalToConstant: 38),

            soundBtn.trailingAnchor.constraint(equalTo: bar.trailingAnchor),
            soundBtn.centerYAnchor.constraint(equalTo: bar.centerYAnchor),
            soundBtn.widthAnchor.constraint(equalToConstant: 38),
            soundBtn.heightAnchor.constraint(equalToConstant: 38),

            infoBtn.trailingAnchor.constraint(equalTo: soundBtn.leadingAnchor, constant: -4),
            infoBtn.centerYAnchor.constraint(equalTo: bar.centerYAnchor),
            infoBtn.widthAnchor.constraint(equalToConstant: 36),
            infoBtn.heightAnchor.constraint(equalToConstant: 34),

            coins.trailingAnchor.constraint(equalTo: infoBtn.leadingAnchor, constant: -6),
            coins.centerYAnchor.constraint(equalTo: bar.centerYAnchor),
            coins.widthAnchor.constraint(equalToConstant: 132),
            coins.heightAnchor.constraint(equalToConstant: 38),
        ])
        return bar
    }

    private func buildFrostSection() -> UIView {
        frostBar.sized(nil, 11)
        let headerRow = UIStackView(arrangedSubviews: [frostTitleLabel, frostBonusHint])
        headerRow.axis = .horizontal
        headerRow.alignment = .center

        let col = UIStackView(arrangedSubviews: [headerRow, frostBar])
        col.axis = .vertical
        col.spacing = 4
        col.cover(frostPod, margin: 7)
        return frostPod
    }

    private func buildModeStrip() -> UIView {
        let bar = UIStackView()
        bar.axis = .horizontal
        bar.spacing = 6
        bar.distribution = .fillEqually

        volBtn.onTap = { [weak self] in
            guard let self, !self.busy else { return }
            let next = (self.hub.volatility + 1) % 4
            self.hub = Bank.setVolatility(next)
            self.reloadHub(animated: false)
        }
        practiceBtn.onTap = { [weak self] in
            guard let self, !self.busy else { return }
            let next = !self.hub.has(Pref.practice)
            self.hub = Bank.toggle(Pref.practice, next)
            self.reloadHub(animated: false)
        }

        challengeBar.sized(nil, 6)
        let chCol = UIStackView(arrangedSubviews: [challengeLabel, challengeBar])
        chCol.axis = .vertical
        chCol.spacing = 2
        chCol.cover(challengePod, margin: 4)
        let tap = UITapGestureRecognizer(target: self, action: #selector(onChallengePodTap))
        challengePod.addGestureRecognizer(tap)

        bar.addArrangedSubview(volBtn)
        bar.addArrangedSubview(practiceBtn)
        bar.addArrangedSubview(challengePod)
        return bar
    }

    @objc private func onChallengePodTap() {
        guard !busy else { return }
        autoEngine.stop()
        StageNavigator.shared.push(NorthPoleCupPane(tab: 1))
    }

    private func buildStageFrame() -> UIView {
        let holder = UIView()
        let frameArt = UIImageView(image: TextVault.image(Prop.artFrame))
        frameArt.contentMode = .scaleToFill
        frameArt.cover(holder)

        matrix.translatesAutoresizingMaskIntoConstraints = false
        holder.addSubview(matrix)
        NSLayoutConstraint.activate([
            matrix.topAnchor.constraint(equalTo: holder.topAnchor, constant: 18),
            holder.bottomAnchor.constraint(equalTo: matrix.bottomAnchor, constant: 18),
            matrix.leadingAnchor.constraint(equalTo: holder.leadingAnchor, constant: 18),
            holder.trailingAnchor.constraint(equalTo: matrix.trailingAnchor, constant: 18),
        ])

        let tapReels = UITapGestureRecognizer(target: self, action: #selector(onReelTouchDown))
        holder.addGestureRecognizer(tapReels)

        multLabel.cover(multPill, margin: 6)
        multPill.isHidden = true
        multPill.translatesAutoresizingMaskIntoConstraints = false
        holder.addSubview(multPill)
        NSLayoutConstraint.activate([
            multPill.topAnchor.constraint(equalTo: holder.topAnchor, constant: 6),
            multPill.trailingAnchor.constraint(equalTo: holder.trailingAnchor, constant: -10),
        ])

        return holder
    }

    @objc private func onReelTouchDown() {
        if busy {
            matrix.slamStop()
        }
    }

    private func buildWinPod() -> UIView {
        gambleBtn.isHidden = true
        gambleBtn.sized(84, 34)
        gambleBtn.onTap = { [weak self] in self?.openGamble() }

        let textCol = UIStackView(arrangedSubviews: [winCaption, winAmount])
        textCol.axis = .vertical
        textCol.spacing = 0

        let row = UIStackView(arrangedSubviews: [textCol, gambleBtn])
        row.axis = .horizontal
        row.spacing = 8
        row.alignment = .center
        row.cover(winBanner, margin: 6)
        return winBanner
    }

    private func buildControlDeck() -> UIView {
        let deck = Card(tint: Palette.ink, border: Palette.frost, radius: 20)

        let betCard = Card(tint: Palette.plum, border: Palette.gold, radius: 14).sized(136, 56)
        minusBtn.sized(34, 34)
        plusBtn.sized(34, 34)
        minusBtn.onTap = { [weak self] in self?.stepBet(-1) }
        plusBtn.onTap = { [weak self] in self?.stepBet(1) }

        let betStack = UIStackView(arrangedSubviews: [
            Ink.make(TextVault.line(Ph.slotBet), 10, Palette.mist, weight: .heavy),
            betValue,
        ])
        betStack.axis = .vertical
        betStack.alignment = .center
        let betRow = UIStackView(arrangedSubviews: [minusBtn, betStack, plusBtn])
        betRow.axis = .horizontal
        betRow.alignment = .center
        betRow.distribution = .equalSpacing
        betRow.cover(betCard, margin: 6)

        spinBtn.cue = nil
        spinBtn.sized(86, 86)
        spinBtn.onTap = { [weak self] in self?.spinPressed() }

        turboBtn.sized(92, 36)
        autoBtn.sized(92, 36)
        turboBtn.onTap = { [weak self] in
            guard let self else { return }
            let next = !self.hub.has(Pref.turbo)
            self.hub = Bank.toggle(Pref.turbo, next)
            self.reloadHub(animated: false)
        }
        autoBtn.onTap = { [weak self] in self?.toggleAuto() }

        let rightStack = UIStackView(arrangedSubviews: [turboBtn, autoBtn])
        rightStack.axis = .vertical
        rightStack.spacing = 6

        for v in [betCard, spinBtn, rightStack] as [UIView] {
            v.translatesAutoresizingMaskIntoConstraints = false
            deck.addSubview(v)
        }
        NSLayoutConstraint.activate([
            betCard.leadingAnchor.constraint(equalTo: deck.leadingAnchor, constant: 10),
            betCard.centerYAnchor.constraint(equalTo: deck.centerYAnchor),
            spinBtn.centerXAnchor.constraint(equalTo: deck.centerXAnchor, constant: 8),
            spinBtn.centerYAnchor.constraint(equalTo: deck.centerYAnchor),
            rightStack.trailingAnchor.constraint(equalTo: deck.trailingAnchor, constant: -10),
            rightStack.centerYAnchor.constraint(equalTo: deck.centerYAnchor),
        ])
        return deck
    }

    private func reloadHub(animated: Bool) {
        hub = Bank.hub()
        Audio.shared.follow(hub.switches)
        badge.set(hub.wallet, animated: animated)
        coins.set(hub.wallet.coins, animated: animated)
        betValue.attributedText = Ink.goldText(TextVault.compact(hub.bet), 16)
        soundBtn.art.image = TextVault.image(hub.has(Pref.sound) ? Prop.artSoundOn : Prop.artSoundOff)
        turboBtn.tint(hub.has(Pref.turbo) ? Palette.green : Palette.plum)

        let volNames: [UInt16] = [Ph.slotVolLow, Ph.slotVolMed, Ph.slotVolHigh, Ph.slotVolExtreme]
        let vIdx = min(volNames.count - 1, max(0, hub.volatility))
        volBtn.retitle(TextVault.put(Ph.slotVolPrefix, TextVault.line(volNames[vIdx])), size: 11, color: Palette.gold)

        let practiceOn = hub.has(Pref.practice)
        practiceBtn.retitle(
            practiceOn ? TextVault.line(Ph.slotPracticeBadge) : TextVault.line(Ph.slotPracticeToggle),
            size: 11, color: practiceOn ? Palette.green : Palette.gold
        )
        practiceBtn.tint(practiceOn ? Palette.green : Palette.plum)

        updateFrostGauge(charge: hub.frostCharge, animated: animated)

        var cr = SleighBridge.shared.send(Call.challengeView)
        let cf = ChallengesFrame(&cr)
        if cf.done, !cf.claimed {
            challengeLabel.text = TextVault.line(Ph.challengeClaimBtn)
            challengeBar.set(1.0, animated: animated)
        } else if cf.activeIndex < 4 {
            challengeLabel.text = TextVault.timer(cf.secs)
            challengeBar.set(Float(Double(cf.progress) / Double(max(1, cf.target))), animated: animated)
        } else {
            challengeLabel.text = TextVault.line(Ph.lobbyChallenge)
            challengeBar.set(0, animated: false)
        }

        if hub.freeLeft > 0 {
            freeBanner.isHidden = false
            freeBannerLabel.attributedText = Ink.goldText(
                TextVault.put(Ph.slotFreeLeft, String(hub.freeLeft)), 15, color: Palette.green
            )
        } else {
            freeBanner.isHidden = true
        }
    }

    private func updateFrostGauge(charge: Int, animated: Bool) {
        let clamped = max(0, min(100, charge))
        frostTitleLabel.text = TextVault.put(Ph.slotFrostLabel, String(clamped))
        frostBonusHint.isHidden = clamped < 80
        frostPod.layer.borderColor = (clamped >= 84 ? Palette.green : Palette.frost).cgColor
        frostBar.set(Float(clamped) / 100.0, animated: animated)
    }

    private func stepBet(_ delta: Int) {
        guard !busy, hub.freeLeft == 0 else { return }
        let target = max(0, min(hub.maxSeat, hub.betSeat + delta))
        var r = SleighBridge.shared.send(Call.setBet, Chit.one(UInt8(target)))
        _ = r.small()
        _ = r.u64()
        _ = Wallet(&r)
        SleighBridge.shared.persist()
        paytable = PaytableFrame.fetch(machine)
        reloadHub(animated: false)
    }

    private func toggleAuto() {
        if autoEngine.isRunning {
            autoEngine.stop()
            updateAutoButton()
            return
        }
        guard !busy else { return }
        let sheet = YuleAutoModal { [weak self] config in
            guard let self else { return }
            self.autoEngine.start(config, currentCoins: self.hub.wallet.coins)
            self.updateAutoButton()
            self.spinPressed()
        }
        sheet.present(in: view)
    }

    private func updateAutoButton() {
        if autoEngine.isRunning {
            autoBtn.retitle(TextVault.put(Ph.autoBtnStopFmt, String(autoEngine.remaining)), size: 12, color: Palette.cream)
            autoBtn.tint(Palette.amber)
        } else {
            autoBtn.retitle(TextVault.line(Ph.slotAuto), size: 12, color: Palette.gold)
            autoBtn.tint(Palette.plum)
        }
    }

    private func checkPendingFeatures() {
        if hub.holdActive {
            openHoldSheet(initial: nil)
        } else if hub.pickActive, hub.pickSource == 0 {
            openPickSheet()
        }
    }

    private func spinPressed() {
        guard !busy else {
            matrix.slamStop()
            return
        }
        gambleBtn.isHidden = true
        lastGambleAllowed = false
        multPill.isHidden = true

        var r = SleighBridge.shared.send(Call.spin, Chit.one(UInt8(machine)))
        let result = SpinFrame(&r)
        SleighBridge.shared.persist()

        guard result.ok else {
            autoEngine.stop()
            updateAutoButton()
            switch result.refusal {
            case Refusal.coins:
                Ribbon.show(TextVault.line(Ph.errLowCoins), in: view, warn: true)
                reloadHub(animated: true)
            case Refusal.locked:
                Ribbon.show(TextVault.put(Ph.machLock, String(paytable.unlock)), in: view, warn: true)
            case Refusal.busy:
                reloadHub(animated: false)
                checkPendingFeatures()
            default:
                break
            }
            return
        }

        busy = true
        spinToken &+= 1
        let myToken = spinToken
        winTicker.set(0)
        winAmount.attributedText = nil
        winCaption.text = TextVault.line(Ph.slotTapStop)
        Audio.shared.play(.spin)

        let turbo = hub.has(Pref.turbo)
        let firstGrid = result.steps.first?.grid ?? Array(repeating: 0, count: Matrix.cells)

        matrix.spin(to: firstGrid, turbo: turbo) { [weak self] in
            guard let self, self.spinToken == myToken else { return }
            self.playSteps(result: result, stepIndex: 0, runningWin: 0, turbo: turbo, token: myToken)
        }
    }

    private func playSteps(result: SpinFrame, stepIndex: Int, runningWin: UInt64, turbo: Bool, token: Int) {
        guard spinToken == token else { return }
        guard stepIndex < result.steps.count else {
            finishSpin(result: result)
            return
        }
        let step = result.steps[stepIndex]
        if step.mult > 1 {
            multPill.isHidden = false
            multLabel.attributedText = Ink.goldText(TextVault.mult(step.mult), 15)
            multPill.pop(0.6)
        }

        if step.cleared != 0 {
            let newRunning = runningWin + step.pay
            Audio.shared.play(.win)
            Audio.shared.buzz()
            winCaption.text = step.mult > 1
                ? TextVault.put(Ph.slotCascadeMult, String(step.mult))
                : TextVault.line(Ph.slotWin)
            winTicker.set(newRunning, over: turbo ? 0.2 : 0.45)

            let nextIndex = stepIndex + 1
            if nextIndex < result.steps.count {
                let nextGrid = result.steps[nextIndex].grid
                matrix.highlightAndCascade(cleared: step.cleared, wins: step.wins, nextGrid: nextGrid, turbo: turbo) { [weak self] in
                    self?.playSteps(result: result, stepIndex: nextIndex, runningWin: newRunning, turbo: turbo, token: token)
                }
            } else {
                matrix.flashMask(step.cleared)
                after(turbo ? 0.25 : 0.45) { [weak self] in
                    self?.finishSpin(result: result)
                }
            }
        } else {
            finishSpin(result: result)
        }
    }

    private func finishSpin(result: SpinFrame) {
        if result.scatterMask != 0 {
            matrix.flashMask(result.scatterMask)
        }
        if result.gemMask != 0 {
            matrix.flashMask(result.gemMask)
        }

        updateFrostGauge(charge: result.frostCharge, animated: true)

        if result.blizzardMult > 1 || result.blizzardBonus > 0 {
            Audio.shared.play(.bonus)
            Audio.shared.celebrate()
            Shout.show(
                TextVault.put(Ph.shoutHuge, String(result.blizzardMult)),
                look: .fire, in: view, size: 42
            )
            Ribbon.show(
                TextVault.put(Ph.slotBlizzardWin, String(result.blizzardMult), TextVault.money(result.blizzardBonus)),
                in: view
            )
        }

        if result.total > 0 {
            winCaption.text = result.practice ? TextVault.line(Ph.slotPracticeBadge) : TextVault.line(Ph.slotTotalWin)
            winTicker.set(result.total, over: 0.5)
            celebrateTier(result.tier, total: result.total)
        } else {
            winCaption.text = result.practice ? TextVault.line(Ph.slotPracticeBadge) : TextVault.line(Ph.slotNoWin)
            winAmount.attributedText = nil
        }

        lastGambleAllowed = result.gambleOK
        gambleBtn.isHidden = !result.gambleOK

        reloadHub(animated: true)

        if result.challengeDone {
            Ribbon.show(TextVault.line(Ph.challengeDoneBanner), in: view)
        }

        if result.levelUps > 0 {
            Audio.shared.play(.big)
            Audio.shared.celebrate()
            Shout.show(TextVault.put(Ph.lvlUpSub, String(result.wallet.level)), look: .rainbow, in: view, size: 38)
        }

        if result.feature == Feature.free {
            Audio.shared.play(.bonus)
            Dialog.message(
                TextVault.line(Ph.freeBanner),
                TextVault.put(Ph.freeIntroSub, String(result.freeAward)),
                art: TextVault.reel(9), in: view, button: TextVault.line(Ph.freeStartBtn)
            ) { [weak self] in
                self?.completeTurn(result: result)
            }
            return
        }

        if result.freeOver, result.freeTotal > 0 {
            Dialog.message(
                TextVault.line(Ph.freeCompleteTitle),
                TextVault.put(Ph.freeCompleteSub, TextVault.money(result.freeWin), String(result.freeTotal)),
                art: TextVault.icon(Icon.crown), in: view, button: TextVault.line(Ph.freeCollectBtn)
            ) { [weak self] in
                self?.completeTurn(result: result)
            }
            return
        }

        if result.feature == Feature.hold {
            Audio.shared.play(.bonus)
            var hr = SleighBridge.shared.send(Call.holdView)
            let hf = HoldFrame(&hr)
            openHoldSheet(initial: hf)
            busy = false
            return
        }

        if result.feature == Feature.pick {
            Audio.shared.play(.bonus)
            openPickSheet()
            busy = false
            return
        }

        completeTurn(result: result)
    }

    private func completeTurn(result: SpinFrame) {
        busy = false
        let keepGoing = autoEngine.advance(after: result, currentCoins: hub.wallet.coins)
        updateAutoButton()
        if keepGoing || hub.freeLeft > 0 {
            after(hub.has(Pref.turbo) ? 0.28 : 0.55) { [weak self] in
                guard let self, !self.busy else { return }
                if self.autoEngine.isRunning || self.hub.freeLeft > 0 {
                    self.spinPressed()
                }
            }
        }
    }

    private func celebrateTier(_ tier: Int, total: UInt64) {
        switch tier {
        case 4:
            Audio.shared.play(.big)
            Audio.shared.celebrate()
            Shout.show(TextVault.line(Ph.shoutUltra), look: .rainbow, in: view, size: 46)
        case 3:
            Audio.shared.play(.big)
            Audio.shared.celebrate()
            Shout.show(TextVault.line(Ph.shoutMega), look: .royal, in: view, size: 44)
        case 2:
            Audio.shared.play(.big)
            Audio.shared.celebrate()
            Shout.show(TextVault.line(Ph.shoutBig), look: .fire, in: view, size: 42)
        case 1:
            Audio.shared.play(.win)
            Shout.show(TextVault.put(Ph.fmtPlus, TextVault.compact(total)), look: .gold, in: view, size: 36)
        default:
            Audio.shared.play(.coin, volume: 0.7)
        }
    }

    private func openGamble() {
        guard lastGambleAllowed, !busy else { return }
        gambleBtn.isHidden = true
        let sheet = YuleDoubleModal(initialPot: winTicker.shown) { [weak self] in
            self?.reloadHub(animated: true)
        }
        sheet.present(in: view)
    }

    private func openHoldSheet(initial: HoldFrame?) {
        autoEngine.stop()
        updateAutoButton()
        let sheet = YuleHoldModal(initial: initial) { [weak self] in
            self?.reloadHub(animated: true)
        }
        sheet.present(in: view)
    }

    private func openPickSheet() {
        autoEngine.stop()
        updateAutoButton()
        let sheet = WorkshopVaultModal { [weak self] in
            self?.reloadHub(animated: true)
        }
        sheet.present(in: view)
    }
}

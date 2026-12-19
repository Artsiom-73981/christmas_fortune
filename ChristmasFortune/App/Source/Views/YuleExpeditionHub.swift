import UIKit

@objc(YuleExpeditionHubController)
final class ExpeditionHubPane: Screen {
    private let badge = PolarCrestBadge()
    private let frostBadge = Ink.make(String(), 11, Palette.cream, weight: .heavy)
    private let frostBar = GlacierGaugeBar(colors: [Palette.frost, Palette.green, Palette.gold])
    private let coins = GlacierCoinBar()
    private let refill = SolsticePillControl(TextVault.line(Ph.lobbyRefillBtn), size: 12, tint: Palette.green)

    private let mainScroll = UIScrollView()
    private let expeditionStack = UIStackView()
    private let workshopStack = UIStackView()

    private var hallShowcases: [HallShowcaseCard] = []
    private var stageNodes: [PolarCheckpointTile] = []
    private var workshopCards: [WorkshopStationCard] = []
    private var dockButtons: [DockTabButton] = []

    private let trailProgressLabel = Ink.make(String(), 12, Palette.gold, weight: .bold)
    private let practiceChip = SolsticePillControl(String(), size: 12, tint: Palette.plum)
    private let volChip = SolsticePillControl(String(), size: 12, tint: Palette.wine)

    private var hub = Hub()
    private var road = RoadFrame(&emptyReceipt)
    private var activeTab = 0
    private var clock: Timer?

    private static var emptyReceipt = Receipt([])

    override func viewDidLoad() {
        super.viewDidLoad()
        SnowfallBackdropView(dim: 0.34).cover(view)

        let topBar = buildTopBar()
        let dockBar = buildDockBar()

        mainScroll.showsVerticalScrollIndicator = false
        for v in [topBar, mainScroll, dockBar] as [UIView] {
            v.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview(v)
        }

        let g = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            topBar.topAnchor.constraint(equalTo: g.topAnchor, constant: 4),
            topBar.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 12),
            topBar.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -12),
            topBar.heightAnchor.constraint(equalToConstant: 50),

            dockBar.bottomAnchor.constraint(equalTo: g.bottomAnchor, constant: -4),
            dockBar.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 12),
            dockBar.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -12),
            dockBar.heightAnchor.constraint(equalToConstant: 62),

            mainScroll.topAnchor.constraint(equalTo: topBar.bottomAnchor, constant: 6),
            mainScroll.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            mainScroll.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            mainScroll.bottomAnchor.constraint(equalTo: dockBar.topAnchor, constant: -6),
        ])

        buildExpeditionContent()
        buildWorkshopContent()
        selectMainTab(0)
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        selectMainTab(activeTab)
        reload()
        clock?.invalidate()
        clock = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            self?.tickTimers()
        }
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        clock?.invalidate()
        clock = nil
    }

    private func buildTopBar() -> UIView {
        let bar = UIView()

        let frostPod = Card(tint: Palette.plum, border: Palette.frost, radius: 13).sized(104, 40)
        frostBadge.text = TextVault.put(Ph.slotFrostLabel, String(20))
        frostBar.sized(nil, 8)
        let fCol = UIStackView(arrangedSubviews: [frostBadge, frostBar])
        fCol.axis = .vertical
        fCol.spacing = 3
        fCol.cover(frostPod, margin: 6)

        refill.isHidden = true
        refill.onTap = { [weak self] in self?.claimRefill() }

        for piece in [badge, frostPod, coins, refill] as [UIView] {
            piece.translatesAutoresizingMaskIntoConstraints = false
            bar.addSubview(piece)
        }
        NSLayoutConstraint.activate([
            badge.leadingAnchor.constraint(equalTo: bar.leadingAnchor),
            badge.centerYAnchor.constraint(equalTo: bar.centerYAnchor),
            badge.widthAnchor.constraint(equalToConstant: 126),
            badge.heightAnchor.constraint(equalToConstant: 42),

            frostPod.centerXAnchor.constraint(equalTo: bar.centerXAnchor, constant: -6),
            frostPod.centerYAnchor.constraint(equalTo: bar.centerYAnchor),

            coins.trailingAnchor.constraint(equalTo: bar.trailingAnchor),
            coins.centerYAnchor.constraint(equalTo: bar.centerYAnchor),
            coins.widthAnchor.constraint(equalToConstant: 138),
            coins.heightAnchor.constraint(equalToConstant: 40),

            refill.trailingAnchor.constraint(equalTo: coins.leadingAnchor, constant: -4),
            refill.centerYAnchor.constraint(equalTo: bar.centerYAnchor),
            refill.widthAnchor.constraint(equalToConstant: 64),
            refill.heightAnchor.constraint(equalToConstant: 32),
        ])
        return bar
    }

    private func buildDockBar() -> UIView {
        let dock = Card(tint: Palette.ink, border: Palette.frost, radius: 20)
        let specs: [(Int, UInt16)] = [
            (Icon.flag, Ph.navMap),
            (Icon.chest, Ph.navWorkshop),
            (Icon.cup, Ph.navArena),
            (Icon.medal, Ph.navTrophies),
            (Icon.crown, Ph.navSettings),
        ]
        let row = UIStackView()
        row.axis = .horizontal
        row.distribution = .fillEqually
        row.spacing = 6
        for (idx, spec) in specs.enumerated() {
            let btn = DockTabButton(icon: TextVault.icon(spec.0), title: TextVault.line(spec.1))
            btn.onTap = { [weak self] in self?.handleDockTap(idx) }
            dockButtons.append(btn)
            row.addArrangedSubview(btn)
        }
        row.cover(dock, margin: 6)
        return dock
    }

    private func handleDockTap(_ idx: Int) {
        switch idx {
        case 0, 1:
            selectMainTab(idx)
        case 2:
            StageNavigator.shared.push(NorthPoleCupPane(tab: 0))
        case 3:
            StageNavigator.shared.push(HallOfFamePane(tab: 0))
        default:
            StageNavigator.shared.push(WorkshopPrefsPane())
        }
    }

    func selectMainTab(_ idx: Int) {
        activeTab = idx == 1 ? 1 : 0
        expeditionStack.isHidden = activeTab != 0
        workshopStack.isHidden = activeTab != 1
        for (i, btn) in dockButtons.enumerated() {
            btn.setSelected(i == activeTab)
        }
    }

    private func buildExpeditionContent() {
        let wrapper = UIStackView(arrangedSubviews: [expeditionStack, workshopStack])
        wrapper.axis = .vertical
        wrapper.spacing = 12
        wrapper.translatesAutoresizingMaskIntoConstraints = false
        mainScroll.addSubview(wrapper)
        NSLayoutConstraint.activate([
            wrapper.topAnchor.constraint(equalTo: mainScroll.topAnchor, constant: 4),
            wrapper.bottomAnchor.constraint(equalTo: mainScroll.bottomAnchor, constant: -14),
            wrapper.centerXAnchor.constraint(equalTo: mainScroll.centerXAnchor),
            wrapper.widthAnchor.constraint(equalTo: mainScroll.widthAnchor, constant: -24),
            wrapper.widthAnchor.constraint(lessThanOrEqualToConstant: 460),
        ])

        expeditionStack.axis = .vertical
        expeditionStack.spacing = 12

        // Quick Mode & Volatility Ribbon
        let modeStrip = UIStackView(arrangedSubviews: [practiceChip, volChip])
        modeStrip.axis = .horizontal
        modeStrip.distribution = .fillEqually
        modeStrip.spacing = 8
        modeStrip.sized(nil, 34)
        practiceChip.onTap = { [weak self] in
            guard let self else { return }
            self.hub = Bank.toggle(Pref.practice, !self.hub.has(Pref.practice))
            self.applyHub(animated: true)
        }
        volChip.onTap = { [weak self] in
            guard let self else { return }
            self.hub = Bank.setVolatility((self.hub.volatility + 1) % 4)
            self.applyHub(animated: true)
        }
        expeditionStack.addArrangedSubview(modeStrip)

        // Section 1: 3 Festive Slot Halls
        let hallsHeader = Ink.goldLabel(TextVault.line(Ph.lobbyChoose), 19)
        expeditionStack.addArrangedSubview(hallsHeader)

        let hallSpecs: [(UInt16, UInt16, UInt16, [Int], UIColor)] = [
            (Ph.mach0Title, Ph.mach0Sub, Ph.mach0Badge, [0, 3, 9, 10], Palette.wine),
            (Ph.mach1Title, Ph.mach1Sub, Ph.mach1Badge, [1, 2, 4, 11], Palette.plum),
            (Ph.mach2Title, Ph.mach2Sub, Ph.mach2Badge, [2, 3, 5, 9], Palette.ruby),
        ]
        for (idx, spec) in hallSpecs.enumerated() {
            let card = HallShowcaseCard(
                title: TextVault.line(spec.0), subtitle: TextVault.line(spec.1),
                badge: TextVault.line(spec.2), symbols: spec.3, tint: spec.4
            )
            card.onTap = { [weak self] in self?.enterMachine(idx) }
            hallShowcases.append(card)
            expeditionStack.addArrangedSubview(card)
        }

        // Section 2: Interactive 10-Stage North Pole Expedition Trail (lvls_buttons 0..9)
        let mapCard = Card(tint: Palette.plum, border: Palette.frost, radius: 18)
        let mapTitleRow = UIStackView()
        mapTitleRow.axis = .horizontal
        mapTitleRow.alignment = .center
        let mapTitle = Ink.goldLabel(TextVault.line(Ph.roadTitle), 18)
        mapTitle.textAlignment = .left
        trailProgressLabel.textAlignment = .right
        mapTitleRow.addArrangedSubview(mapTitle)
        mapTitleRow.addArrangedSubview(trailProgressLabel)

        let mapSub = Ink.make(TextVault.line(Ph.roadSub), 11, Palette.mist, weight: .semibold, lines: 2)

        let gridCol = UIStackView()
        gridCol.axis = .vertical
        gridCol.spacing = 6
        for rowIdx in 0..<2 {
            let row = UIStackView()
            row.axis = .horizontal
            row.distribution = .fillEqually
            row.spacing = 6
            for colIdx in 0..<5 {
                let stageIdx = rowIdx * 5 + colIdx
                let tile = PolarCheckpointTile(stage: stageIdx)
                tile.onTap = { [weak self] in self?.tapPolarStage(stageIdx) }
                stageNodes.append(tile)
                row.addArrangedSubview(tile)
            }
            gridCol.addArrangedSubview(row)
        }

        let mapFullBtn = SolsticePillControl(TextVault.line(Ph.arenaTabRoad), size: 13, tint: Palette.wine).sized(nil, 36)
        mapFullBtn.onTap = { StageNavigator.shared.push(NorthPoleCupPane(tab: 2)) }

        let mapCol = UIStackView(arrangedSubviews: [mapTitleRow, mapSub, gridCol, mapFullBtn])
        mapCol.axis = .vertical
        mapCol.spacing = 8
        mapCol.cover(mapCard, margin: 12)
        expeditionStack.addArrangedSubview(mapCard)
    }

    private func buildWorkshopContent() {
        workshopStack.axis = .vertical
        workshopStack.spacing = 10

        let banner = Card(tint: Palette.wine, border: Palette.gold, radius: 18)
        let bTitle = Ink.goldLabel(TextVault.line(Ph.navWorkshop), 22)
        let bSub = Ink.make(TextVault.line(Ph.appSubtitle), 13, Palette.cream, weight: .semibold, lines: 2)
        let bCol = UIStackView(arrangedSubviews: [bTitle, bSub])
        bCol.axis = .vertical
        bCol.spacing = 4
        bCol.cover(banner, margin: 14)
        workshopStack.addArrangedSubview(banner)

        let items: [(UIImage?, UInt16, UIColor, () -> Void)] = [
            (TextVault.image(Prop.artWheel), Ph.lobbyWheel, Palette.wine, { [weak self] in self?.openWheel() }),
            (TextVault.icon(Icon.crown), Ph.lobbyDaily, Palette.ruby, { [weak self] in self?.openDaily() }),
            (TextVault.icon(Icon.clock), Ph.lobbyHourly, Palette.plum, { [weak self] in self?.claimHourly() }),
            (TextVault.icon(Icon.gem), Ph.lobbyScratch, Palette.frost, { [weak self] in self?.openScratch() }),
            (TextVault.image(Prop.artChestClosed), Ph.lobbyVault, Palette.wine, { [weak self] in self?.openVault() }),
            (TextVault.icon(Icon.cup), Ph.lobbyTourney, Palette.plum, { StageNavigator.shared.push(NorthPoleCupPane(tab: 0)) }),
            (TextVault.icon(Icon.flag), Ph.lobbyChallenge, Palette.ruby, { StageNavigator.shared.push(NorthPoleCupPane(tab: 1)) }),
            (TextVault.icon(Icon.medal), Ph.lobbyTrophies, Palette.wine, { StageNavigator.shared.push(HallOfFamePane(tab: 1)) }),
        ]

        for rowIdx in 0..<4 {
            let row = UIStackView()
            row.axis = .horizontal
            row.distribution = .fillEqually
            row.spacing = 10
            for colIdx in 0..<2 {
                let item = items[rowIdx * 2 + colIdx]
                let station = WorkshopStationCard(icon: item.0, title: TextVault.line(item.1), tint: item.2)
                station.onTap = item.3
                workshopCards.append(station)
                row.addArrangedSubview(station)
            }
            workshopStack.addArrangedSubview(row)
        }
    }

    func reload() {
        hub = Bank.hub()
        var roadReply = SleighBridge.shared.send(Call.roadView)
        road = RoadFrame(&roadReply)
        applyHub(animated: false)
    }

    private func applyHub(animated: Bool) {
        Audio.shared.follow(hub.switches)
        badge.set(hub.wallet, animated: animated)
        coins.set(hub.wallet.coins, animated: animated)
        refill.isHidden = !hub.refillOK

        let charge = max(0, min(100, hub.frostCharge))
        frostBadge.text = charge >= 100
            ? TextVault.line(Ph.slotFrostReady)
            : TextVault.put(Ph.slotFrostLabel, String(charge))
        frostBar.set(Float(charge) / 100.0, animated: animated)

        let practiceOn = hub.has(Pref.practice)
        practiceChip.retitle(
            practiceOn ? TextVault.line(Ph.slotPracticeBadge) : TextVault.line(Ph.slotPracticeToggle),
            size: 12, color: practiceOn ? Palette.green : Palette.cream
        )
        practiceChip.tint(practiceOn ? Palette.wine : Palette.plum)

        let volNames: [UInt16] = [Ph.slotVolLow, Ph.slotVolMed, Ph.slotVolHigh, Ph.slotVolExtreme]
        let vIdx = min(3, max(0, hub.volatility))
        volChip.retitle(TextVault.put(Ph.slotVolPrefix, TextVault.line(volNames[vIdx])), size: 12, color: Palette.gold)

        for (idx, card) in hallShowcases.enumerated() where idx < hub.machines.count {
            let gate = hub.machines[idx]
            var note: String?
            if idx == 0, hub.freeLeft > 0 {
                note = TextVault.put(Ph.slotFreeLeft, String(hub.freeLeft))
            } else if hub.holdActive || hub.pickActive {
                note = TextVault.line(Ph.lobbyReady)
            }
            card.configure(open: gate.open, unlockLevel: gate.unlock, resumeNote: note)
        }

        trailProgressLabel.text = TextVault.put(Ph.roadSpinsCount, TextVault.compact(road.spins))
        for (idx, node) in stageNodes.enumerated() where idx < road.stages.count {
            node.configure(road.stages[idx])
        }

        tickTimers()
    }

    private func tickTimers() {
        if hub.hourlySecs > 0 { hub.hourlySecs -= 1 }
        if hub.wheelSecs > 0 { hub.wheelSecs -= 1 }
        if hub.scratchSecs > 0 { hub.scratchSecs -= 1 }
        if hub.vaultSecs > 0 { hub.vaultSecs -= 1 }
        if hub.dailySecs > 0 { hub.dailySecs -= 1 }
        if hub.tourneySecs > 0 { hub.tourneySecs -= 1 }
        if hub.challengeSecs > 0 { hub.challengeSecs -= 1 }

        guard workshopCards.count >= 8 else { return }
        // 0: Wheel
        workshopCards[0].setStatus(
            hub.wheelSecs == 0 ? TextVault.line(Ph.lobbyReady) : TextVault.timer(hub.wheelSecs),
            ready: hub.wheelSecs == 0
        )
        // 1: Advent Daily
        workshopCards[1].setStatus(
            hub.dailyReady ? TextVault.line(Ph.lobbyReady) : TextVault.timer(hub.dailySecs),
            ready: hub.dailyReady
        )
        // 2: Hourly Sleigh
        workshopCards[2].setStatus(
            hub.hourlySecs == 0 ? TextVault.line(Ph.lobbyReady) : TextVault.timer(hub.hourlySecs),
            ready: hub.hourlySecs == 0
        )
        // 3: Scratch
        workshopCards[3].setStatus(
            hub.scratchSecs == 0 ? TextVault.line(Ph.lobbyReady) : TextVault.timer(hub.scratchSecs),
            ready: hub.scratchSecs == 0
        )
        // 4: Vault
        workshopCards[4].setStatus(
            hub.vaultSecs == 0 ? TextVault.line(Ph.lobbyReady) : TextVault.timer(hub.vaultSecs),
            ready: hub.vaultSecs == 0
        )
        // 5: North Cup
        workshopCards[5].setStatus(
            TextVault.put(Ph.lobbyRankFmt, String(hub.tourneyRank)),
            ready: hub.tourneySecs == 0
        )
        // 6: Blitz
        let chStatus = hub.challengeReady > 0
            ? TextVault.line(Ph.lobbyReady)
            : (hub.challengeActive ? TextVault.timer(hub.challengeSecs) : TextVault.line(Ph.challengeStartBtn))
        workshopCards[6].setStatus(chStatus, ready: hub.challengeReady > 0 || hub.challengeActive)
        // 7: Trophies
        let readyTrophies = hub.achievementsReady + hub.missionsReady
        workshopCards[7].setStatus(
            readyTrophies > 0 ? TextVault.put(Ph.fmtPlus, String(readyTrophies)) : TextVault.line(Ph.trophyTabTrophies),
            ready: readyTrophies > 0
        )
    }

    private func enterMachine(_ idx: Int) {
        guard idx < hub.machines.count else { return }
        let gate = hub.machines[idx]
        guard gate.open else {
            Ribbon.show(TextVault.put(Ph.machLock, String(gate.unlock)), in: view, warn: true)
            return
        }
        StageNavigator.shared.push(FestiveSpinnerPane(machine: idx))
    }

    private func tapPolarStage(_ idx: Int) {
        guard idx < road.stages.count else { return }
        let st = road.stages[idx]
        if st.ready {
            var r = SleighBridge.shared.send(Call.roadClaim, Chit.one(UInt8(idx)))
            let ok = r.bit()
            let prize = r.u64()
            road = RoadFrame(&r)
            SleighBridge.shared.persist()
            if ok {
                Audio.shared.play(.win)
                Audio.shared.celebrate()
                Shout.show(TextVault.put(Ph.fmtPlus, TextVault.compact(prize)), look: .emerald, in: view, size: 36)
            }
            reload()
        } else {
            StageNavigator.shared.push(NorthPoleCupPane(tab: 2))
        }
    }

    private func claimRefill() {
        var r = SleighBridge.shared.send(Call.refill)
        let ok = r.bit()
        let grant = r.u64()
        let w = Wallet(&r)
        SleighBridge.shared.persist()
        if ok {
            hub.wallet = w
            hub.refillOK = false
            applyHub(animated: true)
            Audio.shared.play(.coin)
            Audio.shared.celebrate()
            Dialog.message(
                TextVault.line(Ph.refillTitle),
                TextVault.put(Ph.refillBody, TextVault.money(grant)),
                art: TextVault.icon(Icon.gem), in: view
            )
        }
    }

    private func claimHourly() {
        guard hub.hourlySecs == 0 else {
            Ribbon.show(TextVault.put(Ph.hourlyWait, TextVault.timer(hub.hourlySecs)), in: view, warn: true)
            return
        }
        var r = SleighBridge.shared.send(Call.hourlyClaim)
        let ok = r.bit()
        let grant = r.u64()
        let wait = Int(r.u32())
        let w = Wallet(&r)
        SleighBridge.shared.persist()
        if ok {
            hub.wallet = w
            hub.hourlySecs = wait
            applyHub(animated: true)
            Audio.shared.play(.bonus)
            Audio.shared.celebrate()
            Dialog.message(
                TextVault.line(Ph.hourlyClaimedTitle),
                TextVault.put(Ph.hourlyClaimedBody, TextVault.money(grant)),
                art: TextVault.icon(Icon.clock), in: view
            )
        }
    }

    private func openDaily() {
        let sheet = AdventCalendarModal { [weak self] in self?.reload() }
        sheet.present(in: view)
    }

    private func openWheel() {
        let sheet = SolsticeWheelModal { [weak self] in self?.reload() }
        sheet.present(in: view)
    }

    private func openScratch() {
        let sheet = GlacierScratchModal { [weak self] in self?.reload() }
        sheet.present(in: view)
    }

    private func openVault() {
        let sheet = WorkshopVaultModal { [weak self] in self?.reload() }
        sheet.present(in: view)
    }
}

@objc(YuleDockTabControl)
private final class DockTabButton: UIControl {
    private let bg = Card(tint: Palette.plum, border: Palette.frost, radius: 14)
    private let iconView = UIImageView()
    private let titleLabel = Ink.make(String(), 10, Palette.cream, weight: .heavy)
    var onTap: (() -> Void)?

    init(icon: UIImage?, title: String) {
        super.init(frame: .zero)
        bg.isUserInteractionEnabled = false
        bg.cover(self)
        iconView.image = icon
        iconView.contentMode = .scaleAspectFit
        iconView.isUserInteractionEnabled = false
        iconView.sized(24, 24)
        titleLabel.text = title
        titleLabel.isUserInteractionEnabled = false

        let col = UIStackView(arrangedSubviews: [iconView, titleLabel])
        col.axis = .vertical
        col.alignment = .center
        col.spacing = 2
        col.isUserInteractionEnabled = false
        col.cover(self, margin: 4)

        addTarget(self, action: #selector(onDockActivate), for: .touchUpInside)
    }

    required init?(coder: NSCoder) { nil }

    func setSelected(_ active: Bool) {
        bg.layer.borderColor = (active ? Palette.gold : Palette.frost.withAlphaComponent(0.45)).cgColor
        bg.layer.borderWidth = active ? 2.2 : 1.2
        titleLabel.textColor = active ? Palette.gold : Palette.cream
        alpha = active ? 1.0 : 0.85
    }

    @objc private func onDockActivate() {
        Audio.shared.play(.click, volume: 0.7)
        Audio.shared.buzz()
        onTap?()
    }
}

@objc(YulePolarCheckpointControl)
private final class PolarCheckpointTile: UIControl {
    private let card = Card(tint: Palette.night, border: Palette.frost, radius: 12)
    private let medal = UIImageView()
    private let prizeLabel = Ink.make(String(), 10, Palette.gold, weight: .black)
    private let statusLabel = Ink.make(String(), 9, Palette.cream, weight: .bold)
    var onTap: (() -> Void)?

    init(stage: Int) {
        super.init(frame: .zero)
        sized(nil, 74)
        card.isUserInteractionEnabled = false
        card.cover(self)
        medal.image = TextVault.levelBadge(stage)
        medal.contentMode = .scaleAspectFit
        medal.isUserInteractionEnabled = false
        medal.sized(32, 32)
        prizeLabel.isUserInteractionEnabled = false
        statusLabel.isUserInteractionEnabled = false

        let col = UIStackView(arrangedSubviews: [medal, prizeLabel, statusLabel])
        col.axis = .vertical
        col.alignment = .center
        col.spacing = 1
        col.isUserInteractionEnabled = false
        col.cover(self, margin: 4)

        addTarget(self, action: #selector(onStageTap), for: .touchUpInside)
    }

    required init?(coder: NSCoder) { nil }

    func configure(_ st: RoadStage) {
        prizeLabel.text = TextVault.put(Ph.fmtPlus, TextVault.compact(st.reward))
        if st.ready {
            statusLabel.text = TextVault.line(Ph.roadClaimBtn)
            statusLabel.textColor = Palette.green
            card.layer.borderColor = Palette.green.cgColor
            pulse(1.05, duration: 0.8)
        } else if st.claimed {
            statusLabel.text = TextVault.line(Ph.roadDone)
            statusLabel.textColor = Palette.gold
            card.layer.borderColor = Palette.gold.withAlphaComponent(0.6).cgColor
            stopPulse()
        } else {
            statusLabel.text = TextVault.put(Ph.fmtSlash, TextVault.compact(st.haveSpins), TextVault.compact(st.needSpins))
            statusLabel.textColor = Palette.mist
            card.layer.borderColor = Palette.frost.withAlphaComponent(0.5).cgColor
            stopPulse()
        }
    }

    @objc private func onStageTap() {
        Audio.shared.play(.click, volume: 0.7)
        onTap?()
    }
}

@objc(YuleWorkshopStationControl)
private final class WorkshopStationCard: UIControl {
    private let card: Card
    private let iconView = UIImageView()
    private let titleLabel = Ink.make(String(), 14, Palette.cream, weight: .heavy, lines: 1)
    private let statusPill = Card(tint: Palette.night, border: Palette.gold, radius: 10)
    private let statusLabel = Ink.make(String(), 11, Palette.gold, weight: .black)
    var onTap: (() -> Void)?

    init(icon: UIImage?, title: String, tint: UIColor) {
        card = Card(tint: tint, border: Palette.gold, radius: 16)
        super.init(frame: .zero)
        sized(nil, 108)
        card.isUserInteractionEnabled = false
        card.cover(self)

        iconView.image = icon
        iconView.contentMode = .scaleAspectFit
        iconView.isUserInteractionEnabled = false
        iconView.sized(44, 44)

        titleLabel.text = title
        titleLabel.isUserInteractionEnabled = false

        statusPill.isUserInteractionEnabled = false
        statusPill.sized(nil, 22)
        statusLabel.isUserInteractionEnabled = false
        statusLabel.cover(statusPill, margin: 3)

        let col = UIStackView(arrangedSubviews: [iconView, titleLabel, statusPill])
        col.axis = .vertical
        col.alignment = .center
        col.spacing = 4
        col.isUserInteractionEnabled = false
        col.cover(self, margin: 8)

        addTarget(self, action: #selector(onWorkshopTap), for: .touchUpInside)
    }

    required init?(coder: NSCoder) { nil }

    func setStatus(_ text: String, ready: Bool) {
        statusLabel.text = text
        statusLabel.textColor = ready ? Palette.green : Palette.gold
        card.layer.borderColor = (ready ? Palette.green : Palette.gold).cgColor
    }

    @objc private func onWorkshopTap() {
        Audio.shared.play(.click, volume: 0.7)
        Audio.shared.buzz()
        onTap?()
    }
}

@objc(YuleHallShowcaseControl)
private final class HallShowcaseCard: UIControl {
    private let card: Card
    private let lockBadge = Ink.make(String(), 12, Palette.amber, weight: .heavy, align: .left)
    private let ctaButton = SolsticePillControl(TextVault.line(Ph.lobbyPlay), size: 15, tint: Palette.ruby)
    var onTap: (() -> Void)?

    init(title: String, subtitle: String, badge: String, symbols: [Int], tint: UIColor) {
        card = Card(tint: tint, border: Palette.gold, radius: 18)
        super.init(frame: .zero)
        sized(nil, 102)
        card.isUserInteractionEnabled = false
        card.cover(self)

        let icons = UIStackView()
        icons.axis = .horizontal
        icons.spacing = -8
        icons.alignment = .center
        icons.isUserInteractionEnabled = false
        for s in symbols.prefix(3) {
            let iv = UIImageView(image: TextVault.reel(s))
            iv.contentMode = .scaleAspectFit
            iv.sized(44, 44)
            icons.addArrangedSubview(iv)
        }

        let badgeLabel = Ink.make(badge, 10, Palette.gold, weight: .black, align: .left)
        let titleLabel = Ink.goldLabel(title, 18)
        titleLabel.textAlignment = .left
        let subLabel = Ink.make(subtitle, 11, Palette.cream, weight: .semibold, align: .left, lines: 2)

        let textCol = UIStackView(arrangedSubviews: [badgeLabel, titleLabel, subLabel, lockBadge])
        textCol.axis = .vertical
        textCol.spacing = 2
        textCol.isUserInteractionEnabled = false
        lockBadge.isHidden = true

        ctaButton.sized(84, 40)
        ctaButton.isUserInteractionEnabled = false

        let row = UIStackView(arrangedSubviews: [icons, textCol, ctaButton])
        row.axis = .horizontal
        row.spacing = 10
        row.alignment = .center
        row.isUserInteractionEnabled = false
        row.cover(self, margin: 11)

        addTarget(self, action: #selector(onHallPressDown), for: [.touchDown, .touchDragEnter])
        addTarget(self, action: #selector(onHallPressUp), for: [.touchUpOutside, .touchCancel, .touchDragExit])
        addTarget(self, action: #selector(onHallActivate), for: .touchUpInside)
    }

    required init?(coder: NSCoder) { nil }

    func configure(open: Bool, unlockLevel: Int, resumeNote: String?) {
        alpha = open ? 1 : 0.75
        if !open {
            lockBadge.isHidden = false
            lockBadge.text = TextVault.put(Ph.machLock, String(unlockLevel))
            lockBadge.textColor = Palette.amber
            ctaButton.retitle(TextVault.put(Ph.lobbyLevel, String(unlockLevel)), size: 13, color: Palette.cream)
            ctaButton.tint(Palette.plum)
        } else if let resumeNote {
            lockBadge.isHidden = false
            lockBadge.text = resumeNote
            lockBadge.textColor = Palette.green
            ctaButton.retitle(TextVault.line(Ph.lobbyPlay), size: 15, color: Palette.gold)
            ctaButton.tint(Palette.green)
        } else {
            lockBadge.isHidden = true
            ctaButton.retitle(TextVault.line(Ph.lobbyPlay), size: 15, color: Palette.gold)
            ctaButton.tint(Palette.ruby)
        }
    }

    @objc private func onHallPressDown() {
        UIView.animate(withDuration: 0.08) { self.transform = CGAffineTransform(scaleX: 0.97, y: 0.97) }
    }

    @objc private func onHallPressUp() {
        UIView.animate(withDuration: 0.12) { self.transform = .identity }
    }

    @objc private func onHallActivate() {
        onHallPressUp()
        Audio.shared.play(.click, volume: 0.7)
        Audio.shared.buzz()
        onTap?()
    }
}

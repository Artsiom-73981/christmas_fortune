import UIKit

/// One square on the bonus grid: a symbol, a name and a status line.
final class BonusTile: UIControl {
    private let card = Card(tint: Palette.plum, radius: 16)
    private let icon = UIImageView()
    private let name = Ink.make(String(), 13, Palette.cream)
    private let status = Ink.make(String(), 11, Palette.gold)
    private let badge = Ink.make(String(), 12, Palette.cream)
    var onTap: (() -> Void)?

    init(image: UIImage?, title: String) {
        super.init(frame: .zero)
        card.isUserInteractionEnabled = false
        card.cover(self)
        icon.image = image
        icon.contentMode = .scaleAspectFit
        name.text = title
        badge.backgroundColor = Palette.ruby
        badge.layer.cornerRadius = 10
        badge.layer.masksToBounds = true
        badge.layer.borderColor = Palette.gold.cgColor
        badge.layer.borderWidth = 1.5
        badge.isHidden = true
        for piece in [icon, name, status, badge] as [UIView] {
            piece.isUserInteractionEnabled = false
            piece.translatesAutoresizingMaskIntoConstraints = false
            addSubview(piece)
        }
        NSLayoutConstraint.activate([
            icon.topAnchor.constraint(equalTo: topAnchor, constant: 6),
            icon.centerXAnchor.constraint(equalTo: centerXAnchor),
            icon.widthAnchor.constraint(equalTo: widthAnchor, multiplier: 0.56),
            icon.heightAnchor.constraint(equalTo: icon.widthAnchor),
            name.topAnchor.constraint(equalTo: icon.bottomAnchor, constant: 1),
            name.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 4),
            name.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -4),
            status.topAnchor.constraint(equalTo: name.bottomAnchor, constant: 1),
            status.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 4),
            status.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -4),
            status.bottomAnchor.constraint(lessThanOrEqualTo: bottomAnchor, constant: -5),
            badge.topAnchor.constraint(equalTo: topAnchor, constant: -6),
            badge.trailingAnchor.constraint(equalTo: trailingAnchor, constant: 6),
            badge.heightAnchor.constraint(equalToConstant: 20),
            badge.widthAnchor.constraint(greaterThanOrEqualToConstant: 20),
        ])
        addTarget(self, action: #selector(fire), for: .touchUpInside)
        addTarget(self, action: #selector(down), for: [.touchDown, .touchDragEnter])
        addTarget(self, action: #selector(up), for: [.touchUpOutside, .touchCancel, .touchDragExit])
    }

    required init?(coder: NSCoder) { nil }

    func show(ready: Bool, wait: Int?, text: String? = nil, count: Int = 0) {
        if let text {
            status.text = text
            status.textColor = ready ? Palette.green : Palette.gold
            if ready, icon.layer.animationKeys() == nil { icon.pulse(1.08, duration: 0.6) } else if !ready { icon.stopPulse() }
        } else if ready {
            status.text = Lingo.line(Ph.btnReady)
            status.textColor = Palette.green
            if icon.layer.animationKeys() == nil { icon.pulse(1.1, duration: 0.6) }
        } else {
            status.text = wait.map { Lingo.timer($0) } ?? String()
            status.textColor = Palette.gold
            icon.stopPulse()
        }
        badge.isHidden = count == 0
        badge.text = String(count)
    }

    @objc private func down() {
        UIView.animate(withDuration: 0.08) { self.transform = CGAffineTransform(scaleX: 0.94, y: 0.94) }
    }

    @objc private func up() {
        UIView.animate(withDuration: 0.12) { self.transform = .identity }
    }

    @objc private func fire() {
        up()
        Audio.shared.play(.click, volume: 0.7)
        Audio.shared.buzz()
        onTap?()
    }
}

/// A machine on the lobby floor.
final class MachineCard: UIView {
    let play = ArtButton(Lingo.image(Prop.artStart))
    private let banner = UIImageView(image: Lingo.image(Prop.artPlaqueRed))
    private let name = Ink.goldLabel(String(), 22)
    private let blurb = Ink.make(String(), 14, Palette.cream, weight: .bold, lines: 2)
    private let lock = UIView()
    private let lockText = Ink.make(String(), 15, Palette.gold, lines: 2)
    private let reels = UIStackView()

    init(index: Int) {
        super.init(frame: .zero)
        let tints = [Palette.wine, Palette.plum, UIColor(red: 0.42, green: 0.08, blue: 0.32, alpha: 1)]
        let card = Card(tint: tints[index % tints.count], radius: 22)
        card.cover(self)
        banner.contentMode = .scaleToFill
        name.attributedText = Ink.goldText(Lingo.line(Ph.machineNameList[index]), 22)
        blurb.text = Lingo.line(Ph.machineBlurbList[index])

        let featured: [[Int]] = [[0, 1, 2], [8, 9, 15], [16, 22, 23]]
        reels.axis = .horizontal
        reels.distribution = .fillEqually
        reels.spacing = 6
        for symbol in featured[index % featured.count] {
            let picture = UIImageView(image: Lingo.reel(symbol))
            picture.contentMode = .scaleAspectFit
            reels.addArrangedSubview(picture)
        }

        lock.backgroundColor = UIColor.black.withAlphaComponent(0.62)
        lock.layer.cornerRadius = 22
        lock.isUserInteractionEnabled = true
        lockText.cover(lock, margin: 16)

        for piece in [banner, name, reels, blurb, play, lock] as [UIView] {
            piece.translatesAutoresizingMaskIntoConstraints = false
            addSubview(piece)
        }
        NSLayoutConstraint.activate([
            banner.topAnchor.constraint(equalTo: topAnchor, constant: -14),
            banner.centerXAnchor.constraint(equalTo: centerXAnchor),
            banner.widthAnchor.constraint(equalTo: widthAnchor, multiplier: 0.80),
            banner.heightAnchor.constraint(equalTo: banner.widthAnchor, multiplier: 0.40),
            name.centerXAnchor.constraint(equalTo: banner.centerXAnchor),
            name.centerYAnchor.constraint(equalTo: banner.centerYAnchor, constant: 8),
            name.widthAnchor.constraint(equalTo: banner.widthAnchor, multiplier: 0.82),
            reels.topAnchor.constraint(equalTo: banner.bottomAnchor, constant: 2),
            reels.centerXAnchor.constraint(equalTo: centerXAnchor),
            reels.widthAnchor.constraint(equalTo: widthAnchor, multiplier: 0.64),
            reels.heightAnchor.constraint(equalTo: widthAnchor, multiplier: 0.19),
            blurb.topAnchor.constraint(equalTo: reels.bottomAnchor, constant: 6),
            blurb.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 14),
            blurb.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -14),
            play.topAnchor.constraint(equalTo: blurb.bottomAnchor, constant: 8),
            play.centerXAnchor.constraint(equalTo: centerXAnchor),
            play.widthAnchor.constraint(equalTo: widthAnchor, multiplier: 0.56),
            play.heightAnchor.constraint(equalTo: play.widthAnchor, multiplier: 0.31),
            play.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -14),
            lock.topAnchor.constraint(equalTo: topAnchor),
            lock.bottomAnchor.constraint(equalTo: bottomAnchor),
            lock.leadingAnchor.constraint(equalTo: leadingAnchor),
            lock.trailingAnchor.constraint(equalTo: trailingAnchor),
        ])
    }

    required init?(coder: NSCoder) { nil }

    func show(_ gate: MachineGate, practice: Bool) {
        let open = gate.open || practice
        lock.isHidden = open
        play.isEnabled = open
        lockText.text = Lingo.put(Ph.lobbyUnlock, String(gate.unlock))
    }
}

final class LobbyScreen: Screen {
    private let badge = LevelBadge()
    private let pill = CoinPill()
    private let menu = ArtButton(Lingo.image(Prop.artMenu))
    private let slider = UIScrollView()
    private let column = UIStackView()
    private let resume = PillButton(Lingo.line(Ph.lobbyResume), size: 16)
    private let refill = PillButton(String(), size: 16, tint: UIColor(red: 0.1, green: 0.5, blue: 0.2, alpha: 1))
    private var tiles: [BonusTile] = []
    private var machines: [MachineCard] = []
    private var hub = Hub()
    private var stamp = Date()
    private var clock: Timer?

    override func build() {
        Wallpaper(dim: 0.28).cover(view)

        let top = UIView()
        for piece in [badge, pill, menu] as [UIView] {
            piece.translatesAutoresizingMaskIntoConstraints = false
            top.addSubview(piece)
        }
        top.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(top)
        slider.translatesAutoresizingMaskIntoConstraints = false
        slider.showsVerticalScrollIndicator = false
        slider.alwaysBounceVertical = true
        view.addSubview(slider)
        view.bringSubviewToFront(top)

        let guide = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            top.topAnchor.constraint(equalTo: guide.topAnchor, constant: 6),
            top.leadingAnchor.constraint(equalTo: guide.leadingAnchor, constant: 12),
            top.trailingAnchor.constraint(equalTo: guide.trailingAnchor, constant: -12),
            top.heightAnchor.constraint(equalToConstant: 50),
            badge.leadingAnchor.constraint(equalTo: top.leadingAnchor),
            badge.centerYAnchor.constraint(equalTo: top.centerYAnchor),
            badge.widthAnchor.constraint(equalToConstant: 108),
            badge.heightAnchor.constraint(equalToConstant: 36),
            menu.trailingAnchor.constraint(equalTo: top.trailingAnchor),
            menu.centerYAnchor.constraint(equalTo: top.centerYAnchor),
            menu.widthAnchor.constraint(equalToConstant: 48),
            menu.heightAnchor.constraint(equalToConstant: 48),
            pill.trailingAnchor.constraint(equalTo: menu.leadingAnchor, constant: -6),
            pill.leadingAnchor.constraint(greaterThanOrEqualTo: badge.trailingAnchor, constant: 8),
            pill.centerYAnchor.constraint(equalTo: top.centerYAnchor),
            pill.heightAnchor.constraint(equalToConstant: 42),
            pill.widthAnchor.constraint(equalToConstant: 170).withPriority(.defaultHigh),
            slider.topAnchor.constraint(equalTo: top.bottomAnchor, constant: 2),
            slider.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            slider.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            slider.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])
        menu.onTap = { Pitboss.shared.push(OptionsScreen()) }

        column.axis = .vertical
        column.spacing = 16
        column.alignment = .fill
        column.translatesAutoresizingMaskIntoConstraints = false
        slider.addSubview(column)
        NSLayoutConstraint.activate([
            column.topAnchor.constraint(equalTo: slider.contentLayoutGuide.topAnchor, constant: 4),
            column.bottomAnchor.constraint(equalTo: slider.contentLayoutGuide.bottomAnchor, constant: -30),
            column.centerXAnchor.constraint(equalTo: slider.centerXAnchor),
            column.widthAnchor.constraint(equalTo: slider.widthAnchor, constant: -28),
            column.widthAnchor.constraint(lessThanOrEqualToConstant: 520),
        ])

        let logo = UIImageView(image: Lingo.image(Prop.artLogo))
        logo.contentMode = .scaleAspectFit
        logo.heightAnchor.constraint(equalToConstant: 144).isActive = true
        column.addArrangedSubview(logo)
        logo.pulse(1.03, duration: 1.6)

        resume.heightAnchor.constraint(equalToConstant: 50).isActive = true
        resume.onTap = { [weak self] in self?.resumeBonus() }
        column.addArrangedSubview(resume)
        refill.heightAnchor.constraint(equalToConstant: 50).isActive = true
        refill.onTap = { [weak self] in self?.takeRefill() }
        column.addArrangedSubview(refill)

        column.addArrangedSubview(header(Lingo.line(Ph.lobbyBonuses)))
        column.addArrangedSubview(bonusGrid())
        column.addArrangedSubview(header(Lingo.line(Ph.lobbyMachines)))
        column.setCustomSpacing(28, after: column.arrangedSubviews[column.arrangedSubviews.count - 1])
        for index in 0..<3 {
            let card = MachineCard(index: index)
            card.play.onTap = { [weak self] in self?.open(machine: index) }
            machines.append(card)
            let holder = UIView()
            card.cover(holder, margin: 0)
            holder.layoutMargins = .zero
            column.addArrangedSubview(holder)
            column.setCustomSpacing(30, after: holder)
        }

        let footer = Ink.make(Lingo.line(Ph.lobbyDisclaimer), 12, Palette.mist, weight: .semibold, lines: 0)
        column.addArrangedSubview(footer)
    }

    private func header(_ text: String) -> UIView {
        let label = Ink.goldLabel(text, 22)
        label.heightAnchor.constraint(equalToConstant: 30).isActive = true
        return label
    }

    private func bonusGrid() -> UIView {
        let specs: [(UIImage?, UInt16, () -> Void)] = [
            (Lingo.icon(Icon.cup), Ph.tileDaily, { Pitboss.shared.push(StreakScreen()) }),
            (Lingo.icon(Icon.clock), Ph.tileHourly, { [weak self] in self?.takeHourly() }),
            (Lingo.icon(Icon.medal), Ph.tileWheel, { Pitboss.shared.push(WheelScreen()) }),
            (Lingo.icon(Icon.paper), Ph.tileScratch, { Pitboss.shared.push(ScratchScreen()) }),
            (Lingo.icon(Icon.chest), Ph.tileVault, { [weak self] in self?.openVault() }),
            (Lingo.icon(Icon.crown), Ph.tileTourney, { Pitboss.shared.push(ArenaScreen(tab: 0)) }),
            (Lingo.icon(Icon.flag), Ph.tileBlitz, { Pitboss.shared.push(ArenaScreen(tab: 1)) }),
            (Lingo.levelBadge(9), Ph.tileRoad, { Pitboss.shared.push(ArenaScreen(tab: 2)) }),
            (Lingo.icon(Icon.shield), Ph.tileMissions, { Pitboss.shared.push(TrophyScreen(tab: 0)) }),
            (Lingo.icon(Icon.cup), Ph.tileTrophies, { Pitboss.shared.push(TrophyScreen(tab: 1)) }),
            (Lingo.icon(Icon.gem), Ph.tileStats, { Pitboss.shared.push(TrophyScreen(tab: 2)) }),
            (Lingo.levelBadge(0), Ph.slotPracticeTag, { [weak self] in self?.togglePractice() }),
        ]
        let grid = UIStackView()
        grid.axis = .vertical
        grid.spacing = 10
        for row in 0..<3 {
            let line = UIStackView()
            line.axis = .horizontal
            line.spacing = 10
            line.distribution = .fillEqually
            for seat in 0..<4 {
                let spec = specs[row * 4 + seat]
                let tile = BonusTile(image: spec.0, title: Lingo.line(spec.1))
                tile.onTap = spec.2
                tile.heightAnchor.constraint(equalTo: tile.widthAnchor, multiplier: 1.20).isActive = true
                tiles.append(tile)
                line.addArrangedSubview(tile)
            }
            grid.addArrangedSubview(line)
        }
        return grid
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

    override func reload() {
        hub = Bank.hub()
        stamp = Date()
        Audio.shared.follow(hub.switches)
        badge.set(hub.wallet)
        pill.set(hub.wallet.coins)
        let practice = hub.has(Pref.practice)
        for (index, card) in machines.enumerated() where hub.machines.indices.contains(index) {
            card.show(hub.machines[index], practice: practice)
        }
        resume.isHidden = !(hub.holdActive || hub.pickActive || hub.freeLeft > 0)
        refill.isHidden = !hub.refillOK
        refill.retitle(Lingo.put(Ph.lobbyRefill, Lingo.money(10_000)), size: 16)
        if !resume.isHidden { resume.pulse(1.03, duration: 0.6) }
        tick()
    }

    private func tick() {
        let passed = Int(Date().timeIntervalSince(stamp))
        func left(_ secs: Int) -> Int { max(0, secs - passed) }
        guard tiles.count == 12 else { return }
        let waits = [hub.dailyReady ? 0 : left(hub.dailySecs), left(hub.hourlySecs), left(hub.wheelSecs),
                     left(hub.scratchSecs), left(hub.vaultSecs)]
        for (seat, wait) in waits.enumerated() {
            tiles[seat].show(ready: wait == 0, wait: wait)
        }
        let tourneyLeft = left(hub.tourneySecs)
        tiles[5].show(
            ready: tourneyLeft == 0, wait: nil,
            text: Lingo.put(Ph.fmtRank, String(hub.tourneyRank)),
            count: tourneyLeft == 0 ? 1 : 0
        )
        let blitzLeft = left(hub.challengeSecs)
        tiles[6].show(
            ready: hub.challengeReady > 0,
            wait: hub.challengeActive ? blitzLeft : nil,
            text: hub.challengeReady > 0 ? Lingo.line(Ph.btnReady) : (hub.challengeActive ? Lingo.timer(blitzLeft) : Lingo.line(Ph.btnPlay)),
            count: hub.challengeReady
        )
        tiles[7].show(ready: hub.roadReady > 0, wait: nil, text: Lingo.put(Ph.fmtOf, String(min(10, hub.wallet.level)), String(10)), count: hub.roadReady)
        tiles[8].show(ready: hub.missionsReady > 0, wait: nil, count: hub.missionsReady)
        tiles[9].show(ready: hub.achievementsReady > 0, wait: nil, count: hub.achievementsReady)
        tiles[10].show(ready: false, wait: nil)
        let practice = hub.has(Pref.practice)
        tiles[11].show(ready: practice, wait: nil, text: Lingo.line(practice ? Ph.settingsOn : Ph.settingsOff))
        if passed > 0, passed % 60 == 0 { reload() }
    }

    // --- actions -----------------------------------------------------------

    private func togglePractice() {
        let next = !hub.has(Pref.practice)
        hub = Bank.toggle(Pref.practice, next)
        Ribbon.show(Lingo.line(next ? Ph.slotPracticeOn : Ph.slotPracticeOff), in: view)
        reload()
    }

    private func open(machine index: Int) {
        let practice = hub.has(Pref.practice)
        guard hub.machines.indices.contains(index), hub.machines[index].open || practice else { return }
        if !practice && hub.freeLeft > 0 && index != 0 {
            Ribbon.show(Lingo.line(Ph.slotBusy), in: view, warn: true)
            return
        }
        Pitboss.shared.push(ReelScreen(machine: index))
    }

    private func resumeBonus() {
        if hub.pickActive {
            Pitboss.shared.push(ChestScreen())
        } else if hub.holdActive {
            Pitboss.shared.push(ReelScreen(machine: 1))
        } else if hub.freeLeft > 0 {
            Pitboss.shared.push(ReelScreen(machine: 0))
        }
    }

    private func takeHourly() {
        var reply = Croupier.shared.send(Call.hourlyClaim)
        let ok = reply.bit()
        let prize = reply.u64()
        hub = Hub(&reply)
        stamp = Date()
        Croupier.shared.persist(force: true)
        if ok {
            Audio.shared.play(.coin)
            Audio.shared.celebrate()
            CoinBurst.fly(from: tiles[1], to: pill, in: view)
            pill.set(hub.wallet.coins, animated: true)
            Ribbon.show(Lingo.put(Ph.hourlyWon, Lingo.money(prize)), in: view)
        } else {
            Ribbon.show(Lingo.timer(hub.hourlySecs), in: view, warn: true)
        }
        tick()
    }

    private func openVault() {
        if hub.pickActive {
            Pitboss.shared.push(ChestScreen())
            return
        }
        var reply = Croupier.shared.send(Call.vaultOpen)
        if reply.bit() {
            Croupier.shared.persist(force: true)
            Pitboss.shared.push(ChestScreen())
        } else {
            Ribbon.show(Lingo.put(Ph.pickWait, Lingo.timer(hub.vaultSecs)), in: view, warn: true)
        }
    }

    private func takeRefill() {
        var reply = Croupier.shared.send(Call.refill)
        let ok = reply.bit()
        let amount = reply.u64()
        hub = Hub(&reply)
        Croupier.shared.persist(force: true)
        if ok {
            Audio.shared.play(.coin)
            pill.set(hub.wallet.coins, animated: true)
            Ribbon.show(Lingo.put(Ph.fmtCoins, Lingo.money(amount)), in: view)
        }
        reload()
    }
}

/// A handful of gems flying into the balance.
enum CoinBurst {
    static func fly(from source: UIView, to target: UIView, in host: UIView, count: Int = 8) {
        let start = source.convert(CGPoint(x: source.bounds.midX, y: source.bounds.midY), to: host)
        let end = target.convert(CGPoint(x: target.bounds.minX + 20, y: target.bounds.midY), to: host)
        for index in 0..<count {
            let gem = UIImageView(image: Lingo.icon(Icon.gem))
            gem.frame = CGRect(x: 0, y: 0, width: 30, height: 30)
            gem.center = start
            host.addSubview(gem)
            let spread = CGPoint(
                x: start.x + CGFloat.random(in: -60...60), y: start.y + CGFloat.random(in: -70...10)
            )
            UIView.animate(withDuration: 0.25, delay: Double(index) * 0.03, options: .curveEaseOut, animations: {
                gem.center = spread
            }, completion: { _ in
                UIView.animate(withDuration: 0.45, delay: 0, options: .curveEaseIn, animations: {
                    gem.center = end
                    gem.transform = CGAffineTransform(scaleX: 0.5, y: 0.5)
                }, completion: { _ in
                    gem.removeFromSuperview()
                    if index == count - 1 { Audio.shared.play(.coin, volume: 0.6) }
                })
            })
        }
    }
}

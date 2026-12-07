import UIKit
import WebKit

// MARK: - Holiday Arena (Tournament, Timed Blitz Challenges, 10-Stage Holiday Road)

final class ArenaScreen: PanelScreen {
    private var page: Int
    private var tabs: [PillButton] = []
    private let list = UIStackView()
    private let caption = Ink.make(String(), 15, Palette.gold, lines: 2)
    private var tourneySecs = 0
    private var blitzSecs = 0
    private var blitzActive = false

    init(tab: Int) {
        self.page = tab
        super.init(Lingo.line(Ph.arenaTitle))
    }

    required init?(coder: NSCoder) { nil }

    override func build() {
        super.build()
        let strip = UIStackView()
        strip.axis = .horizontal
        strip.spacing = 8
        strip.distribution = .fillEqually
        for (seat, phraseId) in [Ph.tabTourney, Ph.tabBlitz, Ph.tabRoad].enumerated() {
            let button = PillButton(Lingo.line(phraseId), size: 15)
            button.heightAnchor.constraint(equalToConstant: 44).isActive = true
            button.onTap = { [weak self] in
                self?.page = seat
                self?.reload()
            }
            tabs.append(button)
            strip.addArrangedSubview(button)
        }
        column.addArrangedSubview(strip)
        column.addArrangedSubview(caption)
        list.axis = .vertical
        list.spacing = 10
        column.addArrangedSubview(list)
    }

    override func reload() {
        for (seat, button) in tabs.enumerated() {
            button.tint(seat == page ? Palette.ruby : UIColor(white: 0.18, alpha: 1))
        }
        list.arrangedSubviews.forEach { $0.removeFromSuperview() }
        restamp()
        switch page {
        case 0: showTournament()
        case 1: showBlitz()
        default: showRoad()
        }
        tick()
    }

    override func tick() {
        if page == 0 {
            let secs = left(tourneySecs)
            caption.text = secs > 0 ? Lingo.put(Ph.tourneyTime, Lingo.timer(secs)) : Lingo.line(Ph.tourneyEnded)
        } else if page == 1 && blitzActive {
            let secs = left(blitzSecs)
            caption.text = Lingo.put(Ph.blitzActive, Lingo.timer(secs))
        }
    }

    // MARK: Tournament

    private func showTournament() {
        var reply = Croupier.shared.send(Call.tourneyView)
        let frame = TourneyFrame(&reply)
        banked(frame.wallet)
        tourneySecs = frame.secs
        list.addArrangedSubview(hint(Lingo.line(Ph.tourneyHint)))

        let boardCard = Card(tint: Palette.plum, radius: 18)
        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 8
        stack.cover(boardCard, margin: 14)

        for entry in frame.board {
            let row = Card(
                tint: entry.isPlayer ? Palette.ruby : Palette.ink,
                border: entry.isPlayer ? Palette.green : Palette.gold.withAlphaComponent(0.6),
                radius: 12
            )
            let line = UIStackView()
            line.axis = .horizontal
            line.spacing = 8
            line.alignment = .center
            line.cover(row, margin: 10)

            let rankLabel = Ink.goldLabel(Lingo.put(Ph.fmtRank, String(entry.rank)), 18)
            rankLabel.widthAnchor.constraint(equalToConstant: 44).isActive = true

            let badge = UIImageView(image: entry.rank <= 3 ? Lingo.icon(Icon.cup) : Lingo.icon(Icon.medal))
            badge.contentMode = .scaleAspectFit
            badge.widthAnchor.constraint(equalToConstant: 30).isActive = true
            badge.heightAnchor.constraint(equalToConstant: 30).isActive = true

            let nameText = entry.isPlayer
                ? Lingo.line(Ph.tourneyYou)
                : Lingo.line(Ph.tourneyRivalList[min(entry.rivalIndex, Ph.tourneyRivalList.count - 1)])
            let nameLabel = Ink.make(nameText, 15, entry.isPlayer ? Palette.gold : Palette.cream, weight: .heavy, align: .left)

            let rightStack = UIStackView()
            rightStack.axis = .vertical
            rightStack.alignment = .trailing
            rightStack.spacing = 2
            rightStack.addArrangedSubview(Ink.make(Lingo.put(Ph.fmtPts, Lingo.money(entry.score)), 14, Palette.gold, align: .right))
            if entry.prize > 0 {
                rightStack.addArrangedSubview(Ink.make(Lingo.put(Ph.fmtPlus, Lingo.compact(entry.prize)), 12, Palette.green, align: .right))
            }

            for piece in [rankLabel, badge, nameLabel, rightStack] as [UIView] {
                line.addArrangedSubview(piece)
            }
            stack.addArrangedSubview(row)
        }
        list.addArrangedSubview(boardCard)

        if frame.canClaim {
            let claimBtn = PillButton(Lingo.put(Ph.tourneyClaim, String(frame.playerRank), Lingo.compact(frame.reward)), size: 18, tint: UIColor(red: 0.12, green: 0.55, blue: 0.22, alpha: 1))
            claimBtn.heightAnchor.constraint(equalToConstant: 56).isActive = true
            claimBtn.pulse(1.04, duration: 0.6)
            claimBtn.onTap = { [weak self] in self?.claimTourney() }
            list.addArrangedSubview(claimBtn)
        }
        let newBtn = PillButton(Lingo.line(Ph.tourneyNew), size: 17, tint: Palette.wine)
        newBtn.heightAnchor.constraint(equalToConstant: 52).isActive = true
        newBtn.onTap = { [weak self] in self?.startNewTourney() }
        list.addArrangedSubview(newBtn)
    }

    private func claimTourney() {
        var reply = Croupier.shared.send(Call.tourneyClaim)
        let ok = reply.bit()
        let reward = reply.u64()
        let rank = Int(reply.u8())
        let afterFrame = TourneyFrame(&reply)
        guard ok else { return reload() }
        Croupier.shared.persist(force: true)
        banked(afterFrame.wallet, animated: true)
        Audio.shared.play(.big)
        Audio.shared.celebrate()
        Dialog.message(
            Lingo.line(Ph.tourneyTitle),
            Lingo.put(Ph.tourneyWon, String(rank), Lingo.money(reward)),
            art: Lingo.icon(Icon.cup), in: view, button: Lingo.line(Ph.btnCollect)
        ) { [weak self] in
            self?.reload()
        }
    }

    private func startNewTourney() {
        var reply = Croupier.shared.send(Call.tourneyNew)
        _ = TourneyFrame(&reply)
        Croupier.shared.persist(force: true)
        reload()
    }

    // MARK: Timed Blitz Challenges

    private func showBlitz() {
        var reply = Croupier.shared.send(Call.challengeView)
        let frame = ChallengesFrame(&reply)
        banked(frame.wallet)
        blitzActive = frame.activeIndex < frame.list.count && frame.secs > 0 && !frame.done
        blitzSecs = frame.secs
        if !blitzActive {
            caption.text = frame.done && !frame.claimed ? Lingo.line(Ph.blitzReady) : Lingo.line(Ph.blitzTitle)
        }
        list.addArrangedSubview(hint(Lingo.line(Ph.blitzHint)))

        let icons = [Icon.flag, Icon.cup, Icon.gem, Icon.crown]
        for (idx, item) in frame.list.enumerated() {
            let title = Lingo.line(Ph.blitzNameList[min(idx, Ph.blitzNameList.count - 1)])
            let desc = Lingo.put(Ph.blitzDescList[min(idx, Ph.blitzDescList.count - 1)], String(item.target), Lingo.timer(item.duration))
            let ratio = item.active ? Float(Double(item.progress) / Double(max(1, item.target))) : 0
            let countText = item.active ? Lingo.put(Ph.fmtOf, String(item.progress), String(item.target)) : Lingo.timer(item.duration)
            let row = GoalRow(
                image: Lingo.icon(icons[idx % icons.count]),
                title: title, detail: desc, progress: ratio, count: countText,
                reward: item.reward, ready: item.done && !item.claimed, claimed: item.claimed,
                actionTitle: item.done && !item.claimed ? Lingo.line(Ph.btnClaim) : (item.active ? Lingo.timer(item.secs) : Lingo.line(Ph.btnStart)),
                actionEnabled: (item.done && !item.claimed) || !item.active
            )
            row.claim.onTap = { [weak self] in
                if item.done && !item.claimed {
                    self?.claimBlitz(from: row)
                } else {
                    self?.startBlitz(idx)
                }
            }
            list.addArrangedSubview(row)
        }
    }

    private func startBlitz(_ idx: Int) {
        var reply = Croupier.shared.send(Call.challengeStart, Chit.one(UInt8(idx)))
        _ = ChallengesFrame(&reply)
        Croupier.shared.persist(force: true)
        Audio.shared.play(.bonus)
        reload()
    }

    private func claimBlitz(from row: GoalRow) {
        var reply = Croupier.shared.send(Call.challengeClaim)
        let ok = reply.bit()
        let reward = reply.u64()
        let afterFrame = ChallengesFrame(&reply)
        guard ok else { return reload() }
        Croupier.shared.persist(force: true)
        Audio.shared.play(.big)
        Audio.shared.celebrate()
        CoinBurst.fly(from: row.claim, to: bar.pill, in: view)
        banked(afterFrame.wallet, animated: true)
        Ribbon.show(Lingo.put(Ph.blitzWon, Lingo.money(reward)), in: view)
        after(0.6) { [weak self] in self?.reload() }
    }

    // MARK: 10-Stage Holiday Road (`lvls_buttons.webp` 0..9)

    private func showRoad() {
        var reply = Croupier.shared.send(Call.roadView)
        let frame = RoadFrame(&reply)
        banked(frame.wallet)
        let doneCount = frame.stages.filter { $0.claimed }.count
        caption.text = Lingo.put(Ph.fmtOf, String(doneCount), String(frame.stages.count))
        list.addArrangedSubview(hint(Lingo.line(Ph.roadHint)))

        for stage in frame.stages {
            let idx = stage.stage
            let title = Lingo.put(Ph.roadStage, String(idx + 1))
            let detail = Lingo.put(Ph.roadNeed, String(min(stage.haveSpins, stage.needSpins)), String(stage.needSpins))
            let ratio = Float(Double(min(stage.haveSpins, stage.needSpins)) / Double(max(1, stage.needSpins)))
            let row = GoalRow(
                image: Lingo.levelBadge(idx),
                title: title, detail: detail, progress: ratio,
                count: Lingo.put(Ph.fmtOf, String(min(stage.haveSpins, stage.needSpins)), String(stage.needSpins)),
                reward: stage.reward, ready: stage.ready, claimed: stage.claimed
            )
            row.claim.onTap = { [weak self] in self?.claimRoad(idx, from: row) }
            list.addArrangedSubview(row)
        }
    }

    private func claimRoad(_ idx: Int, from row: GoalRow) {
        var reply = Croupier.shared.send(Call.roadClaim, Chit.one(UInt8(idx)))
        let ok = reply.bit()
        let reward = reply.u64()
        let afterFrame = RoadFrame(&reply)
        guard ok else { return reload() }
        Croupier.shared.persist(force: true)
        Audio.shared.play(.big)
        Audio.shared.celebrate()
        CoinBurst.fly(from: row.claim, to: bar.pill, in: view)
        banked(afterFrame.wallet, animated: true)
        Ribbon.show(Lingo.put(Ph.roadWon, String(idx + 1), Lingo.money(reward)), in: view)
        after(0.6) { [weak self] in self?.reload() }
    }
}

// MARK: - Missions, achievements, stats

final class TrophyScreen: PanelScreen {
    private var page: Int
    private var tabs: [PillButton] = []
    private let list = UIStackView()
    private let caption = Ink.make(String(), 15, Palette.gold)
    private var missionSecs = 0

    init(tab: Int) {
        self.page = tab
        super.init(Lingo.line(Ph.trophiesTitle))
    }

    required init?(coder: NSCoder) { nil }

    override func build() {
        super.build()
        let strip = UIStackView()
        strip.axis = .horizontal
        strip.spacing = 8
        strip.distribution = .fillEqually
        for (seat, phraseId) in [Ph.tabMissions, Ph.tabAchievements, Ph.tabStats].enumerated() {
            let button = PillButton(Lingo.line(phraseId), size: 15)
            button.heightAnchor.constraint(equalToConstant: 44).isActive = true
            button.onTap = { [weak self] in
                self?.page = seat
                self?.reload()
            }
            tabs.append(button)
            strip.addArrangedSubview(button)
        }
        column.addArrangedSubview(strip)
        column.addArrangedSubview(caption)
        list.axis = .vertical
        list.spacing = 10
        column.addArrangedSubview(list)
    }

    override func reload() {
        for (seat, button) in tabs.enumerated() {
            button.tint(seat == page ? Palette.ruby : UIColor(white: 0.18, alpha: 1))
        }
        list.arrangedSubviews.forEach { $0.removeFromSuperview() }
        restamp()
        switch page {
        case 0: showMissions()
        case 1: showAchievements()
        default: showStats()
        }
        tick()
    }

    override func tick() {
        guard page == 0 else { return }
        caption.text = Lingo.put(Ph.missionsRefresh, Lingo.timer(left(missionSecs)))
    }

    // MARK: Missions

    private func showMissions() {
        var reply = Croupier.shared.send(Call.missions)
        let frame = MissionsFrame(&reply)
        banked(frame.wallet)
        missionSecs = frame.secs
        for (seat, mission) in frame.list.enumerated() {
            let money = mission.kind == 1 || mission.kind == 9
            let target = money ? Lingo.money(mission.target) : String(mission.target)
            let text = Lingo.put(Ph.missionList[min(mission.kind, Ph.missionList.count - 1)], target)
            let have = money ? Lingo.compact(mission.progress) : String(mission.progress)
            let need = money ? Lingo.compact(mission.target) : String(mission.target)
            let symbol = [0, 8, 4, 1, 2, 6, 7, 5, 3, 8, 6, 0][mission.kind % 12]
            let row = GoalRow(
                image: Lingo.icon(symbol), title: text,
                progress: Float(Double(mission.progress) / Double(max(1, mission.target))),
                count: Lingo.put(Ph.fmtOf, have, need), reward: mission.reward,
                ready: mission.ready, claimed: mission.claimed
            )
            row.claim.onTap = { [weak self] in self?.claimMission(seat, from: row) }
            list.addArrangedSubview(row)
        }
    }

    private func claimMission(_ seat: Int, from row: GoalRow) {
        var reply = Croupier.shared.send(Call.missionClaim, Chit.one(UInt8(seat)))
        let ok = reply.bit()
        let reward = reply.u64()
        _ = MissionsFrame(&reply)
        guard ok else { return }
        Croupier.shared.persist(force: true)
        payout(reward, from: row, phraseId: Ph.missionsDone)
    }

    // MARK: Achievements

    private static func goal(_ stat: Int) -> UInt16 {
        switch stat {
        case 0: return Ph.achSpins
        case 2: return Ph.achWon
        case 4: return Ph.achBig
        case 5: return Ph.achFree
        case 6: return Ph.achHold
        case 7: return Ph.achPicks
        case 8: return Ph.achWheel
        case 9: return Ph.achScratch
        case 10: return Ph.achGamble
        case 11: return Ph.achCascade
        case 12: return Ph.achJackpot
        default: return Ph.achLevel
        }
    }

    private func showAchievements() {
        var reply = Croupier.shared.send(Call.achievements)
        let frame = AchievementsFrame(&reply)
        banked(frame.wallet)
        let done = frame.list.filter { $0.claimed }.count
        caption.text = Lingo.put(Ph.achCount, String(done), String(frame.list.count))
        let order = frame.list.indices.sorted { a, b in
            let rank = { (item: Achievement) -> Int in item.ready ? 0 : (item.claimed ? 2 : 1) }
            return rank(frame.list[a]) == rank(frame.list[b]) ? a < b : rank(frame.list[a]) < rank(frame.list[b])
        }
        let art: [Int: Int] = [0: 0, 2: 8, 4: 4, 5: 7, 6: 8, 7: 7, 8: 3, 9: 6, 10: 2, 11: 1, 12: 0, 99: 5]
        for index in order {
            let item = frame.list[index]
            let money = item.stat == 2
            let need = money ? Lingo.compact(item.need) : String(item.need)
            let have = money ? Lingo.compact(item.have) : String(item.have)
            let title = Lingo.line(Ph.achTitleList[min(index, Ph.achTitleList.count - 1)])
            let goal = Lingo.put(TrophyScreen.goal(item.stat), need)
            let row = GoalRow(
                image: Lingo.icon(art[item.stat] ?? 5), title: title, detail: goal,
                progress: Float(Double(item.have) / Double(max(1, item.need))),
                count: Lingo.put(Ph.fmtOf, have, need), reward: item.reward,
                ready: item.ready, claimed: item.claimed
            )
            row.claim.onTap = { [weak self] in self?.claimAchievement(index, from: row) }
            list.addArrangedSubview(row)
        }
    }

    private func claimAchievement(_ index: Int, from row: GoalRow) {
        var reply = Croupier.shared.send(Call.achClaim, Chit.one(UInt8(index)))
        let ok = reply.bit()
        let reward = reply.u64()
        _ = AchievementsFrame(&reply)
        guard ok else { return }
        Croupier.shared.persist(force: true)
        payout(reward, from: row, phraseId: Ph.achDone)
    }

    private func payout(_ amount: UInt64, from row: GoalRow, phraseId: UInt16) {
        Audio.shared.play(.big)
        Audio.shared.celebrate()
        CoinBurst.fly(from: row.claim, to: bar.pill, in: view)
        Ribbon.show(Lingo.put(phraseId, Lingo.money(amount)), in: view)
        after(0.75) { [weak self] in
            let offset = self?.slider.contentOffset ?? .zero
            self?.reload()
            self?.view.layoutIfNeeded()
            self?.slider.contentOffset = offset
        }
    }

    // MARK: Stats

    private func showStats() {
        var reply = Croupier.shared.send(Call.stats)
        let frame = StatsFrame(&reply)
        banked(frame.wallet)
        caption.text = Lingo.put(Ph.achCount, String(frame.achieved), String(frame.achievable))
        let card = Card()
        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 8
        stack.cover(card, margin: 16)
        let order = [0, 16, 17, 18, 1, 2, 3, 19, 4, 5, 6, 7, 12, 11, 8, 9, 10, 13, 14, 15]
        for index in order where frame.values.indices.contains(index) && Ph.statList.indices.contains(index) {
            let value = frame.values[index]
            let shown = index == 19 ? Lingo.mult(UInt32(min(value, UInt64(UInt32.max)))) : Lingo.money(value)
            let line = UIStackView()
            line.axis = .horizontal
            line.spacing = 8
            let name = Ink.make(Lingo.line(Ph.statList[index]), 15, Palette.cream, weight: .semibold, align: .left)
            let figure = Ink.make(shown, 15, Palette.gold, align: .right)
            figure.setContentCompressionResistancePriority(.required, for: .horizontal)
            line.addArrangedSubview(name)
            line.addArrangedSubview(figure)
            stack.addArrangedSubview(line)
        }
        list.addArrangedSubview(card)
    }
}

/// One mission, achievement, blitz challenge, or road stage row.
final class GoalRow: Card {
    let claim: PillButton

    init(
        image: UIImage?, title: String, detail: String? = nil, progress: Float, count: String,
        reward: UInt64, ready: Bool, claimed: Bool, actionTitle: String? = nil, actionEnabled: Bool = true
    ) {
        let btnTitle = actionTitle ?? Lingo.line(Ph.btnClaim)
        claim = PillButton(btnTitle, size: 14, tint: ready ? UIColor(red: 0.12, green: 0.55, blue: 0.2, alpha: 1) : Palette.ruby)
        super.init(tint: ready ? Palette.ruby : Palette.plum, border: ready ? Palette.green : Palette.gold, radius: 16)
        let picture = UIImageView(image: image)
        picture.contentMode = .scaleAspectFit
        let text = UIStackView()
        text.axis = .vertical
        text.spacing = 4
        let name = Ink.make(title, detail == nil ? 15 : 17, detail == nil ? Palette.cream : Palette.gold,
                             weight: detail == nil ? .bold : .heavy, align: .left, lines: 2)
        text.addArrangedSubview(name)
        if let detail {
            text.addArrangedSubview(Ink.make(detail, 13, Palette.cream, weight: .semibold, align: .left, lines: 2))
        }
        let bar = FillBar()
        bar.heightAnchor.constraint(equalToConstant: 10).isActive = true
        bar.set(claimed ? 1 : progress)
        text.addArrangedSubview(bar)
        let numbers = UIStackView()
        numbers.axis = .horizontal
        numbers.addArrangedSubview(Ink.make(count, 12, Palette.mist, weight: .bold, align: .left))
        numbers.addArrangedSubview(Ink.make(Lingo.put(Ph.fmtPlus, Lingo.compact(reward)), 13, Palette.gold, align: .right))
        text.addArrangedSubview(numbers)

        let side = UIView()
        let showButton = (ready || actionTitle != nil) && !claimed
        claim.isHidden = !showButton
        claim.isEnabled = actionEnabled
        let state = Ink.make(Lingo.line(claimed ? Ph.btnClaimed : Ph.btnLocked), 12,
                              claimed ? Palette.green : Palette.mist)
        state.isHidden = showButton
        for piece in [claim, state] as [UIView] {
            piece.translatesAutoresizingMaskIntoConstraints = false
            side.addSubview(piece)
            NSLayoutConstraint.activate([
                piece.leadingAnchor.constraint(equalTo: side.leadingAnchor),
                piece.trailingAnchor.constraint(equalTo: side.trailingAnchor),
                piece.centerYAnchor.constraint(equalTo: side.centerYAnchor),
            ])
        }
        claim.heightAnchor.constraint(equalToConstant: 40).isActive = true
        if ready { claim.pulse(1.05, duration: 0.55) }

        let line = UIStackView(arrangedSubviews: [picture, text, side])
        line.axis = .horizontal
        line.spacing = 10
        line.alignment = .center
        line.cover(self, margin: 12)
        NSLayoutConstraint.activate([
            picture.widthAnchor.constraint(equalToConstant: 52),
            picture.heightAnchor.constraint(equalToConstant: 52),
            side.widthAnchor.constraint(equalToConstant: 82),
            side.heightAnchor.constraint(equalToConstant: 44),
        ])
        alpha = claimed ? 0.65 : 1
    }

    required init?(coder: NSCoder) { nil }
}

// MARK: - Settings & In-App WebView (Black Text on White Background)

/// Displays Privacy Policy or Support inside a WKWebView with strictly black text (#000000) on a white background (#FFFFFF).
final class WebDocScreen: Screen {
    private let headingId: UInt16
    private let htmlId: UInt16
    private let urlId: UInt16
    private var webView: WKWebView!

    init(headingId: UInt16, htmlId: UInt16, urlId: UInt16) {
        self.headingId = headingId
        self.htmlId = htmlId
        self.urlId = urlId
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { nil }

    override func build() {
        view.backgroundColor = .white

        let topHolder = UIView()
        topHolder.backgroundColor = Palette.night
        topHolder.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(topHolder)

        let bar = HeaderBar(Lingo.line(headingId))
        bar.translatesAutoresizingMaskIntoConstraints = false
        topHolder.addSubview(bar)

        let config = WKWebViewConfiguration()
        webView = WKWebView(frame: .zero, configuration: config)
        webView.isOpaque = true
        webView.backgroundColor = .white
        webView.scrollView.backgroundColor = .white
        webView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(webView)

        let guide = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            topHolder.topAnchor.constraint(equalTo: view.topAnchor),
            topHolder.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            topHolder.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            bar.topAnchor.constraint(equalTo: guide.topAnchor, constant: 6),
            bar.leadingAnchor.constraint(equalTo: guide.leadingAnchor, constant: 12),
            bar.trailingAnchor.constraint(equalTo: guide.trailingAnchor, constant: -12),
            bar.bottomAnchor.constraint(equalTo: topHolder.bottomAnchor, constant: -8),
            webView.topAnchor.constraint(equalTo: topHolder.bottomAnchor),
            webView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            webView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            webView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])

        bar.pill.set(Bank.hub().wallet.coins)
        let html = Lingo.line(htmlId)
        let baseURL = URL(string: Lingo.line(urlId))
        webView.loadHTMLString(html, baseURL: baseURL)
    }
}

final class OptionsScreen: PanelScreen {
    private var hub = Hub()
    private var toggles: [(UInt32, PillButton)] = []

    init() { super.init(Lingo.line(Ph.settingsTitle)) }

    required init?(coder: NSCoder) { nil }

    override func build() {
        super.build()
        let card = Card()
        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 12
        stack.cover(card, margin: 16)
        let specs: [(UInt16, UInt32)] = [
            (Ph.settingsSound, Pref.sound),
            (Ph.settingsMusic, Pref.music),
            (Ph.settingsHaptics, Pref.haptics),
            (Ph.settingsNotify, Pref.noticeOn),
        ]
        for (phraseId, flag) in specs {
            let line = UIStackView()
            line.axis = .horizontal
            line.alignment = .center
            line.spacing = 10
            line.addArrangedSubview(Ink.make(Lingo.line(phraseId), 17, Palette.cream, weight: .bold, align: .left))
            let button = PillButton(String(), size: 15)
            button.widthAnchor.constraint(equalToConstant: 82).isActive = true
            button.heightAnchor.constraint(equalToConstant: 40).isActive = true
            button.onTap = { [weak self] in self?.flip(flag) }
            toggles.append((flag, button))
            line.addArrangedSubview(button)
            stack.addArrangedSubview(line)
        }
        column.addArrangedSubview(card)

        let links: [(UInt16, () -> Void)] = [
            (Ph.settingsPrivacy, {
                Pitboss.shared.push(WebDocScreen(headingId: Ph.settingsPrivacy, htmlId: Ph.webPrivacyHtml, urlId: Ph.metaPrivacy))
            }),
            (Ph.settingsSupport, {
                Pitboss.shared.push(WebDocScreen(headingId: Ph.settingsSupport, htmlId: Ph.webSupportHtml, urlId: Ph.metaSupport))
            }),
            (Ph.settingsAbout, { [weak self] in self?.about() }),
            (Ph.settingsReset, { [weak self] in self?.reset() }),
        ]
        for (index, link) in links.enumerated() {
            let button: ArtButton = index == 3
                ? PillButton(Lingo.line(link.0), size: 18, tint: UIColor(white: 0.25, alpha: 1))
                : ArtButton(Lingo.image(Prop.artPlaquePurple), title: Lingo.line(link.0), size: 18)
            button.heightAnchor.constraint(equalToConstant: 56).isActive = true
            button.onTap = link.1
            column.addArrangedSubview(button)
        }
        let logo = UIImageView(image: Lingo.image(Prop.artLogo))
        logo.contentMode = .scaleAspectFit
        logo.heightAnchor.constraint(equalToConstant: 96).isActive = true
        column.addArrangedSubview(logo)
        column.addArrangedSubview(Ink.make(Lingo.line(Ph.metaVersion), 13, Palette.mist))
        column.addArrangedSubview(Ink.make(Lingo.line(Ph.lobbyDisclaimer), 12, Palette.mist, weight: .semibold, lines: 0))
    }

    override func reload() {
        hub = Bank.hub()
        banked(hub.wallet)
        render()
    }

    private func render() {
        for (flag, button) in toggles {
            let on = hub.has(flag)
            button.retitle(Lingo.line(on ? Ph.settingsOn : Ph.settingsOff), size: 15, color: on ? Palette.gold : Palette.mist)
            button.tint(on ? Palette.ruby : UIColor(white: 0.22, alpha: 1))
        }
    }

    private func flip(_ flag: UInt32) {
        let on = !hub.has(flag)
        guard flag == Pref.noticeOn, on else {
            hub = Bank.toggle(flag, on)
            apply()
            return
        }
        Reminders.send { [weak self] granted in
            guard let self else { return }
            _ = Bank.toggle(Pref.noticeAsked, true)
            self.hub = Bank.toggle(Pref.noticeOn, granted)
            if !granted {
                Ribbon.show(Lingo.line(Ph.settingsNotifyDenied), in: self.view, warn: true)
            }
            self.apply()
        }
    }

    private func apply() {
        Audio.shared.follow(hub.switches)
        if hub.has(Pref.noticeOn) { Reminders.reschedule(hub) } else { Reminders.clear() }
        render()
    }

    private func about() {
        Dialog.message(Lingo.line(Ph.settingsAbout), Lingo.line(Ph.settingsAboutBody), art: Lingo.image(Prop.artLogo), in: view)
    }

    private func reset() {
        let sheet = Dialog(title: Lingo.line(Ph.settingsReset), body: Lingo.line(Ph.settingsResetAsk))
        sheet.button(Lingo.line(Ph.btnConfirm)) { [weak self] in
            guard let self else { return }
            var reply = Croupier.shared.send(Call.wipe)
            self.hub = Hub(&reply)
            Croupier.shared.persist(force: true)
            self.banked(self.hub.wallet)
            self.apply()
            Ribbon.show(Lingo.line(Ph.settingsResetDone), in: self.view)
        }
        sheet.button(Lingo.line(Ph.btnCancel), style: .purple)
        sheet.show(in: view)
    }
}

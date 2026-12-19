import UIKit
import WebKit

// MARK: - Daily Tasks, 25 Badges & Player Ledger Screen

@objc(YuleHallOfFameController)
final class HallOfFamePane: Screen {
    private let header = StageHeaderView(TextVault.line(Ph.trophyTitle))
    private let tabMissions = SolsticePillControl(TextVault.line(Ph.trophyTabMissions), size: 14, tint: Palette.wine)
    private let tabBadges = SolsticePillControl(TextVault.line(Ph.trophyTabTrophies), size: 14, tint: Palette.plum)
    private let tabStats = SolsticePillControl(TextVault.line(Ph.trophyTabStats), size: 14, tint: Palette.plum)
    private let scroll = UIScrollView()
    private let stack = UIStackView()
    private var currentTab: Int

    init(tab: Int = 0) {
        currentTab = tab
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { nil }

    override func viewDidLoad() {
        super.viewDidLoad()
        SnowfallBackdropView(dim: 0.45).cover(view)

        let tabs = UIStackView(arrangedSubviews: [tabMissions, tabBadges, tabStats])
        tabs.axis = .horizontal
        tabs.distribution = .fillEqually
        tabs.spacing = 8

        tabMissions.onTap = { [weak self] in self?.switchTab(0) }
        tabBadges.onTap = { [weak self] in self?.switchTab(1) }
        tabStats.onTap = { [weak self] in self?.switchTab(2) }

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
            stack.widthAnchor.constraint(lessThanOrEqualToConstant: 420),
        ])
        switchTab(currentTab)
    }

    private func switchTab(_ idx: Int) {
        currentTab = idx
        tabMissions.tint(idx == 0 ? Palette.wine : Palette.plum)
        tabBadges.tint(idx == 1 ? Palette.wine : Palette.plum)
        tabStats.tint(idx == 2 ? Palette.wine : Palette.plum)
        reload()
    }

    private func reload() {
        stack.arrangedSubviews.forEach {
            stack.removeArrangedSubview($0)
            $0.removeFromSuperview()
        }
        switch currentTab {
        case 0: buildMissions()
        case 1: buildAchievements()
        default: buildStats()
        }
    }

    private func buildMissions() {
        var r = SleighBridge.shared.send(Call.missions)
        let mf = MissionsFrame(&r)
        header.pill.set(mf.wallet.coins)

        let resetLbl = Ink.make(TextVault.put(Ph.missionResets, TextVault.timer(mf.secs)), 13, Palette.gold, weight: .bold)
        stack.addArrangedSubview(resetLbl)

        let kindIds: [UInt16] = [
            Ph.missionKind0, Ph.missionKind1, Ph.missionKind2, Ph.missionKind3,
            Ph.missionKind4, Ph.missionKind5, Ph.missionKind6, Ph.missionKind7,
        ]
        for (idx, m) in mf.list.enumerated() {
            let row = Card(tint: Palette.plum, border: m.ready ? Palette.green : Palette.gold, radius: 14)
            let phrase = kindIds[min(kindIds.count - 1, max(0, m.kind))]
            let desc = Ink.make(TextVault.put(phrase, TextVault.money(m.target)), 14, Palette.cream, weight: .heavy, align: .left, lines: 2)
            let bar = GlacierGaugeBar().sized(nil, 12)
            bar.set(Float(Double(m.progress) / Double(max(1, m.target))))
            let prog = Ink.make(
                TextVault.put(Ph.fmtScorePair, TextVault.put(Ph.fmtSlash, TextVault.compact(m.progress), TextVault.compact(m.target)), TextVault.put(Ph.fmtPlus, TextVault.compact(m.reward))),
                12, Palette.gold, weight: .bold, align: .left
            )

            let btnTitle = m.claimed
                ? TextVault.line(Ph.missionClaimed)
                : (m.ready ? TextVault.line(Ph.missionClaim) : TextVault.line(Ph.missionGo))
            let btn = SolsticePillControl(btnTitle, size: 13, tint: m.ready ? Palette.green : Palette.wine).sized(86, 36)
            btn.isEnabled = m.ready && !m.claimed
            btn.onTap = { [weak self] in
                guard let self else { return }
                var cr = SleighBridge.shared.send(Call.missionClaim, Chit.one(UInt8(idx)))
                let ok = cr.bit()
                let grant = cr.u64()
                SleighBridge.shared.persist()
                if ok {
                    Audio.shared.play(.coin)
                    Audio.shared.celebrate()
                    Shout.show(TextVault.put(Ph.fmtPlus, TextVault.money(grant)), look: .gold, in: self.view, size: 34)
                }
                self.reload()
            }

            let left = UIStackView(arrangedSubviews: [desc, bar, prog])
            left.axis = .vertical
            left.spacing = 4
            let h = UIStackView(arrangedSubviews: [left, btn])
            h.axis = .horizontal
            h.spacing = 10
            h.alignment = .center
            h.cover(row, margin: 12)
            stack.addArrangedSubview(row)
        }
    }

    private func buildAchievements() {
        var r = SleighBridge.shared.send(Call.achievements)
        let af = AchievementsFrame(&r)
        header.pill.set(af.wallet.coins)

        let titles: [UInt16] = [
            Ph.ach0Title, Ph.ach1Title, Ph.ach2Title, Ph.ach3Title, Ph.ach4Title,
            Ph.ach5Title, Ph.ach6Title, Ph.ach7Title, Ph.ach8Title, Ph.ach9Title,
            Ph.ach10Title, Ph.ach11Title, Ph.ach12Title, Ph.ach13Title, Ph.ach14Title,
            Ph.ach15Title, Ph.ach16Title, Ph.ach17Title, Ph.ach18Title, Ph.ach19Title,
            Ph.ach20Title, Ph.ach21Title, Ph.ach22Title, Ph.ach23Title, Ph.ach24Title,
        ]
        let descs: [UInt16] = [
            Ph.ach0Desc, Ph.ach1Desc, Ph.ach2Desc, Ph.ach3Desc, Ph.ach4Desc,
            Ph.ach5Desc, Ph.ach6Desc, Ph.ach7Desc, Ph.ach8Desc, Ph.ach9Desc,
            Ph.ach10Desc, Ph.ach11Desc, Ph.ach12Desc, Ph.ach13Desc, Ph.ach14Desc,
            Ph.ach15Desc, Ph.ach16Desc, Ph.ach17Desc, Ph.ach18Desc, Ph.ach19Desc,
            Ph.ach20Desc, Ph.ach21Desc, Ph.ach22Desc, Ph.ach23Desc, Ph.ach24Desc,
        ]
        for (idx, a) in af.list.enumerated() {
            let row = Card(tint: Palette.plum, border: a.ready ? Palette.green : Palette.gold, radius: 14)
            let tId = titles[min(titles.count - 1, idx)]
            let dId = descs[min(descs.count - 1, idx)]
            let title = Ink.goldLabel(TextVault.line(tId), 17)
            title.textAlignment = .left
            let body = Ink.make(TextVault.put(dId, TextVault.money(a.need)), 13, Palette.cream, weight: .semibold, align: .left, lines: 2)
            let bar = GlacierGaugeBar().sized(nil, 10)
            bar.set(Float(Double(a.have) / Double(max(1, a.need))))
            let rewardLbl = Ink.make(TextVault.put(Ph.fmtPlus, TextVault.compact(a.reward)), 12, Palette.gold, weight: .bold, align: .left)

            let btnTitle = a.claimed
                ? TextVault.line(Ph.achDone)
                : (a.ready ? TextVault.line(Ph.achClaim) : TextVault.put(Ph.fmtSlash, TextVault.compact(a.have), TextVault.compact(a.need)))
            let btn = SolsticePillControl(btnTitle, size: 12, tint: a.ready ? Palette.green : Palette.wine).sized(88, 36)
            btn.isEnabled = a.ready && !a.claimed
            btn.onTap = { [weak self] in
                guard let self else { return }
                var cr = SleighBridge.shared.send(Call.achClaim, Chit.one(UInt8(idx)))
                let ok = cr.bit()
                let grant = cr.u64()
                SleighBridge.shared.persist()
                if ok {
                    Audio.shared.play(.big)
                    Audio.shared.celebrate()
                    Shout.show(TextVault.put(Ph.fmtPlus, TextVault.money(grant)), look: .gold, in: self.view, size: 34)
                }
                self.reload()
            }

            let left = UIStackView(arrangedSubviews: [title, body, bar, rewardLbl])
            left.axis = .vertical
            left.spacing = 4
            let h = UIStackView(arrangedSubviews: [left, btn])
            h.axis = .horizontal
            h.spacing = 10
            h.alignment = .center
            h.cover(row, margin: 12)
            stack.addArrangedSubview(row)
        }
    }

    private func buildStats() {
        var r = SleighBridge.shared.send(Call.stats)
        let sf = StatsFrame(&r)
        header.pill.set(sf.wallet.coins)

        let labels: [UInt16] = [
            Ph.statSpins, Ph.statWins, Ph.statBiggest, Ph.statEarned, Ph.statFree,
            Ph.statHold, Ph.statPick, Ph.statBestMult, Ph.statStreak, Ph.statWheel,
            Ph.statScratch, Ph.statGamble, Ph.statTourneyPts, Ph.statChallengesWon, Ph.statPracticeSpins,
        ]
        for (idx, phrase) in labels.enumerated() where idx < sf.values.count {
            let row = Card(tint: Palette.plum, border: Palette.gold, radius: 12)
            let name = Ink.make(TextVault.line(phrase), 14, Palette.cream, weight: .bold, align: .left)
            let val = Ink.make(TextVault.money(sf.values[idx]), 15, Palette.gold, weight: .black, align: .right)
            let h = UIStackView(arrangedSubviews: [name, val])
            h.axis = .horizontal
            h.cover(row, margin: 12)
            stack.addArrangedSubview(row)
        }
    }
}

// MARK: - Options, Privacy Policy & Player Support Screen

@objc(YuleWorkshopPrefsController)
final class WorkshopPrefsPane: Screen {
    private let header = StageHeaderView(TextVault.line(Ph.optTitle))
    private let stack = UIStackView()
    private var hub = Hub()

    override func viewDidLoad() {
        super.viewDidLoad()
        SnowfallBackdropView(dim: 0.45).cover(view)

        let scroll = UIScrollView()
        scroll.showsVerticalScrollIndicator = false
        stack.axis = .vertical
        stack.spacing = 10

        for v in [header, scroll] as [UIView] {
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
            scroll.topAnchor.constraint(equalTo: header.bottomAnchor, constant: 10),
            scroll.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scroll.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scroll.bottomAnchor.constraint(equalTo: g.bottomAnchor),
            stack.topAnchor.constraint(equalTo: scroll.topAnchor, constant: 4),
            stack.bottomAnchor.constraint(equalTo: scroll.bottomAnchor, constant: -20),
            stack.centerXAnchor.constraint(equalTo: scroll.centerXAnchor),
            stack.widthAnchor.constraint(equalTo: scroll.widthAnchor, constant: -28),
            stack.widthAnchor.constraint(lessThanOrEqualToConstant: 420),
        ])
        reload()
    }

    private func reload() {
        hub = Bank.hub()
        Audio.shared.follow(hub.switches)
        header.pill.set(hub.wallet.coins)

        stack.arrangedSubviews.forEach {
            stack.removeArrangedSubview($0)
            $0.removeFromSuperview()
        }

        let toggles: [(UInt16, UInt32)] = [
            (Ph.optSound, Pref.sound),
            (Ph.optMusic, Pref.music),
            (Ph.optHaptics, Pref.haptics),
            (Ph.optTurbo, Pref.turbo),
            (Ph.slotPracticeToggle, Pref.practice),
        ]
        for item in toggles {
            let on = hub.has(item.1)
            let row = Card(tint: Palette.plum, border: Palette.frost, radius: 14)
            let lbl = Ink.make(TextVault.line(item.0), 16, Palette.cream, weight: .heavy, align: .left)
            let btn = SolsticePillControl(TextVault.line(on ? Ph.optOn : Ph.optOff), size: 14, tint: on ? Palette.green : Palette.wine).sized(78, 38)
            btn.onTap = { [weak self] in
                guard let self else { return }
                self.hub = Bank.toggle(item.1, !on)
                self.reload()
            }
            let h = UIStackView(arrangedSubviews: [lbl, btn])
            h.axis = .horizontal
            h.alignment = .center
            h.cover(row, margin: 12)
            stack.addArrangedSubview(row)
        }

        let privacyBtn = SolsticePillControl(TextVault.line(Ph.optPrivacyBtn), size: 16, tint: Palette.wine).sized(nil, 48)
        privacyBtn.onTap = { [weak self] in
            self?.presentDoc(title: TextVault.line(Ph.privacyTitle), body: TextVault.line(Ph.privacyBody))
        }
        stack.addArrangedSubview(privacyBtn)

        let supportBtn = SolsticePillControl(TextVault.line(Ph.optSupportBtn), size: 16, tint: Palette.plum).sized(nil, 48)
        supportBtn.onTap = { [weak self] in
            self?.presentDoc(title: TextVault.line(Ph.supportTitle), body: TextVault.line(Ph.supportBody))
        }
        stack.addArrangedSubview(supportBtn)

        let about = Card(tint: Palette.plum, border: Palette.frost, radius: 14)
        let aTitle = Ink.goldLabel(TextVault.line(Ph.optAboutTitle), 18)
        let aBody = Ink.make(TextVault.line(Ph.optAboutBody), 13, Palette.cream, weight: .semibold, lines: 0)
        let aCol = UIStackView(arrangedSubviews: [aTitle, aBody])
        aCol.axis = .vertical
        aCol.spacing = 6
        aCol.cover(about, margin: 14)
        stack.addArrangedSubview(about)

        let resetBtn = FrostArtControl(TextVault.image(Prop.artPlaquePurple), title: TextVault.line(Ph.optReset), size: 15, color: Palette.amber).sized(nil, 46)
        resetBtn.onTap = { [weak self] in self?.confirmReset() }
        stack.addArrangedSubview(resetBtn)
    }

    private func presentDoc(title: String, body: String) {
        let vc = PolicyReaderPane(docTitle: title, docBody: body)
        present(vc, animated: true)
    }

    private func confirmReset() {
        let d = Dialog(title: TextVault.line(Ph.optResetConfirmTitle), body: TextVault.line(Ph.optResetConfirmBody))
        d.button(TextVault.line(Ph.optResetConfirmYes), style: .red) { [weak self] in
            _ = SleighBridge.shared.send(Call.wipe)
            _ = Bank.toggle(Pref.adult, true)
            self?.reload()
        }
        d.button(TextVault.line(Ph.btnCancel), style: .purple)
        d.show(in: view)
    }
}

// MARK: - Offline HTML Document Viewer (WKWebView — Black text on White background)

@objc(YulePolicyReaderController)
final class PolicyReaderPane: UIViewController {
    private let docTitle: String
    private let docBody: String

    init(docTitle: String, docBody: String) {
        self.docTitle = docTitle
        self.docBody = docBody
        super.init(nibName: nil, bundle: nil)
        modalPresentationStyle = .pageSheet
    }

    required init?(coder: NSCoder) { nil }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .white
        overrideUserInterfaceStyle = .light

        let bar = UIView()
        bar.backgroundColor = UIColor(white: 0.96, alpha: 1)
        let titleLabel = UILabel()
        titleLabel.text = docTitle
        titleLabel.font = UIFont.systemFont(ofSize: 18, weight: .bold)
        titleLabel.textColor = .black

        let closeBtn = UIButton(type: .system)
        closeBtn.setTitle(TextVault.line(Ph.btnClose), for: .normal)
        closeBtn.titleLabel?.font = UIFont.systemFont(ofSize: 16, weight: .semibold)
        closeBtn.addTarget(self, action: #selector(onDocDoneTap), for: .touchUpInside)

        let divider = UIView()
        divider.backgroundColor = UIColor(white: 0.85, alpha: 1)

        let web = WKWebView()
        web.isOpaque = true
        web.backgroundColor = .white
        web.scrollView.backgroundColor = .white
        web.loadHTMLString(docBody, baseURL: nil)


        for v in [bar, titleLabel, closeBtn, divider, web] as [UIView] {
            v.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview(v)
        }
        let g = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            bar.topAnchor.constraint(equalTo: g.topAnchor),
            bar.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            bar.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            bar.heightAnchor.constraint(equalToConstant: 52),
            titleLabel.leadingAnchor.constraint(equalTo: bar.leadingAnchor, constant: 18),
            titleLabel.centerYAnchor.constraint(equalTo: bar.centerYAnchor),
            closeBtn.trailingAnchor.constraint(equalTo: bar.trailingAnchor, constant: -18),
            closeBtn.centerYAnchor.constraint(equalTo: bar.centerYAnchor),
            divider.topAnchor.constraint(equalTo: bar.bottomAnchor),
            divider.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            divider.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            divider.heightAnchor.constraint(equalToConstant: 1),
            web.topAnchor.constraint(equalTo: divider.bottomAnchor),
            web.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            web.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            web.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])
    }

    @objc private func onDocDoneTap() {
        dismiss(animated: true)
    }
}

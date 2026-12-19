import UIKit

/// Interface icon indices for `TextVault.icon`.
enum Icon {
    static let crown = 0
    static let flag = 1
    static let shield = 2
    static let clock = 3
    static let cup = 4
    static let medal = 5
    static let paper = 6
    static let chest = 7
    static let gem = 8
}

extension Prop {
    static var artHero: Int { artLogo }
    static var artSlotBg: Int { artBackdrop }
    static var artWheel: Int { artIcon0 }
    static var artChestClosed: Int { artIcon7 }
    static var artChestOpen: Int { artIcon8 }
    static var artSoundOn: Int { artSound }
    static var artSoundOff: Int { artMute }
}

extension Ph {
    static var appTitle: UInt16 { metaTitle }
    static var appSubtitle: UInt16 { lobbyWorkshopSub }
    static var loadPreparing: UInt16 { introLoading }
    static var loadShuffling: UInt16 { slotGoodluck }
    static var loadReady: UInt16 { btnReady }

    static var ageBadge: UInt16 { gateTitle }
    static var ageTitle: UInt16 { gateTitle }
    static var ageBody: UInt16 { gateBody }
    static var ageNote: UInt16 { lobbyDisclaimer }
    static var ageConfirm: UInt16 { gateConfirm }
    static var ageDecline: UInt16 { gateDecline }
    static var ageBlockedTitle: UInt16 { gateTitle }
    static var ageBlockedBody: UInt16 { gateRefused }

    static var lobbyRefillBtn: UInt16 { btnFree }
    static var lobbyChoose: UInt16 { lobbyMachines }
    static var lobbyPlay: UInt16 { btnPlay }
    static var lobbyReady: UInt16 { btnReady }
    static var lobbyWheel: UInt16 { tileWheel }
    static var lobbyDaily: UInt16 { tileDaily }
    static var lobbyHourly: UInt16 { tileHourly }
    static var lobbyScratch: UInt16 { tileScratch }
    static var lobbyVault: UInt16 { tileVault }
    static var lobbyTourney: UInt16 { tileTourney }
    static var lobbyChallenge: UInt16 { tileBlitz }
    static var lobbyTrophies: UInt16 { tileTrophies }
    static var lobbyRankFmt: UInt16 { fmtRank }

    static var mach0Title: UInt16 { machineName0 }
    static var mach1Title: UInt16 { machineName1 }
    static var mach2Title: UInt16 { machineName2 }
    static var mach0Sub: UInt16 { machineBlurb0 }
    static var mach1Sub: UInt16 { machineBlurb1 }
    static var mach2Sub: UInt16 { machineBlurb2 }
    static var mach0Badge: UInt16 { navMap }
    static var mach1Badge: UInt16 { holdTitle }
    static var mach2Badge: UInt16 { pickTitle0 }
    static var machLock: UInt16 { lobbyUnlock }

    static var fmtSlash: UInt16 { fmtOf }

    static var roadSub: UInt16 { roadHint }
    static var roadSpinsCount: UInt16 { stat0 }
    static var roadClaimBtn: UInt16 { btnClaim }
    static var roadDone: UInt16 { btnClaimed }
    static var roadLocked: UInt16 { btnLocked }
    static var roadNeedSpins: UInt16 { roadNeed }
    static var roadStage0: UInt16 { achTitle0 }
    static var roadStage1: UInt16 { achTitle1 }
    static var roadStage2: UInt16 { achTitle2 }
    static var roadStage3: UInt16 { achTitle3 }
    static var roadStage4: UInt16 { achTitle4 }
    static var roadStage5: UInt16 { achTitle5 }
    static var roadStage6: UInt16 { achTitle6 }
    static var roadStage7: UInt16 { achTitle7 }
    static var roadStage8: UInt16 { achTitle8 }
    static var roadStage9: UInt16 { achTitle9 }

    static var refillTitle: UInt16 { btnFree }
    static var refillBody: UInt16 { lobbyRefill }
    static var hourlyWait: UInt16 { wheelWait }
    static var hourlyClaimedTitle: UInt16 { tileHourly }
    static var hourlyClaimedBody: UInt16 { hourlyWon }

    static var dailyClaimBtn: UInt16 { btnClaim }
    static var dailyTitle: UInt16 { streakTitle }
    static var dailySubtitle: UInt16 { streakHint }
    static var dailyDay: UInt16 { streakDay }
    static var dailyDone: UInt16 { btnClaimed }
    static var dailyNextIn: UInt16 { streakWait }

    static var wheelSpinBtn: UInt16 { wheelSpin }
    static var wheelSub: UInt16 { wheelHint }

    static var scratchBuy: UInt16 { scratchGet }
    static var scratchSub: UInt16 { scratchHint }
    static var scratchTap: UInt16 { scratchReveal }
    static var scratchWin: UInt16 { scratchWon }

    static var vaultTitle: UInt16 { pickTitle1 }
    static var vaultSub: UInt16 { pickHint1 }
    static var vaultWait: UInt16 { pickWait }
    static var pickPicksLeft: UInt16 { pickLeft }

    static var arenaTabTourney: UInt16 { tabTourney }
    static var arenaTabChallenge: UInt16 { tabBlitz }
    static var arenaTabRoad: UInt16 { tabRoad }

    static var tourneySub: UInt16 { tourneyHint }
    static var tourneyEndsIn: UInt16 { tourneyTime }
    static var tourneyRankLabel: UInt16 { fmtRank }
    static var tourneyPoints: UInt16 { fmtPts }
    static var tourneyClaimBtn: UInt16 { btnClaim }
    static var tourneyNewBtn: UInt16 { tourneyNew }

    static var rival0: UInt16 { tourneyRival0 }
    static var rival1: UInt16 { tourneyRival1 }
    static var rival2: UInt16 { tourneyRival2 }
    static var rival3: UInt16 { tourneyRival3 }
    static var rival4: UInt16 { tourneyRival4 }
    static var rival5: UInt16 { achTitle1 }
    static var rival6: UInt16 { achTitle3 }
    static var rival7: UInt16 { achTitle4 }
    static var rival8: UInt16 { achTitle6 }
    static var rival9: UInt16 { achTitle7 }
    static var rival10: UInt16 { achTitle9 }
    static var rival11: UInt16 { achTitle10 }
    static var rival12: UInt16 { achTitle12 }
    static var rival13: UInt16 { achTitle14 }
    static var rival14: UInt16 { achTitle18 }
    static var rival15: UInt16 { achTitle19 }

    static var challengeSub: UInt16 { blitzHint }
    static var challenge0Title: UInt16 { blitzName0 }
    static var challenge1Title: UInt16 { blitzName1 }
    static var challenge2Title: UInt16 { blitzName2 }
    static var challenge3Title: UInt16 { blitzName3 }
    static var challenge0Desc: UInt16 { blitzDesc0 }
    static var challenge1Desc: UInt16 { blitzDesc1 }
    static var challenge2Desc: UInt16 { blitzDesc2 }
    static var challenge3Desc: UInt16 { blitzDesc3 }
    static var challengeTimeLeft: UInt16 { blitzActive }
    static var challengeClaimBtn: UInt16 { btnClaim }
    static var challengeActiveBadge: UInt16 { blitzReady }
    static var challengeStartBtn: UInt16 { blitzStart }
    static var challengeDoneBanner: UInt16 { blitzReady }

    static var trophyTitle: UInt16 { trophiesTitle }
    static var trophyTabMissions: UInt16 { tabMissions }
    static var trophyTabTrophies: UInt16 { tabAchievements }
    static var trophyTabStats: UInt16 { tabStats }

    static var missionResets: UInt16 { missionsRefresh }
    static var missionKind0: UInt16 { mission0 }
    static var missionKind1: UInt16 { mission1 }
    static var missionKind2: UInt16 { mission2 }
    static var missionKind3: UInt16 { mission3 }
    static var missionKind4: UInt16 { mission4 }
    static var missionKind5: UInt16 { mission5 }
    static var missionKind6: UInt16 { mission6 }
    static var missionKind7: UInt16 { mission7 }
    static var missionClaimed: UInt16 { btnClaimed }
    static var missionClaim: UInt16 { btnClaim }
    static var missionGo: UInt16 { btnLocked }

    static var ach0Title: UInt16 { achTitle0 }
    static var ach1Title: UInt16 { achTitle1 }
    static var ach2Title: UInt16 { achTitle2 }
    static var ach3Title: UInt16 { achTitle3 }
    static var ach4Title: UInt16 { achTitle4 }
    static var ach5Title: UInt16 { achTitle5 }
    static var ach6Title: UInt16 { achTitle6 }
    static var ach7Title: UInt16 { achTitle7 }
    static var ach8Title: UInt16 { achTitle8 }
    static var ach9Title: UInt16 { achTitle9 }
    static var ach10Title: UInt16 { achTitle10 }
    static var ach11Title: UInt16 { achTitle11 }
    static var ach12Title: UInt16 { achTitle12 }
    static var ach13Title: UInt16 { achTitle13 }
    static var ach14Title: UInt16 { achTitle14 }
    static var ach15Title: UInt16 { achTitle15 }
    static var ach16Title: UInt16 { achTitle16 }
    static var ach17Title: UInt16 { achTitle17 }
    static var ach18Title: UInt16 { achTitle18 }
    static var ach19Title: UInt16 { achTitle19 }
    static var ach20Title: UInt16 { achTitle20 }
    static var ach21Title: UInt16 { achTitle21 }
    static var ach22Title: UInt16 { achTitle22 }
    static var ach23Title: UInt16 { achTitle23 }
    static var ach24Title: UInt16 { achTitle24 }

    static var ach0Desc: UInt16 { achSpins }
    static var ach1Desc: UInt16 { achSpins }
    static var ach2Desc: UInt16 { achSpins }
    static var ach3Desc: UInt16 { achSpins }
    static var ach4Desc: UInt16 { achWon }
    static var ach5Desc: UInt16 { achWon }
    static var ach6Desc: UInt16 { achWon }
    static var ach7Desc: UInt16 { achBig }
    static var ach8Desc: UInt16 { achBig }
    static var ach9Desc: UInt16 { achBig }
    static var ach10Desc: UInt16 { achCascade }
    static var ach11Desc: UInt16 { achFree }
    static var ach12Desc: UInt16 { achFree }
    static var ach13Desc: UInt16 { achHold }
    static var ach14Desc: UInt16 { achHold }
    static var ach15Desc: UInt16 { achCascade }
    static var ach16Desc: UInt16 { achCascade }
    static var ach17Desc: UInt16 { achLevel }
    static var ach18Desc: UInt16 { achLevel }
    static var ach19Desc: UInt16 { achLevel }
    static var ach20Desc: UInt16 { achJackpot }
    static var ach21Desc: UInt16 { achWheel }
    static var ach22Desc: UInt16 { achScratch }
    static var ach23Desc: UInt16 { achGamble }
    static var ach24Desc: UInt16 { achPicks }
    static var achClaim: UInt16 { btnClaim }

    static var statSpins: UInt16 { stat0 }
    static var statWins: UInt16 { stat2 }
    static var statBiggest: UInt16 { stat3 }
    static var statEarned: UInt16 { stat1 }
    static var statFree: UInt16 { stat5 }
    static var statHold: UInt16 { stat6 }
    static var statPick: UInt16 { stat7 }
    static var statBestMult: UInt16 { stat19 }
    static var statStreak: UInt16 { stat13 }
    static var statWheel: UInt16 { stat8 }
    static var statScratch: UInt16 { stat9 }
    static var statGamble: UInt16 { stat10 }
    static var statTourneyPts: UInt16 { stat15 }
    static var statChallengesWon: UInt16 { stat14 }
    static var statPracticeSpins: UInt16 { stat16 }

    static var optTitle: UInt16 { settingsTitle }
    static var optSound: UInt16 { settingsSound }
    static var optMusic: UInt16 { settingsMusic }
    static var optHaptics: UInt16 { settingsHaptics }
    static var optTurbo: UInt16 { slotTurboOn }
    static var optOn: UInt16 { settingsOn }
    static var optOff: UInt16 { settingsOff }
    static var optPrivacyBtn: UInt16 { settingsPrivacy }
    static var optSupportBtn: UInt16 { settingsSupport }
    static var optAboutTitle: UInt16 { settingsAbout }
    static var optAboutBody: UInt16 { settingsAboutBody }
    static var optReset: UInt16 { settingsReset }
    static var optResetConfirmTitle: UInt16 { settingsReset }
    static var optResetConfirmBody: UInt16 { settingsResetAsk }
    static var optResetConfirmYes: UInt16 { btnConfirm }
    static var privacyTitle: UInt16 { settingsPrivacy }
    static var privacyBody: UInt16 { webPrivacyHtml }
    static var supportTitle: UInt16 { settingsSupport }
    static var supportBody: UInt16 { webSupportHtml }

    static var slotPracticeToggle: UInt16 { slotPracticeReal }
    static var slotPracticeBadge: UInt16 { slotPracticeTag }
    static var slotVolLow: UInt16 { slotVol0 }
    static var slotVolMed: UInt16 { slotVol1 }
    static var slotVolHigh: UInt16 { slotVol2 }
    static var slotVolExtreme: UInt16 { slotVol3 }
    static var slotTapSpin: UInt16 { slotGoodluck }
    static var slotTapStop: UInt16 { slotStop }
    static var slotTurbo: UInt16 { slotSpeed2 }
    static var slotCascadeMult: UInt16 { slotCascade }
    static var slotTotalWin: UInt16 { slotWin }
    static var slotNoWin: UInt16 { slotGoodluck }

    static var autoBtnStopFmt: UInt16 { autoLeft }
    static var autoSub: UInt16 { slotVolTitle }
    static var autoCountLabel: UInt16 { autoSpins }
    static var autoStopFeature: UInt16 { autoBig }
    static var autoStopSingleWin: UInt16 { autoWinLimit }
    static var autoStopLoss: UInt16 { autoLoss }
    static var autoNoLimit: UInt16 { autoLimitOff }
    static var autoStartBtn: UInt16 { autoStart }

    static var errLowCoins: UInt16 { slotNoCoins }
    static var lvlUpSub: UInt16 { slotLevelup }
    static var freeBanner: UInt16 { slotFreeTitle }
    static var freeIntroSub: UInt16 { slotFreeAward }
    static var freeStartBtn: UInt16 { btnStart }
    static var freeCompleteTitle: UInt16 { slotFreeTitle }
    static var freeCompleteSub: UInt16 { slotFreeWon }
    static var freeCollectBtn: UInt16 { btnCollect }

    static var shoutUltra: UInt16 { slotBig5 }
    static var shoutMega: UInt16 { slotBig2 }
    static var shoutBig: UInt16 { slotBig1 }

    static var holdRollBtn: UInt16 { btnPlay }
    static var holdSub: UInt16 { holdHint }
    static var holdMini: UInt16 { jp0 }
    static var holdMinor: UInt16 { jp1 }
    static var holdMajor: UInt16 { jp2 }
    static var holdCollect: UInt16 { btnCollect }


    static var gambleRed: UInt16 { gambleCrown }
    static var gambleBlack: UInt16 { gambleShield }
    static var gambleCollect: UInt16 { btnCollect }
    static var gambleSub: UInt16 { gambleBody }
    static var gambleNext: UInt16 { gambleTake }

    static var payTitle: UInt16 { infoTitle }
    static var payModeLines: UInt16 { infoLinesRule }
    static var payModeWays: UInt16 { infoWays }
    static var payWildDesc: UInt16 { infoWild0 }
    static var payScatterDesc: UInt16 { infoFree }
    static var payGemDesc: UInt16 { infoHold }
    static var payCascadeDesc: UInt16 { infoLinesRule }
    static var payDisclaimer: UInt16 { infoNote }
}

/// Lexicon, masked asset names and number formatting.
enum TextVault {
    private static var lines = [UInt16: String]()
    private static var names = [Int: String]()
    private static var pictures = [Int: UIImage]()

    static func line(_ id: UInt16) -> String {
        if let cached = lines[id] { return cached }
        var reply = SleighBridge.shared.send(Call.text, Chit.word(id))
        let text = String(decoding: reply.blob(), as: UTF8.self)
        if !text.isEmpty { lines[id] = text }
        return text
    }

    static func put(_ id: UInt16, _ values: String...) -> String {
        values.enumerated().reduce(line(id)) { text, item in
            let mark = Character(Unicode.Scalar(UInt8(0x11 + item.offset)))
            return text.replacingOccurrences(of: String(mark), with: item.element)
        }
    }

    static func preload() {
        var reply = SleighBridge.shared.send(Call.textCount)
        let total = reply.u32()
        lines.reserveCapacity(Int(total))
        var id: UInt16 = 0
        while UInt32(id) < total {
            _ = line(id)
            id += 1
        }
    }

    static func unmask(_ row: Int) -> String {
        if let cached = names[row] { return cached }
        guard row >= 0, row < Prop.masked.count else { return String() }
        var k = UInt8(truncatingIfNeeded: UInt32(row) &* 0x4D &+ 0xC3)
        let plain = Prop.masked[row].map { c -> UInt8 in
            let p = c ^ k
            let rot = (k >> 5) | (k << 3)
            k = rot &+ c &+ 0x37
            return p
        }
        let text = String(decoding: plain, as: UTF8.self)
        names[row] = text
        return text
    }

    static func image(_ row: Int) -> UIImage? {
        if let cached = pictures[row] { return cached }
        let found = UIImage(named: unmask(row))
        if let found { pictures[row] = found }
        return found
    }

    static func reel(_ symbol: Int) -> UIImage? {
        let list = Prop.artReelList
        return image(list[min(list.count - 1, max(0, symbol))])
    }

    static func icon(_ index: Int) -> UIImage? {
        let list = Prop.artIconList
        return image(list[min(list.count - 1, max(0, index))])
    }

    static func levelBadge(_ index: Int) -> UIImage? {
        let list = Prop.artLvlList
        return image(list[min(list.count - 1, max(0, index))])
    }

    static func prefetch(_ rows: [Int], then done: @escaping () -> Void = {}) {
        let wanted = rows.map { (row: $0, name: unmask($0)) }
        DispatchQueue.global(qos: .userInitiated).async {
            var ready = [(Int, UIImage)]()
            for item in wanted {
                guard let picture = UIImage(named: item.name) else { continue }
                ready.append((item.row, picture.preparingForDisplay() ?? picture))
            }
            DispatchQueue.main.async {
                ready.forEach { pictures[$0.0] = $0.1 }
                done()
            }
        }
    }

    static func money(_ amount: UInt64) -> String {
        let digits = Array(String(amount))
        let separator = line(Ph.fmtGroup)
        var out = String()
        for (i, digit) in digits.enumerated() {
            if i > 0, (digits.count - i) % 3 == 0 { out += separator }
            out.append(digit)
        }
        return out
    }

    static func compact(_ amount: UInt64) -> String {
        let scales: [(UInt64, UInt64, UInt16)] = [
            (1_000_000_000, 1_000_000_000, Ph.fmtB),
            (1_000_000, 1_000_000, Ph.fmtM),
            (10_000, 1_000, Ph.fmtK),
        ]
        guard let scale = scales.first(where: { amount >= $0.0 }) else { return money(amount) }
        let tenths = (amount * 10 + scale.1 / 2) / scale.1
        var figure = String(tenths / 10)
        if tenths % 10 != 0, tenths < 1000 { figure += line(Ph.fmtDot) + String(tenths % 10) }
        return put(scale.2, figure)
    }

    static func timer(_ seconds: Int) -> String {
        let s = max(0, seconds)
        let pad = { (n: Int) -> String in (n < 10 ? String(0) : String()) + String(n) }
        if s >= 3600 { return put(Ph.fmtHms, String(s / 3600), pad(s / 60 % 60), pad(s % 60)) }
        return put(Ph.fmtMs, pad(s / 60), pad(s % 60))
    }

    static func mult(_ value: UInt32) -> String { put(Ph.fmtX, String(value)) }
}

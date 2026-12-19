import Foundation

// Readers for every frame the YuleCore engine sends back (Little-Endian).

enum Matrix {
    static let cols = 5
    static let rows = 4
    static let cells = 20
    static func cell(_ reel: Int, _ row: Int) -> Int { reel * rows + row }
}

enum Pref {
    static let haptics: UInt32 = 0x01
    static let sound: UInt32 = 0x04
    static let turbo: UInt32 = 0x10
    static let music: UInt32 = 0x20
    static let adult: UInt32 = 0x80
    static let practice: UInt32 = 0x100
}

enum Feature {
    static let none: UInt8 = 0
    static let free: UInt8 = 1
    static let hold: UInt8 = 2
    static let pick: UInt8 = 3
}

enum Refusal {
    static let locked: UInt8 = 1
    static let coins: UInt8 = 2
    static let busy: UInt8 = 3
}

struct Wallet {
    var coins: UInt64 = 0
    var level = 1
    var xp: UInt64 = 0
    var need: UInt64 = 1

    init() {}

    init(_ s: inout Receipt) {
        coins = s.u64()
        level = Int(s.u32())
        xp = s.u64()
        need = max(1, s.u64())
    }

    var progress: Float { Float(Double(xp) / Double(need)) }
}

struct MachineGate {
    var unlock: Int
    var open: Bool
}

struct Hub {
    var wallet = Wallet()
    var betSeat = 0
    var maxSeat = 0
    var bets: [UInt64] = []
    var switches: UInt32 = 0
    var volatility = 1
    var hourlySecs = 0
    var hourlyPrize: UInt64 = 0
    var wheelSecs = 0
    var scratchSecs = 0
    var vaultSecs = 0
    var dailyReady = false
    var dailySecs = 0
    var missionsReady = 0
    var achievementsReady = 0
    var refillOK = false
    var machines: [MachineGate] = []
    var freeLeft = 0
    var holdActive = false
    var pickActive = false
    var pickSource = 0
    var spins: UInt64 = 0
    var biggest: UInt64 = 0
    var tourneyScore: UInt64 = 0
    var tourneyRank = 1
    var tourneySecs = 0
    var challengeActive = false
    var challengeSecs = 0
    var challengeReady = 0
    var roadReady = 0
    var frostCharge = 20

    init() {}

    init(_ s: inout Receipt) {
        wallet = Wallet(&s)
        betSeat = s.small()
        maxSeat = s.small()
        bets = (0..<s.len16()).map { _ in s.u64() }
        switches = s.u32()
        hourlySecs = Int(s.u32())
        hourlyPrize = s.u64()
        wheelSecs = Int(s.u32())
        scratchSecs = Int(s.u32())
        vaultSecs = Int(s.u32())
        dailyReady = s.bit()
        dailySecs = Int(s.u32())
        missionsReady = s.small()
        achievementsReady = s.small()
        refillOK = s.bit()
        machines = (0..<s.len16()).map { _ in MachineGate(unlock: Int(s.u32()), open: s.bit()) }
        freeLeft = Int(s.u32())
        holdActive = s.bit()
        pickActive = s.bit()
        pickSource = s.small()
        spins = s.u64()
        biggest = s.u64()
        volatility = s.small()
        tourneyRank = max(1, s.small() + 1)
        tourneySecs = Int(s.u32())
        challengeActive = s.bit()
        challengeSecs = Int(s.u32())
        challengeReady = s.bit() ? 1 : 0
        roadReady = s.small()
        frostCharge = s.small()
    }

    var bet: UInt64 { bets.indices.contains(betSeat) ? bets[betSeat] : 0 }
    func has(_ bit: UInt32) -> Bool { (switches & bit) == bit }
}

struct Win {
    var kind: UInt8
    var line: Int
    var symbol: Int
    var count: Int
    var ways: Int
    var mask: UInt32
    var amount: UInt64
}

struct Step {
    var grid: [Int]
    var mult: UInt32
    var pay: UInt64
    var cleared: UInt32
    var wins: [Win]
}

struct SpinFrame {
    var ok = false
    var refusal: UInt8 = 0
    var machine = 0
    var bet: UInt64 = 0
    var free = false
    var practice = false
    var volatility = 1
    var steps: [Step] = []
    var scatters = 0
    var scatterMask: UInt32 = 0
    var scatterPay: UInt64 = 0
    var gemMask: UInt32 = 0
    var total: UInt64 = 0
    var feature: UInt8 = 0
    var freeAward = 0
    var freeLeft = 0
    var freeTotal = 0
    var freeWin: UInt64 = 0
    var freeOver = false
    var gambleOK = false
    var tier = 0
    var levelUps = 0
    var levelBonus: UInt64 = 0
    var maxSeat = 0
    var missionsReady = 0
    var tourneyScore: UInt64 = 0
    var tourneyRank = 1
    var challengeActive = false
    var challengeSecs = 0
    var challengeProgress: UInt64 = 0
    var challengeTarget: UInt64 = 1
    var challengeDone = false
    var frostCharge = 0
    var blizzardMult = 1
    var blizzardBonus: UInt64 = 0
    var wallet = Wallet()

    init(_ s: inout Receipt) {
        ok = s.bit()
        refusal = s.u8()
        guard ok else {
            wallet = Wallet(&s)
            return
        }
        machine = s.small()
        bet = s.u64()
        free = s.bit()
        steps = (0..<s.len16()).map { _ in
            let grid = s.chunk(Matrix.cells).map { Int($0) }
            let mult = s.u32()
            let pay = s.u64()
            let cleared = s.u32()
            let wins = (0..<s.len16()).map { _ in
                Win(
                    kind: s.u8(), line: s.small(), symbol: s.small(), count: s.small(),
                    ways: Int(s.u16()), mask: s.u32(), amount: s.u64()
                )
            }
            return Step(grid: grid, mult: mult, pay: pay, cleared: cleared, wins: wins)
        }
        scatters = s.small()
        scatterMask = s.u32()
        scatterPay = s.u64()
        gemMask = s.u32()
        total = s.u64()
        feature = s.u8()
        freeAward = Int(s.u32())
        freeLeft = Int(s.u32())
        freeTotal = Int(s.u32())
        freeWin = s.u64()
        freeOver = s.bit()
        gambleOK = s.bit()
        tier = s.small()
        levelUps = Int(s.u32())
        levelBonus = s.u64()
        maxSeat = s.small()
        missionsReady = s.small()
        volatility = s.small()
        practice = s.bit()
        tourneyScore = s.u64()
        tourneyRank = max(1, s.small() + 1)
        challengeActive = s.bit()
        challengeSecs = Int(s.u32())
        challengeProgress = s.u64()
        challengeTarget = max(1, s.u64())
        challengeDone = s.bit()
        frostCharge = s.small()
        blizzardMult = max(1, s.small())
        blizzardBonus = s.u64()
        wallet = Wallet(&s)
    }
}

struct GambleFrame {
    var ok: Bool
    var face: Int
    var won: Bool
    var pot: UInt64
    var rounds: Int
    var more: Bool
    var wallet: Wallet

    init(_ s: inout Receipt) {
        ok = s.bit()
        face = s.small()
        won = s.bit()
        pot = s.u64()
        rounds = s.small()
        more = s.bit()
        wallet = Wallet(&s)
    }
}

struct HoldFrame {
    var active = false
    var bet: UInt64 = 0
    var respins = 0
    var values: [UInt64] = []
    var tags: [Int] = []
    var fresh: UInt32 = 0
    var grand = false
    var done = false
    var total: UInt64 = 0
    var paid: UInt64 = 0
    var jackpots: [UInt64] = []
    var wallet = Wallet()

    init() {}

    init(_ s: inout Receipt) {
        active = s.bit()
        bet = s.u64()
        respins = s.small()
        let count = s.len16()
        for _ in 0..<count {
            values.append(s.u64())
            tags.append(s.small())
        }
        fresh = s.u32()
        grand = s.bit()
        done = s.bit()
        total = s.u64()
        paid = s.u64()
        jackpots = (0..<4).map { _ in s.u64() }
        wallet = Wallet(&s)
    }
}

struct PickFrame {
    var active = false
    var source = 0
    var unit: UInt64 = 0
    var opened: [Bool] = []
    var prizes: [UInt64] = []
    var picksLeft = 0
    var total: UInt64 = 0
    var done = false
    var finished = false
    var wallet = Wallet()

    init() {}

    init(_ s: inout Receipt) {
        active = s.bit()
        source = s.small()
        unit = s.u64()
        let count = s.len16()
        for _ in 0..<count {
            opened.append(s.bit())
            prizes.append(s.u64())
        }
        picksLeft = s.small()
        total = s.u64()
        done = s.bit()
        finished = s.bit()
        wallet = Wallet(&s)
    }
}

struct WheelFrame {
    var secs = 0
    var prizes: [UInt64] = []
    var wallet = Wallet()

    init() {}

    init(_ s: inout Receipt) {
        secs = Int(s.u32())
        prizes = (0..<s.len16()).map { _ in s.u64() }
        wallet = Wallet(&s)
    }
}

struct ScratchFrame {
    var secs = 0
    var prizes: [UInt64] = []
    var wallet = Wallet()

    init() {}

    init(_ s: inout Receipt) {
        secs = Int(s.u32())
        prizes = (0..<s.len16()).map { _ in s.u64() }
        wallet = Wallet(&s)
    }
}

struct StreakFrame {
    var ready = false
    var claimed = 0
    var secs = 0
    var prizes: [UInt64] = []
    var wallet = Wallet()

    init() {}

    init(_ s: inout Receipt) {
        ready = s.bit()
        claimed = s.small()
        secs = Int(s.u32())
        prizes = (0..<s.len16()).map { _ in s.u64() }
        wallet = Wallet(&s)
    }
}

struct Mission {
    var kind: Int
    var target: UInt64
    var progress: UInt64
    var reward: UInt64
    var claimed: Bool
    var ready: Bool
}

struct MissionsFrame {
    var secs: Int
    var list: [Mission]
    var wallet: Wallet

    init(_ s: inout Receipt) {
        secs = Int(s.u32())
        list = (0..<s.len16()).map { _ in
            Mission(
                kind: s.small(), target: s.u64(), progress: s.u64(),
                reward: s.u64(), claimed: s.bit(), ready: s.bit()
            )
        }
        wallet = Wallet(&s)
    }
}

struct Achievement {
    var stat: Int
    var need: UInt64
    var have: UInt64
    var reward: UInt64
    var claimed: Bool
    var ready: Bool
}

struct AchievementsFrame {
    var list: [Achievement]
    var wallet: Wallet

    init(_ s: inout Receipt) {
        list = (0..<s.len16()).map { _ in
            Achievement(
                stat: s.small(), need: s.u64(), have: s.u64(),
                reward: s.u64(), claimed: s.bit(), ready: s.bit()
            )
        }
        wallet = Wallet(&s)
    }
}

struct StatsFrame {
    var values: [UInt64]
    var achieved: Int
    var achievable: Int
    var wallet: Wallet

    init(_ s: inout Receipt) {
        values = (0..<s.len16()).map { _ in s.u64() }
        achieved = Int(s.u32())
        achievable = Int(s.u32())
        wallet = Wallet(&s)
    }
}

struct TourneyEntry {
    var rivalIndex: Int
    var score: UInt64
    var isPlayer: Bool
    var rank: Int
    var prize: UInt64
}

struct TourneyFrame {
    var secs: Int
    var playerScore: UInt64
    var playerRank: Int
    var reward: UInt64
    var claimed: Bool
    var canClaim: Bool
    var board: [TourneyEntry]
    var wallet: Wallet

    init(_ s: inout Receipt) {
        secs = Int(s.u32())
        playerScore = s.u64()
        playerRank = max(1, s.small() + 1)
        claimed = s.bit()
        canClaim = s.bit()
        reward = s.u64()
        let count = s.len16()
        var entries: [TourneyEntry] = []
        var prizes: [UInt64] = []
        for _ in 0..<count {
            let rIdx = s.small()
            let rScore = s.u64()
            let rPrize = s.u64()
            prizes.append(rPrize)
            entries.append(TourneyEntry(rivalIndex: rIdx, score: rScore, isPlayer: false, rank: 1, prize: 0))
        }
        entries.append(TourneyEntry(rivalIndex: 0, score: playerScore, isPlayer: true, rank: playerRank, prize: reward))
        entries.sort { a, b in
            if a.score != b.score { return a.score > b.score }
            return a.isPlayer
        }
        for idx in entries.indices {
            entries[idx].rank = idx + 1
            entries[idx].prize = idx < prizes.count ? prizes[idx] : 0
        }
        board = entries
        wallet = Wallet(&s)
    }
}

struct ChallengeSpec {
    var kind: Int
    var target: UInt64
    var duration: Int
    var reward: UInt64
    var active: Bool
    var progress: UInt64
    var secs: Int
    var done: Bool
    var claimed: Bool
}

struct ChallengesFrame {
    var activeIndex: Int
    var secs: Int
    var progress: UInt64
    var target: UInt64
    var done: Bool
    var claimed: Bool
    var list: [ChallengeSpec]
    var wallet: Wallet

    init(_ s: inout Receipt) {
        let isActive = s.bit()
        let currentKind = s.small()
        secs = Int(s.u32())
        progress = s.u64()
        target = max(1, s.u64())
        done = s.bit()
        claimed = s.bit()
        activeIndex = isActive ? currentKind : 99
        let count = s.len16()
        var specs: [ChallengeSpec] = []
        for idx in 0..<count {
            let kind = s.small()
            let duration = Int(s.u32())
            let specTarget = max(1, s.u64())
            let reward = s.u64()
            let rowActive = isActive && idx == currentKind
            specs.append(ChallengeSpec(
                kind: kind,
                target: specTarget,
                duration: duration,
                reward: reward,
                active: rowActive,
                progress: rowActive ? progress : 0,
                secs: rowActive ? secs : duration,
                done: rowActive && done,
                claimed: rowActive && claimed
            ))
        }
        list = specs
        wallet = Wallet(&s)
    }
}

struct RoadStage {
    var stage: Int
    var needSpins: UInt64
    var haveSpins: UInt64
    var reward: UInt64
    var unlocked: Bool
    var claimed: Bool
    var ready: Bool
}

struct RoadFrame {
    var spins: UInt64
    var stages: [RoadStage]
    var wallet: Wallet

    init(_ s: inout Receipt) {
        spins = s.u64()
        stages = (0..<s.len16()).map { _ in
            let idx = s.small()
            let need = max(1, s.u64())
            let have = s.u64()
            let reward = s.u64()
            let claimed = s.bit()
            let ready = s.bit()
            return RoadStage(
                stage: idx,
                needSpins: need,
                haveSpins: have,
                reward: reward,
                unlocked: have >= need,
                claimed: claimed,
                ready: ready
            )
        }
        wallet = Wallet(&s)
    }
}

struct PaySymbol {
    enum Role: Int { case pay, wild, scatter, gem }
    var symbol: Int
    var role: Role
    var pays: [UInt64]
}

struct PaytableFrame {
    var mode: Int
    var unlock: Int
    var bet: UInt64
    var symbols: [PaySymbol]
    var lines: [[Int]]
    var freeAward: [Int]
    var retrigger: Int
    var freeMult: Int
    var jackpots: [UInt64]
    var cascades: [UInt32]

    init(_ s: inout Receipt) {
        mode = s.small()
        unlock = Int(s.u32())
        bet = s.u64()
        symbols = (0..<s.len16()).map { _ in
            PaySymbol(symbol: s.small(), role: PaySymbol.Role(rawValue: s.small()) ?? .pay,
                      pays: (0..<3).map { _ in s.u64() })
        }
        lines = (0..<s.len16()).map { _ in s.chunk(Matrix.cols).map { Int($0) } }
        freeAward = (0..<3).map { _ in Int(s.u32()) }
        retrigger = Int(s.u32())
        freeMult = Int(s.u32())
        jackpots = (0..<4).map { _ in s.u64() }
        cascades = (0..<s.len16()).map { _ in s.u32() }
        _ = Wallet(&s)
    }

    static func fetch(_ machine: Int) -> PaytableFrame {
        var chit = Chit()
        chit.u8(UInt8(machine))
        var reply = SleighBridge.shared.send(Call.paytable, chit)
        return PaytableFrame(&reply)
    }
}

enum Bank {
    static func hub() -> Hub {
        var reply = SleighBridge.shared.send(Call.hub)
        return Hub(&reply)
    }

    static func toggle(_ flag: UInt32, _ on: Bool) -> Hub {
        var chit = Chit()
        chit.u32(flag)
        chit.bit(on)
        var reply = SleighBridge.shared.send(Call.toggle, chit)
        let hub = Hub(&reply)
        SleighBridge.shared.persist(force: true)
        return hub
    }

    static func setVolatility(_ vol: Int) -> Hub {
        var reply = SleighBridge.shared.send(Call.setVolatility, Chit.one(UInt8(max(0, min(3, vol)))))
        let hub = Hub(&reply)
        SleighBridge.shared.persist(force: true)
        return hub
    }
}

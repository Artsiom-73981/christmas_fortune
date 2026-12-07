import Foundation

/// Outgoing argument buffer, big-endian.
struct Chit {
    private(set) var bytes: [UInt8] = []

    private mutating func put<T: FixedWidthInteger>(_ value: T) {
        var be = value.bigEndian
        Swift.withUnsafeBytes(of: &be) { bytes += $0 }
    }

    mutating func u8(_ value: UInt8) { bytes.append(value) }
    mutating func bit(_ on: Bool) { bytes.append(on ? 0xB1 : 0x4E) }
    mutating func u16(_ value: UInt16) { put(value) }
    mutating func u32(_ value: UInt32) { put(value) }
    mutating func i32(_ value: Int32) { put(value) }
    mutating func i64(_ value: Int64) { put(value) }

    static func one(_ value: UInt8) -> Chit {
        Chit(bytes: [value])
    }

    static func word(_ value: UInt16) -> Chit {
        var chit = Chit()
        chit.u16(value)
        return chit
    }
}

/// Incoming reply cursor, big-endian. Past the end every read yields zero.
struct Receipt {
    private let data: [UInt8]
    private var at: Int

    init(_ data: [UInt8], from start: Int = 0) {
        self.data = data
        at = start
    }

    private mutating func next<T: FixedWidthInteger>(_: T.Type) -> T {
        let size = MemoryLayout<T>.size
        guard at + size <= data.count else {
            at = data.count
            return 0
        }
        var value: T = 0
        for byte in data[at..<at + size] { value = value << 8 | T(byte) }
        at += size
        return value
    }

    mutating func u8() -> UInt8 { next(UInt8.self) }
    mutating func bit() -> Bool { u8() & 0x80 != 0 }
    mutating func small() -> Int { Int(u8()) }
    mutating func u16() -> UInt16 { next(UInt16.self) }
    mutating func u32() -> UInt32 { next(UInt32.self) }
    mutating func u64() -> UInt64 { next(UInt64.self) }
    mutating func len16() -> Int { Int(u16()) }
    mutating func blob() -> [UInt8] { chunk(len16()) }

    mutating func chunk(_ size: Int) -> [UInt8] {
        let end = min(data.count, at + max(0, size))
        defer { at = end }
        return Array(data[min(at, end)..<end])
    }
}

enum Call {
    static let hello: UInt32 = 0x68E4
    static let hub: UInt32 = 0x2BA9
    static let setBet: UInt32 = 0xB222
    static let setVolatility: UInt32 = 0xC419
    static let spin: UInt32 = 0x719F
    static let gamble: UInt32 = 0x7EB0
    static let gambleEnd: UInt32 = 0x8225
    static let holdView: UInt32 = 0x120E
    static let holdStep: UInt32 = 0xBEBB
    static let pickView: UInt32 = 0x63BC
    static let pickChoose: UInt32 = 0x5CE1
    static let vaultOpen: UInt32 = 0x4F3A
    static let wheelView: UInt32 = 0x3617
    static let wheelSpin: UInt32 = 0x5408
    static let scratchView: UInt32 = 0xE7DD
    static let scratchPlay: UInt32 = 0xB5A6
    static let dailyView: UInt32 = 0x03B3
    static let dailyClaim: UInt32 = 0x8B94
    static let hourlyClaim: UInt32 = 0x7F19
    static let missions: UInt32 = 0x9152
    static let missionClaim: UInt32 = 0x638F
    static let achievements: UInt32 = 0x5660
    static let achClaim: UInt32 = 0x4E95
    static let stats: UInt32 = 0x1E3E
    static let toggle: UInt32 = 0xA1AB
    static let wipe: UInt32 = 0xE06C
    static let save: UInt32 = 0x9251
    static let text: UInt32 = 0x886A
    static let textCount: UInt32 = 0x0A07
    static let refill: UInt32 = 0x85B8
    static let paytable: UInt32 = 0x964D
    static let freeView: UInt32 = 0x2BD6
    static let tourneyView: UInt32 = 0xD101
    static let tourneyClaim: UInt32 = 0xD102
    static let tourneyNew: UInt32 = 0xD103
    static let challengeView: UInt32 = 0xD201
    static let challengeStart: UInt32 = 0xD202
    static let challengeClaim: UInt32 = 0xD203
    static let roadView: UInt32 = 0xD301
    static let roadClaim: UInt32 = 0xD302
}

final class Croupier {
    static let shared = Croupier()

    private var table: OpaquePointer?
    private var sessionKey: UInt64 = 0
    private var upCount: UInt64 = 0
    private var downCount: UInt64 = 0
    private var unsaved = false
    private var savedAt: TimeInterval = 0

    private static let golden: UInt64 = 0xD1B5_4A32_D192_ED03
    private static let step: UInt64 = 0xA076_1D64_78BD_642F
    private static let dirUp: UInt64 = 0x13C6_A5F0_2B9D_4E87
    private static let dirDown: UInt64 = 0x6E01_D97B_C482_3FA5

    var running: Bool { table != nil }

    func boot() {
        if running { return }
        let save = [UInt8]((try? Data(contentsOf: Croupier.saveFile)) ?? Data())
        var seed = UInt64.random(in: .min ... .max)
        seed ^= UInt64(ProcessInfo.processInfo.systemUptime * 1e6)
        var key: UInt64 = 0
        table = save.withUnsafeBufferPointer { px_rise($0.baseAddress, $0.count, seed, &key) }
        sessionKey = key
    }

    func send(_ code: UInt32, _ args: Chit = Chit()) -> Receipt {
        guard let table else { return Receipt([]) }
        var request = Chit()
        request.i32(Int32(TimeZone.current.secondsFromGMT()))
        request.i64(Int64(Date().timeIntervalSince1970))
        var payload = request.bytes + args.bytes
        Croupier.stir(&payload, sessionKey, upCount, Croupier.dirUp)
        upCount &+= 1

        var size = 0
        guard let raw = payload.withUnsafeBufferPointer({ px_deal(table, code, $0.baseAddress, $0.count, &size) }) else {
            return Receipt([])
        }
        var reply = [UInt8](UnsafeBufferPointer(start: raw, count: size))
        px_shed(raw, size)
        Croupier.stir(&reply, sessionKey, downCount, Croupier.dirDown)
        downCount &+= 1

        if reply.count > 2, reply[2] & 1 == 1 { unsaved = true }
        return Receipt(reply, from: 3)
    }

    func persist(force: Bool = false) {
        guard running, unsaved || force else { return }
        let now = ProcessInfo.processInfo.systemUptime
        guard force || now - savedAt >= 2 else { return }
        var reply = send(Call.save)
        let blob = reply.blob()
        if blob.isEmpty { return }
        let file = Croupier.saveFile
        let folder = file.deletingLastPathComponent()
        if !FileManager.default.fileExists(atPath: folder.path) {
            try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        }
        if (try? Data(blob).write(to: file, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])) != nil {
            unsaved = false
            savedAt = now
        }
    }

    private static var saveFile: URL {
        let root = (try? FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true))
            ?? FileManager.default.temporaryDirectory
        return root.appendingPathComponent(Lingo.unmask(Prop.fileSave))
    }

    private static func mix(_ input: UInt64) -> UInt64 {
        var z = input
        z ^= z >> 27
        z = z &* 0x3C79_AC49_2BA7_B653
        z ^= z >> 33
        z = z &* 0x1C69_B3F7_4AC4_AE35
        return z ^ (z >> 27)
    }

    private static func stir(_ bytes: inout [UInt8], _ key: UInt64, _ seq: UInt64, _ dir: UInt64) {
        let base = ((key << 13) | (key >> 51)) ^ (seq &* step) ^ dir
        var word: UInt64 = 0
        for i in bytes.indices {
            if i & 7 == 0 { word = mix(base &+ UInt64(i / 8 + 1) &* golden) }
            bytes[i] ^= UInt8(truncatingIfNeeded: word >> UInt64((i & 7) * 8))
        }
    }
}

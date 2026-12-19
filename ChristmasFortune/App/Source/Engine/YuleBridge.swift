import Foundation

/// Outgoing argument buffer, little-endian (matches `yulecore::wire::Slate`).
struct Chit {
    private(set) var bytes: [UInt8] = []

    private mutating func put<T: FixedWidthInteger>(_ value: T) {
        var le = value.littleEndian
        Swift.withUnsafeBytes(of: &le) { bytes += $0 }
    }

    mutating func u8(_ value: UInt8) { bytes.append(value) }
    mutating func bit(_ on: Bool) { bytes.append(on ? 0xD5 : 0x2A) }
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

/// Incoming reply cursor, little-endian (matches `yulecore::wire::Spool`).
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
        for (shift, byte) in data[at..<at + size].enumerated() {
            value |= T(byte) << (shift * 8)
        }
        at += size
        return value
    }

    mutating func u8() -> UInt8 { next(UInt8.self) }
    mutating func bit() -> Bool { u8() == 0xD5 }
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
    static let hello: UInt32 = 0x3A11
    static let hub: UInt32 = 0x3A12
    static let setBet: UInt32 = 0x3B01
    static let setVolatility: UInt32 = 0x3B02
    static let spin: UInt32 = 0x3C10
    static let gamble: UInt32 = 0x3C20
    static let gambleEnd: UInt32 = 0x3C21
    static let holdView: UInt32 = 0x3D10
    static let holdStep: UInt32 = 0x3D11
    static let pickView: UInt32 = 0x3E10
    static let pickChoose: UInt32 = 0x3E11
    static let vaultOpen: UInt32 = 0x3E12
    static let wheelView: UInt32 = 0x3F10
    static let wheelSpin: UInt32 = 0x3F11
    static let scratchView: UInt32 = 0x4010
    static let scratchPlay: UInt32 = 0x4011
    static let dailyView: UInt32 = 0x4110
    static let dailyClaim: UInt32 = 0x4111
    static let hourlyClaim: UInt32 = 0x4112
    static let missions: UInt32 = 0x4210
    static let missionClaim: UInt32 = 0x4211
    static let achievements: UInt32 = 0x4310
    static let achClaim: UInt32 = 0x4311
    static let stats: UInt32 = 0x4312
    static let toggle: UInt32 = 0x4410
    static let wipe: UInt32 = 0x4411
    static let save: UInt32 = 0x4412
    static let text: UInt32 = 0x4510
    static let textCount: UInt32 = 0x4511
    static let refill: UInt32 = 0x4610
    static let paytable: UInt32 = 0x4611
    static let freeView: UInt32 = 0x4612
    static let tourneyView: UInt32 = 0x4710
    static let tourneyClaim: UInt32 = 0x4711
    static let tourneyNew: UInt32 = 0x4712
    static let challengeView: UInt32 = 0x4810
    static let challengeStart: UInt32 = 0x4811
    static let challengeClaim: UInt32 = 0x4812
    static let roadView: UInt32 = 0x4910
    static let roadClaim: UInt32 = 0x4911
}

final class SleighBridge {
    static let shared = SleighBridge()

    private var engineHandle: OpaquePointer?
    private var sessionKey: UInt64 = 0
    private var upCount: UInt64 = 0
    private var downCount: UInt64 = 0
    private var unsaved = false
    private var savedAt: TimeInterval = 0

    private static let weyl: UInt64 = 0x9E37_79B9_7F4A_7C15
    private static let delta: UInt64 = 0x7F4A_7C15_9E37_79B9
    private static let dirUp: UInt64 = 0x45D9_F3B3_71A8_C629
    private static let dirDown: UInt64 = 0xB83A_29C7_E164_5D0F

    var running: Bool { engineHandle != nil }

    func boot() {
        if running { return }
        let save = [UInt8]((try? Data(contentsOf: SleighBridge.saveFile)) ?? Data())
        var seed = UInt64.random(in: .min ... .max)
        seed ^= UInt64(ProcessInfo.processInfo.systemUptime * 1e6)
        var key: UInt64 = 0
        engineHandle = save.withUnsafeBufferPointer { yc_session_init($0.baseAddress, $0.count, seed, &key) }
        sessionKey = key
    }

    func send(_ code: UInt32, _ args: Chit = Chit()) -> Receipt {
        guard let engineHandle else { return Receipt([]) }
        var request = Chit()
        request.i32(Int32(TimeZone.current.secondsFromGMT()))
        request.i64(Int64(Date().timeIntervalSince1970))
        var payload = request.bytes + args.bytes
        SleighBridge.stir(&payload, sessionKey, upCount, SleighBridge.dirUp)
        upCount &+= 1

        var size = 0
        guard let raw = payload.withUnsafeBufferPointer({
            yc_session_dispatch(engineHandle, code, $0.baseAddress, $0.count, &size)
        }) else {
            return Receipt([])
        }
        var reply = [UInt8](UnsafeBufferPointer(start: raw, count: size))
        yc_buffer_release(raw, size)
        SleighBridge.stir(&reply, sessionKey, downCount, SleighBridge.dirDown)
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
        let file = SleighBridge.saveFile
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
        return root.appendingPathComponent(TextVault.unmask(Prop.fileSave))
    }

    private static func mix(_ input: UInt64) -> UInt64 {
        var z = input
        z ^= z >> 30
        z = z &* 0xBF58_476D_1CE4_E5B9
        z ^= z >> 27
        z = z &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }

    private static func stir(_ bytes: inout [UInt8], _ key: UInt64, _ seq: UInt64, _ dir: UInt64) {
        let rotKey = (key >> 19) | (key << 45)
        let base = rotKey ^ (seq &* delta) ^ dir
        var word: UInt64 = 0
        for i in bytes.indices {
            if i & 7 == 0 {
                word = mix(base &+ UInt64(i / 8 + 1) &* weyl)
            }
            let lane = UInt8(truncatingIfNeeded: word >> UInt64((i & 7) * 8))
            let shift = UInt8((i + Int(truncatingIfNeeded: seq)) & 3)
            let rotated = shift == 0 ? lane : ((lane << shift) | (lane >> (8 - shift)))
            bytes[i] ^= rotated
        }
    }
}

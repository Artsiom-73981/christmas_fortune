import AVFoundation
import UIKit

enum Sfx: CaseIterable {
    case click, spin, stop, win, big, coin, bonus, tick, lose

    var leaf: Int {
        switch self {
        case .click: return Prop.sndClick
        case .spin: return Prop.sndSpin
        case .stop: return Prop.sndStop
        case .win: return Prop.sndWin
        case .big: return Prop.sndBig
        case .coin: return Prop.sndCoin
        case .bonus: return Prop.sndBonus
        case .tick: return Prop.sndTick
        case .lose: return Prop.sndLose
        }
    }
}

/// Effects, the music bed and haptics, all gated by the player's switches.
final class Audio {
    static let shared = Audio()

    private var pools: [Sfx: [AVAudioPlayer]] = [:]
    private var music: AVAudioPlayer?
    private var effectsOn = true
    private var musicOn = true
    private var hapticsOn = true
    private let tap = UIImpactFeedbackGenerator(style: .light)
    private let thud = UIImpactFeedbackGenerator(style: .medium)
    private let cheer = UINotificationFeedbackGenerator()

    /// Loads every file. Called off the main thread during boot.
    func prepare() {
        try? AVAudioSession.sharedInstance().setCategory(.ambient, options: [.mixWithOthers])
        try? AVAudioSession.sharedInstance().setActive(true)
        let wav = Lingo.unmask(Prop.extWav)
        var loaded: [Sfx: [AVAudioPlayer]] = [:]
        for cue in Sfx.allCases {
            guard let url = Bundle.main.url(forResource: Lingo.unmask(cue.leaf), withExtension: wav) else { continue }
            let copies = cue == .tick || cue == .stop || cue == .click ? 3 : 2
            loaded[cue] = (0..<copies).compactMap { _ in
                let player = try? AVAudioPlayer(contentsOf: url)
                player?.prepareToPlay()
                return player
            }
        }
        var bed: AVAudioPlayer?
        if let url = Bundle.main.url(
            forResource: Lingo.unmask(Prop.sndMusic), withExtension: Lingo.unmask(Prop.extMusic)
        ) {
            bed = try? AVAudioPlayer(contentsOf: url)
            bed?.numberOfLoops = -1
            bed?.volume = 0.32
            bed?.prepareToPlay()
        }
        DispatchQueue.main.async {
            self.pools = loaded
            self.music = bed
            self.applyMusic()
        }
    }

    func follow(_ switches: UInt32) {
        effectsOn = switches & Pref.sound != 0
        musicOn = switches & Pref.music != 0
        hapticsOn = switches & Pref.haptics != 0
        applyMusic()
    }

    var effectsEnabled: Bool { effectsOn }

    func play(_ cue: Sfx, volume: Float = 1) {
        guard effectsOn, let pool = pools[cue] else { return }
        let player = pool.first { !$0.isPlaying } ?? pool.first
        player?.currentTime = 0
        player?.volume = volume
        player?.play()
    }

    func buzz(_ strong: Bool = false) {
        guard hapticsOn else { return }
        (strong ? thud : tap).impactOccurred()
    }

    func celebrate() {
        guard hapticsOn else { return }
        cheer.notificationOccurred(.success)
    }

    func pauseMusic() { music?.pause() }

    func resumeMusic() { applyMusic() }

    private func applyMusic() {
        guard let music else { return }
        if musicOn {
            if !music.isPlaying { music.play() }
        } else if music.isPlaying {
            music.pause()
        }
    }
}

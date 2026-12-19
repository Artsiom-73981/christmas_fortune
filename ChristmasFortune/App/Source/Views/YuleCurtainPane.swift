import UIKit

@objc(YuleSnowfallCurtainController)
final class SnowfallIntroPane: Screen {
    private let hero = UIImageView()
    private let meter = GlacierGaugeBar(colors: [Palette.frost, Palette.green, Palette.gold])
    private let caption = Ink.make(String(), 15, Palette.cream)
    private var timer: CADisplayLink?
    private var started: CFTimeInterval = 0
    private var assetsReady = false
    private var finished = false

    override func viewDidLoad() {
        super.viewDidLoad()
        SleighBridge.shared.boot()
        _ = SleighBridge.shared.send(Call.hello)
        TextVault.preload()

        SnowfallBackdropView(dim: 0.28).cover(view)

        hero.image = TextVault.image(Prop.artHero)
        hero.contentMode = .scaleAspectFit
        let title = Ink.goldLabel(TextVault.line(Ph.appTitle), 34)
        let sub = Ink.make(TextVault.line(Ph.appSubtitle), 15, Palette.gold, weight: .bold)
        caption.text = TextVault.line(Ph.loadPreparing)

        for v in [hero, title, sub, caption, meter] as [UIView] {
            v.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview(v)
        }
        let g = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            hero.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            hero.centerYAnchor.constraint(equalTo: view.centerYAnchor, constant: -76),
            hero.widthAnchor.constraint(equalTo: view.widthAnchor, multiplier: 0.72),
            hero.heightAnchor.constraint(equalTo: hero.widthAnchor, multiplier: 0.92),
            title.topAnchor.constraint(equalTo: hero.bottomAnchor, constant: 4),
            title.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            title.widthAnchor.constraint(equalTo: view.widthAnchor, multiplier: 0.88),
            sub.topAnchor.constraint(equalTo: title.bottomAnchor, constant: 4),
            sub.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            meter.bottomAnchor.constraint(equalTo: g.bottomAnchor, constant: -52),
            meter.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            meter.widthAnchor.constraint(equalTo: view.widthAnchor, multiplier: 0.74),
            meter.heightAnchor.constraint(equalToConstant: 20),
            caption.bottomAnchor.constraint(equalTo: meter.topAnchor, constant: -10),
            caption.centerXAnchor.constraint(equalTo: view.centerXAnchor),
        ])
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        hero.pulse(1.04, duration: 1.3)
        started = CACurrentMediaTime()
        let link = CADisplayLink(target: self, selector: #selector(onCurtainStep))
        link.add(to: .main, forMode: .common)
        timer = link

        DispatchQueue.global(qos: .userInitiated).async {
            Audio.shared.prepare()
        }
        let warm = [
            Prop.artBackdrop, Prop.artSlotBg, Prop.artFrame, Prop.artWheel,
            Prop.artField, Prop.artSpin, Prop.artPlaqueRed, Prop.artPlaquePurple,
            Prop.artChestClosed, Prop.artChestOpen,
        ] + Prop.artReelList + Prop.artIconList + Prop.artLvlList
        TextVault.prefetch(warm) { [weak self] in
            self?.assetsReady = true
        }
    }

    @objc private func onCurtainStep() {
        let elapsed = CACurrentMediaTime() - started
        let cap: Double = assetsReady ? 1.0 : 0.88
        let frac = min(cap, elapsed / 1.35)
        meter.set(Float(frac))
        if frac > 0.55 { caption.text = TextVault.line(Ph.loadShuffling) }
        if frac >= 1.0, assetsReady, !finished {
            finished = true
            caption.text = TextVault.line(Ph.loadReady)
            timer?.invalidate()
            timer = nil
            after(0.18) { StageNavigator.shared.curtainCleared() }
        }
    }
}

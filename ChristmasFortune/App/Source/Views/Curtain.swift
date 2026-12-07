import UIKit

/// Loading screen; supports both portrait and landscape orientations.
/// Bottom features animated `loading...` (three bouncing dots) above a smooth progress bar.
final class CurtainScreen: Screen {
    override var allowedTurns: UIInterfaceOrientationMask { .allButUpsideDown }

    private let art = UIImageView()
    private let emblem = UIImageView()
    private let caption = UILabel()
    private let beads = UIStackView()
    private let bar = FillBar()

    private var ticker: CADisplayLink?
    private var startedAt: CFTimeInterval = 0
    private var progress: Float = 0
    private var allowed: Float = 0
    private var jobs = [() -> Void]()
    private var jobsTotal = 0
    private var leaving = false

    private let glideTime: CFTimeInterval = 2.1

    override func build() {
        art.contentMode = .scaleAspectFill
        art.clipsToBounds = true
        art.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        art.frame = view.bounds
        emblem.contentMode = .scaleAspectFit
        emblem.image = Lingo.image(Prop.artLogo)

        caption.font = Palette.font(21, .heavy)
        caption.textColor = Palette.gold
        caption.layer.shadowColor = UIColor.black.cgColor
        caption.layer.shadowOpacity = 0.78
        caption.layer.shadowRadius = 2
        caption.layer.shadowOffset = CGSize(width: 0, height: 2)

        beads.axis = .horizontal
        beads.spacing = 6
        (0..<3).forEach { _ in
            let bead = UIView().sized(8, 8)
            bead.backgroundColor = Palette.gold
            bead.layer.cornerRadius = 4
            bead.layer.shadowColor = UIColor.black.cgColor
            bead.layer.shadowOpacity = 0.65
            bead.layer.shadowRadius = 1.5
            bead.layer.shadowOffset = CGSize(width: 0, height: 1)
            beads.addArrangedSubview(bead)
        }

        [art, emblem, caption, beads, bar].forEach(view.addSubview)
        setArt(view.bounds.size)
        bar.set(0)
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        arrange(view.bounds.size)
    }

    override func viewWillTransition(to size: CGSize, with coordinator: UIViewControllerTransitionCoordinator) {
        super.viewWillTransition(to: size, with: coordinator)
        coordinator.animate(alongsideTransition: { [weak self] _ in
            self?.setArt(size)
            self?.arrange(size)
        })
    }

    private func setArt(_ size: CGSize) {
        art.image = Lingo.image(size.width > size.height ? Prop.artLoadH : Prop.artLoadV)
    }

    private func arrange(_ size: CGSize) {
        let landscape = size.width > size.height
        let safe = view.safeAreaInsets

        let barSize = CGSize(width: min(460, size.width * (landscape ? 0.48 : 0.74)), height: 18)
        let barBottom = size.height - max(18, safe.bottom) - (landscape ? 18 : 38)
        bar.frame = CGRect(origin: CGPoint(x: (size.width - barSize.width) / 2, y: barBottom - barSize.height), size: barSize)

        caption.sizeToFit()
        let beadsWidth: CGFloat = 36
        let groupWidth = caption.bounds.width + 8 + beadsWidth
        caption.frame.origin = CGPoint(x: (size.width - groupWidth) / 2, y: bar.frame.minY - 14 - caption.bounds.height)
        beads.frame = CGRect(x: caption.frame.maxX + 8, y: caption.frame.midY, width: beadsWidth, height: 8)

        let side = landscape ? min(size.height * 0.50, size.width * 0.32) : min(size.width * 0.78, size.height * 0.34)
        let center = landscape ? CGPoint(x: size.width * 0.50, y: size.height * 0.34) : CGPoint(x: size.width / 2, y: size.height * 0.25)
        emblem.frame = CGRect(x: center.x - side / 2, y: center.y - side / 2, width: side, height: side)
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        if ticker != nil { return }
        startedAt = CACurrentMediaTime()
        ticker = CADisplayLink(target: self, selector: #selector(frameTick))
        ticker?.add(to: .main, forMode: .common)
        animateBeads()
        emblem.pulse(1.04, duration: 1.2)
        queueJobs()
        runNextJob()
    }

    private func animateBeads() {
        let lift = Lingo.unmask(Prop.keyTranslateY)
        let alpha = Lingo.unmask(Prop.keyOpacity)
        let now = CACurrentMediaTime()
        for (i, bead) in beads.arrangedSubviews.enumerated() {
            let jump = CAKeyframeAnimation(keyPath: lift)
            jump.values = [0, -7, 0, 0]
            jump.keyTimes = [0, 0.25, 0.5, 1]
            let shine = CAKeyframeAnimation(keyPath: alpha)
            shine.values = [0.35, 1, 0.35, 0.35]
            shine.keyTimes = jump.keyTimes
            jump.duration = 0.95
            shine.duration = 0.95
            let group = CAAnimationGroup()
            group.animations = [jump, shine]
            group.duration = 0.95
            group.beginTime = now + 0.16 * Double(i)
            group.repeatCount = .greatestFiniteMagnitude
            group.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            bead.layer.add(group, forKey: alpha)
        }
    }

    private func queueJobs() {
        jobs = [
            {
                Croupier.shared.boot()
                Lingo.preload()
            },
            { [unowned self] in
                caption.text = Lingo.line(Ph.introLoading)
                arrange(view.bounds.size)
                Audio.shared.prepare()
            },
            {
                var reply = Croupier.shared.send(Call.hello)
                Audio.shared.follow(Hub(&reply).switches)
                Croupier.shared.persist(force: true)
            },
            {
                let early = [Prop.artBackdrop, Prop.artFrame, Prop.artFrameBack, Prop.artFrameHold, Prop.artFrameHoldBack,
                             Prop.artNotice, Prop.artField, Prop.artPlaqueRed, Prop.artPlaquePurple, Prop.artStart,
                             Prop.artSpin, Prop.artHome, Prop.artMenu, Prop.artInfo, Prop.artSound, Prop.artMute,
                             Prop.artAuto, Prop.artTurbo, Prop.artMinus, Prop.artPlus]
                Lingo.prefetch(early + Prop.artIconList + Prop.artLvlList + Prop.artReelList)
            },
        ]
        jobsTotal = jobs.count
    }

    private func runNextJob() {
        guard !jobs.isEmpty else {
            allowed = 1
            return
        }
        let job = jobs.removeFirst()
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            job()
            allowed = Float(jobsTotal - jobs.count) / Float(jobsTotal)
            runNextJob()
        }
    }

    @objc private func frameTick() {
        let timeShare = Float((CACurrentMediaTime() - startedAt) / glideTime)
        let goal = min(allowed, timeShare)
        if goal > progress { progress = min(goal, progress + max(0.005, (goal - progress) * 0.14)) }
        bar.set(progress)
        guard progress >= 0.999, !leaving else { return }
        leaving = true
        ticker?.invalidate()
        ticker = nil
        openGame()
    }

    private func openGame() {
        let hub = Bank.hub()
        let next: Screen
        switch (hub.has(Pref.adult), hub.has(Pref.noticeAsked)) {
        case (false, _): next = AgeScreen()
        case (true, false): next = InviteScreen()
        default: next = LobbyScreen()
        }
        Pitboss.shared.replace(with: next)
    }
}

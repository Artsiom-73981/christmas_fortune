import UIKit

extension UIView {
    func cover(_ parent: UIView, margin m: CGFloat = 0) {
        parent.addSubview(self)
        translatesAutoresizingMaskIntoConstraints = false
        let edges = [
            topAnchor.constraint(equalTo: parent.topAnchor, constant: m),
            parent.bottomAnchor.constraint(equalTo: bottomAnchor, constant: m),
            leadingAnchor.constraint(equalTo: parent.leadingAnchor, constant: m),
            parent.trailingAnchor.constraint(equalTo: trailingAnchor, constant: m),
        ]
        edges.forEach { $0.isActive = true }
    }

    @discardableResult
    func sized(_ w: CGFloat?, _ h: CGFloat?) -> Self {

        translatesAutoresizingMaskIntoConstraints = false
        var fixed = [NSLayoutConstraint]()
        w.map { fixed.append(widthAnchor.constraint(equalToConstant: $0)) }
        h.map { fixed.append(heightAnchor.constraint(equalToConstant: $0)) }
        NSLayoutConstraint.activate(fixed)
        return self
    }

    func pulse(_ scale: CGFloat = 1.07, duration: CFTimeInterval = 0.75) {
        let beat = CABasicAnimation(keyPath: TextVault.unmask(Prop.keyScale))
        beat.fromValue = 1
        beat.toValue = scale
        beat.duration = duration
        beat.autoreverses = true
        beat.repeatCount = .infinity
        beat.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        layer.add(beat, forKey: TextVault.unmask(Prop.keyScale))
    }

    func stopPulse() { layer.removeAllAnimations() }

    func pop(_ from: CGFloat = 0.62) {
        transform = CGAffineTransform(scaleX: from, y: from)
        UIView.animate(
            withDuration: 0.42, delay: 0, usingSpringWithDamping: 0.58, initialSpringVelocity: 0.8,
            options: [.allowUserInteraction], animations: { self.transform = .identity }
        )
    }
}

enum Ink {
    static func make(
        _ text: String = String(), _ size: CGFloat, _ color: UIColor = Palette.cream,
        weight: UIFont.Weight = .heavy, align: NSTextAlignment = .center, lines: Int = 1
    ) -> UILabel {
        let label = UILabel()
        label.text = text
        label.font = Palette.font(size, weight)
        label.textColor = color
        label.textAlignment = align
        label.numberOfLines = lines
        label.adjustsFontSizeToFitWidth = lines == 1
        label.minimumScaleFactor = 0.5
        label.shadowColor = UIColor.black.withAlphaComponent(0.55)
        label.shadowOffset = CGSize(width: 0, height: 1.5)
        return label
    }

    static func goldText(_ text: String, _ size: CGFloat, color: UIColor = Palette.gold) -> NSAttributedString {
        NSAttributedString(string: text, attributes: [
            .font: Palette.font(size, .black),
            .foregroundColor: color,
            .strokeColor: Palette.ink,
            .strokeWidth: -3.4,
        ])
    }

    static func goldLabel(_ text: String, _ size: CGFloat, color: UIColor = Palette.gold) -> UILabel {
        let label = UILabel()
        label.attributedText = goldText(text, size, color: color)
        label.textAlignment = .center
        label.adjustsFontSizeToFitWidth = true
        label.minimumScaleFactor = 0.4
        label.layer.shadowColor = UIColor.black.cgColor
        label.layer.shadowOpacity = 0.6
        label.layer.shadowRadius = 3
        label.layer.shadowOffset = CGSize(width: 0, height: 2)
        return label
    }
}

@objc(YuleArtControl)
class FrostArtControl: UIControl {
    let art = UIImageView()
    let caption: UILabel
    var onTap: (() -> Void)?
    var cue: Sfx? = .click

    init(_ image: UIImage?, title: String? = nil, size: CGFloat = 18, color: UIColor = Palette.gold) {
        caption = Ink.make(title ?? String(), size, color)
        super.init(frame: .zero)
        art.image = image
        art.contentMode = .scaleAspectFit
        art.isUserInteractionEnabled = false
        art.cover(self)
        caption.isUserInteractionEnabled = false
        caption.isHidden = title == nil
        caption.attributedText = title.map { Ink.goldText($0, size, color: color) }
        caption.translatesAutoresizingMaskIntoConstraints = false
        addSubview(caption)
        NSLayoutConstraint.activate([
            caption.centerXAnchor.constraint(equalTo: centerXAnchor),
            caption.centerYAnchor.constraint(equalTo: centerYAnchor, constant: -1),
            caption.widthAnchor.constraint(lessThanOrEqualTo: widthAnchor, multiplier: 0.86),
        ])
        addTarget(self, action: #selector(onPressDown), for: [.touchDown, .touchDragEnter])
        addTarget(self, action: #selector(onPressRelease), for: [.touchUpOutside, .touchCancel, .touchDragExit])
        addTarget(self, action: #selector(onPressActivate), for: .touchUpInside)
    }

    required init?(coder: NSCoder) { nil }

    func retitle(_ text: String, size: CGFloat, color: UIColor = Palette.gold) {
        caption.isHidden = false
        caption.attributedText = Ink.goldText(text, size, color: color)
    }

    override var isEnabled: Bool {
        didSet { alpha = isEnabled ? 1 : 0.45 }
    }

    @objc private func onPressDown() {
        UIView.animate(withDuration: 0.08) { self.transform = CGAffineTransform(scaleX: 0.93, y: 0.93) }
    }

    @objc private func onPressRelease() {
        UIView.animate(withDuration: 0.12) { self.transform = .identity }
    }

    @objc private func onPressActivate() {
        onPressRelease()
        if let cue { Audio.shared.play(cue, volume: 0.7) }
        Audio.shared.buzz()
        onTap?()
    }
}

@objc(YuleCapsuleControl)
final class SolsticePillControl: FrostArtControl {
    private let wash = CAGradientLayer()

    init(_ title: String, size: CGFloat = 18, tint: UIColor = Palette.ruby) {
        super.init(nil, title: title, size: size)
        wash.colors = [tint.cgColor, Palette.ink.cgColor]
        wash.borderColor = Palette.gold.cgColor
        wash.borderWidth = 2.0
        layer.insertSublayer(wash, at: 0)
        layer.shadowColor = UIColor.black.cgColor
        layer.shadowOpacity = 0.45
        layer.shadowRadius = 5
        layer.shadowOffset = CGSize(width: 0, height: 3)
    }

    required init?(coder: NSCoder) { nil }

    func tint(_ color: UIColor) {
        wash.colors = [color.cgColor, Palette.ink.cgColor]
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        wash.frame = bounds
        wash.cornerRadius = min(14, bounds.height / 2.2)
    }
}

@objc(YuleFrostCardView)
class Card: UIView {
    private let wash = CAGradientLayer()

    init(tint: UIColor = Palette.plum, border: UIColor = Palette.gold, radius: CGFloat = 18) {
        super.init(frame: .zero)
        wash.colors = [tint.withAlphaComponent(0.95).cgColor, Palette.ink.withAlphaComponent(0.97).cgColor]
        wash.cornerRadius = radius
        layer.insertSublayer(wash, at: 0)
        layer.cornerRadius = radius
        layer.borderWidth = 1.8
        layer.borderColor = border.withAlphaComponent(0.85).cgColor
        layer.shadowColor = UIColor.black.cgColor
        layer.shadowOpacity = 0.48
        layer.shadowRadius = 8
        layer.shadowOffset = CGSize(width: 0, height: 4)
    }

    required init?(coder: NSCoder) { nil }

    override func layoutSubviews() {
        super.layoutSubviews()
        wash.frame = bounds
    }
}

@objc(YuleGaugeBarView)
final class GlacierGaugeBar: UIView {
    private let fill = CAGradientLayer()
    private var value: CGFloat = 0

    init(colors: [UIColor] = [Palette.frost, Palette.green, Palette.gold]) {
        super.init(frame: .zero)
        backgroundColor = UIColor.black.withAlphaComponent(0.55)
        layer.borderColor = Palette.gold.withAlphaComponent(0.88).cgColor
        layer.borderWidth = 1.4
        fill.colors = colors.map(\.cgColor)
        fill.startPoint = CGPoint(x: 0, y: 0.5)
        fill.endPoint = CGPoint(x: 1, y: 0.5)
        layer.addSublayer(fill)
    }

    required init?(coder: NSCoder) { nil }

    func set(_ fraction: Float, animated: Bool = false) {
        value = CGFloat(max(0, min(1, fraction)))
        CATransaction.begin()
        CATransaction.setDisableActions(!animated)
        layoutGauge()
        CATransaction.commit()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        layoutGauge()
        CATransaction.commit()
    }

    private func layoutGauge() {
        layer.cornerRadius = bounds.height / 2
        let inset: CGFloat = 2
        let width = max(0, (bounds.width - inset * 2) * value)
        fill.frame = CGRect(x: inset, y: inset, width: width, height: max(0, bounds.height - inset * 2))
        fill.cornerRadius = fill.frame.height / 2
    }
}

@objc(YuleNumberCounter)
final class Ticker: NSObject {
    private var link: CADisplayLink?
    private var from: Double = 0
    private var to: Double = 0
    private var started: CFTimeInterval = 0
    private var span: CFTimeInterval = 0.6
    private let render: (UInt64) -> Void
    private(set) var shown: UInt64 = 0

    init(_ render: @escaping (UInt64) -> Void) {
        self.render = render
        super.init()
    }


    func set(_ value: UInt64, over duration: CFTimeInterval = 0) {
        link?.invalidate()
        link = nil
        guard duration > 0, value != shown else {
            shown = value
            render(value)
            return
        }
        from = Double(shown)
        to = Double(value)
        span = duration
        started = CACurrentMediaTime()
        let link = CADisplayLink(target: self, selector: #selector(onCounterFrame))
        link.add(to: .main, forMode: .common)
        self.link = link
    }

    @objc private func onCounterFrame() {
        let t = min(1, (CACurrentMediaTime() - started) / span)
        let eased = 1 - pow(1 - t, 3)
        shown = UInt64(max(0, from + (to - from) * eased))
        render(shown)
        if t >= 1 {
            link?.invalidate()
            link = nil
            shown = UInt64(to)
            render(shown)
        }
    }
}

@objc(YuleBalanceMeterView)
final class GlacierCoinBar: UIView {
    private let field = UIImageView(image: TextVault.image(Prop.artField))
    private let gem = UIImageView(image: TextVault.icon(Icon.gem))
    private let amount = Ink.make(String(), 17, Palette.gold)
    private lazy var ticker = Ticker { [weak self] value in self?.amount.text = TextVault.money(value) }

    init() {
        super.init(frame: .zero)
        field.contentMode = .scaleToFill
        field.cover(self)
        gem.contentMode = .scaleAspectFit
        gem.translatesAutoresizingMaskIntoConstraints = false
        addSubview(gem)
        amount.translatesAutoresizingMaskIntoConstraints = false
        addSubview(amount)
        NSLayoutConstraint.activate([
            gem.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 2),
            gem.centerYAnchor.constraint(equalTo: centerYAnchor),
            gem.heightAnchor.constraint(equalTo: heightAnchor, multiplier: 1.05),
            gem.widthAnchor.constraint(equalTo: gem.heightAnchor),
            amount.leadingAnchor.constraint(equalTo: gem.trailingAnchor, constant: 0),
            amount.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -12),
            amount.centerYAnchor.constraint(equalTo: centerYAnchor),
        ])
    }

    required init?(coder: NSCoder) { nil }

    func set(_ value: UInt64, animated: Bool = false) {
        ticker.set(value, over: animated ? 0.8 : 0)
    }

    var gemCenter: CGPoint { gem.convert(CGPoint(x: gem.bounds.midX, y: gem.bounds.midY), to: nil) }
}

@objc(YuleExplorerCrestView)
final class PolarCrestBadge: UIView {
    private let medal = UIImageView(image: TextVault.levelBadge(0))
    private let title = Ink.make(String(), 13, Palette.cream)
    private let bar = GlacierGaugeBar()

    init() {
        super.init(frame: .zero)
        medal.contentMode = .scaleAspectFit
        for piece in [medal, title, bar] as [UIView] {
            piece.translatesAutoresizingMaskIntoConstraints = false
            addSubview(piece)
        }
        NSLayoutConstraint.activate([
            medal.leadingAnchor.constraint(equalTo: leadingAnchor),
            medal.centerYAnchor.constraint(equalTo: centerYAnchor),
            medal.heightAnchor.constraint(equalTo: heightAnchor, multiplier: 1.12),
            medal.widthAnchor.constraint(equalTo: medal.heightAnchor),
            title.leadingAnchor.constraint(equalTo: medal.trailingAnchor, constant: 3),
            title.trailingAnchor.constraint(equalTo: trailingAnchor),
            title.topAnchor.constraint(equalTo: topAnchor),
            bar.leadingAnchor.constraint(equalTo: medal.trailingAnchor, constant: 3),
            bar.trailingAnchor.constraint(equalTo: trailingAnchor),
            bar.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -3),
            bar.heightAnchor.constraint(equalToConstant: 10),
        ])
        title.textAlignment = .left
    }

    required init?(coder: NSCoder) { nil }

    func set(_ wallet: Wallet, animated: Bool = false) {
        medal.image = TextVault.levelBadge(min(9, max(0, wallet.level - 1)))
        title.text = TextVault.put(Ph.lobbyLevel, String(wallet.level))
        bar.set(wallet.progress, animated: animated)
    }
}

enum Ribbon {
    static func show(_ text: String, in host: UIView, warn: Bool = false) {
        let card = Card(tint: warn ? Palette.ruby : Palette.wine, border: warn ? Palette.amber : Palette.frost, radius: 14)
        let label = Ink.make(text, 15, warn ? Palette.cream : Palette.gold, lines: 2)
        label.cover(card, margin: 12)
        card.translatesAutoresizingMaskIntoConstraints = false
        host.addSubview(card)
        NSLayoutConstraint.activate([
            card.centerXAnchor.constraint(equalTo: host.centerXAnchor),
            card.topAnchor.constraint(equalTo: host.safeAreaLayoutGuide.topAnchor, constant: 64),
            card.widthAnchor.constraint(lessThanOrEqualTo: host.widthAnchor, multiplier: 0.86),
        ])
        card.alpha = 0
        card.transform = CGAffineTransform(translationX: 0, y: -20)
        UIView.animate(withDuration: 0.25, animations: {
            card.alpha = 1
            card.transform = .identity
        }, completion: { _ in
            UIView.animate(withDuration: 0.35, delay: 1.8, options: [], animations: {
                card.alpha = 0
            }, completion: { _ in card.removeFromSuperview() })
        })
        if warn { Audio.shared.play(.lose, volume: 0.5) }
    }
}

@objc(YuleModalSheetView)
final class Dialog: UIView {
    let card = Card(tint: Palette.plum, border: Palette.frost, radius: 20)
    let column = UIStackView()
    private var onClose: (() -> Void)?

    enum Style { case red, purple }

    init(title: String?, body: String? = nil, art: UIImage? = nil, width: CGFloat = 338) {
        super.init(frame: .zero)
        backgroundColor = UIColor.black.withAlphaComponent(0.70)
        column.axis = .vertical
        column.spacing = 14
        column.alignment = .fill
        card.translatesAutoresizingMaskIntoConstraints = false
        addSubview(card)
        column.cover(card, margin: 20)
        NSLayoutConstraint.activate([
            card.centerXAnchor.constraint(equalTo: centerXAnchor),
            card.centerYAnchor.constraint(equalTo: centerYAnchor),
            card.widthAnchor.constraint(equalToConstant: width),
            card.heightAnchor.constraint(lessThanOrEqualTo: heightAnchor, multiplier: 0.88),
        ])
        if let art {
            let picture = UIImageView(image: art)
            picture.contentMode = .scaleAspectFit
            picture.heightAnchor.constraint(equalToConstant: 90).isActive = true
            column.addArrangedSubview(picture)
        }
        if let title {
            column.addArrangedSubview(Ink.goldLabel(title, 26))
        }
        if let body {
            column.addArrangedSubview(Ink.make(body, 15, Palette.cream, weight: .semibold, lines: 0))
        }
    }

    required init?(coder: NSCoder) { nil }

    @discardableResult
    func button(_ title: String, style: Style = .red, _ action: (() -> Void)? = nil) -> FrostArtControl {
        let button: FrostArtControl = style == .red
            ? SolsticePillControl(title, size: 18, tint: Palette.wine)
            : FrostArtControl(TextVault.image(Prop.artPlaquePurple), title: title, size: 18)
        button.heightAnchor.constraint(equalToConstant: 52).isActive = true
        button.onTap = { [weak self] in
            self?.close()
            action?()
        }
        column.addArrangedSubview(button)
        return button
    }

    func show(in host: UIView, onClose: (() -> Void)? = nil) {
        self.onClose = onClose
        frame = host.bounds
        autoresizingMask = [.flexibleWidth, .flexibleHeight]
        host.addSubview(self)
        alpha = 0
        UIView.animate(withDuration: 0.2) { self.alpha = 1 }
        card.pop(0.7)
    }

    func close() {
        UIView.animate(withDuration: 0.18, animations: { self.alpha = 0 }, completion: { _ in
            self.removeFromSuperview()
            self.onClose?()
            self.onClose = nil
        })
    }

    static func message(
        _ title: String?, _ body: String?, art: UIImage? = nil, in host: UIView,
        button: String = TextVault.line(Ph.btnOk), then: (() -> Void)? = nil
    ) {
        let sheet = Dialog(title: title, body: body, art: art)
        sheet.button(button, then)
        sheet.show(in: host)
    }
}

@objc(YuleStageStageHeaderView)
final class StageHeaderView: UIView {
    let home = FrostArtControl(TextVault.image(Prop.artHome))
    let title = Ink.goldLabel(String(), 22)
    let pill = GlacierCoinBar()

    init(_ heading: String) {
        super.init(frame: .zero)
        title.attributedText = Ink.goldText(heading, 22)
        for piece in [home, title, pill] as [UIView] {
            piece.translatesAutoresizingMaskIntoConstraints = false
            addSubview(piece)
        }
        NSLayoutConstraint.activate([
            home.leadingAnchor.constraint(equalTo: leadingAnchor),
            home.centerYAnchor.constraint(equalTo: centerYAnchor),
            home.widthAnchor.constraint(equalToConstant: 48),
            home.heightAnchor.constraint(equalToConstant: 48),
            pill.trailingAnchor.constraint(equalTo: trailingAnchor),
            pill.centerYAnchor.constraint(equalTo: centerYAnchor),
            pill.widthAnchor.constraint(equalToConstant: 150),
            pill.heightAnchor.constraint(equalToConstant: 42),
            title.leadingAnchor.constraint(equalTo: home.trailingAnchor, constant: 8),
            title.trailingAnchor.constraint(equalTo: pill.leadingAnchor, constant: -8),
            title.centerYAnchor.constraint(equalTo: centerYAnchor),
            heightAnchor.constraint(equalToConstant: 52),
        ])
        title.textAlignment = .left
        home.onTap = { StageNavigator.shared.pop() }
    }

    required init?(coder: NSCoder) { nil }
}

/// Arctic winter wallpaper with subtle falling snow particles.
@objc(YuleSnowBackdropView)
final class SnowfallBackdropView: UIView {
    private let picture = UIImageView(image: TextVault.image(Prop.artBackdrop))
    private let shade = CAGradientLayer()
    private let snow = CAEmitterLayer()

    private static let flakeImage: UIImage = UIGraphicsImageRenderer(size: CGSize(width: 12, height: 12)).image { ctx in
        let cg = ctx.cgContext
        cg.setFillColor(UIColor(white: 1, alpha: 0.85).cgColor)
        cg.fillEllipse(in: CGRect(x: 2, y: 2, width: 8, height: 8))
    }

    init(dim: CGFloat = 0.34) {
        super.init(frame: .zero)
        picture.contentMode = .scaleAspectFill
        picture.clipsToBounds = true
        picture.cover(self)
        shade.colors = [
            Palette.night.withAlphaComponent(dim * 0.65).cgColor,
            Palette.ink.withAlphaComponent(dim * 1.1).cgColor,
            Palette.ink.withAlphaComponent(dim * 1.45).cgColor,
        ]
        layer.addSublayer(shade)

        let flake = CAEmitterCell()
        flake.contents = SnowfallBackdropView.flakeImage.cgImage
        flake.birthRate = 4.5
        flake.lifetime = 11.0
        flake.velocity = 28
        flake.velocityRange = 18
        flake.yAcceleration = 8
        flake.emissionLongitude = .pi
        flake.emissionRange = .pi / 5
        flake.scale = 0.42
        flake.scaleRange = 0.28
        flake.alphaSpeed = -0.06
        snow.emitterShape = .line
        snow.emitterCells = [flake]
        layer.addSublayer(snow)
        isUserInteractionEnabled = false
    }

    required init?(coder: NSCoder) { nil }

    override func layoutSubviews() {
        super.layoutSubviews()
        shade.frame = bounds
        snow.emitterPosition = CGPoint(x: bounds.midX, y: -10)
        snow.emitterSize = CGSize(width: bounds.width, height: 1)
    }
}

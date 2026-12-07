import UIKit

/// First launch only: the 18+ confirmation and the social casino disclaimer.
final class AgeScreen: Screen {
    private let backdrop = Wallpaper(dim: 0.45)
    private let logo = UIImageView(image: Lingo.image(Prop.artLogo))

    override func build() {
        backdrop.cover(view)
        logo.contentMode = .scaleAspectFit

        let card = Card()
        let column = UIStackView()
        column.axis = .vertical
        column.spacing = 14
        column.cover(card, margin: 20)
        column.addArrangedSubview(Ink.goldLabel(Lingo.line(Ph.gateTitle), 28))
        column.addArrangedSubview(Ink.make(Lingo.line(Ph.gateBody), 16, Palette.cream, weight: .semibold, lines: 0))

        let yes = PillButton(Lingo.line(Ph.gateConfirm), size: 20)
        yes.heightAnchor.constraint(equalToConstant: 58).isActive = true
        yes.onTap = { [weak self] in self?.confirm() }
        column.addArrangedSubview(yes)

        let no = ArtButton(Lingo.image(Prop.artPlaquePurple), title: Lingo.line(Ph.gateDecline), size: 17, color: Palette.cream)
        no.heightAnchor.constraint(equalToConstant: 52).isActive = true
        no.onTap = { [weak self] in
            guard let self else { return }
            Dialog.message(nil, Lingo.line(Ph.gateRefused), in: self.view)
        }
        column.addArrangedSubview(no)

        for piece in [logo, card] as [UIView] {
            piece.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview(piece)
        }
        let guide = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            logo.topAnchor.constraint(equalTo: guide.topAnchor, constant: 8),
            logo.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            logo.heightAnchor.constraint(equalTo: view.heightAnchor, multiplier: 0.24),
            logo.widthAnchor.constraint(equalTo: logo.heightAnchor),
            card.topAnchor.constraint(greaterThanOrEqualTo: logo.bottomAnchor, constant: 4),
            card.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            card.widthAnchor.constraint(equalTo: guide.widthAnchor, multiplier: 0.9),
            card.widthAnchor.constraint(lessThanOrEqualToConstant: 480),
            card.bottomAnchor.constraint(lessThanOrEqualTo: guide.bottomAnchor, constant: -12),
            card.centerYAnchor.constraint(equalTo: view.centerYAnchor, constant: 60).withPriority(.defaultLow),
        ])
    }

    private func confirm() {
        _ = Bank.toggle(Pref.adult, true)
        Pitboss.shared.replace(with: InviteScreen())
    }
}

extension NSLayoutConstraint {
    func withPriority(_ priority: UILayoutPriority) -> NSLayoutConstraint {
        self.priority = priority
        return self
    }
}

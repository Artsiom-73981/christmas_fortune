import UIKit

@objc(YuleAdultNoticeController)
final class AdultNoticePane: Screen {
    override func viewDidLoad() {
        super.viewDidLoad()
        SnowfallBackdropView(dim: 0.52).cover(view)

        let card = Card(tint: Palette.plum, border: Palette.frost, radius: 22)
        card.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(card)

        let hero = UIImageView(image: TextVault.image(Prop.artHero))
        hero.contentMode = .scaleAspectFit
        hero.sized(nil, 128)

        let badge = Ink.goldLabel(TextVault.line(Ph.ageBadge), 34, color: Palette.gold)
        let title = Ink.goldLabel(TextVault.line(Ph.ageTitle), 24)
        let body = Ink.make(TextVault.line(Ph.ageBody), 14, Palette.cream, weight: .semibold, lines: 0)
        let note = Ink.make(TextVault.line(Ph.ageNote), 12, Palette.mist, weight: .medium, lines: 0)

        let accept = SolsticePillControl(TextVault.line(Ph.ageConfirm), size: 17, tint: Palette.wine).sized(nil, 54)
        accept.onTap = {
            _ = Bank.toggle(Pref.adult, true)
            StageNavigator.shared.openLobby()
        }

        let decline = FrostArtControl(TextVault.image(Prop.artPlaquePurple), title: TextVault.line(Ph.ageDecline), size: 15, color: Palette.cream).sized(nil, 46)
        decline.onTap = { [weak self] in
            guard let self else { return }
            Dialog.message(TextVault.line(Ph.ageBlockedTitle), TextVault.line(Ph.ageBlockedBody), in: self.view)
        }

        let stack = UIStackView(arrangedSubviews: [hero, badge, title, body, note, accept, decline])
        stack.axis = .vertical
        stack.spacing = 12
        stack.cover(card, margin: 22)

        NSLayoutConstraint.activate([
            card.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            card.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            card.widthAnchor.constraint(equalTo: view.widthAnchor, multiplier: 0.88),
            card.widthAnchor.constraint(lessThanOrEqualToConstant: 410),
        ])
    }
}

import UIKit

/// First launch only: offers local bonus reminders, using the notification art.
final class InviteScreen: Screen {
    override func build() {
        let plate = UIImageView(image: Lingo.image(Prop.artNotice))
        plate.contentMode = .scaleAspectFill
        plate.clipsToBounds = true
        plate.cover(view)

        let allow = PillButton(Lingo.line(Ph.noticeAllow), size: 22)
        allow.onTap = { [weak self] in self?.allow() }
        let later = ArtButton(nil, title: Lingo.line(Ph.noticeLater), size: 17, color: Palette.cream)
        later.onTap = { [weak self] in self?.leave(granted: false) }

        for piece in [allow, later] as [UIView] {
            piece.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview(piece)
        }
        let guide = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            later.bottomAnchor.constraint(equalTo: guide.bottomAnchor, constant: -8),
            later.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            later.heightAnchor.constraint(equalToConstant: 44),
            later.widthAnchor.constraint(equalToConstant: 200),
            allow.bottomAnchor.constraint(equalTo: later.topAnchor, constant: -6),
            allow.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            allow.heightAnchor.constraint(equalToConstant: 62),
            allow.widthAnchor.constraint(equalTo: guide.widthAnchor, multiplier: 0.7),
            allow.widthAnchor.constraint(lessThanOrEqualToConstant: 360),
        ])
        allow.pulse(1.05, duration: 0.8)
    }

    private func allow() {
        Reminders.send { [weak self] granted in self?.leave(granted: granted) }
    }

    private func leave(granted: Bool) {
        _ = Bank.toggle(Pref.noticeAsked, true)
        _ = Bank.toggle(Pref.noticeOn, granted)
        Pitboss.shared.replace(with: LobbyScreen())
    }
}

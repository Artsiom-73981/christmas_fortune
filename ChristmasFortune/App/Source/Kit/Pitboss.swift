import UIKit

class Screen: UIViewController {
    var allowedTurns: UIInterfaceOrientationMask { .portrait }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = Palette.night
        build()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        reload()
    }

    func build() {}
    func reload() {}
}

/// Root controller: keeps a stack of screens and follows the top one's orientation.
final class Pitboss: UIViewController {
    static let shared = Pitboss()

    private var screens = [Screen]()
    private var busy = false

    var top: Screen? { screens.last }

    override var supportedInterfaceOrientations: UIInterfaceOrientationMask { top?.allowedTurns ?? .portrait }
    override var prefersStatusBarHidden: Bool { true }
    override var prefersHomeIndicatorAutoHidden: Bool { true }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = Palette.night
    }

    func start(_ first: Screen) {
        screens = [first]
        embed(first)
        setNeedsUpdateOfSupportedInterfaceOrientations()
    }

    func push(_ next: Screen) {
        guard !busy, let current = top else { return }
        screens.append(next)
        animate(in: next, out: current, forward: true) { current.view.isHidden = true }
    }

    func pop() {
        guard !busy, screens.count > 1 else { return }
        let gone = screens.removeLast()
        guard let back = top else { return }
        back.view.isHidden = false
        back.reload()
        view.bringSubviewToFront(gone.view)
        animate(in: nil, out: gone, forward: false) { self.unembed(gone) }
    }

    func replace(with root: Screen) {
        let old = screens
        screens = [root]
        embed(root)
        root.view.alpha = 0
        turn()
        UIView.animate(withDuration: 0.36, delay: 0, options: .curveEaseInOut) {
            root.view.alpha = 1
        } completion: { _ in
            old.forEach(self.unembed)
        }
    }

    private func animate(in incoming: Screen?, out outgoing: Screen, forward: Bool, finish: @escaping () -> Void) {
        busy = true
        let shift = view.bounds.width * 0.18
        if let incoming {
            embed(incoming)
            incoming.view.alpha = 0
            incoming.view.transform = CGAffineTransform(translationX: shift, y: 0)
        }
        UIView.animate(withDuration: forward ? 0.26 : 0.22, delay: 0, options: forward ? .curveEaseOut : .curveEaseIn) {
            incoming?.view.alpha = 1
            incoming?.view.transform = .identity
            if !forward {
                outgoing.view.alpha = 0
                outgoing.view.transform = CGAffineTransform(translationX: shift, y: 0)
            }
        } completion: { _ in
            finish()
            self.busy = false
        }
        turn()
    }

    private func embed(_ child: Screen) {
        addChild(child)
        view.addSubview(child.view)
        child.view.frame = view.bounds
        child.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        child.didMove(toParent: self)
    }

    private func unembed(_ child: Screen) {
        child.willMove(toParent: nil)
        child.view.removeFromSuperview()
        child.removeFromParent()
    }

    private func turn() {
        setNeedsUpdateOfSupportedInterfaceOrientations()
        guard let scene = view.window?.windowScene else { return }
        scene.requestGeometryUpdate(.iOS(interfaceOrientations: supportedInterfaceOrientations)) { _ in }
    }
}

import UIKit

@objc(YuleScreenPaneController)
class Screen: UIViewController {
    override var prefersStatusBarHidden: Bool { true }
    override var preferredScreenEdgesDeferringSystemGestures: UIRectEdge { .bottom }
    override var supportedInterfaceOrientations: UIInterfaceOrientationMask { .portrait }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = Palette.night
    }
}

func after(_ delay: Double, _ work: @escaping () -> Void) {
    DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: work)
}

@objc(YuleStageNavigator)
final class StageNavigator: NSObject, UINavigationControllerDelegate {
    static let shared = StageNavigator()

    let root: UINavigationController = {
        let nav = UINavigationController()
        nav.setNavigationBarHidden(true, animated: false)
        nav.view.backgroundColor = Palette.night
        return nav
    }()

    override private init() {
        super.init()
        root.delegate = self
    }

    func openCurtain() {
        root.setViewControllers([SnowfallIntroPane()], animated: false)
    }

    func curtainCleared() {
        let hub = Bank.hub()
        Audio.shared.follow(hub.switches)
        if !hub.has(Pref.adult) {
            swap(AdultNoticePane())
        } else {
            openLobby()
        }
    }

    func openLobby() {
        swap(ExpeditionHubPane())
    }

    func push(_ screen: UIViewController) {
        fade()
        root.pushViewController(screen, animated: false)
    }

    func pop() {
        fade()
        root.popViewController(animated: false)
    }

    private func swap(_ screen: UIViewController) {
        fade()
        root.setViewControllers([screen], animated: false)
    }

    private func fade() {
        let crossfade = CATransition()
        crossfade.duration = 0.25
        crossfade.type = .fade
        crossfade.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        root.view.layer.add(crossfade, forKey: nil)
    }
}

import UIKit

@main
@objc(YuleApplicationBootstrap)
final class WinterAppDelegate: UIResponder, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        SleighBridge.shared.boot()
        return true
    }

    func applicationWillResignActive(_ application: UIApplication) {
        SleighBridge.shared.persist(force: true)
    }

    func applicationDidEnterBackground(_ application: UIApplication) {
        SleighBridge.shared.persist(force: true)
    }

    func application(
        _ application: UIApplication,
        configurationForConnecting connectingSceneSession: UISceneSession,
        options: UIScene.ConnectionOptions
    ) -> UISceneConfiguration {
        let cfg = UISceneConfiguration(name: TextVault.unmask(Prop.sceneConfig), sessionRole: connectingSceneSession.role)
        cfg.delegateClass = WinterSceneHost.self
        return cfg
    }
}

@objc(YuleWindowSceneHost)
final class WinterSceneHost: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?

    func scene(
        _ scene: UIScene,
        willConnectTo session: UISceneSession,
        options connectionOptions: UIScene.ConnectionOptions
    ) {
        guard let windowScene = scene as? UIWindowScene else { return }
        let window = UIWindow(windowScene: windowScene)
        window.backgroundColor = Palette.night
        window.overrideUserInterfaceStyle = .dark
        window.rootViewController = StageNavigator.shared.root
        window.makeKeyAndVisible()
        self.window = window
        StageNavigator.shared.openCurtain()
    }

    func sceneWillResignActive(_ scene: UIScene) {
        SleighBridge.shared.persist(force: true)
        Audio.shared.pauseMusic()
    }

    func sceneDidBecomeActive(_ scene: UIScene) {
        Audio.shared.resumeMusic()
    }

    func sceneDidEnterBackground(_ scene: UIScene) {
        SleighBridge.shared.persist(force: true)
    }
}

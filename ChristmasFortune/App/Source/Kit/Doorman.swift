import UIKit

@main
final class Doorman: UIResponder, UIApplicationDelegate {
    func application(_ app: UIApplication, didFinishLaunchingWithOptions launch: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        true
    }

    func application(_ app: UIApplication, configurationForConnecting connecting: UISceneSession, options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        let config = UISceneConfiguration(name: nil, sessionRole: connecting.role)
        config.delegateClass = Usher.self
        return config
    }

    func applicationWillTerminate(_ app: UIApplication) {
        Croupier.shared.persist(force: true)
    }
}

final class Usher: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?

    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options: UIScene.ConnectionOptions) {
        guard let windowScene = scene as? UIWindowScene else { return }
        let main = UIWindow(windowScene: windowScene)
        main.backgroundColor = Palette.night
        main.rootViewController = Pitboss.shared
        main.makeKeyAndVisible()
        window = main

        if CommandLine.arguments.count > 1, let shot = Int(CommandLine.arguments[1]), shot >= 1, shot <= 8 {
            openShowcase(shot)
        } else {
            Pitboss.shared.start(CurtainScreen())
        }
    }

    private func openShowcase(_ shot: Int) {
        Croupier.shared.boot()
        Lingo.preload()
        _ = Croupier.shared.send(Call.hello)
        _ = Bank.toggle(Pref.adult, true)
        _ = Bank.toggle(Pref.noticeAsked, true)
        _ = Bank.toggle(Pref.practice, true)
        _ = Bank.setVolatility(2)
        for row in 0..<Prop.masked.count {
            _ = Lingo.image(row)
        }

        switch shot {
        case 1:
            Pitboss.shared.start(LobbyScreen())
        case 2:
            let reel = ReelScreen(machine: 0)
            Pitboss.shared.start(reel)
            after(0.2) { reel.loadShowcase(1) }
        case 3:
            let reel = ReelScreen(machine: 1)
            Pitboss.shared.start(reel)
            after(0.2) { reel.loadShowcase(2) }
        case 4:
            let reel = ReelScreen(machine: 2)
            Pitboss.shared.start(reel)
            after(0.2) { reel.loadShowcase(3) }
        case 5:
            let reel = ReelScreen(machine: 1)
            Pitboss.shared.start(reel)
            after(0.2) { reel.loadShowcase(4) }
        case 6:
            _ = Bank.toggle(Pref.practice, false)
            _ = Croupier.shared.send(Call.tourneyNew)
            for _ in 0..<12 { _ = Croupier.shared.send(Call.spin, Chit.one(0)) }
            Pitboss.shared.start(ArenaScreen(tab: 0))
        case 7:
            _ = Bank.toggle(Pref.practice, false)
            for _ in 0..<12 { _ = Croupier.shared.send(Call.spin, Chit.one(0)) }
            Pitboss.shared.start(ArenaScreen(tab: 2))
        case 8:
            let wheel = WheelScreen()
            Pitboss.shared.start(wheel)
            after(0.3) {
                Shout.show(Lingo.line(Ph.shoutHuge), look: .fire, in: wheel.view, size: 52, hold: 12)
            }
        default:
            Pitboss.shared.start(LobbyScreen())
        }
    }

    func sceneWillEnterForeground(_ scene: UIScene) {
        if !Croupier.shared.running { return }
        Audio.shared.resumeMusic()
        Pitboss.shared.top?.reload()
    }

    func sceneDidEnterBackground(_ scene: UIScene) {
        if !Croupier.shared.running { return }
        Croupier.shared.persist(force: true)
        Reminders.reschedule(Bank.hub())
        Audio.shared.pauseMusic()
    }

    func sceneDidDisconnect(_ scene: UIScene) {
        Croupier.shared.persist(force: true)
    }
}

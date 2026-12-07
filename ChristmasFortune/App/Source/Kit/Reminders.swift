import UserNotifications

/// Local reminders only: nothing leaves the device and nothing needs a network.
enum Reminders {
    static func send(_ then: @escaping (Bool) -> Void) {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
            DispatchQueue.main.async { then(granted) }
        }
    }

    static func reschedule(_ hub: Hub) {
        let center = UNUserNotificationCenter.current()
        let ids = Prop.noteList.map { Lingo.unmask($0) }
        center.removePendingNotificationRequests(withIdentifiers: ids)
        guard hub.has(Pref.noticeOn) else { return }
        // Daily bonus a little after midnight, the wheel and the vault when ready.
        let waits = [
            hub.dailyReady ? 0 : hub.dailySecs + 9 * 3600,
            hub.wheelSecs,
            hub.vaultSecs,
        ]
        for (seat, wait) in waits.enumerated() where wait > 60 {
            let content = UNMutableNotificationContent()
            content.title = Lingo.line(Ph.notifyTitle)
            content.body = Lingo.line(Ph.notifyBodyList[seat])
            content.sound = .default
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: TimeInterval(wait), repeats: false)
            center.add(UNNotificationRequest(identifier: ids[seat], content: content, trigger: trigger))
        }
    }

    static func clear() {
        let ids = Prop.noteList.map { Lingo.unmask($0) }
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ids)
    }
}

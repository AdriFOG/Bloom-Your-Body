import Combine
import Foundation
import UserNotifications

@MainActor
final class MiniNotificationStore: ObservableObject {
    @Published var enabled: Bool

    private let defaults: UserDefaults
    private let key = "bloom_mini_notifications_v1"
    private let center = UNUserNotificationCenter.current()

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if defaults.object(forKey: key) == nil {
            enabled = true
        } else {
            enabled = defaults.bool(forKey: key)
        }
    }

    func setEnabled(_ enabled: Bool) {
        self.enabled = enabled
        defaults.set(enabled, forKey: key)
        if enabled {
            Task { await requestAndSchedule() }
        } else {
            center.removeAllPendingNotificationRequests()
        }
    }

    func refresh() {
        if enabled {
            Task { await requestAndSchedule() }
        } else {
            center.removeAllPendingNotificationRequests()
        }
    }

    private func requestAndSchedule() async {
        do {
            let granted = try await center.requestAuthorization(options: [.alert, .sound, .badge])
            guard granted, enabled else { return }
            center.removeAllPendingNotificationRequests()
            let messages = [
                (9, 0, "Mini: Buenos días. Un vaso de agua ya es un paso de héroe."),
                (14, 0, "Mini: Un hábito pequeño también defiende el reino Esmeralda."),
                (20, 30, "Mini: Si hoy costó, respira. Mañana volvemos al camino juntos.")
            ]
            for (index, item) in messages.enumerated() {
                var date = DateComponents()
                date.hour = item.0
                date.minute = item.1
                let content = UNMutableNotificationContent()
                content.title = "Mini"
                content.body = item.2
                content.sound = .default
                let trigger = UNCalendarNotificationTrigger(dateMatching: date, repeats: true)
                let request = UNNotificationRequest(identifier: "mini-\(index)", content: content, trigger: trigger)
                try await center.add(request)
            }
        } catch {
            // Las notificaciones son opcionales; el resto de la app sigue en local.
        }
    }
}

import Foundation
import UserNotifications

/// Mit einem kostenlosen Apple-Konto läuft die installierte App nach 7 Tagen ab.
/// Das Datum steht im Installationsprofil (embedded.mobileprovision) – daraus kommen Hinweis und Erinnerung.
enum AppExpiry {
    private static let notificationIDs = ["app-expiry-1", "app-expiry-0"]

    /// Ablaufdatum des Installationsprofils, nil im Simulator oder bei App-Store-Installationen
    static let date: Date? = {
        guard let url = Bundle.main.url(forResource: "embedded", withExtension: "mobileprovision"),
              let data = try? Data(contentsOf: url) else { return nil }
        // Die Datei ist signiert; der lesbare Teil ist eine XML-Property-List darin.
        guard let start = data.range(of: Data("<?xml".utf8)),
              let end = data.range(of: Data("</plist>".utf8), in: start.lowerBound..<data.endIndex) else { return nil }
        let plistData = data.subdata(in: start.lowerBound..<end.upperBound)
        guard let plist = try? PropertyListSerialization.propertyList(from: plistData, format: nil) as? [String: Any] else { return nil }
        return plist["ExpirationDate"] as? Date
    }()

    /// Volle Tage bis zum Ablauf (0 = heute)
    static var daysLeft: Int? {
        guard let date else { return nil }
        let cal = Calendar.current
        return cal.dateComponents([.day], from: cal.startOfDay(for: .now), to: cal.startOfDay(for: date)).day
    }

    static var isExpiringSoon: Bool { (daysLeft ?? 99) <= 1 }

    /// Erinnerungen am Vortag um 19 Uhr und am Ablauftag um 9 Uhr
    static func scheduleReminders() {
        guard let date else { return }
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: notificationIDs)
        let cal = Calendar.current
        let dayBefore = cal.date(byAdding: .day, value: -1, to: date).flatMap {
            cal.date(bySettingHour: 19, minute: 0, second: 0, of: $0)
        }
        let sameDay = cal.date(bySettingHour: 9, minute: 0, second: 0, of: date).map { min($0, date.addingTimeInterval(-3600)) }
        let texts = [
            (dayBefore, "GymPlan läuft morgen ab", "Schließ das iPhone heute oder morgen früh an den Mac an und starte ./build-and-install.sh – deine Daten bleiben erhalten."),
            (sameDay, "GymPlan läuft heute ab", "Bitte heute neu installieren: iPhone an den Mac, im Ordner gym-app ./build-and-install.sh starten."),
        ]
        for (i, item) in texts.enumerated() {
            guard let when = item.0, when > .now else { continue }
            let content = UNMutableNotificationContent()
            content.title = item.1
            content.body = item.2
            content.sound = .default
            let comps = cal.dateComponents([.year, .month, .day, .hour, .minute], from: when)
            let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
            center.add(UNNotificationRequest(identifier: notificationIDs[i], content: content, trigger: trigger))
        }
    }

    static var text: String? {
        guard let date, let days = daysLeft else { return nil }
        let when = date.formatted(.dateTime.weekday(.wide).day().month(.wide).hour().minute())
        switch days {
        case ..<0: return "Abgelaufen – bitte neu installieren."
        case 0: return "Läuft heute ab (\(when))."
        case 1: return "Läuft morgen ab (\(when))."
        default: return "Läuft in \(days) Tagen ab (\(when))."
        }
    }
}

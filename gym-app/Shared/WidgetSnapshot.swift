import Foundation

/// Kurzfassung der App-Daten für das Widget auf dem Home-Bildschirm.
/// Die App schreibt sie in die gemeinsame App Group, das Widget liest sie.
/// Diese Datei gehört zur App und zum Widget (Ordner Shared).
struct WidgetSnapshot: Codable, Equatable {
    var day: String                 // "yyyy-MM-dd" der Essenswerte
    var nextName: String?
    var nextDate: Date?
    var nextExercises: Int
    var nextMinutes: Int
    var activeWorkout: String?
    var kcalEaten: Int
    var kcalTarget: Int
    var protein: Int
    var proteinTarget: Int
    var weight: Double?
    var goalKg: Double?
    var weightTrend: Double?        // kg pro Woche, positiv = abgenommen
    var weekDone: Int
    var weekPlanned: Int

    static let appGroup = "group.de.timo.gymplan"
    private static let key = "widgetSnapshot"

    static func load() -> WidgetSnapshot? {
        guard let data = UserDefaults(suiteName: appGroup)?.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(WidgetSnapshot.self, from: data)
    }

    /// Speichert nur, wenn sich etwas geändert hat. Gibt true zurück, wenn neu geschrieben wurde.
    @discardableResult
    func store() -> Bool {
        guard let defaults = UserDefaults(suiteName: Self.appGroup),
              let data = try? JSONEncoder().encode(self) else { return false }
        if defaults.data(forKey: Self.key) == data { return false }
        defaults.set(data, forKey: Self.key)
        return true
    }

    static func todayKey(_ date: Date = .now) -> String {
        let c = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day], from: date)
        return String(format: "%04ld-%02ld-%02ld", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }

    static let preview = WidgetSnapshot(day: todayKey(), nextName: "Push", nextDate: .now, nextExercises: 6, nextMinutes: 55,
                                        activeWorkout: nil, kcalEaten: 1240, kcalTarget: 2490, protein: 96, proteinTarget: 180,
                                        weight: 108.4, goalKg: 100, weightTrend: 0.6, weekDone: 2, weekPlanned: 3)
}

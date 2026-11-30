import ActivityKit
import Foundation

/// Daten der Live-Aktivität bei Läufen und freien Trainings.
/// Diese Datei gehört zur App und zum Widget (Ordner Shared).
struct CardioActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        /// z. B. „Zügig“, „Zone 2“, „Lauf“
        var phase: String
        /// Belastung (orange) statt Erholung (blau)
        var hard: Bool
        /// Ende des Intervall-Abschnitts für den Countdown
        var phaseEnd: Date?
        /// Rechnerischer Start für die laufende Gesamtzeit (Pausen herausgerechnet)
        var startedAt: Date
        /// Gesamtzeit in Sekunden, wenn pausiert
        var pausedElapsed: Double?
        var km: Double
        /// „5:42 /km“, „18,4 km/h“ oder leer
        var pace: String
        var hr: Int?
        var next: String?
    }

    var title: String
    var icon: String
    var showsDistance: Bool
}

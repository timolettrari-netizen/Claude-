import ActivityKit
import Foundation

/// Daten der Live-Aktivität (Sperrbildschirm / Dynamic Island) während eines Trainings.
/// Diese Datei gehört zur App und zum Widget (Ordner Shared).
struct WorkoutActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        /// Aktuelle Übung, z. B. „Bankdrücken (Langhantel)“
        var exercise: String
        /// „Satz 2 von 4“ oder „Aufwärmen“
        var setText: String
        /// Vorgabe für den nächsten Satz, z. B. „60 kg × 10“
        var target: String
        var restStart: Date?
        var restEnd: Date?
        var done: Int
        var total: Int
    }

    var title: String
    var startedAt: Date
}

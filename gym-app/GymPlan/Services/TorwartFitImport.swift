import Foundation

/// Übernimmt Daten aus einem TorwartFit-Backup (Profil → Backup exportieren):
/// Gewichtsverlauf, Gym-Trainings mit Gewichten und Wiederholungen sowie Körperdaten und Gewichtsziel.
extension Store {
    struct ImportResult {
        var weights = 0
        var workouts = 0
        var profile = false

        var text: String {
            var parts: [String] = []
            if weights > 0 { parts.append("\(weights) Wiegungen") }
            if workouts > 0 { parts.append("\(workouts) Trainings") }
            if profile { parts.append("Körperdaten und Gewichtsziel") }
            return parts.isEmpty ? "Nichts Neues gefunden – alles war schon da." : "Übernommen: " + parts.joined(separator: ", ") + "."
        }
    }

    /// TorwartFit-Übungen → GymPlan-Übungen (Torwart-Drills ohne Gegenstück werden übersprungen)
    static let torwartFitMap: [String: String] = [
        "gob": "goblet_squat", "bss": "bulgarian", "rdl": "sl_rdl_bw", "nord": "nordic", "calf": "bw_calf",
        "push": "pushup", "row": "db_row", "ohp": "db_shoulder", "pall": "pallof", "side": "side_plank",
        "dead": "dead_bug", "ytw": "ytw", "thrust": "hip_thrust", "lpull": "lat_pulldown", "legp": "leg_press",
        "sqb": "back_squat", "dbbench": "db_bench", "rdlbb": "rdl", "plank": "plank", "incpress": "incline_db",
        "lcurl": "lying_leg_curl", "face": "face_pull", "ccrunch": "cable_crunch", "lunge": "db_lunge",
        "apull": "assisted_pullup", "lext": "leg_ext", "hammer": "hammer_curl", "tpush": "pushdown",
        "latraise": "lateral_raise",
    ]

    func importTorwartFit(from url: URL) throws -> ImportResult {
        let data = try Data(contentsOf: url)
        guard let root = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw CocoaError(.fileReadCorruptFile)
        }
        var result = ImportResult()

        // Gewichtsverlauf
        if let weights = root["weights"] as? [[String: Any]] {
            for w in weights {
                guard let date = Self.parseDate(w["date"]), let kg = Self.number(w["kg"]), kg > 30 else { continue }
                if bodyWeights.contains(where: { Self.calendar.isDate($0.date, inSameDayAs: date) }) { continue }
                bodyWeights.append(BodyEntry(date: date, kg: (kg * 10).rounded() / 10, source: "torwartfit"))
                result.weights += 1
            }
            bodyWeights.sort { $0.date < $1.date }
        }

        // Trainings mit Gewichten
        if let oldLogs = root["logs"] as? [[String: Any]] {
            for l in oldLogs {
                guard let date = Self.parseDate(l["date"]), let sets = l["sets"] as? [String: Any] else { continue }
                if logs.contains(where: { abs($0.date.timeIntervalSince(date)) < 60 }) { continue }
                var entries: [ExerciseLog] = []
                for (oldID, value) in sets {
                    guard let newID = Self.torwartFitMap[oldID], let list = value as? [[String: Any]] else { continue }
                    let parsed: [SetLog] = list.compactMap { s in
                        guard let reps = Self.number(s["reps"]), reps > 0 else { return nil }
                        return SetLog(weight: max(0, Self.number(s["kg"]) ?? 0), reps: Int(reps))
                    }
                    if !parsed.isEmpty { entries.append(ExerciseLog(exerciseID: newID, sets: parsed)) }
                }
                guard !entries.isEmpty else { continue }
                let minutes = Self.number(l["minutes"]) ?? 45
                let session = (l["title"] as? String) ?? (l["session"] as? String) ?? "Training"
                logs.append(WorkoutLog(date: date, duration: minutes * 60, dayName: "TorwartFit · \(Self.sessionName(session))",
                                       exercises: entries.sorted { $0.exerciseID < $1.exerciseID }, prs: []))
                result.workouts += 1
            }
            logs.sort { $0.date > $1.date }
        }

        // Körperdaten und Ziel – nur wenn hier noch nichts festgelegt wurde
        if !profile.configured, let body = root["body"] as? [String: Any] {
            var p = profile
            if let h = Self.number(body["heightCm"]) { p.heightCm = h }
            if let a = Self.number(body["age"]) { p.age = Int(a) }
            if let s = Self.number(body["startKg"]) { p.startKg = s }
            if let d = Self.parseDate(body["startDate"]) { p.startDate = d }
            if let g = Self.number(body["goalKg"]) { p.goalKg = g }
            if let d = Self.parseDate(body["goalDate"]) { p.goalDate = d }
            p.configured = true
            profile = p
            result.profile = true
        }

        save()
        return result
    }

    private static func sessionName(_ id: String) -> String {
        let names = ["kraftA": "Kraft A", "kraftB": "Kraft B", "explo": "Explosivität", "react": "Reaktion",
                     "mob": "Beweglichkeit", "mobS": "Aktivierung", "run": "Lauf + Dehnen", "gymA": "Gym A",
                     "gymB": "Gym B", "gymC": "Gym C", "hiit": "Spielnahe Ausdauer"]
        return names[id] ?? id
    }

    private static func number(_ v: Any?) -> Double? {
        if let d = v as? Double { return d }
        if let i = v as? Int { return Double(i) }
        if let n = v as? NSNumber { return n.doubleValue }
        if let s = v as? String { return Fmt.parse(s) }
        return nil
    }

    /// Datum aus ISO 8601 (mit oder ohne Sekundenbruchteile) oder als Sekunden seit 2001
    private static func parseDate(_ v: Any?) -> Date? {
        if let s = v as? String {
            let f = ISO8601DateFormatter()
            if let d = f.date(from: s) { return d }
            f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
            if let d = f.date(from: s) { return d }
            f.formatOptions = [.withFullDate]
            return f.date(from: s)
        }
        if let t = number(v) { return Date(timeIntervalSinceReferenceDate: t) }
        return nil
    }
}

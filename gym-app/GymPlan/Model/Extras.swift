import Foundation
import SwiftUI
import UserNotifications

// MARK: - 5. Sätze pro Muskelgruppe

struct MuscleVolume: Identifiable {
    let muscle: Muscle
    let sets: Double
    let target: ClosedRange<Double>
    var id: String { muscle.rawValue }

    enum Status { case none, low, good, high }

    var status: Status {
        if sets < 0.5 { return .none }
        if sets < target.lowerBound { return .low }
        if sets > target.upperBound { return .high }
        return .good
    }

    var color: Color {
        switch status {
        case .none: return .red
        case .low: return .orange
        case .good: return .green
        case .high: return .purple
        }
    }

    var statusText: String {
        switch status {
        case .none: return "nicht trainiert"
        case .low: return "zu wenig"
        case .good: return "optimal"
        case .high: return "sehr viel"
        }
    }
}

extension Store {
    /// Nebenmuskeln von Grundübungen zählen halb
    private static func secondary(_ p: MovementPattern) -> [Muscle] {
        switch p {
        case .squat, .lunge: return [.glutes]
        case .hinge: return [.glutes, .back]
        case .horizontalPush: return [.triceps, .shoulders]
        case .verticalPush: return [.triceps]
        case .horizontalPull, .verticalPull: return [.biceps]
        default: return []
        }
    }

    /// Arbeitssätze je Muskel in den letzten 7 Tagen
    func weeklyMuscleVolume(days: Int = 7) -> [MuscleVolume] {
        let since = Self.calendar.date(byAdding: .day, value: -days, to: .now) ?? .now
        var sets: [Muscle: Double] = [:]
        for log in logs where log.date >= since {
            for e in log.exercises {
                guard let info = ExerciseLibrary.exercise(e.exerciseID) else { continue }
                let n = Double(e.sets.count)
                sets[info.muscle, default: 0] += n
                if info.compound {
                    for m in Self.secondary(info.pattern) { sets[m, default: 0] += n * 0.5 }
                }
            }
        }
        return Muscle.allCases.map { m in
            let target: ClosedRange<Double> = (m == .core || m == .calves) ? 4...12 : (m == .biceps || m == .triceps ? 6...16 : 10...20)
            return MuscleVolume(muscle: m, sets: sets[m] ?? 0, target: target)
        }
    }
}

// MARK: - 6. Läufe im Wochenplan

struct PlannedRunEntry: Codable, Identifiable, Hashable {
    var id = UUID()
    var weekday: Int                 // 1 = Montag … 7 = Sonntag
    var kind: ActivityKind
    var indoor = false
    var zone = 2
    var goalKm: Double?
    var goalMinutes: Int?
    var programName: String?

    var title: String {
        var t = kind.title
        if kind == .hrZone { t += " Zone \(zone)" }
        if let km = goalKm { t += " · \(km.formatted(.number.precision(.fractionLength(0...1)))) km" }
        if let m = goalMinutes { t += " · \(m) Min" }
        if kind == .intervals, let p = programName { t += " · \(p)" }
        if indoor { t += " · \(kind.indoorTitle)" }
        return t
    }

    /// Geschätzte Dauer in Minuten
    var estimatedMinutes: Int {
        if let m = goalMinutes { return m }
        if kind == .intervals, let p = IntervalProgram.presets.first(where: { $0.name == programName }) { return p.totalSeconds / 60 }
        if let km = goalKm { return Int(km * (kind == .walk ? 12 : 6.5)) }
        return 40
    }

    func setup() -> CardioSetup {
        var s = CardioSetup(kind: kind)
        s.indoor = indoor && kind.supportsIndoor
        s.zone = zone
        s.goalKm = goalKm
        s.goalMinutes = goalMinutes
        if kind == .intervals {
            s.program = IntervalProgram.presets.first { $0.name == programName } ?? IntervalProgram.presets[4]
        }
        if kind == .walk { s.startSpeed = 5 }
        return s
    }
}

extension Store {
    func plannedRuns(on date: Date) -> [PlannedRunEntry] {
        let wd = Self.weekdayIndex(date)
        return runSchedule.filter { $0.weekday == wd }
    }

    /// Geplanter Lauf heute, der noch nicht erledigt ist
    var openRunToday: PlannedRunEntry? {
        let today = Date.now
        guard cardio(on: today).isEmpty,
              !watchWorkouts(on: today).contains(where: { !$0.isStrength }) else { return nil }
        return plannedRuns(on: today).first
    }

    func addPlannedRun(_ entry: PlannedRunEntry) {
        runSchedule.append(entry)
        runSchedule.sort { $0.weekday < $1.weekday }
        save()
        scheduleTrainingReminders()
    }

    func removePlannedRun(_ id: UUID) {
        runSchedule.removeAll { $0.id == id }
        save()
        scheduleTrainingReminders()
    }

    /// Geschätzter Verbrauch eines geplanten, noch nicht gelaufenen Laufs
    func plannedRunKcal(on date: Date) -> Int {
        guard cardio(on: date).isEmpty, !watchWorkouts(on: date).contains(where: { !$0.isStrength }) else { return 0 }
        return plannedRuns(on: date).reduce(0) { total, r in
            total + cardioKcal(kind: r.kind, seconds: Double(r.estimatedMinutes * 60), km: r.goalKm ?? 0, avgHR: nil)
        }
    }
}

// MARK: - 7. Trainings-Erinnerung

extension Store {
    func scheduleTrainingReminders() {
        let center = UNUserNotificationCenter.current()
        let ids = (1...7).map { "training-\($0)" }
        center.removePendingNotificationRequests(withIdentifiers: ids)
        guard reminderOn else { return }
        for wd in 1...7 {
            var parts: [String] = []
            if let day = plan?.days.first(where: { $0.weekday == wd }) {
                parts.append("\(day.name) · \(day.exercises.count) Übungen · ca. \(PlanGenerator.minutes(of: day)) Min")
            }
            parts += runSchedule.filter { $0.weekday == wd }.map(\.title)
            guard !parts.isEmpty else { continue }
            let content = UNMutableNotificationContent()
            content.title = "Heute steht Training an 💪"
            content.body = parts.joined(separator: " – ")
            content.sound = .default
            var comps = DateComponents()
            comps.weekday = wd % 7 + 1          // Apple: 1 = Sonntag, 2 = Montag …
            comps.hour = reminderMinutes / 60
            comps.minute = reminderMinutes % 60
            let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
            center.add(UNNotificationRequest(identifier: "training-\(wd)", content: content, trigger: trigger))
        }
    }
}

// MARK: - 8. Kraftziele und Kraftlevel

struct StrengthGoal: Codable, Identifiable, Hashable {
    var id = UUID()
    var exerciseID: String
    var targetKg: Double
    var created: Date
}

struct StrengthLevel {
    let exerciseID: String
    let e1rm: Double
    let ratio: Double
    let level: Int            // 0 … 5
    let nextKg: Double?       // Gewicht für die nächste Stufe (1RM)

    static let names = ["Einsteiger", "Anfänger", "Fortgeschritten", "Stark", "Sehr stark", "Elite"]
    var name: String { Self.names[min(level, 5)] }
}

extension Store {
    /// Vielfaches des Körpergewichts (1RM) je Stufe, für Männer; Frauen etwa 65 %
    static let strengthStandards: [String: [Double]] = [
        "bench": [0.5, 0.75, 1.0, 1.25, 1.5],
        "back_squat": [0.75, 1.0, 1.25, 1.5, 2.0],
        "deadlift": [1.0, 1.25, 1.5, 2.0, 2.5],
        "ohp": [0.35, 0.5, 0.65, 0.8, 1.0],
        "barbell_row": [0.5, 0.65, 0.8, 1.0, 1.25],
        "leg_press": [1.25, 1.75, 2.25, 2.75, 3.5],
        "db_bench": [0.2, 0.3, 0.4, 0.5, 0.65],
    ]

    func strengthLevels() -> [StrengthLevel] {
        let kg = currentKg
        let factor = profile.sex == .male ? 1.0 : 0.65
        return Self.strengthStandards.keys.sorted().compactMap { id in
            let best = bestE1RM(id)
            guard best > 0, let steps = Self.strengthStandards[id] else { return nil }
            let ratio = best / kg
            let level = steps.filter { ratio >= $0 * factor }.count
            let next = level < steps.count ? steps[level] * factor * kg : nil
            return StrengthLevel(exerciseID: id, e1rm: best, ratio: ratio, level: level, nextKg: next)
        }
    }

    func bestE1RM(_ exerciseID: String) -> Double {
        history(for: exerciseID).map(\.e1rm).max() ?? 0
    }

    /// Zuwachs des geschätzten 1RM in kg pro Woche (lineare Regression, letzte 90 Tage)
    func e1rmTrend(_ exerciseID: String) -> Double? {
        let since = Self.calendar.date(byAdding: .day, value: -90, to: .now) ?? .now
        let pts = history(for: exerciseID).filter { $0.date >= since && $0.e1rm > 0 }
        guard pts.count >= 3, let first = pts.first else { return nil }
        let xs = pts.map { $0.date.timeIntervalSince(first.date) / 86400 / 7 }
        let ys = pts.map(\.e1rm)
        let n = Double(pts.count)
        let mx = xs.reduce(0, +) / n, my = ys.reduce(0, +) / n
        var num = 0.0, den = 0.0
        for i in 0..<pts.count {
            num += (xs[i] - mx) * (ys[i] - my)
            den += (xs[i] - mx) * (xs[i] - mx)
        }
        guard den > 0 else { return nil }
        return num / den
    }

    func goalForecast(_ goal: StrengthGoal) -> Date? {
        let current = bestE1RM(goal.exerciseID)
        guard current < goal.targetKg, let rate = e1rmTrend(goal.exerciseID), rate > 0.05 else { return nil }
        let weeks = (goal.targetKg - current) / rate
        guard weeks < 104 else { return nil }
        return Self.calendar.date(byAdding: .day, value: Int(weeks * 7), to: .now)
    }

    func addStrengthGoal(exerciseID: String, targetKg: Double) {
        strengthGoals.removeAll { $0.exerciseID == exerciseID }
        strengthGoals.append(StrengthGoal(exerciseID: exerciseID, targetKg: targetKg, created: .now))
        save()
    }

    func removeStrengthGoal(_ id: UUID) {
        strengthGoals.removeAll { $0.id == id }
        save()
    }
}

// MARK: - 10. Eigene Rezepte, Favoriten, Ausschlüsse

extension Store {
    /// Alle Rezepte ohne ausgeschlossene Zutaten
    var allRecipes: [Recipe] {
        (recipeBook.recipes + customRecipes).filter { !isExcluded($0) }
    }

    func isExcluded(_ r: Recipe) -> Bool {
        let words = excludedFoods.map { $0.lowercased().trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        guard !words.isEmpty else { return false }
        let text = ([r.name] + r.ingredients.map(\.name)).joined(separator: " ").lowercased()
        return words.contains { text.contains($0) }
    }

    func toggleFavorite(_ id: String) {
        if favoriteRecipes.contains(id) { favoriteRecipes.remove(id) } else { favoriteRecipes.insert(id) }
        save()
    }

    func saveCustomRecipe(_ r: Recipe) {
        customRecipes.removeAll { $0.id == r.id }
        customRecipes.append(r)
        save()
    }

    func deleteCustomRecipe(_ id: String) {
        customRecipes.removeAll { $0.id == id }
        favoriteRecipes.remove(id)
        save()
    }
}

// MARK: - 11. Wasser

extension Store {
    func water(on date: Date) -> Int { waterLog[Self.dayKey(date)] ?? 0 }

    func waterGoal(on date: Date) -> Int {
        let base = Int((currentKg * 35 / 250).rounded()) * 250
        return min(4000, max(2000, base)) + (dayType(date) == .training ? 500 : 0)
    }

    func addWater(_ ml: Int, on date: Date = .now) {
        let key = Self.dayKey(date)
        waterLog[key] = max(0, (waterLog[key] ?? 0) + ml)
        let cutoff = Self.dayKey(Self.calendar.date(byAdding: .day, value: -60, to: .now) ?? .now)
        waterLog = waterLog.filter { $0.key >= cutoff }
        save()
    }
}

// MARK: - 14. Abzeichen

struct BadgeDef: Identifiable {
    let id: String
    let title: String
    let detail: String
    let icon: String
    let color: Color
    let threshold: Double
    let metric: (Store) -> Double
}

extension Store {
    static let badges: [BadgeDef] = {
        var out: [BadgeDef] = []
        func add(_ prefix: String, _ values: [Double], icon: String, color: Color,
                 title: @escaping (Double) -> String, detail: @escaping (Double) -> String, metric: @escaping (Store) -> Double) {
            for v in values {
                out.append(BadgeDef(id: "\(prefix)-\(Int(v))", title: title(v), detail: detail(v), icon: icon, color: color,
                                    threshold: v, metric: metric))
            }
        }
        add("workouts", [1, 10, 25, 50, 100, 250], icon: "figure.strengthtraining.traditional", color: .orange,
            title: { $0 == 1 ? "Erster Schritt" : "\(Int($0)) Trainings" },
            detail: { "\(Int($0)) Trainings insgesamt (Kraft, Lauf & mehr)" },
            metric: { Double($0.logs.count + $0.cardioLogs.count) })
        add("streak", [4, 8, 12, 26], icon: "flame.fill", color: .red,
            title: { "\(Int($0)) Wochen am Stück" },
            detail: { "\(Int($0)) Wochen in Folge mindestens ein Training" },
            metric: { Double($0.weekStreak) })
        add("prs", [1, 10, 25, 50], icon: "trophy.fill", color: .yellow,
            title: { $0 == 1 ? "Erste Bestleistung" : "\(Int($0)) Bestleistungen" },
            detail: { "\(Int($0)) neue Bestleistungen" },
            metric: { Double($0.totalPRs) })
        add("km", [10, 50, 100, 250, 500], icon: "figure.run", color: .teal,
            title: { "\(Int($0)) km gelaufen" },
            detail: { "\(Int($0)) Kilometer mit GymPlan gelaufen" },
            metric: { $0.cardioLogs.filter { $0.kind.isRunning }.reduce(0.0) { $0 + $1.km } })
        add("tons", [10, 50, 100, 250], icon: "scalemass.fill", color: .purple,
            title: { "\(Int($0)) Tonnen bewegt" },
            detail: { "\(Int($0)) Tonnen Gesamtvolumen (Gewicht × Wiederholungen)" },
            metric: { $0.logs.reduce(0.0) { $0 + $1.volume } / 1000 })
        add("lost", [2, 5, 10, 15, 20], icon: "arrow.down.circle.fill", color: .green,
            title: { "−\(Int($0)) kg" },
            detail: { "\(Int($0)) kg seit dem Start abgenommen" },
            metric: { $0.profile.configured ? max(0, $0.profile.startKg - $0.currentKg) : 0 })
        add("egym", [5, 25], icon: "bolt.circle.fill", color: .blue,
            title: { "\(Int($0)) E-Gym Zirkel" },
            detail: { "\(Int($0)) E-Gym Zirkel absolviert" },
            metric: { Double($0.logs.filter { $0.dayName == "E-Gym Zirkel" }.count) })
        add("early", [5], icon: "sunrise.fill", color: .pink,
            title: { _ in "Frühaufsteher" },
            detail: { "\(Int($0)) Trainings vor 7 Uhr morgens" },
            metric: { s in
                Double(s.logs.filter { Store.calendar.component(.hour, from: $0.date) < 7 }.count
                       + s.cardioLogs.filter { Store.calendar.component(.hour, from: $0.date) < 7 }.count)
            })
        return out
    }()

    /// Prüft auf neue Abzeichen und merkt sie sich. Gibt die neuen zurück.
    @discardableResult
    func checkBadges() -> [BadgeDef] {
        var new: [BadgeDef] = []
        for b in Self.badges where unlockedBadges[b.id] == nil && b.metric(self) >= b.threshold {
            unlockedBadges[b.id] = .now
            new.append(b)
        }
        if !new.isEmpty { save() }
        return new
    }
}

import Foundation
import Observation

/// Zentrale Daten der App: Plan, Trainingsprotokoll, laufendes Training, Körpergewicht.
/// Alles wird als JSON lokal auf dem iPhone gespeichert.
@Observable
final class Store {
    /// Eine gemeinsame Instanz für App und Kurzbefehle (Siri)
    static let shared = Store()

    var plan: TrainingPlan? = nil
    var logs: [WorkoutLog] = []          // neueste zuerst
    var active: ActiveWorkout? = nil
    var bodyWeights: [BodyEntry] = []    // älteste zuerst
    var restAlerts = true
    var profile = BodyProfile()
    var mealPicks: [String: String] = [:]
    var eaten: Set<String> = []
    var foodLog: [FoodEntry] = []
    var healthEnabled = false
    var saveWorkoutsToHealth = true
    var externalWorkouts: [ExternalWorkout] = []     // neueste zuerst
    var activeEnergy: [String: Int] = [:]            // "yyyy-MM-dd" → aktive kcal laut Uhr
    var warmupsEnabled = true
    var cardioLogs: [CardioLog] = []             // neueste zuerst
    var heartRateMax: Int? = nil                  // eigener Maximalpuls
    var voiceCoach = true
    var egymMachines: [String] = ExerciseLibrary.egymOrder
    var egymRounds = 1
    var measurements: [MeasurementEntry] = []     // älteste zuerst
    var progressPhotos: [ProgressPhoto] = []      // älteste zuerst
    var recovery: RecoveryData? = nil
    var runSchedule: [PlannedRunEntry] = []
    var reminderOn = false
    var reminderMinutes = 17 * 60
    var strengthGoals: [StrengthGoal] = []
    var customRecipes: [Recipe] = []
    var favoriteRecipes: Set<String> = []
    var excludedFoods: [String] = []
    var waterLog: [String: Int] = [:]
    var unlockedBadges: [String: Date] = [:]
    var coachChat: [ChatMessage] = []
    var reviews: [WeeklyReview] = []

    // Nur für die Oberfläche, wird nicht gespeichert
    var showWorkout = false
    var showGenerator = false
    var cardioLaunch: CardioSetup? = nil
    /// Neue Abzeichen aus dem letzten Training (für die Zusammenfassung)
    var lastNewBadges: [String] = []
    var stepsToday = 0
    var coachKeySet = false

    init() {
        load()
        coachKeySet = !(Keychain.get("anthropic_api_key") ?? "").isEmpty
    }

    // MARK: - Speichern

    private struct Snapshot: Codable {
        var plan: TrainingPlan?
        var logs: [WorkoutLog]
        var active: ActiveWorkout?
        var bodyWeights: [BodyEntry]
        var restAlerts: Bool?
        var profile: BodyProfile?
        var mealPicks: [String: String]?
        var eaten: Set<String>?
        var foodLog: [FoodEntry]?
        var healthEnabled: Bool?
        var saveWorkoutsToHealth: Bool?
        var externalWorkouts: [ExternalWorkout]?
        var activeEnergy: [String: Int]?
        var warmupsEnabled: Bool?
        var cardioLogs: [CardioLog]?
        var heartRateMax: Int?
        var voiceCoach: Bool?
        var egymMachines: [String]?
        var egymRounds: Int?
        var measurements: [MeasurementEntry]?
        var progressPhotos: [ProgressPhoto]?
        var recovery: RecoveryData?
        var runSchedule: [PlannedRunEntry]?
        var reminderOn: Bool?
        var reminderMinutes: Int?
        var strengthGoals: [StrengthGoal]?
        var customRecipes: [Recipe]?
        var favoriteRecipes: Set<String>?
        var excludedFoods: [String]?
        var waterLog: [String: Int]?
        var unlockedBadges: [String: Date]?
        var coachChat: [ChatMessage]?
        var reviews: [WeeklyReview]?
    }

    private static var fileURL: URL {
        URL.applicationSupportDirectory.appending(path: "gymplan.json")
    }

    private var snapshot: Snapshot {
        Snapshot(plan: plan, logs: logs, active: active, bodyWeights: bodyWeights, restAlerts: restAlerts,
                 profile: profile, mealPicks: mealPicks, eaten: eaten, foodLog: foodLog,
                 healthEnabled: healthEnabled, saveWorkoutsToHealth: saveWorkoutsToHealth,
                 externalWorkouts: externalWorkouts, activeEnergy: activeEnergy, warmupsEnabled: warmupsEnabled,
                 cardioLogs: cardioLogs, heartRateMax: heartRateMax, voiceCoach: voiceCoach,
                 egymMachines: egymMachines, egymRounds: egymRounds,
                 measurements: measurements, progressPhotos: progressPhotos, recovery: recovery,
                 runSchedule: runSchedule, reminderOn: reminderOn, reminderMinutes: reminderMinutes,
                 strengthGoals: strengthGoals, customRecipes: customRecipes, favoriteRecipes: favoriteRecipes,
                 excludedFoods: excludedFoods, waterLog: waterLog, unlockedBadges: unlockedBadges,
                 coachChat: coachChat, reviews: reviews)
    }

    func save() {
        do {
            try FileManager.default.createDirectory(at: URL.applicationSupportDirectory, withIntermediateDirectories: true)
            let data = try JSONEncoder().encode(snapshot)
            try data.write(to: Self.fileURL, options: .atomic)
        } catch {
            print("Speichern fehlgeschlagen: \(error)")
        }
    }

    private func load() {
        guard let data = try? Data(contentsOf: Self.fileURL) else { return }
        do {
            apply(try JSONDecoder().decode(Snapshot.self, from: data))
        } catch {
            // Datei nicht lesbar: Kopie aufheben, damit beim nächsten Speichern nichts verloren geht
            let stamp = Int(Date.now.timeIntervalSince1970)
            let copy = URL.applicationSupportDirectory.appending(path: "gymplan-unlesbar-\(stamp).json")
            try? FileManager.default.copyItem(at: Self.fileURL, to: copy)
            print("Laden fehlgeschlagen, Kopie unter \(copy.lastPathComponent): \(error)")
        }
    }

    private func apply(_ snap: Snapshot) {
        plan = snap.plan
        logs = snap.logs.sorted { $0.date > $1.date }
        active = snap.active
        bodyWeights = snap.bodyWeights.sorted { $0.date < $1.date }
        restAlerts = snap.restAlerts ?? true
        profile = snap.profile ?? BodyProfile()
        foodLog = snap.foodLog ?? []
        // Abhaken und Tausch nur für die letzten 60 Tage aufbewahren
        let cutoff = Self.dayKey(Self.calendar.date(byAdding: .day, value: -60, to: .now) ?? .now)
        mealPicks = (snap.mealPicks ?? [:]).filter { $0.key >= cutoff }
        eaten = (snap.eaten ?? []).filter { $0 >= cutoff }
        healthEnabled = snap.healthEnabled ?? false
        saveWorkoutsToHealth = snap.saveWorkoutsToHealth ?? true
        externalWorkouts = snap.externalWorkouts ?? []
        activeEnergy = snap.activeEnergy ?? [:]
        warmupsEnabled = snap.warmupsEnabled ?? true
        cardioLogs = (snap.cardioLogs ?? []).sorted { $0.date > $1.date }
        heartRateMax = snap.heartRateMax
        voiceCoach = snap.voiceCoach ?? true
        egymMachines = (snap.egymMachines ?? ExerciseLibrary.egymOrder).filter { ExerciseLibrary.exercise($0) != nil }
        egymRounds = snap.egymRounds ?? 1
        measurements = (snap.measurements ?? []).sorted { $0.date < $1.date }
        // Nur Fotos, deren Datei auf diesem iPhone liegt
        progressPhotos = (snap.progressPhotos ?? [])
            .filter { FileManager.default.fileExists(atPath: Self.photoURL($0.fileName).path) }
            .sorted { $0.date < $1.date }
        recovery = snap.recovery
        runSchedule = snap.runSchedule ?? []
        reminderOn = snap.reminderOn ?? false
        reminderMinutes = snap.reminderMinutes ?? 17 * 60
        strengthGoals = snap.strengthGoals ?? []
        customRecipes = snap.customRecipes ?? []
        favoriteRecipes = snap.favoriteRecipes ?? []
        excludedFoods = snap.excludedFoods ?? []
        waterLog = snap.waterLog ?? [:]
        unlockedBadges = snap.unlockedBadges ?? [:]
        coachChat = snap.coachChat ?? []
        reviews = snap.reviews ?? []
    }

    func exportBackup() -> URL? {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        guard let data = try? encoder.encode(snapshot) else { return nil }
        let name = "GymPlan-Backup-\(Date.now.formatted(.iso8601.year().month().day())).json"
        let url = URL.temporaryDirectory.appending(path: name)
        do {
            try data.write(to: url, options: .atomic)
            return url
        } catch {
            return nil
        }
    }

    func importBackup(from url: URL) throws {
        let data = try Data(contentsOf: url)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let snap = try decoder.decode(Snapshot.self, from: data)
        apply(snap)
        save()
    }

    func resetAll() {
        plan = nil
        logs = []
        active = nil
        bodyWeights = []
        profile = BodyProfile()
        mealPicks = [:]
        eaten = []
        foodLog = []
        coachChat = []
        reviews = []
        externalWorkouts = []
        activeEnergy = [:]
        cardioLogs = []
        measurements = []
        for photo in progressPhotos { try? FileManager.default.removeItem(at: Self.photoURL(photo.fileName)) }
        progressPhotos = []
        recovery = nil
        runSchedule = []
        strengthGoals = []
        customRecipes = []
        favoriteRecipes = []
        excludedFoods = []
        waterLog = [:]
        unlockedBadges = [:]
        WorkoutActivity.shared.end()
        RestNotifier.shared.cancel()
        save()
    }

    // MARK: - Kalender

    static var calendar: Calendar {
        var cal = Calendar(identifier: .gregorian)
        cal.firstWeekday = 2
        cal.minimumDaysInFirstWeek = 4
        cal.locale = Locale(identifier: "de_DE")
        return cal
    }

    /// 1 = Montag … 7 = Sonntag
    static func weekdayIndex(_ date: Date) -> Int {
        let wd = calendar.component(.weekday, from: date)
        return (wd + 5) % 7 + 1
    }

    static func startOfWeek(_ date: Date = .now) -> Date {
        calendar.dateInterval(of: .weekOfYear, for: date)?.start ?? calendar.startOfDay(for: date)
    }

    func trained(on date: Date) -> Bool {
        logs.contains { Self.calendar.isDate($0.date, inSameDayAs: date) }
    }

    // MARK: - Plan

    func createPlan(_ settings: PlanSettings) {
        plan = PlanGenerator.make(settings)
        save()
        scheduleTrainingReminders()
    }

    /// Nächstes geplantes Training starten (z. B. per Siri)
    func startNextWorkout() {
        if active != nil {
            showWorkout = true
        } else if let next = nextSession() {
            startWorkout(next.day)
        } else {
            startEmptyWorkout()
        }
    }

    var currentWeek: Int {
        guard let plan else { return 1 }
        let days = Self.calendar.dateComponents([.day], from: plan.created, to: Self.calendar.startOfDay(for: .now)).day ?? 0
        return max(1, days / 7 + 1)
    }

    var isDeloadWeek: Bool {
        plan != nil && currentWeek % 4 == 0
    }

    var planFinished: Bool {
        guard let plan, plan.settings.weeks > 0 else { return false }
        return currentWeek > plan.settings.weeks
    }

    func nextSession(from date: Date = .now) -> (day: PlanDay, date: Date)? {
        guard let plan, !plan.days.isEmpty else { return nil }
        let cal = Self.calendar
        let today = cal.startOfDay(for: date)
        for offset in 0..<7 {
            guard let day = cal.date(byAdding: .day, value: offset, to: today) else { continue }
            let wd = Self.weekdayIndex(day)
            if let planDay = plan.days.first(where: { $0.weekday == wd }) {
                if offset == 0 && trained(on: day) { continue }
                return (planDay, day)
            }
        }
        // Keine Wochentage hinterlegt: einfach rotieren
        let index = logs.count % plan.days.count
        return (plan.days[index], today)
    }

    func planDay(_ id: UUID) -> PlanDay? {
        plan?.days.first { $0.id == id }
    }

    private func updateDay(_ dayID: UUID, _ change: (inout PlanDay) -> Void) {
        guard var p = plan, let i = p.days.firstIndex(where: { $0.id == dayID }) else { return }
        change(&p.days[i])
        plan = p
        save()
    }

    func swapExercise(dayID: UUID, itemID: UUID, to exerciseID: String) {
        updateDay(dayID) { day in
            if let i = day.exercises.firstIndex(where: { $0.id == itemID }) {
                day.exercises[i].exerciseID = exerciseID
                day.exercises[i].pinned = true
            }
        }
    }

    /// Hebt das Festhalten auf: die Übung wechselt wieder mit den Blöcken
    func unpinExercise(dayID: UUID, itemID: UUID) {
        updateDay(dayID) { day in
            if let i = day.exercises.firstIndex(where: { $0.id == itemID }) {
                day.exercises[i].pinned = nil
            }
        }
    }

    func removeExercise(dayID: UUID, itemID: UUID) {
        updateDay(dayID) { day in
            day.exercises.removeAll { $0.id == itemID }
        }
    }

    func changeSets(dayID: UUID, itemID: UUID, by delta: Int) {
        updateDay(dayID) { day in
            if let i = day.exercises.firstIndex(where: { $0.id == itemID }) {
                day.exercises[i].sets = min(8, max(1, day.exercises[i].sets + delta))
            }
        }
    }

    func moveExercise(dayID: UUID, itemID: UUID, up: Bool) {
        updateDay(dayID) { day in
            guard let i = day.exercises.firstIndex(where: { $0.id == itemID }) else { return }
            let j = up ? i - 1 : i + 1
            guard day.exercises.indices.contains(j) else { return }
            day.exercises.swapAt(i, j)
        }
    }

    func addExercise(dayID: UUID, exerciseID: String) {
        guard let e = ExerciseLibrary.exercise(exerciseID) else { return }
        let s = defaultScheme(for: e)
        updateDay(dayID) { day in
            day.exercises.append(PlanExercise(exerciseID: exerciseID, sets: s.sets, repLow: s.low, repHigh: s.high, rest: s.rest, pinned: true))
        }
    }

    private func defaultScheme(for e: Exercise) -> PlanGenerator.Scheme {
        PlanGenerator.scheme(goal: plan?.settings.goal ?? .muscle,
                             level: plan?.settings.level ?? .intermediate,
                             exercise: e, emphasized: false)
    }

    // MARK: - Progression

    struct Suggestion {
        var weight: Double?
        var reps: Int
        var note: String?
    }

    func lastLog(for exerciseID: String) -> ExerciseLog? {
        for log in logs {
            if let e = log.exercises.first(where: { $0.exerciseID == exerciseID }), !e.sets.isEmpty {
                return e
            }
        }
        return nil
    }

    /// Doppelte Progression: erst Wiederholungen steigern, dann Gewicht erhöhen.
    func suggestion(exerciseID: String, low: Int, high: Int) -> Suggestion {
        guard let last = lastLog(for: exerciseID) else {
            return Suggestion(weight: nil, reps: low, note: nil)
        }
        let info = ExerciseLibrary.exercise(exerciseID)
        let top = last.sets.map(\.weight).max() ?? 0
        let topSets = last.sets.filter { $0.weight == top }
        let minReps = topSets.map(\.reps).min() ?? low

        if top <= 0 {
            let step = (info?.timed ?? false) ? 5 : 1
            let target = minReps + step
            return Suggestion(weight: nil, reps: target,
                              note: "Ziel: \(target) \(info?.repUnit ?? "Wdh.") – eine Steigerung zum letzten Mal")
        }

        if topSets.allSatisfy({ $0.reps >= high }) {
            let inc = info?.increment ?? 2.5
            let next = top + inc
            return Suggestion(weight: next, reps: low,
                              note: "↑ +\(Fmt.kg(inc)) kg – letztes Mal alle Wiederholungen geschafft")
        }

        let reps = min(max(minReps + 1, low), high)
        return Suggestion(weight: top, reps: reps, note: "Gleiches Gewicht, Ziel \(reps) Wdh.")
    }

    func lastText(for exerciseID: String) -> String? {
        guard let last = lastLog(for: exerciseID) else { return nil }
        let timed = ExerciseLibrary.exercise(exerciseID)?.timed ?? false
        let weights = Set(last.sets.map(\.weight))
        if timed {
            return "Letztes Mal: " + last.sets.map { "\($0.reps) s" }.joined(separator: " · ")
        }
        if weights.count == 1, let w = weights.first {
            let reps = last.sets.map { "\($0.reps)" }.joined(separator: " · ")
            return w > 0 ? "Letztes Mal: \(Fmt.kg(w)) kg × \(reps)" : "Letztes Mal: \(reps) Wdh."
        }
        return "Letztes Mal: " + last.sets.map { "\(Fmt.kg($0.weight))×\($0.reps)" }.joined(separator: " · ")
    }

    // MARK: - Training

    func startWorkout(_ day: PlanDay, light: Bool = false) {
        guard active == nil else {
            showWorkout = true
            return
        }
        let deload = isDeloadWeek
        var warmedUp = 0
        var items: [ActiveExercise] = []
        for item in sessionItems(for: day) {
            var sug = suggestion(exerciseID: item.exerciseID, low: item.low, high: item.high)
            if let phase = item.phase, let wave = waveSuggestion(exerciseID: item.exerciseID, low: item.low, high: item.high, phase: phase) {
                sug = wave
            }
            let count = (deload || light) ? max(2, item.sets - 1) : item.sets
            let step = ExerciseLibrary.exercise(item.exerciseID)?.increment ?? 2.5
            let lightWeight = sug.weight.map { light ? max(step, ($0 * 0.9 / step).rounded() * step) : $0 }
            let hintW = lightWeight.map { Fmt.kg($0) } ?? ""
            var sets: [ActiveSet] = []
            // Aufwärmsätze nur für die ersten beiden schweren Grundübungen
            if warmedUp < 2 {
                let warm = warmupSets(for: item.exerciseID, workWeight: sug.weight)
                if !warm.isEmpty { warmedUp += 1 }
                sets += warm
            }
            sets += (0..<count).map { _ in ActiveSet(hintWeight: hintW, hintReps: "\(sug.reps)") }
            // Drop-Satz: direkt nach dem letzten Satz mit ca. 75 % des Gewichts
            if item.drop && !deload {
                let step = ExerciseLibrary.exercise(item.exerciseID)?.increment ?? 2.5
                let dropWeight = sug.weight.map { Fmt.kg(max(step, ($0 * 0.75 / step).rounded() * step)) } ?? ""
                var dropSet = ActiveSet(hintWeight: dropWeight, hintReps: "\(item.high)")
                dropSet.drop = true
                sets.append(dropSet)
            }
            var note = deload ? "Entlastungswoche: ein Satz weniger, Technik im Fokus" : sug.note
            if light && !deload { note = "Leichter wegen Tagesform: ein Satz weniger, ca. 10 % weniger Gewicht" }
            if item.rotated {
                let text = "Neu in diesem Block statt \(ExerciseLibrary.name(item.baseExerciseID))"
                note = note.map { text + " · " + $0 } ?? text
            }
            var active = ActiveExercise(exerciseID: item.exerciseID, repLow: item.low, repHigh: item.high,
                                        rest: item.rest, sets: sets, note: note)
            active.superset = item.superset
            active.phase = deload ? nil : item.phase
            items.append(active)
        }
        active = ActiveWorkout(start: .now, dayName: day.name, planDayID: day.id, exercises: items)
        showWorkout = true
        save()
        if restAlerts { RestNotifier.shared.requestAuthorization() }
        WorkoutActivity.shared.start(store: self)
    }

    /// Aufwärmsätze für schwere Grundübungen, z. B. 50 % × 8 und 75 % × 4 vom Arbeitsgewicht.
    func warmupSets(for exerciseID: String, workWeight: Double?) -> [ActiveSet] {
        guard warmupsEnabled, let e = ExerciseLibrary.exercise(exerciseID), e.compound, let work = workWeight else { return [] }
        let steps: [(Double, Int)]
        switch e.gear {
        case .barbell:
            guard work >= 40 else { return [] }
            steps = work >= 80 ? [(0.4, 8), (0.6, 5), (0.8, 3)] : [(0.5, 8), (0.75, 4)]
        case .machine, .dumbbell, .cable:
            guard work >= 20 else { return [] }
            steps = [(0.5, 10), (0.75, 5)]
        case .bodyweight, .bar, .egym:
            return []
        }
        let step = e.gear == .dumbbell ? 2.0 : 2.5
        var out: [ActiveSet] = []
        var last = -1.0
        for (factor, reps) in steps {
            var kg = (work * factor / step).rounded() * step
            if e.gear == .barbell { kg = max(20, kg) }
            guard kg < work, kg > last else { continue }
            last = kg
            var set = ActiveSet(hintWeight: Fmt.kg(kg), hintReps: "\(reps)")
            set.warmup = true
            out.append(set)
        }
        return out
    }

    func startEmptyWorkout() {
        guard active == nil else {
            showWorkout = true
            return
        }
        active = ActiveWorkout(start: .now, dayName: "Freies Training", planDayID: nil, exercises: [])
        showWorkout = true
        save()
        if restAlerts { RestNotifier.shared.requestAuthorization() }
        WorkoutActivity.shared.start(store: self)
    }

    /// E-Gym-Zirkel: die gewählten Geräte in fester Reihenfolge, je Runde ein Satz
    func startEGym(machines: [String], rounds: Int) {
        guard active == nil else {
            showWorkout = true
            return
        }
        egymMachines = machines
        egymRounds = rounds
        let goal = plan?.settings.goal ?? .muscle
        let level = plan?.settings.level ?? .intermediate
        var items: [ActiveExercise] = []
        for id in ExerciseLibrary.egymOrder where machines.contains(id) {
            guard let e = ExerciseLibrary.exercise(id) else { continue }
            let scheme = PlanGenerator.scheme(goal: goal, level: level, exercise: e, emphasized: false)
            let sug = suggestion(exerciseID: id, low: scheme.low, high: scheme.high)
            let hintW = sug.weight.map { Fmt.kg($0) } ?? ""
            let sets = (0..<max(1, rounds)).map { _ in ActiveSet(hintWeight: hintW, hintReps: "\(sug.reps)") }
            let note = sug.note ?? "Gewicht stellt sich am Gerät ein – trag das Gewicht vom Display ein."
            items.append(ActiveExercise(exerciseID: id, repLow: scheme.low, repHigh: scheme.high,
                                        rest: 45, sets: sets, note: note))
        }
        guard !items.isEmpty else { return }
        active = ActiveWorkout(start: .now, dayName: "E-Gym Zirkel", planDayID: nil, exercises: items)
        showWorkout = true
        save()
        if restAlerts { RestNotifier.shared.requestAuthorization() }
        WorkoutActivity.shared.start(store: self)
    }

    func addExerciseToActive(_ exerciseID: String) {
        guard var w = active, let e = ExerciseLibrary.exercise(exerciseID) else { return }
        let s = defaultScheme(for: e)
        let sug = suggestion(exerciseID: exerciseID, low: s.low, high: s.high)
        let hintW = sug.weight.map { Fmt.kg($0) } ?? ""
        let warm = w.exercises.isEmpty ? warmupSets(for: exerciseID, workWeight: sug.weight) : []
        let sets = warm + (0..<s.sets).map { _ in ActiveSet(hintWeight: hintW, hintReps: "\(sug.reps)") }
        w.exercises.append(ActiveExercise(exerciseID: exerciseID, repLow: s.low, repHigh: s.high,
                                          rest: s.rest, sets: sets, note: sug.note))
        active = w
        WorkoutActivity.shared.update(store: self)
    }

    func removeFromActive(_ itemID: UUID) {
        active?.exercises.removeAll { $0.id == itemID }
    }

    func toggleSet(exercise itemID: UUID, set setID: UUID) {
        guard var w = active,
              let ei = w.exercises.firstIndex(where: { $0.id == itemID }),
              let si = w.exercises[ei].sets.firstIndex(where: { $0.id == setID }) else { return }
        var s = w.exercises[ei].sets[si]
        if s.done {
            s.done = false
        } else {
            if s.weight.trimmingCharacters(in: .whitespaces).isEmpty { s.weight = s.hintWeight }
            if s.reps.trimmingCharacters(in: .whitespaces).isEmpty { s.reps = s.hintReps }
            s.done = true
            var rest = s.isWarmup ? 60 : w.exercises[ei].rest
            // Vor einem Drop-Satz nur kurz Luft holen
            if si + 1 < w.exercises[ei].sets.count && w.exercises[ei].sets[si + 1].isDrop { rest = 10 }
            // Im Supersatz geht es erst nach dem letzten Satz der ersten Übung zur zweiten – kurze Pause
            if let label = w.exercises[ei].superset, label.hasSuffix("a") { rest = min(rest, 15) }
            let now = Date.now
            w.restStart = now
            w.restEnd = now.addingTimeInterval(TimeInterval(rest))
            if restAlerts {
                RestNotifier.shared.schedule(seconds: rest, next: ExerciseLibrary.name(w.exercises[ei].exerciseID))
            }
        }
        w.exercises[ei].sets[si] = s
        active = w
        WorkoutActivity.shared.update(store: self)
    }

    func adjustRest(by seconds: Int) {
        guard var w = active, let start = w.restStart, let end = w.restEnd else { return }
        let newEnd = end.addingTimeInterval(TimeInterval(seconds))
        if newEnd <= Date.now.addingTimeInterval(1) {
            skipRest()
            return
        }
        w.restEnd = max(newEnd, start.addingTimeInterval(1))
        active = w
        WorkoutActivity.shared.update(store: self)
        if restAlerts {
            RestNotifier.shared.schedule(seconds: Int(newEnd.timeIntervalSinceNow.rounded()), next: nil)
        }
    }

    func skipRest() {
        active?.restStart = nil
        active?.restEnd = nil
        RestNotifier.shared.cancel()
        WorkoutActivity.shared.update(store: self)
    }

    /// Speichert das Training. Gibt nil zurück, wenn kein Satz eingetragen wurde.
    func finishWorkout() -> WorkoutLog? {
        guard let w = active else { return nil }
        var entries: [ExerciseLog] = []
        for ex in w.exercises {
            let sets: [SetLog] = ex.sets.compactMap { s in
                guard !s.isWarmup else { return nil }
                let typedReps = s.reps.trimmingCharacters(in: .whitespaces)
                guard s.done || !typedReps.isEmpty else { return nil }
                let repsText = typedReps.isEmpty ? s.hintReps : typedReps
                guard let reps = Int(repsText), reps > 0 else { return nil }
                let weightText = s.weight.trimmingCharacters(in: .whitespaces).isEmpty ? s.hintWeight : s.weight
                return SetLog(weight: max(0, Fmt.parse(weightText) ?? 0), reps: reps)
            }
            if !sets.isEmpty { entries.append(ExerciseLog(exerciseID: ex.exerciseID, sets: sets)) }
        }

        RestNotifier.shared.cancel()
        WorkoutActivity.shared.end()
        active = nil
        guard !entries.isEmpty else {
            save()
            return nil
        }

        var prs: [String] = []
        for e in entries {
            let before = best(for: e.exerciseID)
            let now = e.sets.map(Self.score).max() ?? 0
            if before > 0 && now > before { prs.append(e.exerciseID) }
        }

        let log = WorkoutLog(date: w.start, duration: Date.now.timeIntervalSince(w.start),
                             dayName: w.dayName, exercises: entries, prs: prs)
        logs.insert(log, at: 0)
        save()
        lastNewBadges = checkBadges().map(\.id)
        if healthEnabled && saveWorkoutsToHealth {
            let end = Date.now
            let kcal = 5.0 * currentKg * end.timeIntervalSince(w.start) / 3600
            Task { await HealthService.shared.saveWorkout(start: w.start, end: end, kcal: kcal) }
        }
        return log
    }

    func discardWorkout() {
        RestNotifier.shared.cancel()
        WorkoutActivity.shared.end()
        active = nil
        save()
    }

    func deleteLog(_ id: UUID) {
        logs.removeAll { $0.id == id }
        save()
    }

    // MARK: - Auswertung

    /// Geschätztes 1RM nach Epley, bei Körpergewicht die Wiederholungen.
    static func e1rm(_ s: SetLog) -> Double {
        s.weight * (1 + Double(s.reps) / 30)
    }

    static func score(_ s: SetLog) -> Double {
        s.weight > 0 ? e1rm(s) : Double(s.reps)
    }

    func best(for exerciseID: String) -> Double {
        var result = 0.0
        for log in logs {
            for e in log.exercises where e.exerciseID == exerciseID {
                for s in e.sets { result = max(result, Self.score(s)) }
            }
        }
        return result
    }

    struct HistoryPoint: Identifiable {
        var id: UUID
        var date: Date
        var e1rm: Double
        var maxWeight: Double
        var maxReps: Int
        var volume: Double
        var sets: [SetLog]
    }

    func history(for exerciseID: String) -> [HistoryPoint] {
        logs.reversed().compactMap { log in
            guard let e = log.exercises.first(where: { $0.exerciseID == exerciseID }), !e.sets.isEmpty else { return nil }
            return HistoryPoint(id: log.id, date: log.date,
                                e1rm: e.sets.map(Self.e1rm).max() ?? 0,
                                maxWeight: e.sets.map(\.weight).max() ?? 0,
                                maxReps: e.sets.map(\.reps).max() ?? 0,
                                volume: e.volume,
                                sets: e.sets)
        }
    }

    /// Übungen mit Einträgen, zuletzt trainierte zuerst.
    var trackedExercises: [String] {
        var seen = Set<String>()
        var result: [String] = []
        for log in logs {
            for e in log.exercises where !seen.contains(e.exerciseID) {
                seen.insert(e.exerciseID)
                result.append(e.exerciseID)
            }
        }
        return result
    }

    struct WeekStat: Identifiable {
        var id: Date { start }
        var start: Date
        var volume: Double
        var count: Int
    }

    func weeklyStats(weeks: Int = 8) -> [WeekStat] {
        let cal = Self.calendar
        let thisWeek = Self.startOfWeek()
        return (0..<weeks).reversed().compactMap { back in
            guard let start = cal.date(byAdding: .weekOfYear, value: -back, to: thisWeek),
                  let end = cal.date(byAdding: .weekOfYear, value: 1, to: start) else { return nil }
            let inWeek = logs.filter { $0.date >= start && $0.date < end }
            return WeekStat(start: start, volume: inWeek.reduce(0.0) { $0 + $1.volume }, count: inWeek.count)
        }
    }

    var workoutsThisWeek: Int {
        let start = Self.startOfWeek()
        return logs.filter { $0.date >= start }.count
    }

    var volumeThisWeek: Double {
        let start = Self.startOfWeek()
        return logs.filter { $0.date >= start }.reduce(0.0) { $0 + $1.volume }
    }

    /// Wochen in Folge mit mindestens einem Training.
    var weekStreak: Int {
        let cal = Self.calendar
        var start = Self.startOfWeek()
        if !logs.contains(where: { $0.date >= start }) {
            guard let previous = cal.date(byAdding: .weekOfYear, value: -1, to: start) else { return 0 }
            start = previous
        }
        var count = 0
        while count < 520 {
            guard let end = cal.date(byAdding: .weekOfYear, value: 1, to: start) else { break }
            if logs.contains(where: { $0.date >= start && $0.date < end }) {
                count += 1
                guard let previous = cal.date(byAdding: .weekOfYear, value: -1, to: start) else { break }
                start = previous
            } else {
                break
            }
        }
        return count
    }

    var totalPRs: Int { logs.reduce(0) { $0 + $1.prs.count } }

    // MARK: - Körpergewicht

    func addBodyWeight(_ kg: Double, date: Date) {
        bodyWeights.removeAll { Self.calendar.isDate($0.date, inSameDayAs: date) }
        let rounded = (kg * 10).rounded() / 10
        bodyWeights.append(BodyEntry(date: date, kg: rounded))
        if healthEnabled { Task { await HealthService.shared.saveWeight(rounded, date: date) } }
        bodyWeights.sort { $0.date < $1.date }
        save()
    }

    func saveProfile(_ newProfile: BodyProfile) {
        var p = newProfile
        p.configured = true
        profile = p
        save()
    }

    func deleteBodyWeight(_ id: UUID) {
        bodyWeights.removeAll { $0.id == id }
        save()
    }
}

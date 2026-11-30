import Foundation

// MARK: - Arten

/// Ausdauer- und freie Trainings
enum ActivityKind: String, Codable, CaseIterable, Identifiable {
    // Laufen
    case hrZone, freeRun, longRun, intervals, walk
    // Freies Training
    case bike, hike, swim, football, hiit, crossTrainer, rowing, yoga, other

    var id: String { rawValue }

    static let runTypes: [ActivityKind] = [.hrZone, .freeRun, .longRun, .intervals, .walk]
    static let freeTypes: [ActivityKind] = [.bike, .hike, .swim, .football, .hiit, .crossTrainer, .rowing, .yoga, .other]

    var title: String {
        switch self {
        case .hrZone: return "Herzzonentraining"
        case .freeRun: return "Freier Lauf"
        case .longRun: return "Long Run"
        case .intervals: return "Intervalllauf"
        case .walk: return "Spaziergang"
        case .bike: return "Radfahren"
        case .hike: return "Wandern"
        case .swim: return "Schwimmen"
        case .football: return "Fußball"
        case .hiit: return "HIIT / Zirkel"
        case .crossTrainer: return "Crosstrainer"
        case .rowing: return "Rudergerät"
        case .yoga: return "Yoga & Dehnen"
        case .other: return "Sonstiges"
        }
    }

    var subtitle: String {
        switch self {
        case .hrZone: return "In deiner Pulszone bleiben – der Coach sagt an"
        case .freeRun: return "Einfach laufen, Ansage jeden Kilometer"
        case .longRun: return "Lang und locker, mit Streckenziel"
        case .intervals: return "Schnell und locker im Wechsel"
        case .walk: return "Lockeres Gehen"
        case .bike: return "Draußen mit GPS oder auf dem Ergometer"
        case .hike: return "Tour mit GPS"
        case .swim: return "Stoppuhr"
        case .football: return "Stoppuhr"
        case .hiit: return "Stoppuhr"
        case .crossTrainer: return "Stoppuhr"
        case .rowing: return "Stoppuhr"
        case .yoga: return "Stoppuhr"
        case .other: return "Stoppuhr"
        }
    }

    var icon: String {
        switch self {
        case .hrZone: return "heart.circle.fill"
        case .freeRun: return "figure.run"
        case .longRun: return "road.lanes"
        case .intervals: return "timer"
        case .walk: return "figure.walk"
        case .bike: return "figure.outdoor.cycle"
        case .hike: return "figure.hiking"
        case .swim: return "figure.pool.swim"
        case .football: return "soccerball"
        case .hiit: return "bolt.heart.fill"
        case .crossTrainer: return "figure.elliptical"
        case .rowing: return "figure.rower"
        case .yoga: return "figure.yoga"
        case .other: return "figure.mixed.cardio"
        }
    }

    var isRunType: Bool { Self.runTypes.contains(self) }
    var isRunning: Bool { isRunType && self != .walk }
    /// Draußen oder drinnen (Laufband / Ergometer) wählbar
    var supportsIndoor: Bool { isRunType || self == .bike }
    var indoorTitle: String { self == .bike ? "Ergometer" : "Laufband" }
    var indoorIcon: String { self == .bike ? "figure.indoor.cycle" : "figure.run.treadmill" }
    /// Draußen mit GPS aufzeichnen
    var outdoorGPS: Bool { isRunType || self == .bike || self == .hike }

    /// Höchstgeschwindigkeit in m/s, darüber gilt ein GPS-Punkt als Sprung
    var maxSpeed: Double { self == .bike ? 20 : 7 }

    /// MET-Wert für die Kalorien, wenn Strecke und Puls fehlen
    var met: Double {
        switch self {
        case .hrZone, .freeRun, .longRun: return 9
        case .intervals: return 10
        case .walk: return 3.5
        case .bike: return 7
        case .hike: return 6
        case .swim: return 7
        case .football: return 8
        case .hiit: return 8
        case .crossTrainer: return 6
        case .rowing: return 7
        case .yoga: return 2.5
        case .other: return 5
        }
    }
}

struct Coord: Codable, Hashable {
    var lat: Double
    var lon: Double
}

// MARK: - Intervalle

struct IntervalStep: Codable, Hashable, Identifiable {
    var id = UUID()
    var name: String
    var seconds: Int
    var hard: Bool
}

struct IntervalProgram: Codable, Hashable, Identifiable {
    var id = UUID()
    var name: String
    var warmup: Int = 600
    var steps: [IntervalStep]
    var repeats: Int = 5
    var cooldown: Int = 300

    struct Segment: Hashable {
        let name: String
        let seconds: Int
        let hard: Bool
        let round: Int?
        let start: Int
    }

    var timeline: [Segment] {
        var out: [Segment] = []
        var t = 0
        func add(_ name: String, _ seconds: Int, _ hard: Bool, _ round: Int?) {
            guard seconds > 0 else { return }
            out.append(Segment(name: name, seconds: seconds, hard: hard, round: round, start: t))
            t += seconds
        }
        add("Einlaufen", warmup, false, nil)
        for r in 1...max(1, repeats) {
            for st in steps { add(st.name, st.seconds, st.hard, r) }
        }
        add("Auslaufen", cooldown, false, nil)
        return out
    }

    var totalSeconds: Int { warmup + cooldown + max(1, repeats) * steps.reduce(0) { $0 + $1.seconds } }

    var summary: String {
        let block = steps.map { "\(Self.dur($0.seconds)) \($0.name)" }.joined(separator: " / ")
        return "\(max(1, repeats)) × (\(block)) · \(totalSeconds / 60) Min"
    }

    static func dur(_ s: Int) -> String {
        if s < 60 { return "\(s) s" }
        if s % 60 == 0 { return "\(s / 60) Min" }
        return String(format: "%d:%02d Min", s / 60, s % 60)
    }

    static func clock(_ s: Int) -> String { String(format: "%d:%02d", max(0, s) / 60, max(0, s) % 60) }

    static func simple(name: String, repeats: Int, work: Int, rest: Int, warmup: Int = 600, cooldown: Int = 300) -> IntervalProgram {
        IntervalProgram(name: name, warmup: warmup,
                        steps: [IntervalStep(name: "Zügig", seconds: work, hard: true),
                                IntervalStep(name: "Locker", seconds: rest, hard: false)],
                        repeats: repeats, cooldown: cooldown)
    }

    static let presets: [IntervalProgram] = [
        IntervalProgram(name: "Lauf-Geh 1/2 (Einstieg)", warmup: 300,
                        steps: [IntervalStep(name: "Traben", seconds: 60, hard: true),
                                IntervalStep(name: "Gehen", seconds: 120, hard: false)],
                        repeats: 8, cooldown: 300),
        IntervalProgram(name: "Lauf-Geh 3/1", warmup: 300,
                        steps: [IntervalStep(name: "Traben", seconds: 180, hard: true),
                                IntervalStep(name: "Gehen", seconds: 60, hard: false)],
                        repeats: 6, cooldown: 300),
        simple(name: "30/30 Speed", repeats: 10, work: 30, rest: 30),
        simple(name: "1/1 Fahrtspiel", repeats: 8, work: 60, rest: 60),
        simple(name: "2/2 Klassiker", repeats: 6, work: 120, rest: 120, cooldown: 600),
        simple(name: "4 × 4 Minuten", repeats: 4, work: 240, rest: 180, cooldown: 600),
        IntervalProgram(name: "Pyramide 1-2-3-2-1", warmup: 600,
                        steps: [IntervalStep(name: "Zügig", seconds: 60, hard: true), IntervalStep(name: "Locker", seconds: 60, hard: false),
                                IntervalStep(name: "Zügig", seconds: 120, hard: true), IntervalStep(name: "Locker", seconds: 90, hard: false),
                                IntervalStep(name: "Zügig", seconds: 180, hard: true), IntervalStep(name: "Locker", seconds: 120, hard: false),
                                IntervalStep(name: "Zügig", seconds: 120, hard: true), IntervalStep(name: "Locker", seconds: 90, hard: false),
                                IntervalStep(name: "Zügig", seconds: 60, hard: true), IntervalStep(name: "Locker", seconds: 60, hard: false)],
                        repeats: 1, cooldown: 600),
    ]
}

// MARK: - Start und Protokoll

/// Was gestartet wird (für den Vollbild-Tracker)
struct CardioSetup: Identifiable, Hashable {
    var id = UUID()
    var kind: ActivityKind
    var indoor = false
    /// Pulszone 1–5 (Herzzonentraining)
    var zone = 2
    var goalMinutes: Int?
    var goalKm: Double?
    var program: IntervalProgram?
    /// Startgeschwindigkeit auf dem Laufband / Ergometer in km/h
    var startSpeed: Double = 9

    var usesGPS: Bool { !indoor && kind.outdoorGPS }
    var tracksDistance: Bool { usesGPS || (indoor && kind.supportsIndoor) }

    var title: String {
        var t = kind.title
        if kind == .intervals, let p = program { t = p.name }
        if indoor && kind.supportsIndoor { t += " · \(kind.indoorTitle)" }
        return t
    }
}

struct CardioLog: Codable, Identifiable, Hashable {
    var id = UUID()
    var date: Date
    var kind: ActivityKind
    var indoor: Bool
    var title: String
    var seconds: Double
    var km: Double
    var kcal: Int
    var avgHR: Int?
    var maxHR: Int?
    /// Sekunden in Zone 1–5
    var zoneSeconds: [Int] = [0, 0, 0, 0, 0]
    /// Sekunden je Kilometer
    var splits: [Double] = []
    var route: [Coord] = []

    var end: Date { date.addingTimeInterval(seconds) }

    /// min/km (nicht beim Radfahren)
    var pace: Double? { km > 0.2 && kind != .bike ? seconds / 60 / km : nil }
    var speed: Double? { km > 0.2 && seconds > 0 ? km / (seconds / 3600) : nil }
}

enum CardioFmt {
    static func pace(_ minPerKm: Double) -> String {
        let s = Int((minPerKm * 60).rounded())
        return String(format: "%d:%02d", s / 60, s % 60)
    }

    static func clock(_ t: TimeInterval) -> String {
        let s = Int(max(0, t)), h = s / 3600, m = (s % 3600) / 60
        return h > 0 ? String(format: "%d:%02d:%02d", h, m, s % 60) : String(format: "%d:%02d", m, s % 60)
    }

    static func km(_ v: Double) -> String { v.formatted(.number.precision(.fractionLength(2))) }
}

// MARK: - Logik

extension Store {
    /// Maximalpuls: eigener Wert oder Schätzung nach Tanaka (208 − 0,7 × Alter)
    var maxHeartRate: Int { heartRateMax ?? Int((208 - 0.7 * Double(profile.age)).rounded()) }

    static let zonePercents: [(Double, Double)] = [(0.50, 0.60), (0.60, 0.70), (0.70, 0.80), (0.80, 0.90), (0.90, 1.00)]
    static let zoneNames = ["Erholung", "Grundlage", "Aerob", "Schwelle", "Maximal"]

    func zoneRange(_ zone: Int) -> ClosedRange<Int> {
        let z = min(5, max(1, zone))
        let p = Self.zonePercents[z - 1]
        let hf = Double(maxHeartRate)
        return Int((hf * p.0).rounded())...Int((hf * p.1).rounded())
    }

    /// Zone 1–5 zu einem Puls, 0 = darunter
    func zone(for bpm: Int) -> Int {
        let pct = Double(bpm) / Double(max(1, maxHeartRate))
        switch pct {
        case ..<0.5: return 0
        case ..<0.6: return 1
        case ..<0.7: return 2
        case ..<0.8: return 3
        case ..<0.9: return 4
        default: return 5
        }
    }

    /// Kalorien: mit Puls nach Keytel, sonst über Strecke, sonst über MET
    func cardioKcal(kind: ActivityKind, seconds: Double, km: Double, avgHR: Int?) -> Int {
        let kg = currentKg
        if let hr = avgHR, hr > 80 {
            let age = Double(profile.age)
            let perMin = profile.sex == .male
                ? (-55.0969 + 0.6309 * Double(hr) + 0.1988 * kg + 0.2017 * age) / 4.184
                : (-20.4022 + 0.4472 * Double(hr) - 0.1263 * kg + 0.074 * age) / 4.184
            if perMin > 0 { return Int((perMin * seconds / 60).rounded()) }
        }
        if kind.isRunning && km > 0.2 { return Int((1.0 * kg * km).rounded()) }
        if kind == .walk && km > 0.2 { return Int((0.5 * kg * km).rounded()) }
        return Int((kind.met * kg * seconds / 3600).rounded())
    }

    /// Startet den Tracker, nachdem offene Auswahlfenster geschlossen sind
    func launchCardio(_ setup: CardioSetup) {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) { [weak self] in
            self?.cardioLaunch = setup
        }
    }

    func saveCardio(_ log: CardioLog) {
        cardioLogs.insert(log, at: 0)
        cardioLogs.sort { $0.date > $1.date }
        save()
        checkBadges()
        if healthEnabled && saveWorkoutsToHealth {
            Task { await HealthService.shared.saveCardio(log) }
        }
    }

    func deleteCardio(_ id: UUID) {
        cardioLogs.removeAll { $0.id == id }
        save()
    }

    func cardio(on date: Date) -> [CardioLog] {
        cardioLogs.filter { Self.calendar.isDate($0.date, inSameDayAs: date) }
    }

    /// GymPlan-Einheiten, die nicht gleichzeitig von der Uhr aufgezeichnet wurden (sonst doppelt gezählt)
    func cardioWithoutWatch(on date: Date) -> [CardioLog] {
        let watch = watchWorkouts(on: date)
        return cardio(on: date).filter { log in
            !watch.contains { $0.start < log.end && $0.end > log.date }
        }
    }

    var cardioThisWeek: [CardioLog] {
        let start = Self.startOfWeek()
        return cardioLogs.filter { $0.date >= start }
    }

    /// Ø-Tempo der letzten Läufe in min/km (für Hinweise im Coach)
    var recentRunPace: Double? {
        let runs = cardioLogs.filter { $0.kind.isRunning && $0.km > 2 }.prefix(6)
        let paces = runs.compactMap(\.pace)
        guard !paces.isEmpty else { return nil }
        return paces.reduce(0, +) / Double(paces.count)
    }
}

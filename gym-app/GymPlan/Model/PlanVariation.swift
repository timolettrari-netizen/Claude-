import Foundation

/// Eine Übung so, wie sie in einer bestimmten Planwoche trainiert wird –
/// nach Übungswechsel, Wiederholungs-Welle, Supersatz und Drop-Satz.
struct SessionItem: Identifiable, Hashable {
    /// ID der Übung im Plan (für Tauschen, Sätze ändern …)
    let id: UUID
    let exerciseID: String
    let baseExerciseID: String
    let sets: Int
    let low: Int
    let high: Int
    var rest: Int
    let isMain: Bool
    let phase: String?
    let drop: Bool
    var superset: String?

    var rotated: Bool { exerciseID != baseExerciseID }
}

extension Store {
    /// Die ersten beiden Grundübungen eines Tages bleiben immer gleich (Hauptübungen).
    func mainItemIDs(of day: PlanDay) -> Set<UUID> {
        var out = Set<UUID>()
        for item in day.exercises where ExerciseLibrary.exercise(item.exerciseID)?.compound == true {
            out.insert(item.id)
            if out.count == 2 { break }
        }
        return out
    }

    /// Woche im 4-Wochen-Block bei wechselnden Wiederholungsbereichen: 1 schwer, 2 mittel, 3 Volumen, 4 Entlastung
    func wavePhase(week: Int) -> (step: Int, title: String)? {
        guard plan?.settings.usesUndulating == true else { return nil }
        let step = (max(1, week) - 1) % 4 + 1
        switch step {
        case 1: return (1, "Schwere Woche")
        case 2: return (2, "Mittlere Woche")
        case 3: return (3, "Volumenwoche")
        default: return (4, "Entlastungswoche")
        }
    }

    func sessionItems(for day: PlanDay, week: Int? = nil) -> [SessionItem] {
        let w = week ?? currentWeek
        guard let settings = plan?.settings else {
            return day.exercises.map { pe in
                SessionItem(id: pe.id, exerciseID: pe.exerciseID, baseExerciseID: pe.exerciseID, sets: pe.sets,
                            low: pe.repLow, high: pe.repHigh, rest: pe.rest, isMain: false, phase: nil, drop: false, superset: nil)
            }
        }

        let block = settings.varietyLevel.block(week: w)
        let mains = mainItemIDs(of: day)
        let wave = wavePhase(week: w)
        var used = Set(day.exercises.map(\.exerciseID))
        var items: [SessionItem] = []

        for pe in day.exercises {
            let isMain = mains.contains(pe.id)
            var exerciseID = pe.exerciseID

            // Übungswechsel: Zusatzübungen bekommen pro Block eine andere Übung desselben Bewegungsmusters
            if block > 0 && !isMain && pe.pinned != true, let base = ExerciseLibrary.exercise(pe.exerciseID) {
                let options = PlanGenerator.candidates(base.pattern, settings)
                if options.count > 1, let start = options.firstIndex(where: { $0.id == base.id }) {
                    for k in 0..<options.count {
                        let candidate = options[(start + block + k) % options.count]
                        if candidate.id == pe.exerciseID || !used.contains(candidate.id) {
                            exerciseID = candidate.id
                            break
                        }
                    }
                }
            }
            used.insert(exerciseID)

            let info = ExerciseLibrary.exercise(exerciseID)
            var low = pe.repLow
            var high = pe.repHigh
            var rest = pe.rest
            var phase: String?
            if let wave, wave.step < 4, info?.compound == true, info?.timed != true {
                phase = wave.title
                switch wave.step {
                case 1:
                    low = max(3, pe.repLow - 2)
                    high = max(low + 2, pe.repHigh - 3)
                    rest += 30
                case 3:
                    low = pe.repLow + 2
                    high = pe.repHigh + 3
                    rest = max(45, rest - 15)
                default:
                    break
                }
            }

            var drop = false
            if settings.usesDropSets, let info, !info.compound, !info.timed,
               [Gear.machine, .cable, .dumbbell].contains(info.gear) {
                drop = true
            }

            items.append(SessionItem(id: pe.id, exerciseID: exerciseID, baseExerciseID: pe.exerciseID, sets: pe.sets,
                                     low: low, high: high, rest: rest, isMain: isMain, phase: phase, drop: drop, superset: nil))
        }

        if settings.usesSupersets { pairSupersets(&items) }
        return items
    }

    /// Paart Gegenspieler (z. B. Bizeps + Trizeps) zu Supersätzen: erste Übung, ohne Pause direkt die zweite.
    private func pairSupersets(_ items: inout [SessionItem]) {
        let pairs: [(MovementPattern, MovementPattern)] = [(.biceps, .triceps), (.chestIso, .rearDelt),
                                                           (.quadIso, .hamIso), (.shoulderIso, .core), (.glute, .calves)]
        var paired = Set<UUID>()
        var number = 1
        func pattern(_ item: SessionItem) -> MovementPattern? { ExerciseLibrary.exercise(item.exerciseID)?.pattern }

        for (first, second) in pairs {
            guard let i = items.firstIndex(where: { !paired.contains($0.id) && !$0.isMain && pattern($0) == first }),
                  let j = items.firstIndex(where: { !paired.contains($0.id) && !$0.isMain && pattern($0) == second }) else { continue }
            let firstID = items[i].id
            var partner = items.remove(at: j)
            guard let iNow = items.firstIndex(where: { $0.id == firstID }) else { continue }
            items[iNow].superset = "\(number)a"
            items[iNow].rest = 15
            partner.superset = "\(number)b"
            items.insert(partner, at: iNow + 1)
            paired.insert(firstID)
            paired.insert(partner.id)
            number += 1
        }
    }

    /// Hinweis, wann die Zusatzübungen das nächste Mal wechseln
    var nextRotationText: String? {
        guard let settings = plan?.settings, settings.varietyLevel != .low else { return nil }
        let now = settings.varietyLevel.block(week: currentWeek)
        var week = currentWeek + 1
        while settings.varietyLevel.block(week: week) == now && week < currentWeek + 10 { week += 1 }
        if let weeks = plan?.settings.weeks, weeks > 0, week > weeks { return nil }
        return "Neue Zusatzübungen ab Woche \(week)"
    }

    /// Vorschlag aus der bisher besten Leistung, wenn sich der Wiederholungsbereich ändert (Welle)
    func waveSuggestion(exerciseID: String, low: Int, high: Int, phase: String) -> Suggestion? {
        guard let last = lastLog(for: exerciseID),
              let best = last.sets.filter({ $0.weight > 0 }).map(Self.e1rm).max(), best > 0 else { return nil }
        let reps = min(high, low + 1)
        let step = ExerciseLibrary.exercise(exerciseID)?.increment ?? 2.5
        let raw = best / (1 + Double(reps) / 30)
        let weight = max(step, (raw / step).rounded(.down) * step)
        return Suggestion(weight: weight, reps: reps,
                          note: "\(phase): \(low)–\(high) Wdh. – Gewicht aus deiner letzten Leistung berechnet")
    }

    func updatePlanMethods(variety: Variety, undulating: Bool, supersets: Bool, dropSets: Bool) {
        guard var p = plan else { return }
        p.settings.variety = variety
        p.settings.undulating = undulating
        p.settings.supersets = supersets
        p.settings.dropSets = dropSets
        plan = p
        save()
    }
}

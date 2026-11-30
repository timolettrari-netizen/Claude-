import Foundation
import HealthKit

/// Apple Health: Gewicht, Schritte, aktive Kalorien und Trainings anderer Apps lesen (z. B. Garmin Connect),
/// Gewicht und Krafttrainings speichern.
final class HealthService {
    static let shared = HealthService()
    private let hs = HKHealthStore()
    private static let bpm = HKUnit.count().unitDivided(by: .minute())

    var isAvailable: Bool { HKHealthStore.isHealthDataAvailable() }

    func requestAccess() async -> Bool {
        guard isAvailable else { return false }
        let read: Set<HKObjectType> = [HKQuantityType(.bodyMass), HKQuantityType(.stepCount),
                                       HKQuantityType(.activeEnergyBurned), HKQuantityType(.heartRate),
                                       HKQuantityType(.restingHeartRate), HKQuantityType(.distanceWalkingRunning),
                                       HKQuantityType(.distanceCycling), HKQuantityType(.distanceSwimming),
                                       HKQuantityType(.heartRateVariabilitySDNN), HKCategoryType(.sleepAnalysis),
                                       HKObjectType.workoutType()]
        let share: Set<HKSampleType> = [HKQuantityType(.bodyMass), HKQuantityType(.activeEnergyBurned),
                                        HKObjectType.workoutType()]
        do {
            try await hs.requestAuthorization(toShare: share, read: read)
            return true
        } catch {
            return false
        }
    }

    private func sum(_ id: HKQuantityTypeIdentifier, unit: HKUnit, from start: Date, to end: Date) async -> Double {
        let pred = HKQuery.predicateForSamples(withStart: start, end: end)
        let q = HKStatisticsQueryDescriptor(predicate: .quantitySample(type: HKQuantityType(id), predicate: pred),
                                            options: .cumulativeSum)
        let r = try? await q.result(for: hs)
        return r?.sumQuantity()?.doubleValue(for: unit) ?? 0
    }

    func stepsToday() async -> Int {
        guard isAvailable else { return 0 }
        let start = Calendar.current.startOfDay(for: Date())
        return Int(await sum(.stepCount, unit: .count(), from: start, to: Date()))
    }

    /// Aktive Kalorien je Tag (heute und die letzten `days` Tage)
    func dailyActiveEnergy(days: Int) async -> [Date: Int] {
        guard isAvailable else { return [:] }
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        var out: [Date: Int] = [:]
        for back in 0...days {
            guard let start = cal.date(byAdding: .day, value: -back, to: today),
                  let end = cal.date(byAdding: .day, value: 1, to: start) else { continue }
            let kcal = await sum(.activeEnergyBurned, unit: .kilocalorie(), from: start, to: min(end, Date()))
            if kcal > 0 { out[start] = Int(kcal.rounded()) }
        }
        return out
    }

    /// Alle Wiegungen seit `since` (Waage, Garmin, andere Apps), ohne die von GymPlan selbst.
    func weights(since: Date) async -> [(date: Date, kg: Double)] {
        guard isAvailable else { return [] }
        let pred = HKQuery.predicateForSamples(withStart: since, end: nil)
        let q = HKSampleQueryDescriptor(predicates: [.quantitySample(type: HKQuantityType(.bodyMass), predicate: pred)],
                                        sortDescriptors: [SortDescriptor(\.endDate, order: .forward)],
                                        limit: 2000)
        guard let samples = try? await q.result(for: hs) else { return [] }
        let own = Bundle.main.bundleIdentifier ?? ""
        return samples
            .filter { $0.sourceRevision.source.bundleIdentifier != own }
            .map { ($0.endDate, $0.quantity.doubleValue(for: .gramUnit(with: .kilo))) }
    }

    /// Trainings anderer Apps und Uhren (Garmin Connect, Strava …) seit `since`
    func foreignWorkouts(since: Date) async -> [ExternalWorkout] {
        guard isAvailable else { return [] }
        let q = HKSampleQueryDescriptor(predicates: [.workout(HKQuery.predicateForSamples(withStart: since, end: nil))],
                                        sortDescriptors: [SortDescriptor(\.startDate, order: .reverse)], limit: 500)
        guard let workouts = try? await q.result(for: hs) else { return [] }
        let own = Bundle.main.bundleIdentifier ?? ""
        return workouts
            .filter { $0.sourceRevision.source.bundleIdentifier != own }
            .map { w in
                let info = Self.describe(w.workoutActivityType)
                let kcal = w.statistics(for: HKQuantityType(.activeEnergyBurned))?.sumQuantity()?.doubleValue(for: .kilocalorie())
                let hr = w.statistics(for: HKQuantityType(.heartRate))
                let avg = hr?.averageQuantity().map { Int($0.doubleValue(for: Self.bpm).rounded()) }
                let peak = hr?.maximumQuantity().map { Int($0.doubleValue(for: Self.bpm).rounded()) }
                var km: Double?
                if let distanceType = info.distance {
                    let meters = w.statistics(for: HKQuantityType(distanceType))?.sumQuantity()?.doubleValue(for: .meter()) ?? 0
                    if meters > 50 { km = meters / 1000 }
                }
                return ExternalWorkout(id: w.uuid.uuidString, start: w.startDate, end: w.endDate,
                                       name: info.name, icon: info.icon, isStrength: info.strength,
                                       kcal: kcal.map { Int($0.rounded()) }, avgHR: avg, maxHR: peak, km: km,
                                       source: w.sourceRevision.source.name)
            }
    }

    private static func describe(_ t: HKWorkoutActivityType)
        -> (name: String, icon: String, strength: Bool, distance: HKQuantityTypeIdentifier?) {
        switch t {
        case .running: return ("Laufen", "figure.run", false, .distanceWalkingRunning)
        case .walking: return ("Gehen", "figure.walk", false, .distanceWalkingRunning)
        case .hiking: return ("Wandern", "figure.hiking", false, .distanceWalkingRunning)
        case .cycling: return ("Radfahren", "figure.outdoor.cycle", false, .distanceCycling)
        case .swimming: return ("Schwimmen", "figure.pool.swim", false, .distanceSwimming)
        case .traditionalStrengthTraining, .functionalStrengthTraining:
            return ("Krafttraining", "dumbbell.fill", true, nil)
        case .highIntensityIntervalTraining: return ("HIIT", "bolt.heart.fill", false, nil)
        case .crossTraining: return ("Crosstraining", "figure.cross.training", false, nil)
        case .coreTraining: return ("Rumpftraining", "figure.core.training", false, nil)
        case .soccer: return ("Fußball", "soccerball", false, nil)
        case .yoga: return ("Yoga", "figure.yoga", false, nil)
        case .elliptical: return ("Crosstrainer", "figure.elliptical", false, nil)
        case .rowing: return ("Rudern", "figure.rower", false, nil)
        default: return ("Training", "figure.mixed.cardio", false, nil)
        }
    }

    func saveWeight(_ kg: Double, date: Date) async {
        guard isAvailable else { return }
        let sample = HKQuantitySample(type: HKQuantityType(.bodyMass),
                                      quantity: HKQuantity(unit: .gramUnit(with: .kilo), doubleValue: kg),
                                      start: date, end: date)
        try? await hs.save(sample)
    }

    /// Speichert einen Lauf oder ein freies Training mit Strecke und Kalorien.
    func saveCardio(_ log: CardioLog) async {
        guard isAvailable, log.seconds > 30 else { return }
        let cfg = HKWorkoutConfiguration()
        let distanceType: HKQuantityTypeIdentifier?
        switch log.kind {
        case .hrZone, .freeRun, .longRun, .intervals:
            cfg.activityType = .running
            distanceType = .distanceWalkingRunning
        case .walk:
            cfg.activityType = .walking
            distanceType = .distanceWalkingRunning
        case .hike:
            cfg.activityType = .hiking
            distanceType = .distanceWalkingRunning
        case .bike:
            cfg.activityType = .cycling
            distanceType = .distanceCycling
        case .swim:
            cfg.activityType = .swimming
            distanceType = nil
        case .football:
            cfg.activityType = .soccer
            distanceType = nil
        case .hiit:
            cfg.activityType = .highIntensityIntervalTraining
            distanceType = nil
        case .crossTrainer:
            cfg.activityType = .elliptical
            distanceType = nil
        case .rowing:
            cfg.activityType = .rowing
            distanceType = nil
        case .yoga:
            cfg.activityType = .yoga
            distanceType = nil
        case .other:
            cfg.activityType = .mixedCardio
            distanceType = nil
        }
        cfg.locationType = log.indoor ? .indoor : .outdoor
        let start = log.date
        let end = log.end
        var samples: [HKSample] = [
            HKCumulativeQuantitySample(type: HKQuantityType(.activeEnergyBurned),
                                       quantity: HKQuantity(unit: .kilocalorie(), doubleValue: Double(max(1, log.kcal))),
                                       start: start, end: end)
        ]
        if let distanceType, log.km > 0.05 {
            samples.append(HKCumulativeQuantitySample(type: HKQuantityType(distanceType),
                                                      quantity: HKQuantity(unit: .meter(), doubleValue: log.km * 1000),
                                                      start: start, end: end))
        }
        let builder = HKWorkoutBuilder(healthStore: hs, configuration: cfg, device: .local())
        do {
            try await withCheckedThrowingContinuation { (c: CheckedContinuation<Void, Error>) in
                builder.beginCollection(withStart: start) { _, error in
                    if let error { c.resume(throwing: error) } else { c.resume() }
                }
            }
            try await withCheckedThrowingContinuation { (c: CheckedContinuation<Void, Error>) in
                builder.add(samples) { _, error in
                    if let error { c.resume(throwing: error) } else { c.resume() }
                }
            }
            try await withCheckedThrowingContinuation { (c: CheckedContinuation<Void, Error>) in
                builder.endCollection(withEnd: end) { _, error in
                    if let error { c.resume(throwing: error) } else { c.resume() }
                }
            }
            builder.finishWorkout { _, _ in }
        } catch {
            // Speichern in Health ist optional – Fehler ignorieren.
        }
    }

    /// Speichert ein Krafttraining mit geschätztem Verbrauch.
    func saveWorkout(start: Date, end: Date, kcal: Double) async {
        guard isAvailable, end > start else { return }
        let cfg = HKWorkoutConfiguration()
        cfg.activityType = .traditionalStrengthTraining
        cfg.locationType = .indoor
        let energy = HKCumulativeQuantitySample(type: HKQuantityType(.activeEnergyBurned),
                                                quantity: HKQuantity(unit: .kilocalorie(), doubleValue: max(1, kcal)),
                                                start: start, end: end)
        let builder = HKWorkoutBuilder(healthStore: hs, configuration: cfg, device: .local())
        do {
            try await withCheckedThrowingContinuation { (c: CheckedContinuation<Void, Error>) in
                builder.beginCollection(withStart: start) { _, error in
                    if let error { c.resume(throwing: error) } else { c.resume() }
                }
            }
            try await withCheckedThrowingContinuation { (c: CheckedContinuation<Void, Error>) in
                builder.add([energy]) { _, error in
                    if let error { c.resume(throwing: error) } else { c.resume() }
                }
            }
            try await withCheckedThrowingContinuation { (c: CheckedContinuation<Void, Error>) in
                builder.endCollection(withEnd: end) { _, error in
                    if let error { c.resume(throwing: error) } else { c.resume() }
                }
            }
            builder.finishWorkout { _, _ in }
        } catch {
            // Speichern in Health ist optional – Fehler ignorieren.
        }
    }
}

extension Store {
    /// Holt Gewicht, Schritte, aktive Kalorien und Trainings (z. B. von der Garmin) aus Apple Health.
    /// Selbst eingetragene Gewichte haben Vorrang.
    func syncHealth() async {
        guard healthEnabled else { return }
        _ = await HealthService.shared.requestAccess()   // fragt nur nach neuen Datenarten
        let yearAgo = Self.calendar.date(byAdding: .day, value: -365, to: .now) ?? .now
        let sixtyDays = Self.calendar.date(byAdding: .day, value: -60, to: .now) ?? .now
        let samples = await HealthService.shared.weights(since: yearAgo)
        let steps = await HealthService.shared.stepsToday()
        let energy = await HealthService.shared.dailyActiveEnergy(days: 14)
        let workouts = await HealthService.shared.foreignWorkouts(since: sixtyDays)

        await MainActor.run {
            stepsToday = steps
            for (day, kcal) in energy { activeEnergy[Self.dayKey(day)] = kcal }
            let cutoff = Self.dayKey(Self.calendar.date(byAdding: .day, value: -30, to: .now) ?? .now)
            activeEnergy = activeEnergy.filter { $0.key >= cutoff }
            externalWorkouts = workouts

            for smp in samples {
                let kg = (smp.kg * 10).rounded() / 10
                if let i = bodyWeights.firstIndex(where: { Self.calendar.isDate($0.date, inSameDayAs: smp.date) }) {
                    if bodyWeights[i].source == "health" && bodyWeights[i].kg != kg && smp.date > bodyWeights[i].date {
                        bodyWeights[i].kg = kg
                        bodyWeights[i].date = smp.date
                    }
                } else {
                    bodyWeights.append(BodyEntry(date: smp.date, kg: kg, source: "health"))
                }
            }
            bodyWeights.sort { $0.date < $1.date }
            matchWatchWorkouts()
            save()
        }
        await updateRecovery()
    }

    /// Ordnet Krafttrainings der Uhr den GymPlan-Trainings zu (Puls und Kalorien), wenn sie sich zeitlich überschneiden.
    func matchWatchWorkouts() {
        let strength = externalWorkouts.filter(\.isStrength)
        guard !strength.isEmpty else { return }
        for i in logs.indices {
            let start = logs[i].date.addingTimeInterval(-30 * 60)
            let end = logs[i].date.addingTimeInterval(logs[i].duration + 30 * 60)
            if let w = strength.first(where: { $0.start < end && $0.end > start }) {
                logs[i].avgHR = w.avgHR
                logs[i].maxHR = w.maxHR
                logs[i].kcal = w.kcal
                logs[i].hrSource = w.source
            }
        }
    }

    /// Krafttrainings der Uhr, die keinem GymPlan-Training zugeordnet sind, und alle anderen Aktivitäten
    var otherWatchWorkouts: [ExternalWorkout] {
        externalWorkouts.filter { w in
            guard w.isStrength else { return true }
            return !logs.contains { log in
                let start = log.date.addingTimeInterval(-30 * 60)
                let end = log.date.addingTimeInterval(log.duration + 30 * 60)
                return w.start < end && w.end > start
            }
        }
    }

    func setHealth(enabled: Bool) async {
        if enabled {
            let ok = await HealthService.shared.requestAccess()
            await MainActor.run {
                healthEnabled = ok
                save()
            }
            if ok { await syncHealth() }
        } else {
            await MainActor.run {
                healthEnabled = false
                save()
            }
        }
    }
}

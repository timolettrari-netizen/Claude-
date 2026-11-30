import Foundation
import HealthKit

/// Apple Health: Gewicht und Schritte lesen, Gewicht und Krafttrainings speichern.
final class HealthService {
    static let shared = HealthService()
    private let hs = HKHealthStore()

    var isAvailable: Bool { HKHealthStore.isHealthDataAvailable() }

    func requestAccess() async -> Bool {
        guard isAvailable else { return false }
        let read: Set<HKObjectType> = [HKQuantityType(.bodyMass), HKQuantityType(.stepCount),
                                       HKQuantityType(.activeEnergyBurned), HKObjectType.workoutType()]
        let share: Set<HKSampleType> = [HKQuantityType(.bodyMass), HKQuantityType(.activeEnergyBurned),
                                        HKObjectType.workoutType()]
        do {
            try await hs.requestAuthorization(toShare: share, read: read)
            return true
        } catch {
            return false
        }
    }

    func stepsToday() async -> Int {
        guard isAvailable else { return 0 }
        let start = Calendar.current.startOfDay(for: Date())
        let pred = HKQuery.predicateForSamples(withStart: start, end: Date())
        let q = HKStatisticsQueryDescriptor(predicate: .quantitySample(type: HKQuantityType(.stepCount), predicate: pred),
                                            options: .cumulativeSum)
        let r = try? await q.result(for: hs)
        return Int(r?.sumQuantity()?.doubleValue(for: .count()) ?? 0)
    }

    /// Alle Wiegungen seit `since` (z. B. von einer Waage, Garmin oder anderen Apps), ohne die von GymPlan selbst.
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

    func saveWeight(_ kg: Double, date: Date) async {
        guard isAvailable else { return }
        let sample = HKQuantitySample(type: HKQuantityType(.bodyMass),
                                      quantity: HKQuantity(unit: .gramUnit(with: .kilo), doubleValue: kg),
                                      start: date, end: date)
        try? await hs.save(sample)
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
    /// Holt Wiegungen aus Apple Health (je Tag ein Wert). Selbst eingetragene Werte haben Vorrang.
    func syncHealth() async {
        guard healthEnabled else { return }
        let since = Self.calendar.date(byAdding: .day, value: -365, to: .now) ?? .now
        let samples = await HealthService.shared.weights(since: since)
        let steps = await HealthService.shared.stepsToday()
        await MainActor.run {
            stepsToday = steps
            var changed = false
            for smp in samples {
                let kg = (smp.kg * 10).rounded() / 10
                if let i = bodyWeights.firstIndex(where: { Self.calendar.isDate($0.date, inSameDayAs: smp.date) }) {
                    if bodyWeights[i].source == "health" && bodyWeights[i].kg != kg && smp.date > bodyWeights[i].date {
                        bodyWeights[i].kg = kg
                        bodyWeights[i].date = smp.date
                        changed = true
                    }
                } else {
                    bodyWeights.append(BodyEntry(date: smp.date, kg: kg, source: "health"))
                    changed = true
                }
            }
            if changed {
                bodyWeights.sort { $0.date < $1.date }
                save()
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

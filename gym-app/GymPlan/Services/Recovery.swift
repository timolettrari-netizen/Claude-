import Foundation
import HealthKit
import SwiftUI

/// Erholungswerte der letzten Nacht im Vergleich zu deinem Durchschnitt (z. B. von der Garmin über Apple Health)
struct RecoveryData: Codable, Hashable {
    var date: Date
    var sleepHours: Double?
    var restingHR: Int?
    var restingBaseline: Double?
    var hrv: Double?
    var hrvBaseline: Double?
}

struct Readiness {
    enum Level { case top, normal, tired, rest }

    struct Part: Identifiable {
        let id: String
        let title: String
        let value: String
        let score: Int
    }

    let score: Int
    let level: Level
    let parts: [Part]

    var title: String {
        switch level {
        case .top: return "Top erholt"
        case .normal: return "Gute Tagesform"
        case .tired: return "Etwas müde"
        case .rest: return "Erholung braucht Zeit"
        }
    }

    var advice: String {
        switch level {
        case .top: return "Ideal für ein forderndes Training – gern auf neue Bestleistungen gehen."
        case .normal: return "Trainiere wie geplant."
        case .tired: return "Heute lieber etwas leichter: ein Satz weniger und rund 10 % weniger Gewicht."
        case .rest: return "Dein Körper ist noch nicht erholt. Besser Ruhetag, Spaziergang oder ganz lockeres Training."
        }
    }

    var icon: String {
        switch level {
        case .top: return "bolt.heart.fill"
        case .normal: return "heart.fill"
        case .tired: return "battery.50percent"
        case .rest: return "bed.double.fill"
        }
    }

    var color: Color {
        switch level {
        case .top: return .green
        case .normal: return .blue
        case .tired: return .orange
        case .rest: return .red
        }
    }

    var suggestsLighter: Bool { level == .tired || level == .rest }
}

extension HealthService {
    private var store: HKHealthStore { HKHealthStore() }

    /// Schlaf der letzten Nacht (18 Uhr gestern bis 14 Uhr heute). Bei mehreren Quellen zählt die mit dem meisten Schlaf.
    func lastNightSleep() async -> Double? {
        guard isAvailable else { return nil }
        let today = Calendar.current.startOfDay(for: .now)
        let pred = HKQuery.predicateForSamples(withStart: today.addingTimeInterval(-6 * 3600),
                                               end: today.addingTimeInterval(14 * 3600))
        let q = HKSampleQueryDescriptor(predicates: [.categorySample(type: HKCategoryType(.sleepAnalysis), predicate: pred)],
                                        sortDescriptors: [])
        guard let samples = try? await q.result(for: store), !samples.isEmpty else { return nil }
        let asleep: Set<Int> = [HKCategoryValueSleepAnalysis.asleepUnspecified.rawValue,
                                HKCategoryValueSleepAnalysis.asleepCore.rawValue,
                                HKCategoryValueSleepAnalysis.asleepDeep.rawValue,
                                HKCategoryValueSleepAnalysis.asleepREM.rawValue]
        var sleepBySource: [String: Double] = [:]
        var bedBySource: [String: Double] = [:]
        for s in samples {
            let d = s.endDate.timeIntervalSince(s.startDate)
            let source = s.sourceRevision.source.bundleIdentifier
            if asleep.contains(s.value) {
                sleepBySource[source, default: 0] += d
            } else if s.value == HKCategoryValueSleepAnalysis.inBed.rawValue {
                bedBySource[source, default: 0] += d
            }
        }
        let best = sleepBySource.values.max() ?? bedBySource.values.max() ?? 0
        return best > 1800 ? best / 3600 : nil
    }

    /// Letzter Wert (höchstens 36 h alt) und Durchschnitt der 14 Tage davor
    func latestAndBaseline(_ id: HKQuantityTypeIdentifier, unit: HKUnit) async -> (latest: Double?, baseline: Double?) {
        guard isAvailable else { return (nil, nil) }
        let since = Calendar.current.date(byAdding: .day, value: -15, to: .now) ?? .now
        let pred = HKQuery.predicateForSamples(withStart: since, end: nil)
        let q = HKSampleQueryDescriptor(predicates: [.quantitySample(type: HKQuantityType(id), predicate: pred)],
                                        sortDescriptors: [SortDescriptor(\.endDate, order: .reverse)])
        guard let samples = try? await q.result(for: store), let newest = samples.first else { return (nil, nil) }
        guard Date.now.timeIntervalSince(newest.endDate) < 36 * 3600 else { return (nil, nil) }
        let latest = newest.quantity.doubleValue(for: unit)
        // Durchschnitt je Tag, ohne den Tag des letzten Werts
        let cal = Calendar.current
        var byDay: [Date: [Double]] = [:]
        for s in samples where !cal.isDate(s.endDate, inSameDayAs: newest.endDate) {
            byDay[cal.startOfDay(for: s.endDate), default: []].append(s.quantity.doubleValue(for: unit))
        }
        let dailyMeans = byDay.values.map { $0.reduce(0, +) / Double($0.count) }
        let baseline = dailyMeans.count >= 4 ? dailyMeans.reduce(0, +) / Double(dailyMeans.count) : nil
        return (latest, baseline)
    }
}

extension Store {
    func updateRecovery() async {
        guard healthEnabled else { return }
        let sleep = await HealthService.shared.lastNightSleep()
        let rhr = await HealthService.shared.latestAndBaseline(.restingHeartRate, unit: HKUnit.count().unitDivided(by: .minute()))
        let hrv = await HealthService.shared.latestAndBaseline(.heartRateVariabilitySDNN, unit: .secondUnit(with: .milli))
        let data = RecoveryData(date: .now, sleepHours: sleep,
                                restingHR: rhr.latest.map { Int($0.rounded()) }, restingBaseline: rhr.baseline,
                                hrv: hrv.latest, hrvBaseline: hrv.baseline)
        await MainActor.run {
            recovery = data
            save()
        }
    }

    /// Tagesform 0–100 aus Schlaf, Ruhepuls und HRV (nur die Werte, die vorhanden sind)
    var readiness: Readiness? {
        guard healthEnabled, let r = recovery, Self.calendar.isDateInToday(r.date) else { return nil }
        var parts: [Readiness.Part] = []

        if let h = r.sleepHours {
            let score = Int(max(15, min(100, 20 + (h - 5) * 32)))
            let text = h.formatted(.number.precision(.fractionLength(1))) + " h"
            parts.append(Readiness.Part(id: "sleep", title: "Schlaf", value: text, score: score))
        }
        if let rhr = r.restingHR, let base = r.restingBaseline {
            let diff = Double(rhr) - base
            let score = Int(max(15, min(100, 100 - max(0, diff) * 11)))
            let sign = diff >= 0 ? "+" : "−"
            parts.append(Readiness.Part(id: "rhr", title: "Ruhepuls", value: "\(rhr) (\(sign)\(Int(abs(diff).rounded())))", score: score))
        }
        if let hrv = r.hrv, let base = r.hrvBaseline, base > 0 {
            let ratio = hrv / base
            let score = Int(max(15, min(100, 100 - max(0, 1 - ratio) * 250)))
            let pct = Int(((ratio - 1) * 100).rounded())
            parts.append(Readiness.Part(id: "hrv", title: "HRV", value: "\(Int(hrv.rounded())) ms (\(pct >= 0 ? "+" : "−")\(abs(pct)) %)", score: score))
        }
        guard !parts.isEmpty else { return nil }
        // Der schwächste Wert zählt doppelt – ein Ausreißer soll auffallen
        let weakest = parts.map(\.score).min() ?? 0
        let score = (parts.map(\.score).reduce(0, +) + weakest) / (parts.count + 1)
        let level: Readiness.Level
        switch score {
        case 80...: level = .top
        case 60..<80: level = .normal
        case 40..<60: level = .tired
        default: level = .rest
        }
        return Readiness(score: score, level: level, parts: parts)
    }
}

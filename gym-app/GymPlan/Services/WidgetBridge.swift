import Foundation
import WidgetKit

/// Gibt die wichtigsten Zahlen an das Widget weiter.
enum WidgetBridge {
    static func publish(from store: Store) {
        let today = Date.now
        let next = store.nextSession()
        let totals = store.eatenTotals(on: today)
        let snapshot = WidgetSnapshot(
            day: WidgetSnapshot.todayKey(today),
            nextName: next?.day.name,
            nextDate: next?.date,
            nextExercises: next?.day.exercises.count ?? 0,
            nextMinutes: next.map { PlanGenerator.minutes(of: $0.day) } ?? 0,
            activeWorkout: store.active?.dayName,
            kcalEaten: totals.kcal,
            kcalTarget: store.calorieTarget(on: today),
            protein: totals.protein,
            proteinTarget: store.proteinTarget,
            weight: store.bodyWeights.last?.kg,
            goalKg: store.profile.configured ? store.profile.goalKg : nil,
            weightTrend: store.weightTrend(),
            weekDone: store.workoutsThisWeek,
            weekPlanned: store.plan?.days.count ?? 0)
        if snapshot.store() {
            WidgetCenter.shared.reloadAllTimelines()
        }
    }
}

import ActivityKit
import Foundation

/// Startet, aktualisiert und beendet die Live-Aktivität (Sperrbildschirm und Dynamic Island) beim Training.
final class WorkoutActivity {
    static let shared = WorkoutActivity()
    private var activity: Activity<WorkoutActivityAttributes>?

    func start(store: Store) {
        guard let w = store.active else { return }
        if activity == nil { activity = Activity<WorkoutActivityAttributes>.activities.first }
        if activity != nil {
            update(store: store)
            return
        }
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        let attributes = WorkoutActivityAttributes(title: w.dayName, startedAt: w.start)
        activity = try? Activity.request(attributes: attributes,
                                         content: ActivityContent(state: Self.state(for: w), staleDate: nil),
                                         pushType: nil)
    }

    func update(store: Store) {
        guard let w = store.active else {
            end()
            return
        }
        if activity == nil { activity = Activity<WorkoutActivityAttributes>.activities.first }
        guard let a = activity else { return }
        let content = ActivityContent(state: Self.state(for: w), staleDate: nil)
        Task { await a.update(content) }
    }

    func end() {
        activity = nil
        let all = Activity<WorkoutActivityAttributes>.activities
        Task {
            for a in all { await a.end(nil, dismissalPolicy: .immediate) }
        }
    }

    static func state(for w: ActiveWorkout) -> WorkoutActivityAttributes.ContentState {
        var exercise = "Alle Sätze erledigt"
        var setText = "Training beenden"
        var target = ""
        outer: for ex in w.exercises {
            let working = ex.sets.filter { !$0.isWarmup && !$0.isDrop }
            for s in ex.sets where !s.done {
                exercise = ExerciseLibrary.name(ex.exerciseID)
                if s.isWarmup {
                    setText = "Aufwärmen"
                } else if s.isDrop {
                    setText = "Drop-Satz"
                } else {
                    let index = (working.firstIndex(where: { $0.id == s.id }) ?? 0) + 1
                    setText = "Satz \(index) von \(working.count)"
                }
                let kg = s.weight.isEmpty ? s.hintWeight : s.weight
                let reps = s.reps.isEmpty ? s.hintReps : s.reps
                target = kg.isEmpty ? "\(reps) Wdh." : "\(kg) kg × \(reps)"
                break outer
            }
        }
        return WorkoutActivityAttributes.ContentState(exercise: exercise, setText: setText, target: target,
                                                      restStart: w.restStart, restEnd: w.restEnd,
                                                      done: w.doneSets, total: w.totalSets)
    }
}

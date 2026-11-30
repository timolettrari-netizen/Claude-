import AppIntents
import Foundation

/// Siri und Kurzbefehle: „Starte mein Training mit GymPlan“, „Wie viele Kalorien habe ich noch in GymPlan?“ …

struct StartWorkoutIntent: AppIntent {
    static let title: LocalizedStringResource = "Training starten"
    static let description = IntentDescription("Startet das nächste Training aus deinem Plan.")
    static let openAppWhenRun = true

    @MainActor
    func perform() async throws -> some IntentResult {
        Store.shared.startNextWorkout()
        return .result()
    }
}

struct CaloriesLeftIntent: AppIntent {
    static let title: LocalizedStringResource = "Kalorien übrig"
    static let description = IntentDescription("Sagt dir, wie viele Kalorien und wie viel Eiweiß du heute noch hast.")

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let store = Store.shared
        let target = store.calorieTarget(on: .now)
        let totals = store.eatenTotals(on: .now)
        let left = target - totals.kcal
        let protein = max(0, store.proteinTarget - totals.protein)
        let text = left >= 0
            ? "Du hast heute noch \(left) Kalorien und \(protein) Gramm Eiweiß übrig."
            : "Du bist heute \(-left) Kalorien über deinem Ziel."
        return .result(dialog: IntentDialog(stringLiteral: text))
    }
}

struct LogWaterIntent: AppIntent {
    static let title: LocalizedStringResource = "Glas Wasser eintragen"
    static let description = IntentDescription("Trägt 250 ml Wasser ein.")

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let store = Store.shared
        store.addWater(250)
        let now = store.water(on: .now)
        let goal = store.waterGoal(on: .now)
        let text = "Eingetragen. Heute \(now) von \(goal) Millilitern."
        return .result(dialog: IntentDialog(stringLiteral: text))
    }
}

struct ReadinessIntent: AppIntent {
    static let title: LocalizedStringResource = "Tagesform"
    static let description = IntentDescription("Sagt dir deine Tagesform aus Schlaf, Ruhepuls und HRV.")

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let store = Store.shared
        await store.updateRecovery()
        guard let r = store.readiness else {
            return .result(dialog: "Für die Tagesform fehlen noch Daten aus Apple Health.")
        }
        return .result(dialog: IntentDialog(stringLiteral: "Tagesform \(r.score) von 100: \(r.title). \(r.advice)"))
    }
}

struct GymPlanShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: StartWorkoutIntent(),
                    phrases: ["Starte mein Training mit \(.applicationName)",
                              "\(.applicationName) Training starten"],
                    shortTitle: "Training starten",
                    systemImageName: "dumbbell.fill")
        AppShortcut(intent: CaloriesLeftIntent(),
                    phrases: ["Wie viele Kalorien habe ich noch in \(.applicationName)",
                              "\(.applicationName) Kalorien übrig"],
                    shortTitle: "Kalorien übrig",
                    systemImageName: "fork.knife")
        AppShortcut(intent: LogWaterIntent(),
                    phrases: ["Trag ein Glas Wasser in \(.applicationName) ein",
                              "\(.applicationName) Wasser"],
                    shortTitle: "Glas Wasser",
                    systemImageName: "drop.fill")
        AppShortcut(intent: ReadinessIntent(),
                    phrases: ["Wie ist meine Tagesform in \(.applicationName)",
                              "\(.applicationName) Tagesform"],
                    shortTitle: "Tagesform",
                    systemImageName: "heart.fill")
    }
}

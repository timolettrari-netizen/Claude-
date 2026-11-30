import SwiftUI

struct TodayView: View {
    @Environment(Store.self) private var store
    @Binding var tab: AppTab
    @State private var showCoach = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    Text(Date.now.formatted(.dateTime.weekday(.wide).day().month(.wide)))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 4)

                    if AppExpiry.isExpiringSoon, let text = AppExpiry.text {
                        HStack(spacing: 12) {
                            Image(systemName: "exclamationmark.arrow.circlepath")
                                .font(.title2)
                                .foregroundStyle(.orange)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("App neu installieren").font(.headline)
                                Text("\(text) iPhone an den Mac anschließen und im Ordner gym-app ./build-and-install.sh starten – deine Daten bleiben erhalten.")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .glassCard(tint: Color.orange.opacity(0.15))
                    }

                    if let readiness = store.readiness {
                        ReadinessCard(readiness: readiness)
                    }

                    if store.active != nil {
                        ResumeCard()
                    }

                    if store.plan == nil {
                        NoPlanCard()
                    } else {
                        if store.planFinished { PlanFinishedCard() }
                        if store.active == nil { NextWorkoutCard() }
                        WeekStrip()
                    }

                    if let run = store.openRunToday {
                        PlannedRunTodayCard(run: run)
                    }

                    CardioStartCard()

                    TodayFoodCard { tab = .food }

                    WeeklyReviewCard()

                    HStack(spacing: 12) {
                        StatTile(value: weekValue, label: "Diese Woche", icon: "checkmark.circle.fill")
                        StatTile(value: "\(store.weekStreak)", label: "Wochen in Folge", icon: "flame.fill", tint: Theme.accent2)
                        StatTile(value: Fmt.volume(store.volumeThisWeek), label: "Volumen", icon: "scalemass.fill", tint: .blue)
                    }

                    if let last = store.logs.first {
                        SectionTitle(text: "Letztes Training")
                        Button { tab = .progress } label: {
                            WorkoutSummaryRow(log: last)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal)
                .padding(.bottom, 24)
            }
            .appBackground()
            .navigationTitle("Heute")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Coach", systemImage: "sparkles") { showCoach = true }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    NavigationLink {
                        SettingsView()
                    } label: {
                        Image(systemName: "gearshape")
                    }
                    .accessibilityLabel("Einstellungen")
                }
            }
            .sheet(isPresented: $showCoach) { CoachView() }
        }
    }

    private var weekValue: String {
        let planned = store.plan?.days.count ?? 0
        return planned > 0 ? "\(store.workoutsThisWeek)/\(planned)" : "\(store.workoutsThisWeek)"
    }
}

// MARK: - Karten

private struct ResumeCard: View {
    @Environment(Store.self) private var store

    var body: some View {
        if let active = store.active {
            Button { store.showWorkout = true } label: {
                HStack(spacing: 14) {
                    Image(systemName: "figure.strengthtraining.traditional")
                        .font(.title2)
                        .frame(width: 48, height: 48)
                        .glassEffect(Glass.make(tint: Theme.accent), in: .circle)
                        .foregroundStyle(.white)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Training läuft").font(.caption.weight(.semibold)).foregroundStyle(Theme.accent)
                        Text(active.dayName).font(.headline)
                        Text("\(active.doneSets) von \(active.totalSets) Sätzen · seit \(Text(active.start, style: .timer))")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Image(systemName: "chevron.right").foregroundStyle(.secondary)
                }
                .glassCard(interactive: true)
            }
            .buttonStyle(.plain)
        }
    }
}

private struct NoPlanCard: View {
    @Environment(Store.self) private var store

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Image(systemName: "wand.and.stars")
                .font(.largeTitle)
                .foregroundStyle(Theme.accent)
            Text("Noch kein Trainingsplan").font(.title2.bold())
            Text("Beantworte ein paar Fragen zu Ziel, Erfahrung, Zeit und Ausrüstung – die App erstellt dir automatisch einen passenden Plan.")
                .foregroundStyle(.secondary)
            Button {
                store.showGenerator = true
            } label: {
                Label("Plan erstellen", systemImage: "sparkles")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 4)
            }
            .buttonStyle(.glassProminent)
            HStack {
                Spacer()
                Button("Ohne Plan trainieren") { store.startEmptyWorkout() }
                    .font(.subheadline)
                Spacer()
            }
        }
        .glassCard(padding: 20)
    }
}

private struct PlanFinishedCard: View {
    @Environment(Store.self) private var store

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "trophy.fill").font(.title).foregroundStyle(.yellow)
            VStack(alignment: .leading, spacing: 2) {
                Text("Plan abgeschlossen!").font(.headline)
                Text("Zeit für einen neuen Block mit neuen Reizen.").font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            Button("Neu") { store.showGenerator = true }
                .buttonStyle(.glassProminent)
        }
        .glassCard()
    }
}

private struct NextWorkoutCard: View {
    @Environment(Store.self) private var store

    var body: some View {
        if let next = store.nextSession(), let plan = store.plan {
            let isToday = Store.calendar.isDateInToday(next.date)
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Badge(text: isToday ? "HEUTE" : Fmt.weekdayName(Store.weekdayIndex(next.date)).uppercased(),
                          icon: isToday ? "bolt.fill" : "calendar")
                    if store.isDeloadWeek {
                        Badge(text: "Entlastungswoche", icon: "leaf.fill", tint: .green)
                    } else if let wave = store.wavePhase(week: store.currentWeek) {
                        Badge(text: wave.title, icon: "waveform.path", tint: .blue)
                    }
                    Spacer()
                    Text(weekText(plan)).font(.caption).foregroundStyle(.secondary)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(next.day.name).font(.largeTitle.bold())
                    Text("\(next.day.exercises.count) Übungen · ca. \(PlanGenerator.minutes(of: next.day)) Min")
                        .font(.subheadline).foregroundStyle(.secondary)
                }

                VStack(alignment: .leading, spacing: 8) {
                    ForEach(store.sessionItems(for: next.day).prefix(5)) { item in
                        HStack(spacing: 10) {
                            ExerciseThumb(exerciseID: item.exerciseID, size: 30)
                            Text(ExerciseLibrary.name(item.exerciseID)).font(.subheadline).lineLimit(1)
                            if item.rotated {
                                Image(systemName: "shuffle").font(.caption2).foregroundStyle(Theme.accent)
                            }
                            Spacer()
                            Text("\(item.sets) × \(item.low)–\(item.high)")
                                .font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                        }
                    }
                    if next.day.exercises.count > 5 {
                        Text("+ \(next.day.exercises.count - 5) weitere").font(.caption).foregroundStyle(.secondary)
                    }
                }

                HStack(spacing: 10) {
                    Button {
                        store.startWorkout(next.day)
                    } label: {
                        Label("Training starten", systemImage: "play.fill")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 4)
                    }
                    .buttonStyle(.glassProminent)

                    if isToday, store.readiness?.suggestsLighter == true {
                        Button {
                            store.startWorkout(next.day, light: true)
                        } label: {
                            Label("Leichter", systemImage: "leaf.fill")
                                .font(.subheadline.weight(.semibold))
                                .padding(.vertical, 4)
                        }
                        .buttonStyle(.glass)
                    }

                    Menu {
                        ForEach(plan.days) { day in
                            Button(day.name) { store.startWorkout(day) }
                        }
                        Divider()
                        Button("Freies Training", systemImage: "plus") { store.startEmptyWorkout() }
                    } label: {
                        Image(systemName: "ellipsis")
                            .font(.headline)
                            .frame(width: 44, height: 44)
                            .glassEffect(Glass.make(interactive: true), in: .circle)
                    }
                }
            }
            .glassCard(padding: 20, radius: 30)
        }
    }

    private func weekText(_ plan: TrainingPlan) -> String {
        plan.settings.weeks > 0 ? "Woche \(min(store.currentWeek, plan.settings.weeks)) von \(plan.settings.weeks)" : "Woche \(store.currentWeek)"
    }
}

private struct WeekStrip: View {
    @Environment(Store.self) private var store

    var body: some View {
        let cal = Store.calendar
        let start = Store.startOfWeek()
        let planned = Set(store.plan?.days.compactMap(\.weekday) ?? [])
        let runDays = Set(store.runSchedule.map(\.weekday))
        HStack(spacing: 0) {
            ForEach(0..<7, id: \.self) { offset in
                let date = cal.date(byAdding: .day, value: offset, to: start) ?? start
                let done = store.trained(on: date)
                let isToday = cal.isDateInToday(date)
                let isPlanned = planned.contains(offset + 1)
                VStack(spacing: 6) {
                    Text(Fmt.weekdayShort[offset])
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(isToday ? Theme.accent : .secondary)
                    ZStack {
                        Circle()
                            .fill(done ? AnyShapeStyle(Theme.accent.gradient) : AnyShapeStyle(Color.primary.opacity(isPlanned ? 0.10 : 0.0)))
                        Circle()
                            .strokeBorder(isToday ? Theme.accent : Color.primary.opacity(isPlanned ? 0.25 : 0.08),
                                          lineWidth: isToday ? 2 : 1)
                        if done {
                            Image(systemName: "checkmark").font(.caption.bold()).foregroundStyle(.white)
                        } else {
                            Text("\(cal.component(.day, from: date))").font(.caption.weight(.semibold))
                        }
                    }
                    .frame(width: 34, height: 34)
                    HStack(spacing: 3) {
                        Circle()
                            .fill(isPlanned && !done ? Theme.accent : Color.clear)
                            .frame(width: 5, height: 5)
                        if runDays.contains(offset + 1) {
                            Circle().fill(Color.blue).frame(width: 5, height: 5)
                        }
                    }
                }
                .frame(maxWidth: .infinity)
            }
        }
        .glassCard(padding: 14, radius: 24)
    }
}

private struct TodayFoodCard: View {
    @Environment(Store.self) private var store
    let openFood: () -> Void

    var body: some View {
        let today = Date.now
        let target = store.calorieTarget(on: today)
        let totals = store.eatenTotals(on: today)
        let meals = store.meals(on: today)
        let next = meals.first { !store.isEaten($0) }
        let progress = min(1, Double(totals.kcal) / Double(max(1, target)))

        Button(action: openFood) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 14) {
                    ZStack {
                        Circle().stroke(Color.primary.opacity(0.1), lineWidth: 6)
                        Circle()
                            .trim(from: 0, to: progress)
                            .stroke(Theme.accent.gradient, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                        Image(systemName: "fork.knife").font(.caption.bold())
                    }
                    .frame(width: 46, height: 46)

                    VStack(alignment: .leading, spacing: 2) {
                        Text("Essen heute").font(.caption.weight(.semibold)).foregroundStyle(Theme.accent)
                        Text("\(totals.kcal) von \(target) kcal").font(.headline).monospacedDigit()
                        Text("\(totals.protein) / \(store.proteinTarget) g Eiweiß · \(store.dayType(today).title)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Image(systemName: "chevron.right").font(.caption).foregroundStyle(.tertiary)
                }

                if let next {
                    HStack(spacing: 12) {
                        FoodImage(recipe: next.recipe)
                            .frame(width: 54, height: 54)
                            .clipShape(.rect(cornerRadius: 14))
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Als Nächstes · \(next.slot.name) \(next.slot.time)")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(.secondary)
                            Text(next.recipe.name).font(.subheadline.weight(.semibold)).lineLimit(1)
                            Text("\(next.kcal) kcal · \(next.protein) g Eiweiß").font(.caption).foregroundStyle(.secondary)
                        }
                    }
                } else if !meals.isEmpty {
                    Label("Alle Mahlzeiten für heute abgehakt", systemImage: "checkmark.seal.fill")
                        .font(.subheadline)
                        .foregroundStyle(.green)
                }

                if store.healthEnabled {
                    let active = store.activeEnergy[Store.dayKey(today)] ?? 0
                    let watch = store.watchWorkouts(on: today)
                    HStack(spacing: 12) {
                        Label(store.stepsToday.formatted(), systemImage: "figure.walk")
                        Label("\(active) kcal aktiv", systemImage: "flame")
                        if let w = watch.first {
                            Label(w.name, systemImage: w.icon)
                        }
                        Spacer(minLength: 0)
                    }
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                }

                if store.profile.configured {
                    HStack {
                        Label("\(Fmt.kg(store.currentKg)) kg", systemImage: "scalemass")
                        Spacer()
                        Text(store.goalDirection == .keep ? "Ziel erreicht" : "Ziel \(Fmt.kg(store.profile.goalKg)) kg · noch \(Fmt.kg(abs(store.currentKg - store.profile.goalKg))) kg")
                            .foregroundStyle(.secondary)
                    }
                    .font(.caption.monospacedDigit())
                    ProgressView(value: store.goalProgress).tint(Theme.accent)
                }
            }
            .glassCard(interactive: true)
        }
        .buttonStyle(.plain)
    }
}

struct WorkoutSummaryRow: View {
    let log: WorkoutLog

    var body: some View {
        HStack(spacing: 14) {
            VStack(spacing: 0) {
                Text(log.date.formatted(.dateTime.day())).font(.title3.bold())
                Text(log.date.formatted(.dateTime.month(.abbreviated))).font(.caption2).foregroundStyle(.secondary)
            }
            .frame(width: 48, height: 48)
            .glassEffect(.regular, in: .rect(cornerRadius: 14))

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(log.dayName).font(.headline)
                    if !log.prs.isEmpty {
                        Badge(text: "\(log.prs.count) PR", icon: "trophy.fill", tint: .yellow)
                    }
                }
                Text("\(Fmt.duration(log.duration)) · \(log.setCount) Sätze · \(Fmt.volume(log.volume))\(log.avgHR.map { " · ♥ \($0)" } ?? "")")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            Image(systemName: "chevron.right").font(.caption).foregroundStyle(.tertiary)
        }
        .glassCard(padding: 12, radius: 22, interactive: true)
    }
}

// MARK: - Tagesform

struct ReadinessCard: View {
    let readiness: Readiness

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 14) {
                ZStack {
                    Circle().stroke(Color.primary.opacity(0.1), lineWidth: 6)
                    Circle()
                        .trim(from: 0, to: Double(readiness.score) / 100)
                        .stroke(readiness.color.gradient, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    Text("\(readiness.score)").font(.headline.monospacedDigit())
                }
                .frame(width: 52, height: 52)
                VStack(alignment: .leading, spacing: 2) {
                    Label("Tagesform · \(readiness.title)", systemImage: readiness.icon)
                        .font(.headline)
                        .foregroundStyle(readiness.color)
                    Text(readiness.advice)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            HStack(spacing: 8) {
                ForEach(readiness.parts) { part in
                    VStack(alignment: .leading, spacing: 1) {
                        Text(part.title).font(.caption2).foregroundStyle(.secondary)
                        Text(part.value).font(.caption.weight(.semibold).monospacedDigit()).lineLimit(1).minimumScaleFactor(0.7)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.primary.opacity(0.06), in: .rect(cornerRadius: 10))
                }
            }
        }
        .glassCard()
    }
}

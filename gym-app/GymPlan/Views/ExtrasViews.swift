import SwiftUI

// MARK: - 5. Muskel-Übersicht

struct MuscleVolumeCard: View {
    @Environment(Store.self) private var store

    var body: some View {
        let volumes = store.weeklyMuscleVolume()
        let low = volumes.filter { $0.status == .none || $0.status == .low }.map(\.muscle.title)
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Sätze pro Muskel", systemImage: "figure.arms.open").font(.headline)
                Spacer()
                Text("letzte 7 Tage").font(.caption).foregroundStyle(.secondary)
            }
            BodyMap(volumes: volumes)
                .frame(height: 230)
            ForEach(volumes) { v in
                HStack(spacing: 10) {
                    Text(v.muscle.title)
                        .font(.caption)
                        .frame(width: 120, alignment: .leading)
                        .lineLimit(1)
                    GeometryReader { geo in
                        let maxSets = max(v.target.upperBound * 1.3, v.sets)
                        ZStack(alignment: .leading) {
                            Capsule().fill(Color.primary.opacity(0.07))
                            // Zielbereich
                            Capsule()
                                .fill(Color.green.opacity(0.15))
                                .frame(width: geo.size.width * (v.target.upperBound - v.target.lowerBound) / maxSets)
                                .offset(x: geo.size.width * v.target.lowerBound / maxSets)
                            Capsule()
                                .fill(v.color.gradient)
                                .frame(width: max(4, geo.size.width * v.sets / maxSets))
                        }
                    }
                    .frame(height: 10)
                    Text(v.sets.formatted(.number.precision(.fractionLength(0...1))))
                        .font(.caption.monospacedDigit().weight(.semibold))
                        .frame(width: 30, alignment: .trailing)
                }
            }
            HStack(spacing: 12) {
                legend(.green, "optimal")
                legend(.orange, "zu wenig")
                legend(.purple, "sehr viel")
            }
            .font(.caption2)
            if !low.isEmpty && !store.logs.isEmpty {
                Text("Zu wenig diese Woche: \(low.joined(separator: ", ")). Grundübungen zählen für Nebenmuskeln halb.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .glassCard()
    }

    private func legend(_ c: Color, _ t: String) -> some View {
        HStack(spacing: 4) {
            Circle().fill(c).frame(width: 7, height: 7)
            Text(t).foregroundStyle(.secondary)
        }
    }
}

/// Einfache Körper-Grafik von vorn und hinten, Muskeln nach Trainingsstand eingefärbt
struct BodyMap: View {
    let volumes: [MuscleVolume]

    private func color(_ m: Muscle) -> Color {
        guard let v = volumes.first(where: { $0.muscle == m }) else { return .gray.opacity(0.2) }
        return v.status == .none ? Color.gray.opacity(0.25) : v.color.opacity(0.85)
    }

    var body: some View {
        HStack(spacing: 30) {
            figure(front: true)
            figure(front: false)
        }
        .frame(maxWidth: .infinity)
    }

    private static let frontParts: [(CGRect, Muscle?)] = [
        (CGRect(x: 0.22, y: 0.12, width: 0.16, height: 0.08), .shoulders),
        (CGRect(x: 0.62, y: 0.12, width: 0.16, height: 0.08), .shoulders),
        (CGRect(x: 0.38, y: 0.12, width: 0.24, height: 0.13), .chest),
        (CGRect(x: 0.40, y: 0.26, width: 0.20, height: 0.17), .core),
        (CGRect(x: 0.15, y: 0.21, width: 0.10, height: 0.13), .biceps),
        (CGRect(x: 0.75, y: 0.21, width: 0.10, height: 0.13), .biceps),
        (CGRect(x: 0.13, y: 0.35, width: 0.09, height: 0.14), nil),
        (CGRect(x: 0.78, y: 0.35, width: 0.09, height: 0.14), nil),
        (CGRect(x: 0.36, y: 0.45, width: 0.13, height: 0.24), .quads),
        (CGRect(x: 0.51, y: 0.45, width: 0.13, height: 0.24), .quads),
        (CGRect(x: 0.37, y: 0.71, width: 0.11, height: 0.22), .calves),
        (CGRect(x: 0.52, y: 0.71, width: 0.11, height: 0.22), .calves),
    ]

    private static let backParts: [(CGRect, Muscle?)] = [
        (CGRect(x: 0.22, y: 0.12, width: 0.16, height: 0.08), .shoulders),
        (CGRect(x: 0.62, y: 0.12, width: 0.16, height: 0.08), .shoulders),
        (CGRect(x: 0.38, y: 0.12, width: 0.24, height: 0.27), .back),
        (CGRect(x: 0.15, y: 0.21, width: 0.10, height: 0.13), .triceps),
        (CGRect(x: 0.75, y: 0.21, width: 0.10, height: 0.13), .triceps),
        (CGRect(x: 0.13, y: 0.35, width: 0.09, height: 0.14), nil),
        (CGRect(x: 0.78, y: 0.35, width: 0.09, height: 0.14), nil),
        (CGRect(x: 0.37, y: 0.40, width: 0.26, height: 0.08), .glutes),
        (CGRect(x: 0.36, y: 0.49, width: 0.13, height: 0.20), .hamstrings),
        (CGRect(x: 0.51, y: 0.49, width: 0.13, height: 0.20), .hamstrings),
        (CGRect(x: 0.37, y: 0.71, width: 0.11, height: 0.22), .calves),
        (CGRect(x: 0.52, y: 0.71, width: 0.11, height: 0.22), .calves),
    ]

    private func figure(front: Bool) -> some View {
        let parts = front ? Self.frontParts : Self.backParts
        let colored = parts.map { (rect: $0.0, color: $0.1.map { color($0) } ?? Color.gray.opacity(0.18)) }
        return VStack(spacing: 4) {
            Canvas { ctx, size in
                let w = size.width, h = size.height
                ctx.fill(Path(ellipseIn: CGRect(x: w * 0.40, y: 0, width: w * 0.20, height: h * 0.10)),
                         with: .color(Color.gray.opacity(0.18)))
                for part in colored {
                    let rect = CGRect(x: part.rect.minX * w, y: part.rect.minY * h,
                                      width: part.rect.width * w, height: part.rect.height * h)
                    ctx.fill(Path(roundedRect: rect, cornerRadius: 8), with: .color(part.color))
                }
            }
            .frame(width: 110)
            Text(front ? "Vorne" : "Hinten").font(.caption2).foregroundStyle(.secondary)
        }
    }
}

// MARK: - 8. Kraftziele & Kraftlevel

struct StrengthCard: View {
    @Environment(Store.self) private var store
    @State private var showAdd = false

    var body: some View {
        let levels = store.strengthLevels()
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Kraftziele & Level", systemImage: "trophy").font(.headline)
                Spacer()
                Button {
                    showAdd = true
                } label: {
                    Image(systemName: "plus").font(.headline).frame(width: 34, height: 34)
                }
                .buttonStyle(.glass)
                .buttonBorderShape(.circle)
                .accessibilityLabel("Kraftziel hinzufügen")
            }

            ForEach(store.strengthGoals) { goal in
                let current = store.bestE1RM(goal.exerciseID)
                let progress = min(1, current / max(1, goal.targetKg))
                VStack(alignment: .leading, spacing: 5) {
                    HStack {
                        Text(ExerciseLibrary.name(goal.exerciseID)).font(.subheadline.weight(.semibold)).lineLimit(1)
                        Spacer()
                        Text("\(Fmt.kg(current.rounded())) / \(Fmt.kg(goal.targetKg)) kg")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                        Menu {
                            Button("Ziel löschen", systemImage: "trash", role: .destructive) { store.removeStrengthGoal(goal.id) }
                        } label: {
                            Image(systemName: "ellipsis").frame(width: 24, height: 24)
                        }
                    }
                    ProgressView(value: progress).tint(progress >= 1 ? .green : Theme.accent)
                    Group {
                        if progress >= 1 {
                            Text("Ziel erreicht! 🎉")
                        } else if let date = store.goalForecast(goal) {
                            Text("Beim jetzigen Tempo ca. \(date.formatted(.dateTime.month(.wide).year()))")
                        } else {
                            Text("Prognose ab 3 Einheiten mit steigender Leistung")
                        }
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }
            }

            if !levels.isEmpty {
                Text("Kraftlevel (geschätztes 1RM ÷ Körpergewicht)").font(.subheadline.weight(.semibold)).padding(.top, 4)
                ForEach(levels, id: \.exerciseID) { l in
                    HStack(spacing: 10) {
                        Text(ExerciseLibrary.name(l.exerciseID)).font(.caption).lineLimit(1)
                        Spacer()
                        HStack(spacing: 2) {
                            ForEach(0..<5, id: \.self) { i in
                                RoundedRectangle(cornerRadius: 2)
                                    .fill(i < l.level ? Theme.accent : Color.primary.opacity(0.12))
                                    .frame(width: 12, height: 8)
                            }
                        }
                        Text(l.name).font(.caption.weight(.semibold)).frame(width: 96, alignment: .trailing)
                    }
                }
                if let next = levels.first(where: { $0.nextKg != nil }), let kg = next.nextKg {
                    Text("Nächste Stufe bei \(ExerciseLibrary.name(next.exerciseID)): \(Fmt.kg((kg / 2.5).rounded() * 2.5)) kg (1RM)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            } else if store.strengthGoals.isEmpty {
                Text("Setz dir ein Ziel, z. B. „Bankdrücken 100 kg“. Kraftlevel erscheinen, sobald du Bankdrücken, Kniebeuge, Kreuzheben, Schulterdrücken, Rudern oder Beinpresse trainierst.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .glassCard()
        .sheet(isPresented: $showAdd) { StrengthGoalSheet() }
    }
}

struct StrengthGoalSheet: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var exerciseID = ""
    @State private var target = 100.0

    var body: some View {
        let options = goalOptions
        NavigationStack {
            Form {
                Picker("Übung", selection: $exerciseID) {
                    ForEach(options, id: \.self) { id in
                        Text(ExerciseLibrary.name(id)).tag(id)
                    }
                }
                .pickerStyle(.navigationLink)
                Stepper(value: $target, in: 5...400, step: 2.5) {
                    LabeledContent("Ziel (1 Wiederholung)", value: "\(Fmt.kg(target)) kg")
                }
                if !exerciseID.isEmpty {
                    let current = store.bestE1RM(exerciseID)
                    LabeledContent("Aktuell geschätzt", value: current > 0 ? "\(Fmt.kg(current.rounded())) kg" : "noch keine Daten")
                }
            }
            .navigationTitle("Kraftziel")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Abbrechen") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Sichern") {
                        store.addStrengthGoal(exerciseID: exerciseID, targetKg: target)
                        dismiss()
                    }
                    .disabled(exerciseID.isEmpty)
                }
            }
            .onAppear {
                if exerciseID.isEmpty, let first = options.first {
                    exerciseID = first
                    let current = store.bestE1RM(first)
                    if current > 0 { target = ((current * 1.1) / 2.5).rounded() * 2.5 }
                }
            }
            .onChange(of: exerciseID) {
                let current = store.bestE1RM(exerciseID)
                if current > 0 { target = ((current * 1.1) / 2.5).rounded() * 2.5 }
            }
        }
        .presentationDetents([.medium])
    }

    /// Trainierte Grundübungen zuerst, dann die übrigen Grundübungen
    private var goalOptions: [String] {
        let trained = store.trackedExercises.filter { ExerciseLibrary.exercise($0)?.compound == true }
        let others = ExerciseLibrary.all.filter { $0.compound && !$0.timed && !trained.contains($0.id) }.map(\.id)
        return trained + others
    }
}

// MARK: - 14. Abzeichen

struct BadgesCard: View {
    @Environment(Store.self) private var store
    @State private var showAll = false

    var body: some View {
        let unlocked = Store.badges.filter { store.unlockedBadges[$0.id] != nil }
            .sorted { (store.unlockedBadges[$0.id] ?? .distantPast) > (store.unlockedBadges[$1.id] ?? .distantPast) }
        Button {
            showAll = true
        } label: {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Label("Abzeichen", systemImage: "rosette").font(.headline)
                    Spacer()
                    Text("\(unlocked.count) / \(Store.badges.count)")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                    Image(systemName: "chevron.right").font(.caption).foregroundStyle(.tertiary)
                }
                if unlocked.isEmpty {
                    Text("Sammle Abzeichen für Trainings, Bestleistungen, Kilometer und Serien.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                } else {
                    HStack(spacing: 10) {
                        ForEach(unlocked.prefix(6)) { b in
                            Image(systemName: b.icon)
                                .font(.headline)
                                .foregroundStyle(.white)
                                .frame(width: 40, height: 40)
                                .background(b.color.gradient, in: Circle())
                        }
                    }
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .glassCard()
        .sheet(isPresented: $showAll) { BadgesView() }
    }
}

struct BadgesView: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 14) {
                    ForEach(Store.badges) { b in
                        let date = store.unlockedBadges[b.id]
                        let value = b.metric(store)
                        VStack(spacing: 6) {
                            Image(systemName: b.icon)
                                .font(.title2)
                                .foregroundStyle(date == nil ? Color.secondary : Color.white)
                                .frame(width: 58, height: 58)
                                .background(date == nil ? AnyShapeStyle(Color.primary.opacity(0.08)) : AnyShapeStyle(b.color.gradient), in: Circle())
                            Text(b.title)
                                .font(.caption.weight(.semibold))
                                .multilineTextAlignment(.center)
                                .lineLimit(2)
                            if let date {
                                Text(date.formatted(.dateTime.day().month(.abbreviated)))
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            } else {
                                ProgressView(value: min(1, value / b.threshold))
                                    .tint(b.color)
                                    .frame(width: 60)
                            }
                        }
                        .padding(10)
                        .frame(maxWidth: .infinity)
                        .opacity(date == nil ? 0.7 : 1)
                    }
                }
                .padding()
            }
            .appBackground()
            .navigationTitle("Abzeichen")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Fertig") { dismiss() }
                }
            }
            .onAppear { store.checkBadges() }
        }
    }
}

// MARK: - 6. Läufe im Wochenplan

struct RunScheduleCard: View {
    @Environment(Store.self) private var store
    @State private var showAdd = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("Läufe im Wochenplan", systemImage: "figure.run").font(.headline)
                Spacer()
                Button {
                    showAdd = true
                } label: {
                    Image(systemName: "plus").font(.headline).frame(width: 34, height: 34)
                }
                .buttonStyle(.glass)
                .buttonBorderShape(.circle)
                .accessibilityLabel("Lauf einplanen")
            }
            if store.runSchedule.isEmpty {
                Text("Plane feste Läufe ein, z. B. Mittwoch Zone 2 und Samstag Long Run. Sie erscheinen auf „Heute“, in der Wochenübersicht, in der Erinnerung und zählen fürs Kalorienziel.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            ForEach(store.runSchedule) { r in
                HStack(spacing: 12) {
                    Text(Fmt.weekdayName(r.weekday, short: true))
                        .font(.subheadline.bold())
                        .frame(width: 40, height: 40)
                        .glassEffect(Glass.make(tint: Color.blue.opacity(0.35)), in: .circle)
                    VStack(alignment: .leading, spacing: 2) {
                        Label(r.title, systemImage: r.kind.icon).font(.subheadline.weight(.semibold)).lineLimit(1)
                        Text("ca. \(r.estimatedMinutes) Min").font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Menu {
                        Button("Jetzt starten", systemImage: "play.fill") { store.launchCardio(r.setup()) }
                        Button("Entfernen", systemImage: "trash", role: .destructive) { store.removePlannedRun(r.id) }
                    } label: {
                        Image(systemName: "ellipsis")
                            .frame(width: 32, height: 32)
                            .glassEffect(Glass.make(interactive: true), in: .circle)
                    }
                }
            }
        }
        .glassCard()
        .sheet(isPresented: $showAdd) { RunPlanSheet() }
    }
}

struct RunPlanSheet: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var weekday = 3
    @State private var kind: ActivityKind = .hrZone
    @State private var indoor = false
    @State private var zone = 2
    @State private var minutes = 45
    @State private var km = 10.0
    @State private var program = IntervalProgram.presets[4].name

    var body: some View {
        NavigationStack {
            Form {
                Picker("Tag", selection: $weekday) {
                    ForEach(1...7, id: \.self) { Text(Fmt.weekdayName($0)).tag($0) }
                }
                Picker("Art", selection: $kind) {
                    ForEach(ActivityKind.runTypes) { Label($0.title, systemImage: $0.icon).tag($0) }
                }
                Picker("Ort", selection: $indoor) {
                    Text("Draußen").tag(false)
                    Text("Laufband").tag(true)
                }
                .pickerStyle(.segmented)
                switch kind {
                case .hrZone:
                    Stepper("Zone \(zone) · \(Store.zoneNames[zone - 1])", value: $zone, in: 1...5)
                    Stepper("\(minutes) Minuten", value: $minutes, in: 15...120, step: 5)
                case .longRun, .freeRun:
                    Stepper("\(km.formatted(.number.precision(.fractionLength(0...1)))) km", value: $km, in: 2...42, step: 1)
                case .intervals:
                    Picker("Programm", selection: $program) {
                        ForEach(IntervalProgram.presets) { Text($0.name).tag($0.name) }
                    }
                case .walk:
                    Stepper("\(minutes) Minuten", value: $minutes, in: 10...180, step: 5)
                default:
                    EmptyView()
                }
            }
            .navigationTitle("Lauf einplanen")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Abbrechen") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Sichern") {
                        var e = PlannedRunEntry(weekday: weekday, kind: kind)
                        e.indoor = indoor
                        switch kind {
                        case .hrZone:
                            e.zone = zone
                            e.goalMinutes = minutes
                        case .longRun, .freeRun:
                            e.goalKm = km
                        case .intervals:
                            e.programName = program
                        case .walk:
                            e.goalMinutes = minutes
                        default:
                            break
                        }
                        store.addPlannedRun(e)
                        dismiss()
                    }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}

/// Geplanter Lauf heute (auf „Heute“)
struct PlannedRunTodayCard: View {
    @Environment(Store.self) private var store
    let run: PlannedRunEntry

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: run.kind.icon)
                .font(.title2)
                .foregroundStyle(.white)
                .frame(width: 48, height: 48)
                .glassEffect(Glass.make(tint: .blue), in: .circle)
            VStack(alignment: .leading, spacing: 2) {
                Text("HEUTE GEPLANT").font(.caption2.weight(.heavy)).foregroundStyle(.blue)
                Text(run.title).font(.headline).lineLimit(2)
                Text("ca. \(run.estimatedMinutes) Min").font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            Button {
                store.launchCardio(run.setup())
            } label: {
                Image(systemName: "play.fill").font(.headline).frame(width: 44, height: 44)
            }
            .buttonStyle(.glassProminent)
            .buttonBorderShape(.circle)
            .accessibilityLabel("Lauf starten")
        }
        .glassCard()
    }
}

// MARK: - 11. Wasser

struct WaterCard: View {
    @Environment(Store.self) private var store
    let day: Date

    var body: some View {
        let ml = store.water(on: day)
        let goal = store.waterGoal(on: day)
        let glasses = Int((Double(goal) / 250).rounded())
        let filled = ml / 250
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("Wasser", systemImage: "drop.fill").font(.headline).foregroundStyle(.blue)
                Spacer()
                Text("\((Double(ml) / 1000).formatted(.number.precision(.fractionLength(1...2)))) / \((Double(goal) / 1000).formatted(.number.precision(.fractionLength(1...2)))) l")
                    .font(.subheadline.monospacedDigit().weight(.semibold))
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: min(10, max(1, glasses))), spacing: 6) {
                ForEach(0..<glasses, id: \.self) { i in
                    Image(systemName: i < filled ? "drop.fill" : "drop")
                        .font(.title3)
                        .foregroundStyle(i < filled ? Color.blue : Color.secondary.opacity(0.5))
                }
            }
            GlassEffectContainer(spacing: 8) {
                HStack(spacing: 8) {
                    Button {
                        store.addWater(-250, on: day)
                    } label: {
                        Image(systemName: "minus").frame(width: 36, height: 30)
                    }
                    .buttonStyle(.glass)
                    .disabled(ml == 0)
                    Button {
                        store.addWater(250, on: day)
                    } label: {
                        Label("Glas (250 ml)", systemImage: "plus")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.glassProminent)
                    Button {
                        store.addWater(500, on: day)
                    } label: {
                        Text("0,5 l").frame(width: 44, height: 30)
                    }
                    .buttonStyle(.glass)
                }
            }
            .sensoryFeedback(.increase, trigger: ml)
        }
        .glassCard()
    }
}

// MARK: - 10. Eigene Rezepte, Favoriten, Ausschlüsse

struct RecipePreferencesView: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var newExclusion = ""
    @State private var editing: Recipe?
    @State private var creating = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(store.customRecipes) { r in
                        Button {
                            editing = r
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(r.name).font(.subheadline.weight(.semibold))
                                    Text("\(r.kcal) kcal · \(r.protein) g Eiweiß · \(slotNames(r))")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Image(systemName: "chevron.right").font(.caption).foregroundStyle(.tertiary)
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .swipeActions {
                            Button("Löschen", systemImage: "trash", role: .destructive) { store.deleteCustomRecipe(r.id) }
                        }
                    }
                    Button("Eigenes Rezept anlegen", systemImage: "plus") { creating = true }
                } header: {
                    Text("Meine Rezepte")
                } footer: {
                    Text("Eigene Rezepte kommen wie alle anderen in den Essensplan. Portionen werden auch hier automatisch an dein Kalorienziel angepasst.")
                }
                .listRowBackground(Rectangle().fill(.thinMaterial))

                Section {
                    let favorites = store.allRecipes.filter { store.favoriteRecipes.contains($0.id) }
                    if favorites.isEmpty {
                        Text("Tippe im Rezept auf ♥, um es als Favorit zu markieren.").foregroundStyle(.secondary)
                    }
                    ForEach(favorites) { r in
                        HStack {
                            Text(r.name)
                            Spacer()
                            Button {
                                store.toggleFavorite(r.id)
                            } label: {
                                Image(systemName: "heart.fill").foregroundStyle(.pink)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                } header: {
                    Text("Favoriten")
                } footer: {
                    Text("Favoriten kommen im Essensplan häufiger dran und stehen beim Tauschen oben.")
                }
                .listRowBackground(Rectangle().fill(.thinMaterial))

                Section {
                    ForEach(store.excludedFoods, id: \.self) { word in
                        HStack {
                            Text(word)
                            Spacer()
                            Button {
                                store.excludedFoods.removeAll { $0 == word }
                                store.save()
                            } label: {
                                Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    HStack {
                        TextField("z. B. Lachs, Feta, Pilze", text: $newExclusion)
                            .onSubmit(addExclusion)
                        Button("Hinzufügen", action: addExclusion)
                            .disabled(newExclusion.trimmingCharacters(in: .whitespaces).isEmpty)
                    }
                } header: {
                    Text("Nicht in meinen Plan")
                } footer: {
                    let hidden = (store.recipeBook.recipes + store.customRecipes).filter { store.isExcluded($0) }.count
                    Text("Gerichte mit diesen Zutaten oder Wörtern im Namen werden nicht mehr eingeplant\(hidden > 0 ? " (\(hidden) Gerichte ausgeblendet)" : "").")
                }
                .listRowBackground(Rectangle().fill(.thinMaterial))
            }
            .scrollContentBackground(.hidden)
            .appBackground()
            .navigationTitle("Rezepte & Vorlieben")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Fertig") { dismiss() }
                }
            }
            .sheet(item: $editing) { r in RecipeEditorView(recipe: r) }
            .sheet(isPresented: $creating) { RecipeEditorView(recipe: nil) }
        }
    }

    private func addExclusion() {
        let word = newExclusion.trimmingCharacters(in: .whitespaces)
        guard !word.isEmpty, !store.excludedFoods.contains(where: { $0.lowercased() == word.lowercased() }) else { return }
        store.excludedFoods.append(word)
        store.save()
        newExclusion = ""
    }

    private func slotNames(_ r: Recipe) -> String {
        let names = ["b": "Frühstück", "l": "Mittag", "d": "Abend", "snack": "Snack", "box": "Box"]
        return r.tags.compactMap { names[$0] }.joined(separator: ", ")
    }
}

struct RecipeEditorView: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    let recipe: Recipe?

    @State private var name = ""
    @State private var slots: Set<String> = ["l", "d"]
    @State private var minutes = 20
    @State private var kcal = ""
    @State private var protein = ""
    @State private var carbs = ""
    @State private var fat = ""
    @State private var ingredients = ""
    @State private var steps = ""
    @State private var loaded = false

    private let slotOptions: [(String, String)] = [("b", "Frühstück"), ("l", "Mittag"), ("d", "Abend"), ("snack", "Snack"), ("box", "Box zum Mitnehmen")]

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Name", text: $name)
                    Stepper("\(minutes) Minuten", value: $minutes, in: 1...180, step: 5)
                }
                Section("Passt zu") {
                    ForEach(slotOptions, id: \.0) { option in
                        Toggle(option.1, isOn: Binding(get: { slots.contains(option.0) },
                                                       set: { on in if on { slots.insert(option.0) } else { slots.remove(option.0) } }))
                    }
                }
                Section {
                    numberRow("Kalorien", $kcal, "kcal")
                    numberRow("Eiweiß", $protein, "g")
                    numberRow("Kohlenhydrate", $carbs, "g")
                    numberRow("Fett", $fat, "g")
                } header: {
                    Text("Nährwerte für eine Portion")
                }
                Section {
                    TextField("200 g Hähnchenbrust\n1 Stk. Paprika\n100 g Reis", text: $ingredients, axis: .vertical)
                        .lineLimit(4...12)
                } header: {
                    Text("Zutaten")
                } footer: {
                    Text("Eine Zutat pro Zeile: Menge, Einheit, Name – z. B. „150 g Skyr“ oder „2 Stk. Eier“.")
                }
                Section("Zubereitung") {
                    TextField("Ein Schritt pro Zeile", text: $steps, axis: .vertical)
                        .lineLimit(3...12)
                }
            }
            .navigationTitle(recipe == nil ? "Neues Rezept" : "Rezept bearbeiten")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Abbrechen") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Sichern") { saveRecipe() }
                        .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty || Int(kcal) == nil || slots.isEmpty)
                }
            }
            .onAppear(perform: load)
        }
    }

    private func numberRow(_ title: String, _ value: Binding<String>, _ unit: String) -> some View {
        HStack {
            Text(title)
            Spacer()
            TextField("0", text: value)
                .keyboardType(.numberPad)
                .multilineTextAlignment(.trailing)
                .frame(width: 80)
            Text(unit).foregroundStyle(.secondary).frame(width: 34, alignment: .leading)
        }
    }

    private func load() {
        guard !loaded else { return }
        loaded = true
        guard let r = recipe else { return }
        name = r.name
        slots = Set(r.tags.filter { $0 != "carb" && $0 != "light" })
        minutes = r.minutes
        kcal = "\(r.kcal)"
        protein = "\(r.protein)"
        carbs = "\(r.carbs)"
        fat = "\(r.fat)"
        ingredients = r.ingredients.map { i in
            i.qty > 0 ? "\(Fmt.kg(i.qty)) \(i.unit) \(i.name)".replacingOccurrences(of: "  ", with: " ") : i.name
        }.joined(separator: "\n")
        steps = r.steps.joined(separator: "\n")
    }

    /// „150 g Skyr“ → Menge 150, Einheit g, Name Skyr
    private func parseIngredient(_ line: String) -> Ingredient? {
        let trimmed = line.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return nil }
        let parts = trimmed.split(separator: " ", maxSplits: 2).map(String.init)
        if parts.count >= 3, let q = Fmt.parse(parts[0]) {
            return Ingredient(name: parts[2], qty: q, unit: parts[1], whole: parts[1].hasPrefix("Stk"))
        }
        if parts.count == 2, let q = Fmt.parse(parts[0]) {
            return Ingredient(name: parts[1], qty: q, unit: "Stk.", whole: true)
        }
        return Ingredient(name: trimmed, qty: 0, unit: "", whole: false)
    }

    private func saveRecipe() {
        let c = Int(carbs) ?? 0
        var tags = Array(slots)
        if c >= 30 { tags.append("carb") }
        if slots.contains("snack") || slots.contains("b") { tags.append("light") }
        let r = Recipe(id: recipe?.id ?? "custom_\(UUID().uuidString.prefix(8))",
                       name: name.trimmingCharacters(in: .whitespaces),
                       emoji: recipe?.emoji ?? ["🍽️"],
                       tags: tags,
                       minutes: minutes,
                       devices: recipe?.devices ?? [],
                       kcal: Int(kcal) ?? 0,
                       protein: Int(protein) ?? 0,
                       carbs: c,
                       fat: Int(fat) ?? 0,
                       ingredients: ingredients.split(separator: "\n").compactMap { parseIngredient(String($0)) },
                       steps: steps.split(separator: "\n").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty })
        store.saveCustomRecipe(r)
        dismiss()
    }
}

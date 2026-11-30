import SwiftUI
import MapKit
import UIKit

/// Farben der Pulszonen 1–5
func zoneColor(_ zone: Int) -> Color {
    switch zone {
    case 1: return .gray
    case 2: return .blue
    case 3: return .green
    case 4: return .orange
    case 5: return .red
    default: return .secondary
    }
}

// MARK: - Startkarte (Heute)

struct CardioStartCard: View {
    @Environment(Store.self) private var store
    @State private var setupKind: ActivityKind?
    @State private var showFree = false

    var body: some View {
        let week = store.cardioThisWeek
        let km = week.reduce(0.0) { $0 + $1.km }
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Laufen & freies Training", systemImage: "figure.run").font(.headline)
                Spacer()
                if !week.isEmpty {
                    Text("\(week.count)× · \(km.formatted(.number.precision(.fractionLength(1)))) km")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
            }
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                ForEach(ActivityKind.runTypes) { kind in
                    tile(icon: kind.icon, title: kind.title) { setupKind = kind }
                }
                tile(icon: "plus.circle.fill", title: "Freies Training") { showFree = true }
            }
        }
        .glassCard()
        .sheet(item: $setupKind) { kind in CardioSetupSheet(kind: kind) }
        .sheet(isPresented: $showFree) { FreeTrainingSheet() }
    }

    private func tile(icon: String, title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.headline)
                    .foregroundStyle(Theme.accent)
                    .frame(width: 24)
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .glassEffect(Glass.make(interactive: true), in: .rect(cornerRadius: 16))
    }
}

// MARK: - Freies Training

struct FreeTrainingSheet: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var setupKind: ActivityKind?
    @State private var showEGym = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Wähle, was du machst. Zeit, Puls und Kalorien werden aufgezeichnet und zählen für dein Kalorienziel.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)

                    Text("Krafttraining").font(.title3.bold()).padding(.top, 4)
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                        Button {
                            dismiss()
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) { store.startEmptyWorkout() }
                        } label: {
                            freeTile(icon: "dumbbell.fill", title: "Freies Krafttraining",
                                     subtitle: "Übungen selbst wählen, Gewicht und Wdh. eintragen")
                        }
                        .buttonStyle(.plain)
                        Button {
                            showEGym = true
                        } label: {
                            freeTile(icon: "bolt.circle.fill", title: "E-Gym Zirkel",
                                     subtitle: "\(store.egymMachines.count) Geräte · \(store.egymRounds) \(store.egymRounds == 1 ? "Runde" : "Runden")")
                        }
                        .buttonStyle(.plain)
                    }

                    Text("Ausdauer & Sport").font(.title3.bold()).padding(.top, 8)
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                        ForEach(ActivityKind.freeTypes) { kind in
                            Button {
                                if kind.supportsIndoor || kind.outdoorGPS {
                                    setupKind = kind
                                } else {
                                    store.launchCardio(CardioSetup(kind: kind))
                                    dismiss()
                                }
                            } label: {
                                freeTile(icon: kind.icon, title: kind.title, subtitle: kind.subtitle)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(.horizontal)
                .padding(.bottom, 24)
            }
            .appBackground()
            .navigationTitle("Freies Training")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Abbrechen") { dismiss() }
                }
            }
            .sheet(item: $setupKind) { kind in
                CardioSetupSheet(kind: kind, onStarted: { dismiss() })
            }
            .sheet(isPresented: $showEGym) {
                EGymSetupSheet(onStarted: { dismiss() })
            }
        }
    }

    private func freeTile(icon: String, title: String, subtitle: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Image(systemName: icon).font(.title2).foregroundStyle(Theme.accent)
            Text(title).font(.subheadline.weight(.bold)).lineLimit(1)
            Text(subtitle).font(.caption).foregroundStyle(.secondary).lineLimit(2)
        }
        .padding(14)
        .frame(maxWidth: .infinity, minHeight: 110, alignment: .topLeading)
        .contentShape(Rectangle())
        .glassEffect(Glass.make(interactive: true), in: .rect(cornerRadius: 20))
    }
}

// MARK: - Einrichten vor dem Start

struct CardioSetupSheet: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var ble = HeartRateMonitor.shared
    let kind: ActivityKind
    var onStarted: (() -> Void)? = nil

    @State private var indoor = false
    @State private var zone = 2
    @State private var minutes = 0
    @State private var goalKm = 0.0
    @State private var presetIndex = 4
    @State private var custom = false
    @State private var reps = 6
    @State private var work = 120
    @State private var rest = 90
    @State private var speed = 9.0
    @State private var showPair = false
    @State private var loaded = false

    var body: some View {
        @Bindable var store = store
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    HStack(spacing: 14) {
                        Image(systemName: kind.icon)
                            .font(.title2)
                            .foregroundStyle(.white)
                            .frame(width: 54, height: 54)
                            .glassEffect(Glass.make(tint: Theme.accent), in: .circle)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(kind.title).font(.title2.bold())
                            Text(kind.subtitle).font(.subheadline).foregroundStyle(.secondary)
                        }
                        Spacer()
                    }
                    .padding(.horizontal, 4)

                    if kind.supportsIndoor {
                        section("Wo?") {
                            Picker("Ort", selection: $indoor) {
                                Text("Draußen (GPS)").tag(false)
                                Text(kind.indoorTitle).tag(true)
                            }
                            .pickerStyle(.segmented)
                        }
                    }

                    typeOptions

                    if indoor && kind.supportsIndoor {
                        section("Startgeschwindigkeit", footer: "Unterwegs änderst du sie mit + und −. Daraus berechnet die App Strecke und Tempo – am Ende kannst du die Strecke vom Display übernehmen.") {
                            Stepper(value: $speed, in: 3...30, step: 0.5) {
                                Text("\(speed.formatted(.number.precision(.fractionLength(1)))) km/h")
                                    .font(.title3.bold().monospacedDigit())
                            }
                        }
                    }

                    section("Puls", footer: "Garmin Forerunner: auf der Uhr Menü → Sensoren & Zubehör bzw. Steuerung → „Herzfrequenz übertragen“, dann hier koppeln.") {
                        HStack {
                            Image(systemName: "heart.fill").foregroundStyle(.red)
                            if let name = ble.connectedName {
                                Text(name).font(.subheadline.weight(.semibold))
                                Spacer()
                                Text(ble.liveBpm.map { "\($0) bpm" } ?? "verbindet …")
                                    .font(.subheadline.monospacedDigit())
                                    .foregroundStyle(.secondary)
                            } else {
                                Text("Keine Pulsquelle verbunden").font(.subheadline)
                                Spacer()
                            }
                        }
                        Button(ble.connectedName == nil ? "Uhr oder Brustgurt koppeln" : "Ändern") { showPair = true }
                            .buttonStyle(.glass)
                    }

                    section("Sprach-Coach") {
                        Toggle("Ansagen unterwegs", isOn: $store.voiceCoach)
                            .tint(Theme.accent)
                    }

                    Button {
                        start()
                    } label: {
                        Label("Start", systemImage: "play.fill")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                    }
                    .buttonStyle(.glassProminent)
                }
                .padding(.horizontal)
                .padding(.bottom, 24)
            }
            .appBackground()
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Abbrechen") { dismiss() }
                }
            }
            .sheet(isPresented: $showPair) { HRPairView() }
            .onAppear {
                HeartRateMonitor.shared.start()
                guard !loaded else { return }
                loaded = true
                if kind == .bike { speed = 25 }
                if kind == .walk { speed = 5 }
                if kind == .longRun { goalKm = 10 }
                if kind == .hrZone { minutes = 45 }
            }
            .onChange(of: store.voiceCoach) { store.save() }
        }
    }

    @ViewBuilder
    private var typeOptions: some View {
        switch kind {
        case .hrZone:
            section("Pulszone", footer: "Maximalpuls \(store.maxHeartRate) – änderbar in den Einstellungen. Zone 2 ist ideal für Grundlagenausdauer und Fettverbrennung.") {
                VStack(spacing: 6) {
                    ForEach(1...5, id: \.self) { z in
                        let range = store.zoneRange(z)
                        Button {
                            zone = z
                        } label: {
                            HStack {
                                Circle().fill(zoneColor(z)).frame(width: 10, height: 10)
                                Text("Zone \(z) · \(Store.zoneNames[z - 1])").font(.subheadline.weight(.semibold))
                                Spacer()
                                Text("\(range.lowerBound)–\(range.upperBound)").font(.subheadline.monospacedDigit())
                                Image(systemName: zone == z ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(zone == z ? Theme.accent : Color.secondary)
                            }
                            .padding(.vertical, 6)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            durationSection([20, 30, 45, 60, 0])
        case .freeRun:
            section("Ziel (optional)") {
                Picker("Ziel", selection: $goalKm) {
                    Text("Offen").tag(0.0)
                    ForEach([3.0, 5.0, 8.0, 10.0], id: \.self) { Text("\(Int($0)) km").tag($0) }
                }
                .pickerStyle(.segmented)
            }
        case .longRun:
            section("Strecke", footer: "Long Run: langsam und gleichmäßig in Zone 2–3. Der Coach meldet sich, wenn der Puls zu hoch wird.") {
                Picker("Strecke", selection: $goalKm) {
                    ForEach([8.0, 10.0, 12.0, 15.0, 18.0, 21.1], id: \.self) { km in
                        Text(km == 21.1 ? "21,1" : "\(Int(km))").tag(km)
                    }
                }
                .pickerStyle(.segmented)
                Text("Kilometer").font(.caption).foregroundStyle(.secondary)
            }
        case .intervals:
            section("Programm") {
                VStack(spacing: 6) {
                    ForEach(Array(IntervalProgram.presets.enumerated()), id: \.offset) { i, p in
                        Button {
                            custom = false
                            presetIndex = i
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(p.name).font(.subheadline.weight(.semibold))
                                    Text(p.summary).font(.caption).foregroundStyle(.secondary)
                                }
                                Spacer()
                                Image(systemName: !custom && presetIndex == i ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(!custom && presetIndex == i ? Theme.accent : Color.secondary)
                            }
                            .padding(.vertical, 4)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                    Button {
                        custom = true
                    } label: {
                        HStack {
                            Text("Eigenes Intervall").font(.subheadline.weight(.semibold))
                            Spacer()
                            Image(systemName: custom ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(custom ? Theme.accent : Color.secondary)
                        }
                        .padding(.vertical, 4)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    if custom {
                        Stepper("Wiederholungen: \(reps)", value: $reps, in: 1...20)
                        Stepper("Zügig: \(IntervalProgram.dur(work))", value: $work, in: 15...600, step: 15)
                        Stepper("Locker: \(IntervalProgram.dur(rest))", value: $rest, in: 15...600, step: 15)
                    }
                }
            }
        case .walk:
            durationSection([0, 20, 30, 45, 60])
        default:
            durationSection([0, 30, 45, 60, 90])
        }
    }

    private func durationSection(_ options: [Int]) -> some View {
        section("Dauer") {
            Picker("Dauer", selection: $minutes) {
                ForEach(options, id: \.self) { m in
                    Text(m == 0 ? "Offen" : "\(m) Min").tag(m)
                }
            }
            .pickerStyle(.segmented)
        }
    }

    private func section<Content: View>(_ title: String, footer: String? = nil, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).font(.headline)
            content()
            if let footer {
                Text(footer).font(.caption).foregroundStyle(.secondary)
            }
        }
        .glassCard()
    }

    private func start() {
        var setup = CardioSetup(kind: kind)
        setup.indoor = kind.supportsIndoor && indoor
        setup.zone = zone
        setup.goalMinutes = minutes > 0 ? minutes : nil
        setup.goalKm = goalKm > 0 ? goalKm : nil
        setup.startSpeed = speed
        if kind == .intervals {
            setup.program = custom
                ? IntervalProgram.simple(name: "Eigenes Intervall", repeats: reps, work: work, rest: rest)
                : IntervalProgram.presets[min(presetIndex, IntervalProgram.presets.count - 1)]
        }
        store.launchCardio(setup)
        dismiss()
        onStarted?()
    }
}

// MARK: - Aufzeichnung

struct CardioTrackerView: View {
    @Environment(Store.self) private var store
    let setup: CardioSetup
    @StateObject private var t = CardioTracker()
    @StateObject private var coach: CardioCoach
    @ObservedObject private var ble = HeartRateMonitor.shared
    @State private var hrRange: ClosedRange<Int>?
    @State private var finished = false
    @State private var kmInput = ""
    @State private var confirmQuit = false
    @State private var liveActivity = CardioActivity()

    private let ticker = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    init(setup: CardioSetup, store: Store) {
        self.setup = setup
        let range: ClosedRange<Int>?
        switch setup.kind {
        case .hrZone:
            range = store.zoneRange(setup.zone)
        case .longRun:
            range = store.zoneRange(2).lowerBound...store.zoneRange(3).upperBound
        case .freeRun:
            range = store.zoneRange(2).lowerBound...store.zoneRange(4).upperBound
        default:
            range = nil
        }
        _hrRange = State(initialValue: range)
        _coach = StateObject(wrappedValue: CardioCoach(setup: setup, hrRange: range, voiceOn: store.voiceCoach))
    }

    private var hr: Int? { ble.liveBpm }
    private var timeline: [IntervalProgram.Segment] { setup.program?.timeline ?? [] }

    var body: some View {
        NavigationStack {
            Group {
                if finished { summary } else { live }
            }
            .appBackground()
            .navigationTitle(setup.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if !finished {
                    ToolbarItem(placement: .cancellationAction) {
                        Button {
                            confirmQuit = true
                        } label: {
                            Image(systemName: "xmark")
                        }
                        .accessibilityLabel("Abbrechen")
                    }
                    ToolbarItem(placement: .primaryAction) {
                        Text(locationText)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(t.gps == .denied ? Color.orange : Color.secondary)
                    }
                }
            }
        }
        .onAppear(perform: begin)
        .onDisappear {
            t.finish()
            liveActivity.end()
            coach.stop()
            UIApplication.shared.isIdleTimerDisabled = false
        }
        .onReceive(ticker) { _ in tick() }
        .confirmationDialog("Training beenden?", isPresented: $confirmQuit, titleVisibility: .visible) {
            Button("Beenden und speichern") { finish() }
            Button("Verwerfen", role: .destructive) { close() }
            Button("Weiter", role: .cancel) {}
        }
    }

    private var locationText: String {
        if setup.indoor && setup.kind.supportsIndoor { return setup.kind.indoorTitle }
        guard setup.usesGPS else { return "Stoppuhr" }
        switch t.gps {
        case .ok: return "GPS aktiv"
        case .searching, .off: return "GPS sucht …"
        case .denied: return "GPS aus"
        }
    }

    // MARK: Live

    private var live: some View {
        ScrollView {
            VStack(spacing: 14) {
                if setup.kind == .intervals { intervalPanel }

                VStack(spacing: 2) {
                    Text(CardioFmt.clock(t.elapsed))
                        .font(.system(size: setup.kind == .intervals ? 48 : 76, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .contentTransition(.numericText())
                    Text(t.running ? "läuft" : "pausiert").font(.subheadline).foregroundStyle(.secondary)
                }
                .padding(.top, 4)

                HStack(spacing: 10) {
                    if setup.tracksDistance {
                        StatTile(value: CardioFmt.km(t.km), label: "km", icon: "point.topleft.down.to.point.bottomright.curvepath")
                        if setup.kind == .bike {
                            StatTile(value: t.speedKmh.map { $0.formatted(.number.precision(.fractionLength(1))) } ?? "–",
                                     label: "km/h", icon: "speedometer", tint: .blue)
                        } else {
                            StatTile(value: (t.rollingPace ?? t.paceMinPerKm).map { CardioFmt.pace($0) } ?? "–",
                                     label: "min/km", icon: "speedometer", tint: .blue)
                        }
                    } else {
                        StatTile(value: "\(liveKcal)", label: "kcal", icon: "flame.fill")
                    }
                    hrTile
                }

                if hr != nil || hrRange != nil { zoneBar }

                if setup.indoor && setup.kind.supportsIndoor { speedControl }

                coachCard

                if let goal = setup.goalKm {
                    VStack(spacing: 4) {
                        ProgressView(value: min(t.km, goal), total: max(goal, 0.1)).tint(Theme.accent)
                        Text("Ziel \(goal.formatted(.number.precision(.fractionLength(0...1)))) km · \(liveKcal) kcal")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    .glassCard(padding: 12, radius: 20)
                } else if let minutes = setup.goalMinutes {
                    VStack(spacing: 4) {
                        ProgressView(value: min(t.elapsed, Double(minutes * 60)), total: Double(minutes * 60)).tint(Theme.accent)
                        Text("Ziel \(minutes) Min · \(liveKcal) kcal").font(.caption).foregroundStyle(.secondary)
                    }
                    .glassCard(padding: 12, radius: 20)
                }

                if setup.usesGPS && t.gps == .denied {
                    Text("Ortung ist aus. Erlaube sie unter Einstellungen → GymPlan → Standort, oder trage die Strecke am Ende selbst ein.")
                        .font(.footnote)
                        .foregroundStyle(.orange)
                        .multilineTextAlignment(.center)
                }

                GlassEffectContainer(spacing: 10) {
                    HStack(spacing: 10) {
                        Button {
                            if t.running { t.pause() } else { t.resume() }
                        } label: {
                            Label(t.running ? "Pause" : "Weiter", systemImage: t.running ? "pause.fill" : "play.fill")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 6)
                        }
                        .buttonStyle(.glass)
                        Button {
                            finish()
                        } label: {
                            Label("Beenden", systemImage: "flag.checkered")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 6)
                        }
                        .buttonStyle(.glassProminent)
                    }
                }
                .sensoryFeedback(.impact(weight: .medium), trigger: t.running)
            }
            .padding(.horizontal)
            .padding(.bottom, 24)
        }
    }

    private var hrTile: some View {
        let z = hr.map { store.zone(for: $0) } ?? 0
        return VStack(alignment: .leading, spacing: 6) {
            Image(systemName: "heart.fill").font(.headline).foregroundStyle(.red)
            Text(hr.map { "\($0)" } ?? "–")
                .font(.title2.bold())
                .monospacedDigit()
                .foregroundStyle(hr == nil ? Color.primary : zoneColor(z))
            Text(hr == nil ? (ble.connectedName == nil ? "kein Puls" : "verbindet …") : (z > 0 ? "Zone \(z)" : "Puls"))
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .glassCard(padding: 14, radius: 22)
    }

    private var zoneBar: some View {
        let current = hr.map { store.zone(for: $0) } ?? 0
        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 4) {
                ForEach(1...5, id: \.self) { z in
                    RoundedRectangle(cornerRadius: 4)
                        .fill(zoneColor(z).opacity(current == z ? 1 : 0.3))
                        .frame(height: current == z ? 14 : 8)
                        .animation(.spring, value: current)
                }
            }
            if let range = hrRange {
                Text("Zielbereich: Puls \(range.lowerBound)–\(range.upperBound)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else if hr == nil {
                Text("Für Pulszonen eine Uhr oder einen Brustgurt koppeln.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .glassCard(padding: 14, radius: 20)
    }

    private var speedControl: some View {
        VStack(spacing: 10) {
            HStack {
                Button {
                    t.indoorSpeed = max(1, t.indoorSpeed - 0.5)
                } label: {
                    Image(systemName: "minus").font(.title2.bold()).frame(width: 54, height: 54)
                }
                .buttonStyle(.glass)
                .buttonBorderShape(.circle)
                Spacer()
                VStack(spacing: 2) {
                    Text("\(t.indoorSpeed.formatted(.number.precision(.fractionLength(1)))) km/h")
                        .font(.title.bold().monospacedDigit())
                    if setup.kind != .bike {
                        Text("\(CardioFmt.pace(60 / max(1, t.indoorSpeed))) min/km")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer()
                Button {
                    t.indoorSpeed = min(40, t.indoorSpeed + 0.5)
                } label: {
                    Image(systemName: "plus").font(.title2.bold()).frame(width: 54, height: 54)
                }
                .buttonStyle(.glass)
                .buttonBorderShape(.circle)
            }
            Text("Stell hier die Geschwindigkeit vom \(setup.kind.indoorTitle) ein.")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .glassCard(padding: 14, radius: 24)
        .sensoryFeedback(.selection, trigger: t.indoorSpeed)
    }

    private var coachCard: some View {
        HStack(alignment: .top, spacing: 12) {
            Button {
                coach.voiceOn.toggle()
                store.voiceCoach = coach.voiceOn
                store.save()
            } label: {
                Image(systemName: coach.voiceOn ? "speaker.wave.2.fill" : "speaker.slash.fill")
                    .font(.headline)
                    .frame(width: 40, height: 40)
            }
            .buttonStyle(.glass)
            .buttonBorderShape(.circle)
            .accessibilityLabel(coach.voiceOn ? "Ansagen aus" : "Ansagen an")
            VStack(alignment: .leading, spacing: 3) {
                Text("COACH").font(.caption2.weight(.heavy)).foregroundStyle(Theme.accent)
                Text(coach.message).font(.subheadline)
            }
            Spacer(minLength: 0)
        }
        .glassCard(padding: 12, radius: 22)
    }

    @ViewBuilder
    private var intervalPanel: some View {
        let second = Int(t.elapsed)
        if let i = coach.segment(at: second) {
            let sg = timeline[i]
            let left = sg.start + sg.seconds - second
            let color: Color = sg.hard ? .orange : .cyan
            VStack(spacing: 8) {
                HStack {
                    Text(sg.round.map { "Runde \($0) / \(setup.program?.repeats ?? 1)" } ?? (i == 0 ? "Start" : "Ende"))
                        .font(.caption.weight(.heavy))
                        .foregroundStyle(color)
                    Spacer()
                    Text("Abschnitt \(i + 1) / \(timeline.count)").font(.caption).foregroundStyle(.secondary)
                }
                Text(sg.name.uppercased())
                    .font(.system(size: 36, weight: .heavy))
                    .foregroundStyle(color)
                Text(IntervalProgram.clock(left))
                    .font(.system(size: 64, weight: .bold, design: .rounded))
                    .monospacedDigit()
                ProgressView(value: Double(sg.seconds - left), total: Double(max(sg.seconds, 1))).tint(color)
                if i + 1 < timeline.count {
                    Text("Danach: \(timeline[i + 1].name) · \(IntervalProgram.dur(timeline[i + 1].seconds))")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .glassCard(padding: 16, radius: 26, tint: color.opacity(0.18))
        } else {
            Label("Intervalle geschafft – locker auslaufen oder beenden.", systemImage: "checkmark.seal.fill")
                .font(.headline)
                .foregroundStyle(.green)
                .glassCard()
        }
    }

    // MARK: Ablauf

    private var liveKcal: Int {
        store.cardioKcal(kind: setup.kind, seconds: t.elapsed, km: setup.tracksDistance ? t.km : 0, avgHR: t.avgHR)
    }

    private func begin() {
        guard !finished else { return }
        t.useGPS = setup.usesGPS
        t.indoor = setup.indoor && setup.kind.supportsIndoor
        t.indoorSpeed = setup.startSpeed
        t.maxSpeed = setup.kind.maxSpeed
        t.begin()
        HeartRateMonitor.shared.start()
        UIApplication.shared.isIdleTimerDisabled = true
        liveActivity.start(title: setup.title, icon: setup.kind.icon, showsDistance: setup.tracksDistance, state: activityState())
        coach.begin()
    }

    private func tick() {
        guard !finished else { return }
        t.recordSecond(hr: hr, zone: hr.map { store.zone(for: $0) })
        if t.running {
            coach.update(elapsed: t.elapsed, km: setup.tracksDistance ? t.km : 0, pace: t.rollingPace, hr: hr)
        }
        liveActivity.update(activityState())
    }

    private func activityState() -> CardioActivityAttributes.ContentState {
        let second = Int(t.elapsed)
        var phase = setup.kind.title
        var hard = false
        var end: Date?
        var next: String?
        if setup.kind == .intervals {
            if let i = coach.segment(at: second) {
                let sg = timeline[i]
                phase = sg.name
                hard = sg.hard
                end = Date().addingTimeInterval(Double(sg.start + sg.seconds - second))
                if i + 1 < timeline.count {
                    next = "\(timeline[i + 1].name) · \(IntervalProgram.dur(timeline[i + 1].seconds))"
                }
            } else {
                phase = "Geschafft"
            }
        } else if setup.kind == .hrZone {
            phase = "Zone \(setup.zone)"
        }
        var pace = ""
        if setup.tracksDistance {
            if setup.kind == .bike {
                if let v = t.speedKmh { pace = "\(v.formatted(.number.precision(.fractionLength(1)))) km/h" }
            } else if let p = t.rollingPace ?? t.paceMinPerKm {
                pace = CardioFmt.pace(p) + " /km"
            }
        }
        return CardioActivityAttributes.ContentState(
            phase: phase, hard: hard, phaseEnd: t.running ? end : nil,
            startedAt: Date().addingTimeInterval(-t.elapsed),
            pausedElapsed: t.running ? nil : t.elapsed,
            km: setup.tracksDistance ? t.km : 0, pace: pace, hr: hr, next: next)
    }

    private func finish() {
        liveActivity.end()
        if setup.tracksDistance {
            coach.say("Geschafft. \(CardioCoach.spokenKm(t.km)) Kilometer in \(CardioCoach.spokenTime(t.elapsed)). Stark!")
        } else {
            coach.say("Training beendet. \(CardioCoach.spokenTime(t.elapsed)). Stark!")
        }
        t.finish()
        kmInput = t.km.formatted(.number.precision(.fractionLength(2)))
        finished = true
    }

    private func close() {
        t.finish()
        liveActivity.end()
        store.cardioLaunch = nil
    }

    // MARK: Zusammenfassung

    private var summary: some View {
        let km = setup.tracksDistance ? (Fmt.parse(kmInput) ?? t.km) : 0
        let kcal = store.cardioKcal(kind: setup.kind, seconds: t.elapsed, km: km, avgHR: t.avgHR)
        return ScrollView {
            VStack(spacing: 14) {
                Image(systemName: "checkmark.seal.fill")
                    .font(.system(size: 56))
                    .foregroundStyle(Theme.accent)
                    .padding(.top, 10)
                Text("Stark gemacht!").font(.largeTitle.bold())

                if t.route.count > 1 {
                    RouteMap(coordinates: t.route)
                        .frame(height: 220)
                        .clipShape(.rect(cornerRadius: 24))
                }

                HStack(spacing: 10) {
                    StatTile(value: CardioFmt.clock(t.elapsed), label: "Zeit", icon: "stopwatch")
                    if setup.tracksDistance {
                        StatTile(value: CardioFmt.km(km), label: "km", icon: "point.topleft.down.to.point.bottomright.curvepath", tint: .blue)
                    }
                    StatTile(value: "\(kcal)", label: "kcal", icon: "flame.fill", tint: .orange)
                }

                if setup.tracksDistance {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(setup.indoor ? "Strecke laut Display (optional anpassen)" : "Strecke in km (anpassen, falls das GPS gefehlt hat)")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                        TextField("km", text: $kmInput)
                            .keyboardType(.decimalPad)
                            .font(.title3.bold().monospacedDigit())
                            .padding(12)
                            .background(Color.primary.opacity(0.06), in: .rect(cornerRadius: 12))
                        if km > 0.2, setup.kind != .bike {
                            Text("Ø Tempo \(CardioFmt.pace(t.elapsed / 60 / km)) min/km")
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                    }
                    .glassCard()
                }

                if let avg = t.avgHR {
                    HStack(spacing: 10) {
                        StatTile(value: "\(avg)", label: "Ø Puls", icon: "heart.fill", tint: .red)
                        StatTile(value: "\(t.hrMax)", label: "Max. Puls", icon: "heart.circle.fill", tint: .pink)
                    }
                    ZoneDistribution(zoneSeconds: t.zoneSeconds)
                }

                if !t.splits.isEmpty {
                    SplitsList(splits: t.splits)
                }

                Button {
                    save(km: km, kcal: kcal)
                } label: {
                    Text("Speichern")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                }
                .buttonStyle(.glassProminent)

                Button("Verwerfen", role: .destructive) { close() }
                    .padding(.bottom, 20)
            }
            .padding(.horizontal)
        }
    }

    private func save(km: Double, kcal: Int) {
        let log = CardioLog(date: t.start, kind: setup.kind, indoor: setup.indoor && setup.kind.supportsIndoor,
                            title: setup.title, seconds: t.elapsed, km: km, kcal: kcal,
                            avgHR: t.avgHR, maxHR: t.hrMax > 0 ? t.hrMax : nil,
                            zoneSeconds: t.zoneSeconds, splits: t.splits,
                            route: t.route.map { Coord(lat: $0.latitude, lon: $0.longitude) })
        store.saveCardio(log)
        store.cardioLaunch = nil
    }
}

// MARK: - Bausteine

struct RouteMap: View {
    let coordinates: [CLLocationCoordinate2D]

    var body: some View {
        Map {
            MapPolyline(coordinates: coordinates)
                .stroke(Theme.accent, lineWidth: 5)
        }
        .mapStyle(.standard(elevation: .flat, pointsOfInterest: .excludingAll))
    }
}

struct ZoneDistribution: View {
    let zoneSeconds: [Int]

    var body: some View {
        let total = max(1, zoneSeconds.reduce(0, +))
        VStack(alignment: .leading, spacing: 8) {
            Text("Zeit in den Pulszonen").font(.headline)
            ForEach(0..<min(5, zoneSeconds.count), id: \.self) { i in
                HStack(spacing: 8) {
                    Text("Z\(i + 1)").font(.caption.bold()).frame(width: 26, alignment: .leading)
                    GeometryReader { geo in
                        RoundedRectangle(cornerRadius: 4)
                            .fill(zoneColor(i + 1).gradient)
                            .frame(width: max(4, geo.size.width * Double(zoneSeconds[i]) / Double(total)))
                    }
                    .frame(height: 12)
                    Text("\(zoneSeconds[i] / 60) Min")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                        .frame(width: 52, alignment: .trailing)
                }
            }
        }
        .glassCard()
    }
}

struct SplitsList: View {
    let splits: [Double]

    var body: some View {
        let best = splits.min() ?? 0
        VStack(alignment: .leading, spacing: 6) {
            Text("Kilometer-Zeiten").font(.headline)
            ForEach(Array(splits.enumerated()), id: \.offset) { i, s in
                HStack {
                    Text("Km \(i + 1)").font(.subheadline)
                    Spacer()
                    Text(CardioFmt.clock(s))
                        .font(.subheadline.monospacedDigit().weight(s == best ? .bold : .regular))
                        .foregroundStyle(s == best ? Theme.accent : Color.primary)
                }
            }
        }
        .glassCard()
    }
}

// MARK: - Puls koppeln

struct HRPairView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var ble = HeartRateMonitor.shared

    init() {}

    var body: some View {
        NavigationStack {
            List {
                Section {
                    if let name = ble.connectedName {
                        HStack {
                            Label(name, systemImage: "checkmark.circle.fill").foregroundStyle(.green)
                            Spacer()
                            Text(ble.liveBpm.map { "\($0) bpm" } ?? "…").monospacedDigit()
                        }
                        Button("Trennen", role: .destructive) { ble.disconnect() }
                    } else {
                        Text("Nicht verbunden").foregroundStyle(.secondary)
                    }
                } header: {
                    Text("Verbunden")
                }
                .listRowBackground(Rectangle().fill(.thinMaterial))

                Section {
                    if ble.bluetoothOff {
                        Text("Bluetooth ist aus. Schalte es im Kontrollzentrum ein.").foregroundStyle(.orange)
                    }
                    ForEach(ble.found) { d in
                        Button {
                            ble.connect(d.id)
                        } label: {
                            Label(d.name, systemImage: "heart.fill")
                        }
                    }
                    if ble.scanning {
                        HStack(spacing: 8) {
                            ProgressView()
                            Text("Suche …").foregroundStyle(.secondary)
                        }
                    } else {
                        Button("Suchen", systemImage: "antenna.radiowaves.left.and.right") { ble.scan() }
                    }
                } header: {
                    Text("Geräte in der Nähe")
                } footer: {
                    Text("Garmin Forerunner: Auf der Uhr die Steuerung öffnen (Licht-Taste lang drücken) oder Menü → Sensoren & Zubehör → „Herzfrequenz übertragen“ starten. Danach erscheint die Uhr hier. Andere Brustgurte funktionieren genauso. Gekoppelte Geräte verbinden sich beim nächsten Training automatisch.")
                }
                .listRowBackground(Rectangle().fill(.thinMaterial))
            }
            .scrollContentBackground(.hidden)
            .appBackground()
            .navigationTitle("Puls koppeln")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Fertig") { dismiss() }
                }
            }
            .onAppear { ble.scan() }
            .onDisappear { ble.stopScan() }
        }
        .presentationDetents([.medium, .large])
    }
}

// MARK: - Verlauf (Fortschritt)

struct CardioHistoryCard: View {
    @Environment(Store.self) private var store
    @State private var open: CardioLog?

    var body: some View {
        let week = store.cardioThisWeek
        let km = week.reduce(0.0) { $0 + $1.km }
        let minutes = Int(week.reduce(0.0) { $0 + $1.seconds } / 60)
        VStack(alignment: .leading, spacing: 12) {
            Label("Laufen & Ausdauer", systemImage: "figure.run").font(.headline)
            HStack(spacing: 12) {
                StatTile(value: "\(week.count)", label: "Diese Woche", icon: "calendar", tint: .teal)
                StatTile(value: km.formatted(.number.precision(.fractionLength(1))), label: "km", icon: "point.topleft.down.to.point.bottomright.curvepath", tint: .blue)
                StatTile(value: "\(minutes)", label: "Minuten", icon: "stopwatch", tint: .orange)
            }
            ForEach(store.cardioLogs.prefix(8)) { log in
                Button {
                    open = log
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: log.kind.icon)
                            .font(.headline)
                            .foregroundStyle(Theme.accent)
                            .frame(width: 40, height: 40)
                            .glassEffect(.regular, in: .circle)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(log.title).font(.subheadline.weight(.semibold)).lineLimit(1)
                            Text(detail(log)).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                        }
                        Spacer()
                        Text(log.date.formatted(.dateTime.weekday(.abbreviated).day().month()))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .glassCard()
        .sheet(item: $open) { log in CardioDetailView(log: log) }
    }

    private func detail(_ log: CardioLog) -> String {
        var parts = [CardioFmt.clock(log.seconds)]
        if log.km > 0.05 { parts.append("\(CardioFmt.km(log.km)) km") }
        if let p = log.pace { parts.append("\(CardioFmt.pace(p)) /km") }
        if let hr = log.avgHR { parts.append("♥ \(hr)") }
        return parts.joined(separator: " · ")
    }
}

struct CardioDetailView: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    let log: CardioLog
    @State private var confirmDelete = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    if log.route.count > 1 {
                        RouteMap(coordinates: log.route.map { CLLocationCoordinate2D(latitude: $0.lat, longitude: $0.lon) })
                            .frame(height: 240)
                            .clipShape(.rect(cornerRadius: 24))
                    }
                    HStack(spacing: 10) {
                        StatTile(value: CardioFmt.clock(log.seconds), label: "Zeit", icon: "stopwatch")
                        if log.km > 0.05 {
                            StatTile(value: CardioFmt.km(log.km), label: "km", icon: "point.topleft.down.to.point.bottomright.curvepath", tint: .blue)
                        }
                        StatTile(value: "\(log.kcal)", label: "kcal", icon: "flame.fill", tint: .orange)
                    }
                    if log.pace != nil || log.speed != nil {
                        HStack(spacing: 10) {
                            if let p = log.pace {
                                StatTile(value: CardioFmt.pace(p), label: "min/km", icon: "speedometer", tint: .blue)
                            }
                            if let v = log.speed {
                                StatTile(value: v.formatted(.number.precision(.fractionLength(1))), label: "km/h", icon: "gauge.with.dots.needle.67percent", tint: .teal)
                            }
                        }
                    }
                    if let avg = log.avgHR {
                        HStack(spacing: 10) {
                            StatTile(value: "\(avg)", label: "Ø Puls", icon: "heart.fill", tint: .red)
                            StatTile(value: log.maxHR.map { "\($0)" } ?? "–", label: "Max. Puls", icon: "heart.circle.fill", tint: .pink)
                        }
                        ZoneDistribution(zoneSeconds: log.zoneSeconds)
                    }
                    if !log.splits.isEmpty {
                        SplitsList(splits: log.splits)
                    }
                    Text("\(log.date.formatted(date: .complete, time: .shortened))\(log.indoor ? " · \(log.kind.indoorTitle)" : "")")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal)
                .padding(.bottom, 24)
            }
            .appBackground()
            .navigationTitle(log.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Fertig") { dismiss() }
                }
                ToolbarItem(placement: .destructiveAction) {
                    Button("Löschen", systemImage: "trash", role: .destructive) { confirmDelete = true }
                }
                ToolbarItem(placement: .primaryAction) {
                    ShareImageButton(card: .cardio(log), compact: true)
                }
            }
            .confirmationDialog("Eintrag löschen?", isPresented: $confirmDelete, titleVisibility: .visible) {
                Button("Löschen", role: .destructive) {
                    store.deleteCardio(log.id)
                    dismiss()
                }
            }
        }
    }
}

// MARK: - E-Gym Zirkel

struct EGymSetupSheet: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    var onStarted: (() -> Void)? = nil
    @State private var selected: Set<String> = []
    @State private var rounds = 1
    @State private var loaded = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 14) {
                        Image(systemName: "bolt.circle.fill")
                            .font(.title2)
                            .foregroundStyle(.white)
                            .frame(width: 54, height: 54)
                            .glassEffect(Glass.make(tint: Theme.accent), in: .circle)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("E-Gym Zirkel").font(.title2.bold())
                            Text("Smarte Geräte – Sitz und Gewicht stellen sich nach dem Einloggen automatisch ein.")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    }

                    VStack(alignment: .leading, spacing: 10) {
                        Text("Runden").font(.headline)
                        Picker("Runden", selection: $rounds) {
                            Text("1 Runde").tag(1)
                            Text("2 Runden").tag(2)
                            Text("3 Runden").tag(3)
                        }
                        .pickerStyle(.segmented)
                        Text("Je Runde ein Satz an jedem Gerät, dazwischen 45 Sekunden zum Wechseln. Danach die nächste Runde.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .glassCard()

                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text("Geräte").font(.headline)
                            Spacer()
                            Button(selected.count == ExerciseLibrary.egymOrder.count ? "Keine" : "Alle") {
                                if selected.count == ExerciseLibrary.egymOrder.count {
                                    selected = []
                                } else {
                                    selected = Set(ExerciseLibrary.egymOrder)
                                }
                            }
                            .font(.subheadline)
                        }
                        ForEach(Array(ExerciseLibrary.egymOrder.enumerated()), id: \.element) { index, id in
                            let on = selected.contains(id)
                            Button {
                                if on { selected.remove(id) } else { selected.insert(id) }
                            } label: {
                                HStack(spacing: 12) {
                                    ExerciseThumb(exerciseID: id, size: 46)
                                        .opacity(on ? 1 : 0.4)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("\(index + 1). \(ExerciseLibrary.name(id).replacingOccurrences(of: "E-Gym ", with: ""))")
                                            .font(.subheadline.weight(.semibold))
                                        Text(store.lastText(for: id) ?? "Noch kein Eintrag")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                            .lineLimit(1)
                                    }
                                    Spacer()
                                    Image(systemName: on ? "checkmark.circle.fill" : "circle")
                                        .font(.title3)
                                        .foregroundStyle(on ? Theme.accent : Color.secondary)
                                }
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .glassCard()

                    Button {
                        start()
                    } label: {
                        Label("Zirkel starten", systemImage: "play.fill")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                    }
                    .buttonStyle(.glassProminent)
                    .disabled(selected.isEmpty)

                    Text("Trag nach jedem Satz das Gewicht vom Display und deine Wiederholungen ein. Die App schlägt beim nächsten Mal mehr Gewicht vor, sobald du überall die obere Wiederholungszahl schaffst, und zeigt deinen Fortschritt je Gerät.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal)
                .padding(.bottom, 24)
            }
            .appBackground()
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Abbrechen") { dismiss() }
                }
            }
            .onAppear {
                guard !loaded else { return }
                loaded = true
                selected = Set(store.egymMachines)
                rounds = store.egymRounds
            }
        }
    }

    private func start() {
        let machines = ExerciseLibrary.egymOrder.filter { selected.contains($0) }
        let r = rounds
        dismiss()
        onStarted?()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) {
            store.startEGym(machines: machines, rounds: r)
        }
    }
}

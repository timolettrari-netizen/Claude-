import ActivityKit
import SwiftUI
import WidgetKit

@main
struct GymPlanWidgetBundle: WidgetBundle {
    var body: some Widget {
        GymPlanHomeWidget()
        WorkoutLiveActivity()
    }
}

private let accent = Color(red: 1.0, green: 0.42, blue: 0.16)

// MARK: - Home-Bildschirm

struct SnapshotEntry: TimelineEntry {
    let date: Date
    let snapshot: WidgetSnapshot?
}

struct SnapshotProvider: TimelineProvider {
    func placeholder(in context: Context) -> SnapshotEntry {
        SnapshotEntry(date: .now, snapshot: .preview)
    }

    func getSnapshot(in context: Context, completion: @escaping (SnapshotEntry) -> Void) {
        completion(SnapshotEntry(date: .now, snapshot: context.isPreview ? .preview : WidgetSnapshot.load()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<SnapshotEntry>) -> Void) {
        let entry = SnapshotEntry(date: .now, snapshot: WidgetSnapshot.load())
        // Kurz nach Mitternacht neu laden, damit die Essenswerte des neuen Tages bei 0 starten
        let midnight = Calendar.current.startOfDay(for: Date.now.addingTimeInterval(86400)).addingTimeInterval(60)
        completion(Timeline(entries: [entry], policy: .after(midnight)))
    }
}

struct GymPlanHomeWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "GymPlanHome", provider: SnapshotProvider()) { entry in
            HomeWidgetView(entry: entry)
                .containerBackground(for: .widget) {
                    LinearGradient(colors: [Color(red: 0.25, green: 0.08, blue: 0.22), Color(red: 0.08, green: 0.06, blue: 0.18)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing)
                }
        }
        .configurationDisplayName("GymPlan")
        .description("Nächstes Training, Kalorien heute und Gewicht.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular, .accessoryCircular])
    }
}

private struct HomeWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: SnapshotEntry

    var body: some View {
        if let s = entry.snapshot {
            switch family {
            case .systemMedium: medium(s)
            case .accessoryRectangular: rectangular(s)
            case .accessoryCircular: circular(s)
            default: small(s)
            }
        } else {
            VStack(alignment: .leading, spacing: 4) {
                Image(systemName: "dumbbell.fill").foregroundStyle(accent)
                Text("Öffne GymPlan, damit hier deine Daten erscheinen.")
                    .font(.caption)
                    .foregroundStyle(.white)
            }
        }
    }

    // Werte des heutigen Tages – vom Vortag gespeicherte Zahlen zählen nicht
    private func eaten(_ s: WidgetSnapshot) -> Int {
        s.day == WidgetSnapshot.todayKey() ? s.kcalEaten : 0
    }

    private func progress(_ s: WidgetSnapshot) -> Double {
        min(1, Double(eaten(s)) / Double(max(1, s.kcalTarget)))
    }

    private func trainingTitle(_ s: WidgetSnapshot) -> String {
        if let active = s.activeWorkout { return "Läuft: \(active)" }
        return s.nextName ?? "Kein Plan"
    }

    private func trainingSubtitle(_ s: WidgetSnapshot) -> String {
        if s.activeWorkout != nil { return "Training fortsetzen" }
        guard let date = s.nextDate else { return "Plan in der App erstellen" }
        let day = Calendar.current.isDateInToday(date) ? "Heute" : date.formatted(.dateTime.weekday(.wide))
        return "\(day) · \(s.nextExercises) Übungen · \(s.nextMinutes) Min"
    }

    private func small(_ s: WidgetSnapshot) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Label("TRAINING", systemImage: "dumbbell.fill")
                .font(.caption2.weight(.bold))
                .foregroundStyle(accent)
            Text(trainingTitle(s))
                .font(.headline)
                .foregroundStyle(.white)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
            Text(trainingSubtitle(s))
                .font(.caption2)
                .foregroundStyle(.white.opacity(0.7))
                .lineLimit(2)
            Spacer(minLength: 0)
            HStack(spacing: 6) {
                ring(s).frame(width: 26, height: 26)
                VStack(alignment: .leading, spacing: 0) {
                    Text("\(eaten(s)) kcal").font(.caption.weight(.semibold)).foregroundStyle(.white)
                    Text("von \(s.kcalTarget)").font(.caption2).foregroundStyle(.white.opacity(0.6))
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func medium(_ s: WidgetSnapshot) -> some View {
        HStack(spacing: 14) {
            small(s)
            VStack(alignment: .leading, spacing: 8) {
                Label("WOCHE", systemImage: "calendar")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(accent)
                Text("\(s.weekDone) / \(s.weekPlanned) Trainings")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                Label("GEWICHT", systemImage: "scalemass.fill")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(accent)
                if let kg = s.weight {
                    Text("\(kg.formatted(.number.precision(.fractionLength(1)))) kg")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white)
                    if let goal = s.goalKg {
                        Text("Ziel \(goal.formatted(.number.precision(.fractionLength(0...1)))) kg")
                            .font(.caption2)
                            .foregroundStyle(.white.opacity(0.7))
                    }
                    if let trend = s.weightTrend {
                        Text("\(trend >= 0 ? "−" : "+")\(abs(trend).formatted(.number.precision(.fractionLength(1)))) kg/Woche")
                            .font(.caption2)
                            .foregroundStyle(.white.opacity(0.7))
                    }
                } else {
                    Text("Noch kein Eintrag").font(.caption).foregroundStyle(.white.opacity(0.7))
                }
                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func rectangular(_ s: WidgetSnapshot) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Label(trainingTitle(s), systemImage: "dumbbell.fill")
                .font(.headline)
                .lineLimit(1)
            Text(trainingSubtitle(s)).font(.caption).lineLimit(1)
            Text("\(eaten(s)) / \(s.kcalTarget) kcal").font(.caption).lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func circular(_ s: WidgetSnapshot) -> some View {
        Gauge(value: progress(s)) {
            Image(systemName: "fork.knife")
        } currentValueLabel: {
            Text("\(max(0, s.kcalTarget - eaten(s)))")
                .font(.caption2)
                .minimumScaleFactor(0.5)
        }
        .gaugeStyle(.accessoryCircular)
    }

    private func ring(_ s: WidgetSnapshot) -> some View {
        ZStack {
            Circle().stroke(Color.white.opacity(0.15), lineWidth: 4)
            Circle()
                .trim(from: 0, to: progress(s))
                .stroke(accent, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                .rotationEffect(.degrees(-90))
        }
    }
}

// MARK: - Live-Aktivität

struct WorkoutLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: WorkoutActivityAttributes.self) { context in
            LockScreenView(attributes: context.attributes, state: context.state)
                .activityBackgroundTint(Color.black.opacity(0.78))
                .activitySystemActionForegroundColor(accent)
        } dynamicIsland: { context in
            let st = context.state
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(isResting(st) ? "PAUSE" : st.setText.uppercased())
                            .font(.system(size: 18, weight: .heavy))
                            .foregroundStyle(accent)
                            .lineLimit(1)
                            .minimumScaleFactor(0.6)
                        Text(st.exercise)
                            .font(.caption2)
                            .foregroundStyle(.white.opacity(0.7))
                            .lineLimit(1)
                    }
                }
                DynamicIslandExpandedRegion(.trailing) {
                    MainTimer(attributes: context.attributes, state: st)
                        .font(.system(size: 26, weight: .heavy).monospacedDigit())
                        .multilineTextAlignment(.trailing)
                        .frame(maxWidth: 100, alignment: .trailing)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    HStack {
                        Text(st.target.isEmpty ? " " : "Nächster Satz: \(st.target)")
                            .font(.subheadline.weight(.semibold))
                        Spacer()
                        Text("\(st.done)/\(st.total)")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.white.opacity(0.7))
                    }
                }
            } compactLeading: {
                Image(systemName: isResting(st) ? "timer" : "dumbbell.fill")
                    .foregroundStyle(accent)
            } compactTrailing: {
                MainTimer(attributes: context.attributes, state: st)
                    .font(.caption.weight(.bold).monospacedDigit())
                    .foregroundStyle(accent)
                    .multilineTextAlignment(.trailing)
                    .frame(maxWidth: 48)
            } minimal: {
                Image(systemName: isResting(st) ? "timer" : "dumbbell.fill")
                    .foregroundStyle(accent)
            }
            .keylineTint(accent)
        }
    }
}

private func isResting(_ st: WorkoutActivityAttributes.ContentState) -> Bool {
    guard let start = st.restStart, let end = st.restEnd else { return false }
    return end > start && end > Date.now
}

/// Pausen-Countdown, sonst die laufende Trainingszeit
private struct MainTimer: View {
    let attributes: WorkoutActivityAttributes
    let state: WorkoutActivityAttributes.ContentState

    var body: some View {
        if let start = state.restStart, let end = state.restEnd, end > start, end > Date.now {
            Text(timerInterval: start...end, countsDown: true)
        } else {
            Text(attributes.startedAt, style: .timer)
        }
    }
}

private struct LockScreenView: View {
    let attributes: WorkoutActivityAttributes
    let state: WorkoutActivityAttributes.ContentState

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label(attributes.title, systemImage: "dumbbell.fill")
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
                Spacer()
                HStack(spacing: 4) {
                    Image(systemName: "stopwatch")
                    Text(attributes.startedAt, style: .timer).monospacedDigit()
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white.opacity(0.7))
                .frame(maxWidth: 110, alignment: .trailing)
            }

            if let start = state.restStart, let end = state.restEnd, end > start {
                HStack(alignment: .firstTextBaseline) {
                    Text("PAUSE")
                        .font(.system(size: 28, weight: .heavy))
                        .foregroundStyle(accent)
                    Spacer()
                    Text(timerInterval: start...end, countsDown: true)
                        .font(.system(size: 34, weight: .heavy).monospacedDigit())
                        .multilineTextAlignment(.trailing)
                        .frame(maxWidth: 140, alignment: .trailing)
                }
                ProgressView(timerInterval: start...end, countsDown: true) {
                    EmptyView()
                } currentValueLabel: {
                    EmptyView()
                }
                .tint(accent)
            } else {
                Text(state.setText.uppercased())
                    .font(.system(size: 26, weight: .heavy))
                    .foregroundStyle(accent)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }

            HStack {
                VStack(alignment: .leading, spacing: 1) {
                    Text(state.exercise).font(.subheadline.weight(.semibold)).lineLimit(1)
                    if !state.target.isEmpty {
                        Text(state.target).font(.caption).foregroundStyle(.white.opacity(0.7))
                    }
                }
                Spacer()
                Text("\(state.done)/\(state.total) Sätze")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.white.opacity(0.7))
            }
        }
        .padding(16)
        .foregroundStyle(.white)
    }
}

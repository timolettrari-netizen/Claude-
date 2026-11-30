import ActivityKit
import SwiftUI
import WidgetKit

@main
struct GymPlanWidgetBundle: WidgetBundle {
    var body: some Widget {
        WorkoutLiveActivity()
        CardioLiveActivity()
    }
}

private let accent = Color(red: 1.0, green: 0.42, blue: 0.16)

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

// MARK: - Live-Aktivität für Läufe und freie Trainings

private extension CardioActivityAttributes.ContentState {
    var color: Color { phaseEnd == nil ? accent : (hard ? .orange : .cyan) }
    var paused: Bool { pausedElapsed != nil }

    var details: String {
        var parts: [String] = []
        if km > 0.01 { parts.append("\(km.formatted(.number.precision(.fractionLength(2)))) km") }
        if !pace.isEmpty { parts.append(pace) }
        if let hr { parts.append("♥ \(hr)") }
        return parts.joined(separator: " · ")
    }

    static func clock(_ seconds: Double) -> String {
        let s = Int(seconds), h = s / 3600, m = (s % 3600) / 60
        return h > 0 ? String(format: "%d:%02d:%02d", h, m, s % 60) : String(format: "%d:%02d", m, s % 60)
    }
}

private struct CardioElapsed: View {
    let state: CardioActivityAttributes.ContentState
    var body: some View {
        if let p = state.pausedElapsed {
            Text(CardioActivityAttributes.ContentState.clock(p))
        } else {
            Text(state.startedAt, style: .timer)
        }
    }
}

/// Countdown des Abschnitts, sonst Gesamtzeit
private struct CardioMainTimer: View {
    let state: CardioActivityAttributes.ContentState
    var body: some View {
        if let end = state.phaseEnd, !state.paused, end > Date.now {
            Text(timerInterval: Date.now...end, countsDown: true)
        } else {
            CardioElapsed(state: state)
        }
    }
}

struct CardioLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: CardioActivityAttributes.self) { context in
            CardioLockScreen(attributes: context.attributes, state: context.state)
                .activityBackgroundTint(Color.black.opacity(0.78))
                .activitySystemActionForegroundColor(accent)
        } dynamicIsland: { context in
            let st = context.state
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(st.paused ? "PAUSE" : st.phase.uppercased())
                            .font(.system(size: 18, weight: .heavy))
                            .foregroundStyle(st.paused ? Color.white.opacity(0.6) : st.color)
                            .lineLimit(1)
                            .minimumScaleFactor(0.6)
                        Text(context.attributes.title)
                            .font(.caption2)
                            .foregroundStyle(.white.opacity(0.7))
                            .lineLimit(1)
                    }
                }
                DynamicIslandExpandedRegion(.trailing) {
                    CardioMainTimer(state: st)
                        .font(.system(size: 26, weight: .heavy).monospacedDigit())
                        .multilineTextAlignment(.trailing)
                        .frame(maxWidth: 110, alignment: .trailing)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    HStack {
                        Text(st.details.isEmpty ? " " : st.details).font(.subheadline.weight(.semibold))
                        Spacer()
                        if let n = st.next {
                            Text("Danach: \(n)").font(.caption).foregroundStyle(.white.opacity(0.7)).lineLimit(1)
                        }
                    }
                }
            } compactLeading: {
                Image(systemName: context.attributes.icon).foregroundStyle(st.color)
            } compactTrailing: {
                CardioMainTimer(state: st)
                    .font(.caption.weight(.bold).monospacedDigit())
                    .foregroundStyle(st.paused ? Color.white.opacity(0.6) : st.color)
                    .multilineTextAlignment(.trailing)
                    .frame(maxWidth: 48)
            } minimal: {
                Image(systemName: context.attributes.icon).foregroundStyle(st.color)
            }
            .keylineTint(st.color)
        }
    }
}

private struct CardioLockScreen: View {
    let attributes: CardioActivityAttributes
    let state: CardioActivityAttributes.ContentState

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label(attributes.title, systemImage: attributes.icon)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
                Spacer()
                HStack(spacing: 4) {
                    Image(systemName: state.paused ? "pause.fill" : "stopwatch")
                    CardioElapsed(state: state).monospacedDigit()
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white.opacity(0.7))
                .frame(maxWidth: 120, alignment: .trailing)
            }
            HStack(alignment: .firstTextBaseline) {
                Text(state.paused ? "PAUSE" : state.phase.uppercased())
                    .font(.system(size: 28, weight: .heavy))
                    .foregroundStyle(state.paused ? Color.white.opacity(0.6) : state.color)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                Spacer()
                if state.phaseEnd != nil && !state.paused {
                    CardioMainTimer(state: state)
                        .font(.system(size: 34, weight: .heavy).monospacedDigit())
                        .multilineTextAlignment(.trailing)
                        .frame(maxWidth: 130, alignment: .trailing)
                }
            }
            HStack {
                Text(state.details.isEmpty ? " " : state.details).font(.subheadline.weight(.semibold))
                Spacer()
                if let n = state.next {
                    Text("Danach: \(n)").font(.caption).foregroundStyle(.white.opacity(0.7)).lineLimit(1)
                }
            }
        }
        .padding(16)
        .foregroundStyle(.white)
    }
}

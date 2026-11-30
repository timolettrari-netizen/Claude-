import ActivityKit
import SwiftUI
import WidgetKit

@main
struct GymPlanWidgetBundle: WidgetBundle {
    var body: some Widget {
        WorkoutLiveActivity()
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

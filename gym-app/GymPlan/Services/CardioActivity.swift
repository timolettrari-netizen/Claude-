import ActivityKit
import Foundation

/// Live-Aktivität für Läufe: sofort bei Abschnittswechsel oder Pause, sonst höchstens alle 15 Sekunden.
final class CardioActivity {
    private var activity: Activity<CardioActivityAttributes>?
    private var lastPush = Date.distantPast
    private var lastKey = ""

    func start(title: String, icon: String, showsDistance: Bool, state: CardioActivityAttributes.ContentState) {
        guard activity == nil, ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        let attributes = CardioActivityAttributes(title: title, icon: icon, showsDistance: showsDistance)
        activity = try? Activity.request(attributes: attributes, content: ActivityContent(state: state, staleDate: nil), pushType: nil)
        lastPush = Date()
        lastKey = key(state)
    }

    func update(_ state: CardioActivityAttributes.ContentState) {
        guard let a = activity else { return }
        let k = key(state)
        guard k != lastKey || Date().timeIntervalSince(lastPush) >= 15 else { return }
        lastKey = k
        lastPush = Date()
        Task { await a.update(ActivityContent(state: state, staleDate: nil)) }
    }

    func end() {
        guard let a = activity else { return }
        activity = nil
        Task { await a.end(nil, dismissalPolicy: .immediate) }
    }

    private func key(_ s: CardioActivityAttributes.ContentState) -> String {
        "\(s.phase)|\(s.pausedElapsed == nil)|\(s.next ?? "")"
    }
}

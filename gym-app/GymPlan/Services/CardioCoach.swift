import Foundation
import AVFoundation
import AudioToolbox

/// Sprach-Coach für Läufe und freie Trainings:
/// Intervall-Abschnitte, Kilometer, Pulszone („etwas langsamer“), Ziele.
final class CardioCoach: NSObject, ObservableObject, AVSpeechSynthesizerDelegate {
    @Published var message = "Los geht's – ich melde mich unterwegs."
    @Published var segmentIndex: Int?
    var voiceOn: Bool

    private let setup: CardioSetup
    private let hrRange: ClosedRange<Int>?
    private let synth = AVSpeechSynthesizer()
    private var lastKm = 0
    private var lastFeedback: TimeInterval = 0
    private var lastTimeCall: TimeInterval = 0
    private var lastSpoken: TimeInterval = -999
    private var goodCount = 0
    private var goalDone = false
    private var halfDone = false
    private var timeline: [IntervalProgram.Segment] { setup.program?.timeline ?? [] }

    /// `hrRange`: Zielbereich des Pulses (Herzzone, Long Run …) oder nil
    init(setup: CardioSetup, hrRange: ClosedRange<Int>?, voiceOn: Bool) {
        self.setup = setup
        self.hrRange = hrRange
        self.voiceOn = voiceOn
        super.init()
        synth.delegate = self
    }

    // MARK: Ablauf

    func begin() {
        var text = "Los geht's. "
        switch setup.kind {
        case .hrZone:
            if let r = hrRange { text += "Bleib in deiner Zone, Puls \(r.lowerBound) bis \(r.upperBound)." }
        case .longRun:
            text += "Ruhig und gleichmäßig."
            if let km = setup.goalKm { text += " Ziel \(Self.spokenKm(km)) Kilometer." }
        case .intervals:
            text = "Los geht's. Erst einlaufen."
        case .walk:
            text += "Viel Spaß beim Gehen."
        default:
            if setup.tracksDistance { text += "Ich sage dir jeden Kilometer an." }
        }
        say(text)
    }

    /// Jede Sekunde aufrufen
    func update(elapsed: TimeInterval, km: Double, pace: Double?, hr: Int?) {
        if setup.kind == .intervals && !timeline.isEmpty {
            if intervalTick(Int(elapsed)) { lastFeedback = elapsed; return }
        }

        // Kilometer
        let k = Int(km)
        if setup.tracksDistance && k > lastKm {
            lastKm = k
            var text = "Kilometer \(k). Zeit \(Self.spokenTime(elapsed))."
            if km > 0.05 && setup.kind != .bike { text += " Durchschnitt \(Self.spokenPace(elapsed / 60 / km)) pro Kilometer." }
            if let hr { text += " Puls \(hr)." }
            say(text)
            lastFeedback = elapsed
            return
        }

        // Ohne Strecke: alle 10 Minuten Zeit und Puls
        if !setup.tracksDistance && elapsed - lastTimeCall >= 600 && elapsed > 60 {
            lastTimeCall = elapsed
            say("\(Self.spokenTime(elapsed))." + (hr.map { " Puls \($0)." } ?? ""))
            return
        }

        // Ziele
        if let goal = setup.goalKm, goal > 0 {
            if !halfDone && goal >= 3 && km >= goal / 2 {
                halfDone = true
                say("Halbzeit. Noch \(Self.spokenKm(goal - km)) Kilometer.")
                return
            }
            if !goalDone && km >= goal {
                goalDone = true
                say("Ziel erreicht! \(Self.spokenKm(goal)) Kilometer. Locker auslaufen oder beenden.")
                return
            }
        }
        if let minutes = setup.goalMinutes, !goalDone, elapsed >= Double(minutes * 60) {
            goalDone = true
            say("\(minutes) Minuten geschafft. Du kannst jetzt beenden.")
            return
        }

        // Puls-Rückmeldung alle 60 Sekunden, nicht in den ersten 3 Minuten
        guard let range = hrRange, let hr, elapsed - lastFeedback >= 60, elapsed > 180 else { return }
        lastFeedback = elapsed
        if hr > range.upperBound + 2 {
            goodCount = 0
            say("Etwas langsamer. Puls \(hr), Ziel bis \(range.upperBound).")
        } else if hr < range.lowerBound - 3 && setup.kind != .walk {
            goodCount = 0
            say("Du kannst etwas schneller. Puls \(hr), Ziel ab \(range.lowerBound).")
        } else {
            goodCount += 1
            if goodCount % 3 == 1 { say("Perfekt, genau in der Zone. Puls \(hr).") }
        }
    }

    // MARK: Intervalle

    func segment(at second: Int) -> Int? {
        guard let i = timeline.lastIndex(where: { $0.start <= second }) else { return nil }
        return second < timeline[i].start + timeline[i].seconds ? i : nil
    }

    /// Gibt true zurück, wenn gerade etwas angesagt wurde
    private func intervalTick(_ second: Int) -> Bool {
        let idx = segment(at: second) ?? timeline.count
        if idx != segmentIndex {
            let first = segmentIndex == nil
            segmentIndex = idx
            if idx < timeline.count {
                let sg = timeline[idx]
                if !first { AudioServicesPlaySystemSound(1013) }
                var text = "\(sg.name), \(Self.spokenDuration(sg.seconds))."
                if let r = sg.round, let total = setup.program?.repeats, sg.hard { text += " Runde \(r) von \(total)." }
                say(text)
            } else {
                AudioServicesPlaySystemSound(1025)
                say("Intervalle geschafft. Du kannst jetzt beenden.")
            }
            return true
        }
        if idx < timeline.count {
            let left = timeline[idx].start + timeline[idx].seconds - second
            if left <= 3 && left > 0 { AudioServicesPlaySystemSound(1103) }
        }
        return false
    }

    // MARK: Sprache

    func say(_ text: String) {
        DispatchQueue.main.async { self.message = text }
        guard voiceOn else { return }
        let now = Date().timeIntervalSinceReferenceDate
        if synth.isSpeaking && now - lastSpoken < 4 { return }
        lastSpoken = now
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .voicePrompt, options: [.duckOthers, .interruptSpokenAudioAndMixWithOthers])
        try? session.setActive(true)
        let u = AVSpeechUtterance(string: text)
        u.voice = AVSpeechSynthesisVoice(language: "de-DE")
        u.rate = AVSpeechUtteranceDefaultSpeechRate * 1.05
        synth.speak(u)
    }

    func stop() {
        synth.stopSpeaking(at: .immediate)
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    func speechSynthesizer(_ s: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        if !s.isSpeaking { try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation) }
    }

    // MARK: Formatierung für die Sprachausgabe

    static func spokenPace(_ minPerKm: Double) -> String {
        let s = Int((minPerKm * 60).rounded())
        return s % 60 == 0 ? "\(s / 60) Minuten" : "\(s / 60) \(s % 60)"
    }

    static func spokenTime(_ t: TimeInterval) -> String {
        let s = Int(t), h = s / 3600, m = (s % 3600) / 60
        return h > 0 ? "\(h) Stunde \(m) Minuten" : "\(m) Minuten \(s % 60)"
    }

    static func spokenKm(_ km: Double) -> String {
        String(format: "%.1f", max(0, km)).replacingOccurrences(of: ".", with: " Komma ")
    }

    static func spokenDuration(_ seconds: Int) -> String {
        if seconds < 60 { return "\(seconds) Sekunden" }
        let m = seconds / 60, s = seconds % 60
        let minutes = m == 1 ? "1 Minute" : "\(m) Minuten"
        return s == 0 ? minutes : "\(minutes) \(s)"
    }
}

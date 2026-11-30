import SwiftUI

// MARK: - Daten für den Coach

extension Store {
    var hasCoachKey: Bool { coachKeySet }

    /// Alles Wichtige als kurzer Text, damit Claude mit deinen echten Zahlen antwortet.
    func coachContext() -> String {
        var lines: [String] = []
        lines.append("Heute ist \(Date.now.formatted(date: .complete, time: .omitted)) (\(dayType(.now).title)).")

        if let plan {
            var head = "Trainingsplan: \(plan.title), \(plan.split), Woche \(currentWeek)"
            if plan.settings.weeks > 0 { head += " von \(plan.settings.weeks)" }
            head += ", \(plan.settings.level.title), \(plan.settings.equipment.title), \(plan.settings.minutes) Min pro Training"
            if !plan.settings.limitations.isEmpty {
                head += ", Beschwerden: " + plan.settings.limitations.map(\.title).sorted().joined(separator: ", ")
            }
            var methods = ["Abwechslung \(plan.settings.varietyLevel.title)"]
            if let wave = wavePhase(week: currentWeek) { methods.append("Wiederholungs-Welle, diese Woche: \(wave.title)") }
            if plan.settings.usesSupersets { methods.append("Supersätze") }
            if plan.settings.usesDropSets { methods.append("Drop-Sätze") }
            lines.append(head + ". Methoden: " + methods.joined(separator: ", ") + ".")
            lines.append("Übungen dieser Woche (Zusatzübungen wechseln je nach Abwechslung):")
            for d in plan.days {
                let day = d.weekday.map { Fmt.weekdayName($0) } ?? "–"
                let list = sessionItems(for: d).map { "\(ExerciseLibrary.name($0.exerciseID)) \($0.sets)×\($0.low)–\($0.high)" + ($0.superset.map { " (Supersatz \($0))" } ?? "") }
                lines.append("- \(day), \(d.name): " + list.joined(separator: ", "))
            }
        } else {
            lines.append("Noch kein Trainingsplan.")
        }

        if profile.configured {
            lines.append("Körper: \(profile.sex.title), \(Int(profile.heightCm)) cm, \(profile.age) Jahre. Aktuell \(Fmt.kg(currentKg)) kg, Start \(Fmt.kg(profile.startKg)) kg, Ziel \(Fmt.kg(profile.goalKg)) kg bis \(profile.goalDate.formatted(date: .abbreviated, time: .omitted)).")
            lines.append("Kalorienziel: \(baseIntake) kcal am Ruhetag, \(baseIntake + trainingBonus) kcal am Trainingstag, Eiweiß \(proteinTarget) g.")
        }
        if let trend = weightTrend() {
            lines.append("Gewichtstrend der letzten 4 Wochen: \(trend >= 0 ? "−" : "+")\(abs(trend).formatted(.number.precision(.fractionLength(1)))) kg pro Woche.")
        }
        let recentWeights = bodyWeights.suffix(8).map { "\($0.date.formatted(.dateTime.day().month())): \(Fmt.kg($0.kg))" }
        if !recentWeights.isEmpty { lines.append("Letzte Wiegungen: " + recentWeights.joined(separator: ", ")) }

        let totals = eatenTotals(on: .now)
        lines.append("Heute gegessen: \(totals.kcal) von \(calorieTarget(on: .now)) kcal, \(totals.protein) g Eiweiß.")

        lines.append("Trainings diese Woche: \(workoutsThisWeek). Wochen in Folge mit Training: \(weekStreak).")
        if !logs.isEmpty {
            lines.append("Letzte Trainings:")
            for log in logs.prefix(8) {
                let ex = log.exercises.map { e in
                    let sets = e.sets.map { $0.weight > 0 ? "\(Fmt.kg($0.weight))×\($0.reps)" : "\($0.reps)" }.joined(separator: ", ")
                    return "\(ExerciseLibrary.name(e.exerciseID)) [\(sets)]"
                }
                var pr = log.prs.isEmpty ? "" : " – Bestleistung: " + log.prs.map { ExerciseLibrary.name($0) }.joined(separator: ", ")
                if let hr = log.avgHR { pr += " – Ø Puls \(hr)" + (log.maxHR.map { ", max. \($0)" } ?? "") }
                lines.append("- \(log.date.formatted(.dateTime.weekday(.abbreviated).day().month())) \(log.dayName), \(Fmt.duration(log.duration)): " + ex.joined(separator: "; ") + pr)
            }
        }
        if !runSchedule.isEmpty {
            lines.append("Geplante Läufe: " + runSchedule.map { "\(Fmt.weekdayName($0.weekday)) \($0.title)" }.joined(separator: ", ") + ".")
        }
        if !strengthGoals.isEmpty {
            lines.append("Kraftziele (1RM): " + strengthGoals.map {
                "\(ExerciseLibrary.name($0.exerciseID)) \(Fmt.kg($0.targetKg)) kg (aktuell geschätzt \(Fmt.kg(bestE1RM($0.exerciseID).rounded())) kg)"
            }.joined(separator: ", ") + ".")
        }
        let weak = weeklyMuscleVolume().filter { $0.status == .none || $0.status == .low }.map(\.muscle.title)
        if !weak.isEmpty && !logs.isEmpty { lines.append("Zu wenig Sätze in den letzten 7 Tagen: " + weak.joined(separator: ", ") + ".") }
        lines.append("Wasser heute: \(water(on: .now)) von \(waterGoal(on: .now)) ml.")
        if let r = readiness {
            lines.append("Tagesform heute: \(r.score)/100 (\(r.title)) – " + r.parts.map { "\($0.title) \($0.value)" }.joined(separator: ", ") + ".")
        }
        if let last = measurements.last {
            let values = BodyMeasure.allCases.compactMap { m in last.value(m).map { "\(m.title) \(Fmt.kg($0)) \(m.unit)" } }
            var line = "Körpermaße vom \(last.date.formatted(date: .abbreviated, time: .omitted)): " + values.joined(separator: ", ")
            let changes = BodyMeasure.allCases.compactMap { m in change(m).map { "\(m.title) \($0 >= 0 ? "+" : "")\(Fmt.kg($0)) \(m.unit)" } }
            if !changes.isEmpty { line += " (seit Beginn: " + changes.joined(separator: ", ") + ")" }
            lines.append(line + ".")
        }
        if !cardioLogs.isEmpty {
            lines.append("Läufe und freie Trainings in GymPlan (Maximalpuls \(maxHeartRate)):")
            for c in cardioLogs.prefix(10) {
                var parts = [CardioFmt.clock(c.seconds)]
                if c.km > 0.05 { parts.append("\(CardioFmt.km(c.km)) km") }
                if let p = c.pace { parts.append("\(CardioFmt.pace(p)) min/km") }
                if let hr = c.avgHR { parts.append("Ø Puls \(hr)") }
                parts.append("\(c.kcal) kcal")
                lines.append("- \(c.date.formatted(.dateTime.weekday(.abbreviated).day().month())) \(c.title)\(c.indoor ? " (drinnen)" : ""): " + parts.joined(separator: ", "))
            }
        }
        if healthEnabled {
            if stepsToday > 0 { lines.append("Schritte heute: \(stepsToday).") }
            if let today = activeEnergy[Self.dayKey(.now)] { lines.append("Aktive Kalorien heute laut Uhr: \(today).") }
            if let m = measuredEverydayActive() { lines.append("Ø aktive Alltagskalorien laut Uhr (ohne Training): \(m) pro Tag.") }
            let weekAgo = Self.calendar.date(byAdding: .day, value: -14, to: .now) ?? .now
            let recent = externalWorkouts.filter { $0.start >= weekAgo }
            if !recent.isEmpty {
                lines.append("Aktivitäten von der Uhr (Garmin u. a.) der letzten 14 Tage:")
                for w in recent.prefix(12) {
                    var parts = [Fmt.duration(w.duration)]
                    if let km = w.km { parts.append("\(km.formatted(.number.precision(.fractionLength(1)))) km") }
                    if let kcal = w.kcal { parts.append("\(kcal) kcal") }
                    if let hr = w.avgHR { parts.append("Ø Puls \(hr)") }
                    lines.append("- \(w.start.formatted(.dateTime.weekday(.abbreviated).day().month())) \(w.name): " + parts.joined(separator: ", "))
                }
            }
        }
        return lines.joined(separator: "\n")
    }

    static let coachSystem = """
    Du bist der persönliche Gym- und Ernährungscoach in der App GymPlan. Du sprichst Deutsch, per Du, \
    locker und motivierend, aber ehrlich. Antworte kurz und konkret (meist 3–8 Sätze oder eine kurze Liste) \
    und beziehe dich auf die echten Daten unten. Gib konkrete Zahlen (Gewicht, Wiederholungen, Kalorien), \
    wenn sie helfen. Keine medizinischen Diagnosen – bei Schmerzen oder Verletzungen rätst du zu Arzt oder Physio. \
    Wenn Daten fehlen, sag das kurz und gib trotzdem einen sinnvollen Tipp.
    """

    func sendCoachMessage(_ text: String, onUpdate: @escaping (String) -> Void) async throws {
        let question = ChatMessage(role: "user", text: text)
        await MainActor.run {
            coachChat.append(question)
            save()
        }
        let history = Array(coachChat.suffix(20))
        let system = Self.coachSystem + "\n\nDaten:\n" + coachContext()
        let answer: String
        do {
            answer = try await ClaudeClient.stream(system: system, messages: history, onText: onUpdate)
        } catch {
            // Frage ohne Antwort wieder entfernen, damit der Verlauf sauber abwechselt
            await MainActor.run {
                if coachChat.last?.id == question.id { coachChat.removeLast() }
                save()
            }
            throw error
        }
        await MainActor.run {
            coachChat.append(ChatMessage(role: "assistant", text: answer))
            if coachChat.count > 60 { coachChat.removeFirst(coachChat.count - 60) }
            save()
        }
    }

    var currentReview: WeeklyReview? {
        let start = Self.startOfWeek()
        return reviews.first { Self.calendar.isDate($0.weekStart, inSameDayAs: start) }
    }

    /// Rückblick auf die letzten 7 Tage
    func generateReview(onUpdate: @escaping (String) -> Void) async throws {
        let prompt = """
        Schreib mir einen Wochenrückblick für die letzten 7 Tage. Gliederung mit kurzen fetten Zwischenzeilen:
        **Training** (was lief gut, Bestleistungen, was ausgefallen ist), **Gewicht & Ernährung** (Trend gegenüber dem Plan), \
        **Nächste Woche** (2–3 konkrete Vorhaben mit Zahlen). Insgesamt höchstens 180 Wörter.
        """
        let system = Self.coachSystem + "\n\nDaten:\n" + coachContext()
        let text = try await ClaudeClient.stream(system: system,
                                                 rawMessages: [["role": "user", "content": prompt]],
                                                 effort: "medium", maxTokens: 4000, onText: onUpdate)
        await MainActor.run {
            let start = Self.startOfWeek()
            reviews.removeAll { Self.calendar.isDate($0.weekStart, inSameDayAs: start) }
            reviews.insert(WeeklyReview(weekStart: start, created: .now, text: text), at: 0)
            if reviews.count > 26 { reviews.removeLast(reviews.count - 26) }
            save()
        }
    }
}

/// Markdown in Antworten (fett, kursiv) anzeigen, Zeilenumbrüche behalten
func markdownText(_ s: String) -> Text {
    let options = AttributedString.MarkdownParsingOptions(interpretedSyntax: .inlineOnlyPreservingWhitespace)
    if let attributed = try? AttributedString(markdown: s, options: options) {
        return Text(attributed)
    }
    return Text(s)
}

// MARK: - Chat

struct CoachView: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var input = ""
    @State private var streaming: String?
    @State private var errorText: String?
    @State private var showKey = false
    @FocusState private var focused: Bool

    private let suggestions = [
        "Wie war meine Woche?",
        "Wie steigere ich mein Bankdrücken?",
        "Was esse ich heute noch, um mein Eiweiß zu schaffen?",
        "Passt mein Tempo beim Abnehmen?",
    ]

    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(spacing: 12) {
                        if !store.hasCoachKey {
                            keyCard
                        } else if store.coachChat.isEmpty && streaming == nil {
                            intro
                        }
                        ForEach(store.coachChat) { msg in
                            bubble(msg.text, mine: msg.role == "user")
                        }
                        if let streaming {
                            bubble(streaming.isEmpty ? "…" : streaming, mine: false)
                        }
                        if let errorText {
                            Label(errorText, systemImage: "exclamationmark.triangle")
                                .font(.caption)
                                .foregroundStyle(.orange)
                        }
                        Color.clear.frame(height: 1).id("bottom")
                    }
                    .padding(.horizontal)
                    .padding(.vertical, 10)
                }
                .scrollDismissesKeyboard(.interactively)
                .onChange(of: streaming) { proxy.scrollTo("bottom", anchor: .bottom) }
                .onChange(of: store.coachChat.count) { proxy.scrollTo("bottom", anchor: .bottom) }
                .onAppear { proxy.scrollTo("bottom", anchor: .bottom) }
            }
            .safeAreaInset(edge: .bottom) { inputBar }
            .appBackground()
            .navigationTitle("Coach")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Schließen") { dismiss() }
                }
                ToolbarItem(placement: .primaryAction) {
                    Menu {
                        Button("Schlüssel ändern", systemImage: "key") { showKey = true }
                        Button("Verlauf löschen", systemImage: "trash", role: .destructive) {
                            store.coachChat = []
                            store.save()
                        }
                    } label: {
                        Image(systemName: "ellipsis")
                    }
                }
            }
            .sheet(isPresented: $showKey) { CoachKeySheet() }
        }
    }

    private var intro: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Frag mich alles zu Training und Ernährung", systemImage: "sparkles")
                .font(.headline)
            Text("Ich kenne deinen Plan, deine Trainings, dein Gewicht und dein Essen von heute.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            ForEach(suggestions, id: \.self) { s in
                Button {
                    send(s)
                } label: {
                    Text(s)
                        .font(.subheadline)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                }
                .buttonStyle(.plain)
                .glassEffect(Glass.make(interactive: true), in: .rect(cornerRadius: 16))
            }
        }
        .glassCard()
    }

    private var keyCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("API-Schlüssel nötig", systemImage: "key.fill").font(.headline)
            Text("Der Coach nutzt Claude. Dafür brauchst du einen eigenen Schlüssel von console.anthropic.com (API Keys). Jede Antwort kostet nur ein paar Cent. Der Schlüssel bleibt im Schlüsselbund deines iPhones.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Button("Schlüssel eintragen") { showKey = true }
                .buttonStyle(.glassProminent)
        }
        .glassCard()
    }

    private func bubble(_ text: String, mine: Bool) -> some View {
        HStack {
            if mine { Spacer(minLength: 40) }
            markdownText(text)
                .font(.subheadline)
                .textSelection(.enabled)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .foregroundStyle(mine ? Color.white : Color.primary)
                .glassEffect(Glass.make(tint: mine ? Theme.accent : nil), in: .rect(cornerRadius: 20))
            if !mine { Spacer(minLength: 40) }
        }
    }

    private var inputBar: some View {
        GlassEffectContainer(spacing: 8) {
            HStack(spacing: 8) {
                TextField("Frag deinen Coach …", text: $input, axis: .vertical)
                    .lineLimit(1...4)
                    .focused($focused)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .glassEffect(.regular, in: .rect(cornerRadius: 22))
                Button {
                    send(input)
                } label: {
                    Image(systemName: streaming == nil ? "arrow.up" : "ellipsis")
                        .font(.headline)
                        .frame(width: 44, height: 44)
                }
                .buttonStyle(.glassProminent)
                .buttonBorderShape(.circle)
                .disabled(streaming != nil || input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || !store.hasCoachKey)
            }
        }
        .padding(.horizontal)
        .padding(.bottom, 8)
    }

    private func send(_ text: String) {
        let question = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !question.isEmpty, streaming == nil, store.hasCoachKey else { return }
        input = ""
        errorText = nil
        streaming = ""
        Task {
            do {
                try await store.sendCoachMessage(question) { partial in streaming = partial }
            } catch {
                errorText = error.localizedDescription
            }
            streaming = nil
        }
    }
}

struct CoachKeySheet: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var key = ""

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    SecureField("sk-ant-…", text: $key)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                } footer: {
                    Text("Anmelden auf console.anthropic.com → API Keys → neuen Schlüssel erstellen. Der Schlüssel wird nur im Schlüsselbund dieses iPhones gespeichert.")
                }
                if !(Keychain.get("anthropic_api_key") ?? "").isEmpty {
                    Button("Schlüssel entfernen", role: .destructive) {
                        Keychain.set("", for: "anthropic_api_key")
                        store.coachKeySet = false
                        dismiss()
                    }
                }
            }
            .navigationTitle("API-Schlüssel")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Abbrechen") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Sichern") {
                        Keychain.set(key.trimmingCharacters(in: .whitespacesAndNewlines), for: "anthropic_api_key")
                        store.coachKeySet = true
                        dismiss()
                    }
                    .disabled(key.trimmingCharacters(in: .whitespacesAndNewlines).count < 20)
                }
            }
        }
        .presentationDetents([.medium])
    }
}

// MARK: - Wochenrückblick

struct WeeklyReviewCard: View {
    @Environment(Store.self) private var store
    @State private var open = false

    var body: some View {
        Button {
            open = true
        } label: {
            HStack(spacing: 14) {
                Image(systemName: "sparkles")
                    .font(.title3)
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .glassEffect(Glass.make(tint: .purple), in: .circle)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Wochenrückblick vom Coach").font(.headline)
                    if let review = store.currentReview {
                        Text(review.text.replacingOccurrences(of: "**", with: ""))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                    } else {
                        Text("Was lief gut, was geht besser – mit deinen Zahlen")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer()
                Image(systemName: "chevron.right").font(.caption).foregroundStyle(.tertiary)
            }
            .glassCard(interactive: true)
        }
        .buttonStyle(.plain)
        .sheet(isPresented: $open) { WeeklyReviewView() }
    }
}

struct WeeklyReviewView: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var streaming: String?
    @State private var errorText: String?
    @State private var showKey = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    if let text = streaming ?? store.currentReview?.text {
                        markdownText(text.isEmpty ? "…" : text)
                            .font(.body)
                            .textSelection(.enabled)
                            .glassCard()
                        if let created = store.currentReview?.created, streaming == nil {
                            Text("Erstellt am \(created.formatted(date: .abbreviated, time: .shortened))")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    } else {
                        Text("Für diese Woche gibt es noch keinen Rückblick.")
                            .foregroundStyle(.secondary)
                            .glassCard()
                    }
                    if let errorText {
                        Label(errorText, systemImage: "exclamationmark.triangle")
                            .font(.caption)
                            .foregroundStyle(.orange)
                    }
                    if store.hasCoachKey {
                        Button {
                            generate()
                        } label: {
                            Label(store.currentReview == nil ? "Rückblick erstellen" : "Neu erstellen", systemImage: "sparkles")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 4)
                        }
                        .buttonStyle(.glassProminent)
                        .disabled(streaming != nil)
                    } else {
                        Button("API-Schlüssel eintragen") { showKey = true }
                            .buttonStyle(.glassProminent)
                    }
                    if store.reviews.count > 1 {
                        Text("Frühere Wochen").font(.headline).padding(.top, 8)
                        ForEach(store.reviews.dropFirst()) { r in
                            VStack(alignment: .leading, spacing: 6) {
                                Text("Woche ab \(r.weekStart.formatted(.dateTime.day().month(.wide)))")
                                    .font(.subheadline.weight(.semibold))
                                markdownText(r.text).font(.subheadline)
                            }
                            .glassCard()
                        }
                    }
                }
                .padding(.horizontal)
                .padding(.bottom, 24)
            }
            .appBackground()
            .navigationTitle("Wochenrückblick")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Fertig") { dismiss() }
                }
            }
            .sheet(isPresented: $showKey) { CoachKeySheet() }
        }
    }

    private func generate() {
        errorText = nil
        streaming = ""
        Task {
            do {
                try await store.generateReview { partial in streaming = partial }
            } catch {
                errorText = error.localizedDescription
            }
            streaming = nil
        }
    }
}

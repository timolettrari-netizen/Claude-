import SwiftUI
import UniformTypeIdentifiers

struct SettingsView: View {
    @Environment(Store.self) private var store
    @State private var exportURL: URL?
    @State private var importing = false
    @State private var importTorwartFit = false
    @State private var confirmReset = false
    @State private var message: String?
    @State private var showKey = false
    @State private var showCoach = false
    @State private var showPair = false
    @State private var pickBackupFolder = false
    @State private var backupInfo = AutoBackup.lastBackup

    var body: some View {
        @Bindable var store = store
        List {
            Section("Trainingsplan") {
                if let plan = store.plan {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(plan.title).font(.headline)
                        Text("\(plan.split) · seit \(plan.created.formatted(date: .abbreviated, time: .omitted))")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                Button("Neuen Plan erstellen", systemImage: "wand.and.stars") {
                    store.showGenerator = true
                }
            }
            .listRowBackground(Rectangle().fill(.thinMaterial))

            Section("Körper & Ernährung") {
                NavigationLink {
                    GoalView()
                } label: {
                    Label("Gewichtsziel & Körperdaten", systemImage: "target")
                }
                if store.profile.configured {
                    LabeledContent("Kalorien Ruhe- / Trainingstag", value: "\(store.baseIntake) / \(store.baseIntake + store.trainingBonus)")
                    LabeledContent("Eiweiß pro Tag", value: "\(store.proteinTarget) g")
                }
            }
            .listRowBackground(Rectangle().fill(.thinMaterial))

            Section {
                Toggle(isOn: $store.restAlerts) {
                    Label("Mitteilung bei Pausenende", systemImage: "bell.badge")
                }
                Toggle(isOn: $store.warmupsEnabled) {
                    Label("Aufwärmsätze vorschlagen", systemImage: "flame")
                }
            } header: {
                Text("Training")
            } footer: {
                Text("Die Pausen-Mitteilung meldet sich auch bei gesperrtem iPhone. Aufwärmsätze gibt es für die ersten beiden schweren Grundübungen eines Trainings. Sie zählen nicht in die Statistik.")
            }
            .listRowBackground(Rectangle().fill(.thinMaterial))

            Section {
                Toggle(isOn: $store.reminderOn) {
                    Label("Erinnerung an Trainingstagen", systemImage: "bell.fill")
                }
                if store.reminderOn {
                    DatePicker("Uhrzeit",
                               selection: Binding(
                                get: {
                                    Store.calendar.date(bySettingHour: store.reminderMinutes / 60, minute: store.reminderMinutes % 60,
                                                        second: 0, of: .now) ?? .now
                                },
                                set: { d in
                                    let c = Store.calendar.dateComponents([.hour, .minute], from: d)
                                    store.reminderMinutes = (c.hour ?? 17) * 60 + (c.minute ?? 0)
                                }),
                               displayedComponents: .hourAndMinute)
                }
            } header: {
                Text("Trainings-Erinnerung")
            } footer: {
                Text("Kommt an jedem Tag mit Gym-Training oder geplantem Lauf, z. B. „Push · 6 Übungen · ca. 55 Min – Long Run 10 km“.")
            }
            .listRowBackground(Rectangle().fill(.thinMaterial))

            Section {
                Stepper(value: Binding(get: { store.maxHeartRate },
                                       set: { store.heartRateMax = $0; store.save() }),
                        in: 140...220) {
                    LabeledContent("Maximalpuls", value: "\(store.maxHeartRate)")
                }
                if store.heartRateMax != nil {
                    Button("Maximalpuls automatisch schätzen", systemImage: "arrow.counterclockwise") {
                        store.heartRateMax = nil
                        store.save()
                    }
                }
                Button("Uhr oder Brustgurt koppeln", systemImage: "heart.fill") { showPair = true }
                Toggle(isOn: $store.voiceCoach) {
                    Label("Sprach-Coach beim Laufen", systemImage: "speaker.wave.2.fill")
                }
            } header: {
                Text("Laufen & Puls")
            } footer: {
                Text("Die Pulszonen richten sich nach dem Maximalpuls. Ohne eigenen Wert schätzt die App ihn aus dem Alter (208 − 0,7 × Alter). Kennst du deinen echten Wert – etwa aus Garmin Connect –, trag ihn hier ein.")
            }
            .listRowBackground(Rectangle().fill(.thinMaterial))

            Section {
                Toggle(isOn: Binding(get: { store.healthEnabled },
                                     set: { on in Task { await store.setHealth(enabled: on) } })) {
                    Label("Mit Apple Health verbinden", systemImage: "heart.fill")
                }
                if store.healthEnabled {
                    Toggle(isOn: $store.saveWorkoutsToHealth) {
                        Label("GymPlan-Trainings in Health speichern", systemImage: "square.and.arrow.down.on.square")
                    }
                    Button("Jetzt abgleichen", systemImage: "arrow.triangle.2.circlepath") {
                        Task { await store.syncHealth() }
                    }
                    if store.stepsToday > 0 {
                        LabeledContent("Schritte heute", value: "\(store.stepsToday)")
                    }
                }
            } header: {
                Text("Apple Health")
            } footer: {
                Text("Garmin: In Garmin Connect unter Einstellungen → Apple Health alles einschalten. Dann übernimmt GymPlan Gewicht, Schritte, aktive Kalorien und Trainings mit Puls. Zeichnest du das Krafttraining auf der Uhr auf, schalte „GymPlan-Trainings in Health speichern“ aus – sonst steht es doppelt in Health.")
            }
            .listRowBackground(Rectangle().fill(.thinMaterial))

            Section {
                Button("Coach öffnen", systemImage: "sparkles") { showCoach = true }
                Button(store.hasCoachKey ? "API-Schlüssel ändern" : "API-Schlüssel eintragen", systemImage: "key") {
                    showKey = true
                }
                LabeledContent("Status", value: store.hasCoachKey ? "Bereit" : "Kein Schlüssel")
            } header: {
                Text("KI-Coach")
            } footer: {
                Text("Coach, Wochenrückblick und Essen per Foto nutzen Claude mit deinem eigenen Schlüssel von console.anthropic.com. Jede Antwort kostet ein paar Cent.")
            }
            .listRowBackground(Rectangle().fill(.thinMaterial))

            Section {
                if let text = AppExpiry.text {
                    LabeledContent("App-Installation", value: text)
                }
            } header: {
                Text("App")
            } footer: {
                Text("Mit einem kostenlosen Apple-Konto läuft die App nach 7 Tagen ab. GymPlan erinnert dich am Vortag und am Ablauftag – einfach ./build-and-install.sh erneut starten, die Daten bleiben erhalten.")
            }
            .listRowBackground(Rectangle().fill(.thinMaterial))

            Section {
                if AutoBackup.isConfigured {
                    LabeledContent("Ordner", value: AutoBackup.folderName ?? "–")
                    LabeledContent("Letzte Sicherung", value: backupInfo.map { $0.formatted(date: .abbreviated, time: .shortened) } ?? "noch keine")
                    Button("Jetzt sichern", systemImage: "arrow.clockwise.icloud") {
                        if AutoBackup.runIfDue(store: store, force: true) {
                            backupInfo = AutoBackup.lastBackup
                            message = "Sicherung gespeichert."
                        } else {
                            message = "Sicherung fehlgeschlagen. Wähle den Ordner bitte neu."
                        }
                    }
                    Button("Ordner ändern", systemImage: "folder") { pickBackupFolder = true }
                    Button("Automatisches Backup aus", systemImage: "xmark.circle", role: .destructive) {
                        AutoBackup.clearFolder()
                        backupInfo = nil
                    }
                } else {
                    Button("Backup-Ordner wählen", systemImage: "icloud.and.arrow.up") { pickBackupFolder = true }
                }
            } header: {
                Text("Automatisches Backup")
            } footer: {
                Text("Wähle z. B. in iCloud Drive einen Ordner „GymPlan“. Die App legt dort täglich eine Sicherung ab (die letzten 14 bleiben) und kopiert neue Fortschrittsfotos in den Unterordner „Fotos“. Wiederherstellen: „Backup importieren“ und die neueste Datei wählen.")
            }
            .listRowBackground(Rectangle().fill(.thinMaterial))

            Section {
                if let exportURL {
                    ShareLink(item: exportURL) {
                        Label("Backup exportieren", systemImage: "square.and.arrow.up")
                    }
                }
                Button("Backup importieren", systemImage: "square.and.arrow.down") {
                    importTorwartFit = false
                    importing = true
                }
                Button("Aus TorwartFit übernehmen", systemImage: "arrow.down.doc") {
                    importTorwartFit = true
                    importing = true
                }
                Button("Alle Daten löschen", systemImage: "trash", role: .destructive) {
                    confirmReset = true
                }
            } header: {
                Text("Daten")
            } footer: {
                Text("Alle Daten bleiben nur auf deinem iPhone. Mit dem Backup kannst du sie sichern oder auf ein neues Gerät übertragen. TorwartFit: dort Profil → Backup exportieren, Datei in „Dateien“ sichern und hier auswählen – Gewichtsverlauf, Trainingsgewichte und Körperdaten werden übernommen.")
            }
            .listRowBackground(Rectangle().fill(.thinMaterial))

            Section("So funktioniert die Progression") {
                Text("Schaffst du in allen Sätzen die obere Wiederholungszahl, schlägt die App beim nächsten Mal mehr Gewicht vor. Sonst steigerst du zuerst die Wiederholungen. Jede 4. Woche ist eine Entlastungswoche mit einem Satz weniger.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .listRowBackground(Rectangle().fill(.thinMaterial))
        }
        .scrollContentBackground(.hidden)
        .appBackground()
        .navigationTitle("Einstellungen")
        .onAppear { exportURL = store.exportBackup() }
        .onChange(of: store.restAlerts) {
            store.save()
            if store.restAlerts { RestNotifier.shared.requestAuthorization() }
        }
        .onChange(of: store.warmupsEnabled) { store.save() }
        .onChange(of: store.saveWorkoutsToHealth) { store.save() }
        .sheet(isPresented: $showKey) { CoachKeySheet() }
        .sheet(isPresented: $showCoach) { CoachView() }
        .sheet(isPresented: $showPair) { HRPairView() }
        .background {
            Color.clear
                .fileImporter(isPresented: $pickBackupFolder, allowedContentTypes: [.folder]) { result in
                    if case .success(let url) = result, AutoBackup.setFolder(url) {
                        if AutoBackup.runIfDue(store: store, force: true) {
                            backupInfo = AutoBackup.lastBackup
                            message = "Backup-Ordner eingerichtet, erste Sicherung gespeichert."
                        } else {
                            message = "Ordner gespeichert, aber die Sicherung hat nicht geklappt."
                        }
                    }
                }
        }
        .onChange(of: store.voiceCoach) { store.save() }
        .onChange(of: store.reminderOn) {
            store.save()
            if store.reminderOn { RestNotifier.shared.requestAuthorization() }
            store.scheduleTrainingReminders()
        }
        .onChange(of: store.reminderMinutes) {
            store.save()
            store.scheduleTrainingReminders()
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { result in
            switch result {
            case .success(let url):
                let access = url.startAccessingSecurityScopedResource()
                defer { if access { url.stopAccessingSecurityScopedResource() } }
                do {
                    if importTorwartFit {
                        message = try store.importTorwartFit(from: url).text
                    } else {
                        try store.importBackup(from: url)
                        message = "Backup wurde geladen."
                    }
                } catch {
                    message = "Die Datei konnte nicht gelesen werden."
                }
            case .failure:
                message = "Import abgebrochen."
            }
        }
        .confirmationDialog("Wirklich alle Daten löschen?", isPresented: $confirmReset, titleVisibility: .visible) {
            Button("Alles löschen", role: .destructive) {
                store.resetAll()
                store.showGenerator = true
            }
        } message: {
            Text("Plan, Trainingsverlauf, Körpergewicht, Gewichtsziel und Essensdaten werden entfernt.")
        }
        .alert(message ?? "", isPresented: Binding(get: { message != nil }, set: { if !$0 { message = nil } })) {
            Button("OK", role: .cancel) {}
        }
    }
}

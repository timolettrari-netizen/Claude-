import Foundation

/// Alle Übungen. Innerhalb eines Bewegungsmusters gilt: weiter oben = wird bevorzugt eingeplant.
enum ExerciseLibrary {
    static let all: [Exercise] = [squat, hinge, lunge, push, pull, arms, legsIso, core, extra, egym].flatMap { $0 }

    /// E-Gym-Geräte in der Reihenfolge des Zirkels
    static let egymOrder = ["egym_crunch", "egym_back", "egym_leg_ext", "egym_leg_curl", "egym_row",
                            "egym_chest", "egym_rotation", "egym_pulldown", "egym_leg_press"]

    static let byID: [String: Exercise] = Dictionary(all.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })

    static func exercise(_ id: String) -> Exercise? { byID[id] }
    static func name(_ id: String) -> String { byID[id]?.name ?? id }

    private static func ex(_ id: String, _ name: String, _ pattern: MovementPattern, _ gear: Gear,
                           lvl: Int = 0, comp: Bool = false, avoid: Set<Limitation> = [],
                           timed: Bool = false, cues: [String]) -> Exercise {
        Exercise(id: id, name: name, pattern: pattern, gear: gear, level: lvl, compound: comp,
                 avoid: avoid, timed: timed, cues: cues)
    }

    // MARK: Beine – Kniebeuge, Hüftstreckung, einbeinig

    private static let squat: [Exercise] = [
        ex("back_squat", "Kniebeuge (Langhantel)", .squat, .barbell, lvl: 1, comp: true, avoid: [.knee, .lowerBack],
           cues: ["Stange auf dem oberen Rücken, Füße schulterbreit", "Brust raus, Knie in Richtung Zehen schieben", "Mindestens bis Oberschenkel parallel, aus der Ferse hochdrücken"]),
        ex("leg_press", "Beinpresse", .squat, .machine, comp: true,
           cues: ["Füße hüftbreit mittig auf die Platte", "Unteren Rücken an der Lehne lassen", "Knie nicht ganz durchstrecken"]),
        ex("hack_squat", "Hackenschmidt-Kniebeuge", .squat, .machine, lvl: 1, comp: true, avoid: [.knee],
           cues: ["Rücken flach an das Polster", "Kontrolliert tief gehen", "Über die ganze Fußsohle drücken"]),
        ex("goblet_squat", "Goblet Squat", .squat, .dumbbell, comp: true, avoid: [.knee],
           cues: ["Kurzhantel senkrecht vor der Brust halten", "Ellbogen zwischen die Knie sinken lassen", "Oberkörper aufrecht"]),
        ex("front_squat", "Frontkniebeuge", .squat, .barbell, lvl: 2, comp: true, avoid: [.knee, .lowerBack],
           cues: ["Stange vorne auf den Schultern, Ellbogen hoch", "Oberkörper sehr aufrecht", "Tief und kontrolliert"]),
        ex("bw_squat", "Kniebeuge (Körpergewicht)", .squat, .bodyweight, comp: true, avoid: [.knee],
           cues: ["Arme nach vorne, Gewicht auf den Fersen", "Hüfte nach hinten unten", "Langsam runter, zügig hoch"]),
        ex("box_squat", "Box-Kniebeuge", .squat, .bodyweight, comp: true,
           cues: ["Vor eine Bank oder einen Stuhl stellen", "Kurz absitzen, nicht fallen lassen", "Aus den Fersen aufstehen"]),
    ]

    private static let hinge: [Exercise] = [
        ex("rdl", "Rumänisches Kreuzheben (Langhantel)", .hinge, .barbell, lvl: 1, comp: true, avoid: [.lowerBack],
           cues: ["Knie leicht gebeugt, Hüfte nach hinten schieben", "Stange nah an den Beinen führen", "Rücken gerade, Dehnung hinten im Oberschenkel spüren"]),
        ex("deadlift", "Kreuzheben", .hinge, .barbell, lvl: 1, comp: true, avoid: [.lowerBack],
           cues: ["Stange über der Fußmitte, schulterbreiter Griff", "Rücken anspannen, Brust raus", "Mit den Beinen vom Boden drücken, Hüfte zum Schluss strecken"]),
        ex("db_rdl", "Rumänisches Kreuzheben (Kurzhantel)", .hinge, .dumbbell, comp: true, avoid: [.lowerBack],
           cues: ["Hanteln vor den Oberschenkeln", "Hüfte weit nach hinten, Rücken gerade", "Bis kurz unter die Knie absenken"]),
        ex("back_extension", "Hyperextensions (Rückenstrecker)", .hinge, .machine, comp: true,
           cues: ["Hüfte auf das Polster legen", "Aus der Hüfte beugen, nicht aus dem Rücken", "Oben nicht ins Hohlkreuz gehen"]),
        ex("pull_through", "Pull-Through am Kabel", .hinge, .cable, comp: true,
           cues: ["Mit dem Rücken zum Kabelzug, Seil zwischen den Beinen", "Hüfte nach hinten schieben", "Po fest anspannen und nach vorne strecken"]),
        ex("sl_rdl_bw", "Einbeiniges Kreuzheben", .hinge, .bodyweight, comp: true,
           cues: ["Auf einem Bein stehen, Knie leicht gebeugt", "Oberkörper und freies Bein bilden eine Linie", "Langsam und mit Balance"]),
    ]

    private static let lunge: [Exercise] = [
        ex("bulgarian", "Bulgarische Split-Kniebeuge", .lunge, .dumbbell, lvl: 1, comp: true, avoid: [.knee],
           cues: ["Hinterer Fuß auf der Bank", "Senkrecht nach unten sinken", "Vorderes Knie stabil über dem Fuß"]),
        ex("db_lunge", "Ausfallschritte (Kurzhanteln)", .lunge, .dumbbell, comp: true, avoid: [.knee],
           cues: ["Großer Schritt nach vorne", "Hinteres Knie fast bis zum Boden", "Über die vordere Ferse zurückdrücken"]),
        ex("step_up", "Step-ups auf Bank", .lunge, .dumbbell, comp: true,
           cues: ["Ganzen Fuß auf die Bank setzen", "Nur mit dem oberen Bein hochdrücken", "Langsam wieder absenken"]),
        ex("bw_lunge", "Ausfallschritte (Körpergewicht)", .lunge, .bodyweight, comp: true, avoid: [.knee],
           cues: ["Hände an die Hüfte", "Oberkörper aufrecht", "Beine abwechseln"]),
        ex("bw_step_up", "Step-ups (Körpergewicht)", .lunge, .bodyweight, comp: true,
           cues: ["Stabile Stufe oder Bank nutzen", "Oben ganz aufrichten", "Kontrolliert runter"]),
    ]

    // MARK: Oberkörper – Drücken und Ziehen

    private static let push: [Exercise] = [
        ex("bench", "Bankdrücken (Langhantel)", .horizontalPush, .barbell, lvl: 1, comp: true,
           cues: ["Schulterblätter zusammen und nach unten", "Stange zur unteren Brust senken", "Füße fest am Boden, explosiv drücken"]),
        ex("incline_db", "Schrägbankdrücken (Kurzhantel)", .horizontalPush, .dumbbell, comp: true,
           cues: ["Bank auf 30–45 Grad", "Hanteln bis auf Brusthöhe senken", "Oben nicht zusammenschlagen"]),
        ex("db_bench", "Kurzhantel-Bankdrücken", .horizontalPush, .dumbbell, comp: true,
           cues: ["Ellbogen etwa 45 Grad vom Körper", "Tief absenken, Dehnung in der Brust", "Gleichmäßig nach oben drücken"]),
        ex("chest_press", "Brustpresse (Maschine)", .horizontalPush, .machine, comp: true,
           cues: ["Griffe auf Brusthöhe einstellen", "Schultern hinten lassen", "Langsam zurückführen"]),
        ex("incline_bench", "Schrägbankdrücken (Langhantel)", .horizontalPush, .barbell, lvl: 1, comp: true,
           cues: ["Bank auf etwa 30 Grad", "Stange zur oberen Brust", "Schulterblätter fest"]),
        ex("pushup", "Liegestütze", .horizontalPush, .bodyweight, comp: true,
           cues: ["Körper bildet eine gerade Linie", "Brust bis knapp über den Boden", "Zu schwer? Hände auf eine Bank"]),

        ex("ohp", "Schulterdrücken stehend (Langhantel)", .verticalPush, .barbell, lvl: 1, comp: true, avoid: [.shoulder, .lowerBack],
           cues: ["Bauch und Po fest anspannen", "Stange gerade über den Kopf drücken", "Kopf kurz nach hinten, dann durch"]),
        ex("db_shoulder", "Kurzhantel-Schulterdrücken sitzend", .verticalPush, .dumbbell, comp: true, avoid: [.shoulder],
           cues: ["Lehne fast senkrecht", "Hanteln auf Ohrhöhe starten", "Nach oben drücken, ohne Hohlkreuz"]),
        ex("machine_shoulder", "Schulterpresse (Maschine)", .verticalPush, .machine, comp: true, avoid: [.shoulder],
           cues: ["Sitz so einstellen, dass die Griffe auf Schulterhöhe sind", "Rücken an die Lehne", "Kontrolliert ablassen"]),
        ex("landmine_press", "Landmine Press", .verticalPush, .barbell, lvl: 1, comp: true,
           cues: ["Stangenende in der Ecke oder Halterung", "Schräg nach vorne oben drücken", "Schonend für die Schulter"]),
        ex("pike_pushup", "Pike-Liegestütze", .verticalPush, .bodyweight, lvl: 1, comp: true, avoid: [.shoulder],
           cues: ["Hüfte hoch, Körper als umgedrehtes V", "Kopf Richtung Boden zwischen die Hände", "Zurück nach oben drücken"]),

        ex("cable_fly", "Cable Flys (Kabelzug)", .chestIso, .cable,
           cues: ["Leicht gebeugte Ellbogen", "In einem Bogen vor der Brust zusammenführen", "Langsam öffnen"]),
        ex("pec_deck", "Butterfly (Maschine)", .chestIso, .machine,
           cues: ["Griffe auf Brusthöhe", "Brust raus, Schultern hinten", "Vorne kurz zusammendrücken"]),
        ex("db_fly", "Kurzhantel-Flys", .chestIso, .dumbbell, avoid: [.shoulder],
           cues: ["Arme leicht gebeugt", "Nur bis auf Schulterhöhe öffnen", "Wie eine Umarmung zusammenführen"]),

        ex("lateral_raise", "Seitheben (Kurzhantel)", .shoulderIso, .dumbbell,
           cues: ["Leicht nach vorne geneigt", "Arme bis Schulterhöhe heben", "Ohne Schwung, langsam ablassen"]),
        ex("cable_lateral", "Seitheben am Kabel", .shoulderIso, .cable,
           cues: ["Kabel von unten, einarmig", "Seitlich bis Schulterhöhe", "Spannung auch unten halten"]),
        ex("ytw", "Y-T-W-Heben (Bauchlage)", .shoulderIso, .bodyweight,
           cues: ["Bauchlage, Stirn leicht angehoben", "Arme nacheinander als Y, T und W heben", "Schulterblätter zusammen"]),

        ex("face_pull", "Face Pulls", .rearDelt, .cable,
           cues: ["Seil auf Gesichtshöhe", "Zur Stirn ziehen, Ellbogen hoch", "Hände am Ende nach außen drehen"]),
        ex("reverse_pec_deck", "Reverse Butterfly", .rearDelt, .machine,
           cues: ["Brust an das Polster", "Arme leicht gebeugt nach hinten führen", "Schulterblätter zusammen"]),
        ex("db_reverse_fly", "Vorgebeugtes Seitheben", .rearDelt, .dumbbell,
           cues: ["Oberkörper fast waagerecht", "Arme seitlich nach außen heben", "Kleine Gewichte, saubere Technik"]),
        ex("snow_angel", "Reverse Snow Angels", .rearDelt, .bodyweight,
           cues: ["Bauchlage, Arme an der Seite", "Arme im Bogen über den Kopf führen", "Brust leicht vom Boden"]),
    ]

    private static let pull: [Exercise] = [
        ex("barbell_row", "Langhantelrudern vorgebeugt", .horizontalPull, .barbell, lvl: 1, comp: true, avoid: [.lowerBack],
           cues: ["Oberkörper etwa 45 Grad nach vorne", "Stange zum Bauchnabel ziehen", "Rücken gerade halten"]),
        ex("cable_row", "Rudern am Kabel sitzend", .horizontalPull, .cable, comp: true,
           cues: ["Aufrecht sitzen, Brust raus", "Griff zum Bauch ziehen", "Schulterblätter am Ende zusammen"]),
        ex("db_row", "Einarmiges Kurzhantelrudern", .horizontalPull, .dumbbell, comp: true,
           cues: ["Knie und Hand auf der Bank", "Hantel zur Hüfte ziehen", "Rücken parallel zum Boden"]),
        ex("chest_row", "Brustgestütztes Rudern (Maschine)", .horizontalPull, .machine, comp: true,
           cues: ["Brust an das Polster", "Ellbogen nah am Körper nach hinten", "Kurz halten, langsam zurück"]),
        ex("inverted_row", "Australian Pull-ups", .horizontalPull, .bodyweight, comp: true,
           cues: ["Unter einen stabilen Tisch oder eine tiefe Stange", "Körper gerade, Brust zur Kante ziehen", "Je flacher, desto schwerer"]),

        ex("pullup", "Klimmzüge", .verticalPull, .bar, lvl: 1, comp: true,
           cues: ["Schulterbreiter Obergriff", "Brust zur Stange ziehen", "Ganz nach unten ablassen"]),
        ex("lat_pulldown", "Latzug breit", .verticalPull, .cable, comp: true,
           cues: ["Oberschenkel unter die Polster", "Stange zur oberen Brust ziehen", "Ellbogen nach unten zur Hüfte"]),
        ex("close_pulldown", "Latzug eng (Untergriff)", .verticalPull, .cable, comp: true,
           cues: ["Schulterbreiter Untergriff", "Zur Brust ziehen", "Oben die Arme ganz strecken"]),
        ex("assisted_pullup", "Klimmzüge mit Band", .verticalPull, .bar, comp: true,
           cues: ["Band um die Stange und unter Knie oder Fuß", "Brust zur Stange", "Dünneres Band = mehr Fortschritt"]),
        ex("db_pullover", "Kurzhantel-Überzüge", .verticalPull, .dumbbell,
           cues: ["Quer auf der Bank, Hantel über der Brust", "Mit leicht gebeugten Armen hinter den Kopf", "Mit dem Rücken zurückziehen"]),
    ]

    // MARK: Arme

    private static let arms: [Exercise] = [
        ex("db_curl", "Kurzhantel-Curls", .biceps, .dumbbell,
           cues: ["Ellbogen am Körper", "Handflächen nach oben drehen", "Langsam ablassen"]),
        ex("barbell_curl", "Langhantel-Curls", .biceps, .barbell,
           cues: ["Schulterbreiter Griff", "Ohne Schwung aus dem Rücken", "Oben kurz anspannen"]),
        ex("hammer_curl", "Hammer-Curls", .biceps, .dumbbell,
           cues: ["Daumen zeigen nach oben", "Ellbogen bleiben ruhig", "Abwechselnd oder gleichzeitig"]),
        ex("cable_curl", "Kabel-Curls", .biceps, .cable,
           cues: ["Kabel von unten", "Konstante Spannung", "Oberarme senkrecht"]),
        ex("incline_curl", "Schrägbank-Curls", .biceps, .dumbbell, lvl: 1,
           cues: ["Bank auf 45–60 Grad", "Arme hängen hinter dem Körper", "Volle Dehnung unten"]),
        ex("chinup", "Klimmzüge im Untergriff", .biceps, .bar, lvl: 1, comp: true,
           cues: ["Schulterbreiter Untergriff", "Kinn über die Stange", "Kontrolliert ablassen"]),

        ex("pushdown", "Trizepsdrücken am Kabel", .triceps, .cable,
           cues: ["Ellbogen fest am Körper", "Nach unten ganz strecken", "Nur die Unterarme bewegen"]),
        ex("overhead_ext", "Überkopf-Trizepsstrecken (Kabel)", .triceps, .cable, avoid: [.shoulder],
           cues: ["Mit dem Rücken zum Kabel", "Seil über den Kopf nach vorne strecken", "Ellbogen zeigen nach vorne"]),
        ex("skullcrusher", "French Press (SZ-Stange)", .triceps, .barbell, lvl: 1,
           cues: ["Auf der Bank liegend", "Stange zur Stirn senken", "Oberarme bleiben still"]),
        ex("dips", "Dips (Barren)", .triceps, .bar, lvl: 1, comp: true, avoid: [.shoulder],
           cues: ["Oberkörper aufrecht für Trizeps", "Bis Oberarme etwa parallel", "Oben ganz strecken"]),
        ex("db_overhead", "Überkopf-Trizepsstrecken (Kurzhantel)", .triceps, .dumbbell, avoid: [.shoulder],
           cues: ["Hantel mit beiden Händen hinter den Kopf", "Ellbogen eng", "Nach oben strecken"]),
        ex("kickback", "Trizeps-Kickbacks", .triceps, .dumbbell,
           cues: ["Oberkörper vorgebeugt, Oberarm am Körper", "Unterarm nach hinten strecken", "Kurz halten"]),
        ex("diamond_pushup", "Enge Liegestütze", .triceps, .bodyweight,
           cues: ["Hände eng unter der Brust", "Ellbogen nah am Körper", "Zu schwer? Auf den Knien"]),
        ex("bench_dip", "Bank-Dips", .triceps, .bodyweight, avoid: [.shoulder],
           cues: ["Hände hinter dir auf der Bank", "Bis Oberarme parallel absenken", "Hüfte nah an der Bank"]),
    ]

    // MARK: Beine – Isolation

    private static let legsIso: [Exercise] = [
        ex("leg_ext", "Beinstrecker", .quadIso, .machine, avoid: [.knee],
           cues: ["Knie auf Höhe des Drehpunkts", "Oben kurz halten", "Langsam ablassen"]),
        ex("wall_sit", "Wandsitzen", .quadIso, .bodyweight, timed: true,
           cues: ["Rücken an der Wand", "Knie etwa 90 Grad", "Gleichmäßig atmen"]),

        ex("lying_leg_curl", "Beinbeuger liegend", .hamIso, .machine,
           cues: ["Polster knapp über der Ferse", "Hüfte bleibt auf der Bank", "Langsam zurück"]),
        ex("seated_leg_curl", "Beinbeuger sitzend", .hamIso, .machine,
           cues: ["Oberschenkel fest fixieren", "Ferse nach unten hinten ziehen", "Volle Bewegung"]),
        ex("slider_curl", "Leg Curls mit Handtuch", .hamIso, .bodyweight,
           cues: ["Rückenlage, Fersen auf einem Handtuch", "Hüfte hoch, Fersen zum Po ziehen", "Langsam wieder strecken"]),
        ex("nordic", "Nordic Hamstring Curls", .hamIso, .bodyweight, lvl: 2,
           cues: ["Fersen fixieren lassen", "Langsam nach vorne fallen lassen", "Mit den Händen abfangen"]),

        ex("hip_thrust", "Hip Thrust (Langhantel)", .glute, .barbell, comp: true,
           cues: ["Schultern auf der Bank, Stange auf der Hüfte (mit Polster)", "Hüfte nach oben strecken", "Oben Po fest anspannen"]),
        ex("cable_kickback", "Kabel-Kickbacks", .glute, .cable,
           cues: ["Manschette am Fuß", "Bein gestreckt nach hinten führen", "Kein Hohlkreuz"]),
        ex("abductor", "Abduktoren-Maschine", .glute, .machine,
           cues: ["Oberkörper leicht nach vorne", "Beine nach außen drücken", "Langsam zurück"]),
        ex("db_hip_thrust", "Hip Thrust (Kurzhantel)", .glute, .dumbbell, comp: true,
           cues: ["Hantel auf die Hüfte legen", "Kinn zur Brust", "Oben 1 Sekunde halten"]),
        ex("glute_bridge", "Glute Bridge", .glute, .bodyweight,
           cues: ["Rückenlage, Füße nah am Po", "Hüfte hoch bis zur Linie", "Einbeinig ist schwerer"]),

        ex("standing_calf", "Wadenheben stehend (Maschine)", .calves, .machine,
           cues: ["Fußballen auf der Kante", "Ganz nach oben, ganz nach unten", "Unten kurz dehnen"]),
        ex("seated_calf", "Wadenheben sitzend", .calves, .machine,
           cues: ["Polster auf den Knien", "Langsam und vollständig", "Oben halten"]),
        ex("db_calf", "Wadenheben mit Kurzhanteln", .calves, .dumbbell,
           cues: ["Auf einer Stufe stehen", "Hanteln seitlich halten", "Volle Bewegung"]),
        ex("bw_calf", "Einbeiniges Wadenheben", .calves, .bodyweight,
           cues: ["Auf einer Stufe, eine Hand an der Wand", "Langsam hoch und runter", "Beide Seiten"]),
    ]

    // MARK: Rumpf

    private static let core: [Exercise] = [
        ex("cable_crunch", "Kabel-Crunches", .core, .cable,
           cues: ["Kniend vor dem Kabelzug, Seil am Kopf", "Rücken nach unten einrollen", "Hüfte bleibt still"]),
        ex("hanging_leg_raise", "Beinheben hängend", .core, .bar, lvl: 1,
           cues: ["An der Stange hängen", "Knie oder Beine ohne Schwung hochziehen", "Becken nach oben kippen"]),
        ex("plank", "Unterarmstütz (Plank)", .core, .bodyweight, timed: true,
           cues: ["Ellbogen unter den Schultern", "Po und Bauch anspannen", "Körper in einer Linie"]),
        ex("pallof", "Pallof Press", .core, .cable,
           cues: ["Seitlich zum Kabel stehen", "Griff vor der Brust nach vorne drücken", "Nicht verdrehen lassen"]),
        ex("dead_bug", "Dead Bug", .core, .bodyweight,
           cues: ["Rückenlage, Arme und Beine nach oben", "Gegengleich Arm und Bein strecken", "Unterer Rücken bleibt am Boden"]),
        ex("side_plank", "Seitstütz", .core, .bodyweight, timed: true,
           cues: ["Ellbogen unter der Schulter", "Hüfte hoch halten", "Beide Seiten"]),
        ex("ab_wheel", "Ab Wheel Rollout", .core, .bodyweight, lvl: 2, avoid: [.lowerBack],
           cues: ["Kniend starten", "Langsam nach vorne rollen", "Kein Durchhängen im Rücken"]),
    ]
    // MARK: Weitere Übungen (mehr Auswahl für Generator und Übungswechsel)

    private static let extra: [Exercise] = [
        ex("smith_squat", "Kniebeuge an der Multipresse", .squat, .machine, comp: true, avoid: [.knee],
           cues: ["Füße etwas vor der Stange", "Kontrolliert tief, Knie in Zehenrichtung", "Über die ganze Fußsohle hochdrücken"]),
        ex("sumo_squat", "Sumo-Kniebeuge (Kurzhantel)", .squat, .dumbbell, comp: true,
           cues: ["Breiter Stand, Fußspitzen nach außen", "Hantel hängt zwischen den Beinen", "Knie nach außen drücken, Oberkörper aufrecht"]),
        ex("kb_swing", "Kettlebell Swing", .hinge, .dumbbell, lvl: 1, comp: true, avoid: [.lowerBack],
           cues: ["Aus der Hüfte schwingen, nicht aus den Armen", "Unten Hüfte weit nach hinten", "Oben Po fest anspannen, Körper gerade"]),
        ex("good_morning", "Good Morning", .hinge, .barbell, lvl: 2, comp: true, avoid: [.lowerBack],
           cues: ["Stange wie bei der Kniebeuge auf dem Rücken", "Knie leicht gebeugt, Hüfte nach hinten", "Leichtes Gewicht, Rücken immer gerade"]),
        ex("sumo_deadlift", "Sumo-Kreuzheben", .hinge, .barbell, lvl: 1, comp: true, avoid: [.lowerBack],
           cues: ["Sehr breiter Stand, Griff innen", "Knie nach außen, Brust raus", "Mit den Beinen den Boden wegdrücken"]),
        ex("trap_bar", "Kreuzheben mit Trap-Bar", .hinge, .barbell, lvl: 1, comp: true,
           cues: ["In der Mitte der Sechseck-Stange stehen", "Griffe seitlich, Rücken gerade", "Hüfte und Knie gleichzeitig strecken"]),
        ex("reverse_lunge", "Ausfallschritte rückwärts (Kurzhanteln)", .lunge, .dumbbell, comp: true,
           cues: ["Großer Schritt nach hinten", "Vorderes Knie bleibt über dem Fuß", "Schonender für die Knie als vorwärts"]),
        ex("bb_walking_lunge", "Walking Lunges (Langhantel)", .lunge, .barbell, lvl: 2, comp: true, avoid: [.knee],
           cues: ["Stange auf dem oberen Rücken", "Im Gehen abwechselnd Ausfallschritte", "Oberkörper aufrecht, ruhiges Tempo"]),

        ex("smith_bench", "Bankdrücken an der Multipresse", .horizontalPush, .machine, comp: true,
           cues: ["Bank so stellen, dass die Stange über der unteren Brust ist", "Schulterblätter zusammen", "Kontrolliert ablassen"]),
        ex("decline_db", "Negativ-Bankdrücken (Kurzhantel)", .horizontalPush, .dumbbell, lvl: 1, comp: true,
           cues: ["Bank leicht nach unten geneigt, Beine fixiert", "Hanteln zur unteren Brust", "Betont die untere Brust"]),
        ex("floor_press", "Floor Press (Kurzhantel)", .horizontalPush, .dumbbell, comp: true,
           cues: ["Rückenlage am Boden", "Oberarme kurz am Boden ablegen", "Schonend für die Schultern"]),
        ex("incline_pushup", "Liegestütze erhöht (Hände auf Bank)", .horizontalPush, .bodyweight, comp: true,
           cues: ["Hände auf Bank oder Tisch", "Körper bleibt gerade", "Leichter als normale Liegestütze"]),
        ex("decline_pushup", "Liegestütze mit erhöhten Füßen", .horizontalPush, .bodyweight, lvl: 1, comp: true,
           cues: ["Füße auf Bank oder Stuhl", "Körper bleibt gerade", "Betont die obere Brust und Schultern"]),
        ex("arnold", "Arnold Press", .verticalPush, .dumbbell, lvl: 1, comp: true, avoid: [.shoulder],
           cues: ["Start mit Handflächen zu dir", "Beim Hochdrücken nach außen drehen", "Langsam zurückdrehen"]),
        ex("smith_ohp", "Schulterdrücken an der Multipresse", .verticalPush, .machine, comp: true, avoid: [.shoulder],
           cues: ["Sitzend, Stange vor dem Gesicht", "Bis Kinnhöhe absenken", "Rücken an der Lehne"]),
        ex("incline_fly", "Schrägbank-Flys (Kurzhantel)", .chestIso, .dumbbell, avoid: [.shoulder],
           cues: ["Bank auf 30 Grad", "Arme leicht gebeugt im Bogen öffnen", "Betont die obere Brust"]),
        ex("low_cable_fly", "Cable Flys von unten", .chestIso, .cable,
           cues: ["Kabel unten einstellen", "Im Bogen nach oben vor die Brust führen", "Oben kurz anspannen"]),
        ex("front_raise", "Frontheben (Kurzhantel)", .shoulderIso, .dumbbell,
           cues: ["Arme gestreckt vor dem Körper heben", "Bis Schulterhöhe", "Ohne Schwung"]),
        ex("upright_row", "Aufrechtes Rudern am Kabel", .shoulderIso, .cable, lvl: 1, avoid: [.shoulder],
           cues: ["Stange nah am Körper hochziehen", "Ellbogen führen, bis Brusthöhe", "Nicht höher als die Schultern"]),
        ex("cable_rear_fly", "Reverse Flys am Kabel", .rearDelt, .cable,
           cues: ["Kabel über Kreuz greifen", "Arme seitlich nach außen ziehen", "Schulterblätter zusammen"]),
        ex("lying_rear_raise", "Seitheben vorgebeugt auf der Schrägbank", .rearDelt, .dumbbell,
           cues: ["Bauchlage auf der Schrägbank", "Arme seitlich heben", "Leichte Gewichte"]),

        ex("tbar_row", "T-Bar-Rudern", .horizontalPull, .barbell, lvl: 1, comp: true, avoid: [.lowerBack],
           cues: ["Über der Stange stehen, Rücken gerade", "Griff zur Brust ziehen", "Schulterblätter zusammen"]),
        ex("machine_row", "Rudern an der Maschine", .horizontalPull, .machine, comp: true,
           cues: ["Brust an das Polster", "Griffe nach hinten ziehen", "Langsam zurück"]),
        ex("incline_db_row", "Rudern auf der Schrägbank (Kurzhantel)", .horizontalPull, .dumbbell, comp: true,
           cues: ["Bauchlage auf der Schrägbank", "Hanteln zur Hüfte ziehen", "Schont den unteren Rücken"]),
        ex("reverse_row", "Langhantelrudern im Untergriff", .horizontalPull, .barbell, lvl: 1, comp: true, avoid: [.lowerBack],
           cues: ["Untergriff, Oberkörper vorgebeugt", "Stange zum Bauchnabel", "Betont den unteren Latissimus"]),
        ex("straight_arm", "Überzüge am Kabel (gestreckte Arme)", .verticalPull, .cable,
           cues: ["Arme fast gestreckt", "Stange im Bogen zu den Oberschenkeln ziehen", "Latissimus spüren"]),
        ex("vbar_pulldown", "Latzug mit V-Griff", .verticalPull, .cable, comp: true,
           cues: ["Enger Neutralgriff", "Zur oberen Brust ziehen", "Ellbogen nah am Körper"]),

        ex("preacher_curl", "Scott-Curls (SZ-Stange)", .biceps, .barbell,
           cues: ["Oberarme auf dem Polster", "Nicht ganz durchstrecken", "Langsam ablassen"]),
        ex("concentration_curl", "Konzentrationscurls", .biceps, .dumbbell,
           cues: ["Sitzend, Ellbogen am Oberschenkel", "Nur der Unterarm bewegt sich", "Oben kurz anspannen"]),
        ex("ez_curl", "SZ-Curls", .biceps, .barbell,
           cues: ["SZ-Stange schont die Handgelenke", "Ellbogen am Körper", "Ohne Schwung"]),
        ex("rope_hammer", "Hammer-Curls am Kabel (Seil)", .biceps, .cable,
           cues: ["Seil mit Neutralgriff", "Ellbogen bleiben ruhig", "Konstante Spannung"]),
        ex("machine_curl", "Bizeps-Maschine", .biceps, .machine,
           cues: ["Ellbogen auf Höhe des Drehpunkts", "Volle Bewegung", "Langsam zurück"]),
        ex("close_grip_bench", "Enges Bankdrücken", .triceps, .barbell, lvl: 1, comp: true,
           cues: ["Griff etwa schulterbreit", "Ellbogen nah am Körper", "Stange zur unteren Brust"]),
        ex("rope_pushdown", "Trizepsdrücken mit Seil", .triceps, .cable,
           cues: ["Seil nach unten drücken", "Unten die Enden auseinanderziehen", "Ellbogen bleiben am Körper"]),
        ex("machine_tri", "Trizeps-Maschine", .triceps, .machine,
           cues: ["Oberarme auf dem Polster", "Ganz strecken", "Kontrolliert zurück"]),

        ex("standing_leg_curl", "Beinbeuger stehend (einbeinig)", .hamIso, .machine,
           cues: ["Hüfte bleibt am Polster", "Ferse zum Po ziehen", "Beide Seiten"]),
        ex("sl_glute_bridge", "Glute Bridge einbeinig", .glute, .bodyweight, lvl: 1,
           cues: ["Ein Bein gestreckt in der Luft", "Hüfte hochdrücken", "Oben kurz halten"]),
        ex("leg_press_calf", "Wadenheben an der Beinpresse", .calves, .machine,
           cues: ["Fußballen unten auf der Platte", "Knie fast gestreckt", "Volle Bewegung"]),
        ex("smith_calf", "Wadenheben an der Multipresse", .calves, .machine,
           cues: ["Fußballen auf einer Stufe", "Ganz nach oben, ganz nach unten", "Oben kurz halten"]),

        ex("russian_twist", "Russian Twist", .core, .bodyweight,
           cues: ["Sitzend, Oberkörper leicht zurück", "Von Seite zu Seite drehen", "Mit Gewicht schwerer"]),
        ex("mountain_climber", "Mountain Climbers", .core, .bodyweight,
           cues: ["Liegestützposition", "Knie abwechselnd zur Brust", "Hüfte bleibt tief"]),
        ex("bicycle_crunch", "Fahrrad-Crunches", .core, .bodyweight,
           cues: ["Rückenlage, Hände am Kopf", "Ellbogen zum gegenüberliegenden Knie", "Langsam und kontrolliert"]),
        ex("reverse_crunch", "Reverse Crunches", .core, .bodyweight,
           cues: ["Rückenlage, Knie gebeugt", "Becken zur Brust einrollen", "Langsam ablassen"]),
        ex("knee_raise_dip", "Knieheben am Barren", .core, .bar,
           cues: ["Auf den Unterarmen am Barren stützen", "Knie zur Brust ziehen", "Ohne Schwung"]),
        ex("farmers_walk", "Farmer's Walk", .core, .dumbbell, timed: true,
           cues: ["Schwere Hanteln seitlich halten", "Aufrecht gehen, Bauch fest", "Zeit oder Strecke steigern"]),
    ]
    // MARK: E-Gym (smarte Geräte – Gewicht und Sitz stellen sich automatisch ein)

    private static let egym: [Exercise] = [
        ex("egym_crunch", "E-Gym Bauchtrainer", .core, .egym,
           cues: ["Am Gerät einloggen – Sitz und Gewicht stellen sich ein", "Oberkörper kontrolliert nach vorne einrollen", "Dem Tempo-Balken auf dem Display folgen"]),
        ex("egym_back", "E-Gym Rückentrainer", .hinge, .egym,
           cues: ["Rücken an das Polster, Füße fest", "Oberkörper nach hinten strecken", "Langsam zurück, nicht ins Hohlkreuz"]),
        ex("egym_leg_ext", "E-Gym Beinstrecker", .quadIso, .egym, avoid: [.knee],
           cues: ["Knie auf Höhe des Drehpunkts", "Beine strecken, oben kurz halten", "Kontrolliert zurück"]),
        ex("egym_leg_curl", "E-Gym Beinbeuger", .hamIso, .egym,
           cues: ["Oberschenkel fixiert", "Fersen nach hinten unten ziehen", "Langsam zurück"]),
        ex("egym_row", "E-Gym Rudermaschine", .horizontalPull, .egym, comp: true,
           cues: ["Brust an das Polster", "Griffe zum Körper ziehen, Schulterblätter zusammen", "Arme kontrolliert strecken"]),
        ex("egym_chest", "E-Gym Brustpresse", .horizontalPush, .egym, comp: true,
           cues: ["Rücken an die Lehne", "Griffe nach vorne drücken", "Langsam zurück bis zur Dehnung"]),
        ex("egym_rotation", "E-Gym Rumpf (Rotation)", .core, .egym,
           cues: ["Becken bleibt fest, nur der Oberkörper dreht", "Kontrolliert zur Seite drehen", "Beide Seiten trainieren"]),
        ex("egym_pulldown", "E-Gym Latzug", .verticalPull, .egym, comp: true,
           cues: ["Oberschenkel unter den Polstern", "Griffe zur oberen Brust ziehen", "Oben die Arme ganz strecken"]),
        ex("egym_leg_press", "E-Gym Beinpresse", .squat, .egym, comp: true,
           cues: ["Füße hüftbreit auf der Platte", "Knie in Richtung Zehen", "Nicht ganz durchstrecken"]),
    ]
}

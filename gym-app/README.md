# GymPlan – iOS-App (SwiftUI, Liquid Glass)

Native iPhone-App fürs Gym: erstellt dir automatisch einen Trainingsplan und speichert Gewicht und Wiederholungen jedes Satzes, damit du deinen Fortschritt siehst. Das Design nutzt das echte **Liquid Glass** von iOS 26 (`glassEffect`, Glas-Buttons, schwebende Tab-Leiste).

## Funktionen

**Plan-Generator** (beim ersten Start oder unter Plan → „Neu erstellen“)
- **Ziel:** Muskelaufbau, Maximalkraft, Fettabbau oder Fitness. Danach richten sich Sätze, Wiederholungen und Pausen.
- **Erfahrung:** Anfänger, Fortgeschritten oder Profi. Anfänger bekommen mehr Maschinen, Profis mehr Sätze und schwerere Übungen.
- **Trainingstage:** 2–6 Wochentage frei wählbar. Das Split ergibt sich automatisch:
  - 2 Tage: Ganzkörper A/B
  - 3 Tage: Ganzkörper A/B/C (Anfänger) oder Push/Pull/Beine
  - 4 Tage: Ober-/Unterkörper
  - 5 Tage: Push/Pull/Beine + Ober/Unter
  - 6 Tage: Push/Pull/Beine ×2
- **Zeit pro Training:** 30–90 Minuten. Die Zahl der Übungen wird passend zur Zeit (inkl. Pausen und Aufwärmen) gewählt.
- **Ausrüstung:** Fitnessstudio, Kurzhanteln zuhause oder nur Körpergewicht.
- **Schwerpunkt:** Brust & Schultern, Beine & Po, Arme oder Rücken. Dafür gibt es zusätzliche Übungen und einen Satz mehr.
- **Beschwerden:** Knie, Schulter, unterer Rücken. Belastende Übungen werden durch schonendere ersetzt.
- **Plandauer:** 4, 8 oder 12 Wochen oder offen. Jede 4. Woche ist eine Entlastungswoche.
- Vorschau des Plans, bevor du ihn erstellst.

**Aufbau selbst wählen** (im Generator): Automatisch, Ganzkörper, Oberkörper/Unterkörper, Push/Pull/Beine, Push/Pull/Beine/Arme oder klassischer Split (Brust, Rücken, Beine, Schultern, Arme).

**Abwechslung & Methoden** (Generator oder Plan → „Abwechslung & Methoden“, jederzeit änderbar):
- **Übungswechsel:** Wenig (immer gleich), Mittel (Zusatzübungen wechseln alle 4 Wochen) oder Viel (alle 2 Wochen). Die ersten beiden Grundübungen eines Tages bleiben für die Progression gleich. Von Hand getauschte Übungen bleiben fest.
- **Wiederholungen in Wellen:** Grundübungen im 4-Wochen-Block schwer → mittel → Volumen → Entlastung. Das Gewicht wird aus deiner bisher besten Leistung berechnet.
- **Supersätze:** Gegenspieler (Bizeps/Trizeps, Brust/hintere Schulter, Beinstrecker/-beuger …) direkt nacheinander, nur 15 s Pause dazwischen.
- **Drop-Sätze:** Nach dem letzten Satz einer Isolationsübung sofort mit ca. 25 % weniger Gewicht weiter (D).

**Plan anpassen:** Übung tauschen (passende Alternativen), Sätze ändern, Reihenfolge ändern, Übungen hinzufügen oder entfernen.

**Training**
- Gewicht und Wiederholungen je Satz eintragen, Satz abhaken (deutsches Komma geht: `62,5`).
- Vorschlag aus dem letzten Training (doppelte Progression): Hast du überall die obere Wiederholungszahl geschafft, schlägt die App mehr Gewicht vor. Sonst steigerst du zuerst die Wiederholungen.
- „Letztes Mal: 60 kg × 10 · 10 · 9“ direkt bei der Übung.
- Pausen-Timer mit −15 s / +15 s / Überspringen. Mitteilung mit Ton und Vibration, wenn die Pause vorbei ist (auch bei gesperrtem iPhone).
- Display bleibt an. Training lässt sich minimieren und später fortsetzen, auch nach einem Neustart der App.
- Zusammenfassung mit Dauer, Sätzen, Volumen und **neuen Bestleistungen**.

**Laufen & freies Training** (Karte auf „Heute“)
- **Herzzonentraining** (Zone 1–5 wählen, Coach sagt „schneller“ / „langsamer“), **freier Lauf**, **Long Run** (Streckenziel, Zone 2–3), **Intervalllauf** (7 Vorlagen oder eigenes Intervall) und **Spaziergang**.
- Jeweils **draußen** mit GPS, Karte und Kilometer-Zeiten oder auf dem **Laufband**: Geschwindigkeit mit + / − einstellen, daraus berechnet die App Strecke und Tempo.
- **Krafttraining frei:** Übungen selbst wählen und Gewicht/Wiederholungen eintragen.
- **E-Gym Zirkel:** Bauchtrainer, Rückentrainer, Beinstrecker, Beinbeuger, Rudermaschine, Brustpresse, Rumpf (Rotation), Latzug, Beinpresse – Geräte an- und abwählen, 1–3 Runden, 45 s Wechselpause. Gewicht vom Display eintragen; Vorschlag, Bestleistungen und Fortschritt je Gerät wie bei allen Übungen.
- **Freies Training:** Radfahren (draußen oder Ergometer), Wandern, Schwimmen, Fußball, HIIT, Crosstrainer, Rudergerät, Yoga, Sonstiges.
- **Puls live** von der Garmin Forerunner („Herzfrequenz übertragen“) oder einem Brustgurt per Bluetooth, mit Pulszonen, Zeit pro Zone und Ø-/Max-Puls. Maximalpuls in den Einstellungen.
- **Sprach-Coach:** Abschnitte, Kilometer, Puls und Ziele – auch bei gesperrtem iPhone, mit Live-Aktivität auf Sperrbildschirm und Dynamic Island.
- Kalorien nach Puls (Keytel), sonst nach Strecke. Einheiten zählen fürs Kalorienziel und landen in Apple Health.

**Fortschritt**
- Wochenvolumen (Diagramm), Trainings gesamt, Wochen in Folge, Bestleistungen.
- Je Übung ein Diagramm: geschätztes 1RM (Epley), Höchstgewicht, Volumen, Wiederholungen. Dazu alle Einheiten.
- Körpergewicht eintragen, mit Verlauf.
- Trainingsverlauf mit Details, Einträge lassen sich löschen.

**Essen** (eigener Tab)
- Essensplan für die nächsten 10 Tage, passend zu deinem Gym-Plan: **Trainingstage** bekommen mehr Kalorien und einen Snack nach dem Training mit Kohlenhydraten. An **Ruhetagen** gibt es beim Abnehmen kohlenhydratärmere Gerichte.
- **46 Gerichte mit Fotos:** die 31 aus TorwartFit plus 15 neue (z. B. Teriyaki-Bowl, Vollkorn-Bolognese, Burrito-Bowl, Linsen-Dal, Gnocchi-Pfanne, Protein-Porridge, Bananen-Shake). Keine Garnelen.
- Portionen werden automatisch auf dein Kalorienziel skaliert, mit Zutatenmengen und Zubereitung.
- Mahlzeiten abhaken, Gerichte tauschen, sonstiges Essen eintragen (auswärts, Snacks).
- Tagesbilanz: Kalorien, Eiweiß, Kohlenhydrate.
- Einkaufsliste für 3, 7 oder 10 Tage, abhaken und teilen.

**Gewichtsziel** (Essen → 🎯, Fortschritt → Körpergewicht oder Einstellungen)
- Startgewicht, Zielgewicht und Zieldatum, Größe, Alter, Geschlecht und Alltagsaktivität. Vorausgefüllt mit deinen Werten aus TorwartFit.
- Daraus entstehen das Kalorienziel (Mifflin-St Jeor, Defizit aus dem Zieldatum, 300–900 kcal), der Trainingstag-Bonus und das Eiweißziel (1,8 g/kg).
- Live-Vorschau beim Bearbeiten, mit Warnung, wenn das Ziel zu ehrgeizig ist.
- **Automatik:** Jeden Montag wird dein tatsächliches Tempo der letzten 4 Wochen mit dem Plan verglichen und die Hälfte der Abweichung ausgeglichen (±300 kcal).
- Gewichtsverlauf mit Soll-Linie, Fortschrittsbalken, Tempo pro Woche und Prognose, wann du das Ziel erreichst.

**Übungen:** 139 Übungen (inkl. 9 E-Gym-Geräte) nach Muskelgruppe, jede mit echten Fotos (Start ⇄ Ende), Suche, Ausführungstipps und deinem Fortschritt.

**Im Training außerdem**
- **Aufwärmsätze** (A) für die ersten beiden schweren Grundübungen, z. B. 50 % × 8 und 75 % × 4. Sie zählen nicht in die Statistik und lassen sich in den Einstellungen abschalten.
- **Scheiben-Rechner** für Langhantel-Übungen (Menü „…“ an der Übung): zeigt, welche Scheiben pro Seite auf die Stange gehören.
- **Live-Aktivität:** Pausen-Countdown, nächster Satz und Trainingszeit auf dem Sperrbildschirm und in der Dynamic Island.

**Apple Health & Garmin** (Einstellungen → Apple Health): In Garmin Connect unter Einstellungen → Apple Health alles einschalten. Dann übernimmt GymPlan:
- **Gewicht** von Waage oder Garmin (eigene Einträge haben Vorrang).
- **Schritte und aktive Kalorien** – das Kalorienziel rechnet mit deinem gemessenen Alltagsverbrauch (Ø 7 Tage, ohne Trainings) statt mit einer Schätzung. Abschaltbar im Gewichtsziel.
- **Trainings der Uhr:** Läufe, Rad und alles andere zählen am jeweiligen Tag mit der Hälfte ihres echten Verbrauchs fürs Kalorienziel und erscheinen im Fortschritt unter „Von der Uhr“.
- **Puls beim Krafttraining:** Zeichnest du auf der Forerunner parallel „Krafttraining“ auf, ordnet GymPlan Ø- und Max-Puls und Kalorien deinem Training zu. Dann „GymPlan-Trainings in Health speichern“ ausschalten, sonst steht das Training doppelt in Health.

**KI-Coach** (Heute → ✨ oben links): Fragen zu Training und Ernährung mit deinen echten Daten, dazu ein **Wochenrückblick** und **Essen per Foto** (Kalorien- und Eiweißschätzung). Braucht einen eigenen API-Schlüssel von console.anthropic.com (Einstellungen → KI-Coach). Jede Antwort kostet ein paar Cent.

**Aus TorwartFit übernehmen** (Einstellungen → Daten): In TorwartFit unter Profil → Backup exportieren, Datei in „Dateien“ sichern, hier auswählen. Übernommen werden Gewichtsverlauf, Gym-Trainings mit Gewichten und Wiederholungen (damit die Progression nicht bei null startet) sowie Körperdaten und Gewichtsziel.

**Tagesform** (Heute): Schlaf der letzten Nacht, Ruhepuls und HRV von der Garmin (über Apple Health) im Vergleich zu deinem 14-Tage-Schnitt ergeben eine Zahl von 0–100. Bei schlechter Erholung schlägt die App ein leichteres Training vor (Knopf „Leichter“: ein Satz weniger, ca. 10 % weniger Gewicht).

**Körpermaße & Fortschrittsfotos** (Fortschritt): Bauch, Brust, Hüfte, Oberarm, Oberschenkel, Körperfett mit Verlauf und Veränderung; Fotos vorne/seitlich/hinten mit Vorher-/Nachher-Vergleich.

**Automatisches Backup** (Einstellungen): Ordner in iCloud Drive wählen – täglich eine Sicherung (die letzten 14 bleiben) plus Fortschrittsfotos im Unterordner „Fotos“.

**Ablauf-Erinnerung:** Mit kostenlosem Apple-Konto läuft die App nach 7 Tagen ab. GymPlan liest das Datum aus, zeigt es in den Einstellungen und erinnert am Vortag (19 Uhr) und am Ablauftag.

**Sätze pro Muskel** (Fortschritt): Körper-Grafik vorne/hinten und Balken mit Zielbereich je Muskel (letzte 7 Tage). Grundübungen zählen für Nebenmuskeln halb.

**Kraftziele & Kraftlevel** (Fortschritt): Ziel wie „Bankdrücken 100 kg“ mit Fortschritt und Prognose; Kraftlevel (Einsteiger bis Elite) für Bankdrücken, Kniebeuge, Kreuzheben, Schulterdrücken, Rudern, Beinpresse – im Verhältnis zum Körpergewicht.

**Läufe im Wochenplan** (Plan): feste Läufe (z. B. Mi Zone 2, Sa Long Run) – mit Start-Karte auf „Heute“, blauem Punkt in der Woche, Erinnerung und Kalorien.

**Trainings-Erinnerung** (Einstellungen): an Trainings- und Lauftagen zur Wunschzeit.

**Essen:** Barcode scannen (OpenFoodFacts) mit Grammangabe; eigene Rezepte, Favoriten (♥ im Rezept – kommen öfter dran) und Ausschlüsse („kein Lachs“) unter 📖; Wasser-Tracker mit Tagesziel.

**Siri & Kurzbefehle:** „Starte mein Training mit GymPlan“, „Wie viele Kalorien habe ich noch in GymPlan“, „Trag ein Glas Wasser in GymPlan ein“, „Wie ist meine Tagesform in GymPlan“.

**Teilen:** Training oder Lauf als Bild (Zusammenfassung, Verlauf).

**Abzeichen** (Fortschritt): Trainings, Wochen-Serien, Bestleistungen, Kilometer, Tonnen, abgenommene Kilos, E-Gym, Frühaufsteher.

**Einstellungen:** Backup exportieren und importieren (JSON), Pausen-Mitteilung, alle Daten löschen. Alles bleibt lokal auf dem iPhone.

## Voraussetzungen
- Mac mit **Xcode 26** oder neuer (für Liquid Glass)
- iPhone mit **iOS 26** oder neuer
- Apple-ID (kostenlos reicht)

## Installation
Wie bei TorwartFit:

```bash
cd gym-app
./build-and-install.sh
```

Oder von Hand: `gym-app/GymPlan.xcodeproj` öffnen → Target **GymPlan** → *Signing & Capabilities* → dein Team wählen → iPhone oben auswählen → ▶︎.

Beim ersten Start auf dem iPhone: Einstellungen → Allgemein → VPN & Geräteverwaltung → deiner Apple-ID vertrauen.

Wenn der Bundle Identifier `de.timo.gymplan` belegt ist, ändere ihn in Xcode und im Skript (`BUNDLE_ID`).

**Kompilierfehler?** Die Meldung kopieren und mir schicken – ich korrigiere sie.

## Aufbau
```
GymPlan/
  App/     App-Start, Tabs, Pausen-Mitteilung, Design (Hintergrund, Glas-Karten, Chips)
  Model/   Datenmodell, Übungsbibliothek, Plan-Generator, Store (Progression, Statistik, Speichern),
           Nutrition (Kalorienziel, Essensplan, Einkaufsliste)
  Services/ Apple Health, Claude-Client, Schlüsselbund, Live-Aktivität, TorwartFit-Import
  Views/   Heute, Plan, Generator, Training, Essen, Gewichtsziel, Fortschritt, Übungen, Coach, Einstellungen
  Resources/recipes.json   46 Rezepte mit Zutaten, Nährwerten und Zubereitung
  Assets.xcassets/  App-Icon, Akzentfarbe, Food/ (46 Fotos), Exercises/ (260 Übungsfotos)
GymPlanWidget/  Live-Aktivität (Sperrbildschirm, Dynamic Island)
Shared/         Daten der Live-Aktivität (App und Widget nutzen sie gemeinsam)
```

Übungsfotos: [Free Exercise DB](https://github.com/yuhonas/free-exercise-db) (gemeinfrei).

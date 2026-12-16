---
name: gehirn-pflegen
description: Wöchentliche Pflege des Second Brain in diesem Vault. Verwenden bei „Führe den Skill gehirn-pflegen aus“, „Gehirn pflegen“, „Memory aufräumen“ oder wenn „Letzte Pflege“ in Memory/MEMORY.md älter als sieben Tage ist.
---

# Gehirn pflegen

Ziel: `Memory/` bleibt aktuell, schlank und richtig verlinkt. **Lösche nichts.** Weder Dateien noch Inhalte: Veraltetes wandert in den Verlauf.

## Ablauf

1. `Memory/MEMORY.md` lesen und dann jede Datei in `Memory/` einzeln öffnen.
2. Je Datei prüfen, ob der Abschnitt „## Stand“ noch stimmt. Abgleichen mit neueren Notizen im Vault (z. B. `Wissen/`, `Tagesnotizen/`, `Trading/Challenge.md`, `Trading/Auswertungen/`). Was erledigt oder überholt ist, mit Datum unter „## Verlauf“ verschieben. Das Datum unter „Stand“ auf heute setzen, wenn sich etwas geändert hat.
3. Doppeltes zusammenführen: Steht dasselbe in zwei Dateien, an der passenden Stelle behalten und in der anderen durch einen `[[Link]]` ersetzen. Ganze Dateien nicht löschen; eine überflüssige Datei bekommt oben den Hinweis „Zusammengeführt in [[…]]“ und fliegt aus der Übersicht.
4. Neue Seiten in `Wissen/` in `Memory/MEMORY.md` aufnehmen, falls sie fehlen.
5. `Memory/MEMORY.md` unter 150 Zeilen halten, jede Zeile höchstens 150 Zeichen mit `[[Link]]`.
6. Tote Links finden: alle `[[…]]` in `Memory/` und `Wissen/` sammeln und prüfen, ob es eine passende Datei oder einen Ordner im Vault gibt (Obsidian löst Links über den Dateinamen ohne `.md` auf, auch mit Pfad wie `[[Trading/Challenge]]`). Tote Links nur melden, nicht stillschweigend ändern.
7. Beantwortete Punkte in `Memory/Offene Fragen.md` in den Verlauf verschieben.
8. Zum Schluss die erste Zeile von `Memory/MEMORY.md` auf `Letzte Pflege: <heutiges Datum TT.MM.JJJJ>` setzen.

## Bericht an mich

Kurz auf Deutsch: was aktualisiert, zusammengeführt oder in den Verlauf verschoben wurde, welche Links tot sind und welche Fragen noch offen sind.

## Nicht anfassen

Die Bereiche von Jarvis (`Profil.md`, `Start.md`, `Tagesnotizen/`, `Jarvis/`, `Trading/`, `Wissen/Gemerkt.md`) nur lesen, nicht umbenennen oder verschieben.

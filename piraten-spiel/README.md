# Sturmfrucht – Das Zeitalter der Piraten

3D-Piratenspiel fürs Handy, läuft im Browser. Welt, Figuren und Handlung sind eigenständig, im Geist klassischer Piraten-Anime.

- **Ablauf:** stranden, Teufelsfrucht essen (acht Früchte: eine zu Beginn, sieben versteckt, jederzeit wechselbar), Crew sammeln, fünf Marineanführer besiegen, Kartenstücke vereinen, Sternenende finden. Danach freies Spiel.
- **Welt:** 11 Inseln ohne Ladepausen, Tag und Nacht, Marine und Piratenjäger bekämpfen auch einander.
- **Dateien:** `js/core.js` Grundlagen, Ton · `js/world.js` Inseln, Meer, Himmel · `js/models.js` Figuren, Schiffe, Effekte · `js/post.js` Bildnachbearbeitung · `js/game.js` Kampf, KI, Seefahrt · `js/story.js` Handlung · `js/ui.js` Anzeige, Eingabe, Hauptschleife.
- **Starten:** `index.html` öffnen (three.js 0.147.0 und Schriften kommen aus dem Netz). Es gibt keinen Build-Schritt.
- **Balance:** Gegnerwerte in `foe()` und `spawnIsle()`, Erfahrung in `xpNeed()` (`js/game.js`), Fähigkeiten in `SK`.
- **Spielstand:** `localStorage`, Schlüssel `sturmfrucht-1`.

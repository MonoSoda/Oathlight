# Übergabe

Stand: Version **0.30** (Code 32) ist fertig, alle Prüfungen fehlerfrei. Sie liegt auf `main`. Die Übung wurde auf dem Handy gespielt und für gut befunden. Nächster großer Schritt: **Kapitel 7**.

Seit 0.30 gesammelt, noch ohne Version und noch nicht auf `main`: unauffälligere Zielmarken. Das liegt auf dem Zweig `main-s0f8rh`. Fehlt im eigenen Zweig der Abschnitt „Gesammelt für 0.31“ mit diesem Punkt, zuerst `git fetch origin main-s0f8rh && git merge --ff-only FETCH_HEAD` ausführen.

## So arbeiten wir

- Erst planen und mehrere Neuerungen sammeln, dann **eine größere Version** bauen. Keine APK zwischendurch. Wer etwas zeigen will, schickt ein Bild oder ein kurzes Video.
- Jede Neuerung einzeln sichern (Commit und Push auf den Arbeitszweig) und unter „Gesammelt für 0.31“ in `docs/als-naechstes.md` eintragen.
- Während des Bauens gezielt prüfen, was sich geändert hat. Alle Prüfungen laufen vor jeder Version.
- Bei Musik, Figuren und Oberflächen kurz zwei bis drei Varianten zeigen. Bei klaren Aufträgen direkt bauen.
- Knöpfe, Tafeln und Schrift (Jersey 15) sind entschieden. Neues folgt diesem Stil.

## Wo was steht

| Datei | Inhalt |
|---|---|
| `docs/als-naechstes.md` | Aufgaben und was in welcher Version kam |
| `docs/kampagne.md` | beschlossener Rahmen, Folgen der Entscheidungen |
| `docs/ideen.md` | Ideensammlung mit Geschichte und Figuren. **Bei Widerspruch gelten die beiden Dateien darüber** |
| `docs/voelker.md` | Völker und Truppen |
| `oathlight/scripts/levels.gd` | alle Karten als Zahlen. Die Orte werden mit `GROW` vergrößert |
| `oathlight/scripts/story.gd` | Reihenfolge, Szenen, Entscheidungen, Folgen |
| `oathlight/scripts/mission.gd` | Ablauf einer Mission, Sieg und Niederlage |
| `oathlight/scripts/selftest.gd` | alle Prüfungen und der Testspieler |

Nummern in `Levels.LIST` sind nicht die Kapitelnummern: `Story.PATH = [0, 4, 2, 1, 5, 6]`, 3 ist die Wellenburg, 7 die Übung.

## Entschieden für die Heldengruppe

Vier Generäle, vier Helden, alle Völker des Lichts. Am Ende stehen alle vier gemeinsam gegen Vharoth, das Heer dahinter.

| Kapitel | General | Held |
|---|---|---|
| 1 bis 4 | keiner | Tarin (Mensch), von Anfang an |
| 5, fertig | Ysmeth Halblicht | Sileth (Elfe) |
| 6, fertig | Merrowin der Zähler | Odrun (Zwergin) |
| 7 | Urshka Breitnarbe | **Rauna Grauwind** (Wölfin) |
| 8 | Qarrith, in Vharoths altem Turm | |
| 9 | Vharoth, Endkampf | |

Jeder Held stärkt Trupps in seiner Nähe, hat eine eigene Fähigkeit und muss in seinem Kapitel überleben. Vharoth verdient am Ende Mitleid.

## Kapitel 7: vorher fragen

Fest steht: Salzebene im Gewitter, Rauna gegen Urshka. Urshka ist stolz, hält ihr Wort und greift nie von hinten an. Rauna fürchtet ihre eigene Tierform. Nicht entschieden, bitte zuerst mit Auswahl fragen:

1. **Ablauf:** In der Ideensammlung bittet Urshka nach der Hälfte um ein Gespräch, weil sie erfährt, dass Vharoth ihr Volk opfern will. So übernehmen? Merrowin, der dort beide Seiten angreift, ist seit Kapitel 6 besiegt. Wer übernimmt das?
2. **Entscheidung:** die vierte und letzte. Mit Urshka kämpfen oder nicht? Folge im Endkampf.
3. **Wie Rauna dazukommt**, und ihre Fähigkeit. Naheliegend ist eine Verwandlung, die stark, aber riskant ist.
4. **Regel des Wetters:** Zum Beispiel zeigen Blitze kurz alles Versteckte. Offenes Feld, fast keine Verstecke.
5. **Kampf gegen Urshka:** anders als die Jagd (5) und das Buch (6), zum Beispiel ein ehrlicher Zweikampf.

## Muster für ein Kapitel mit General

Kapitel 6 ist die beste Vorlage. Kapitel 5 nutzt dieselben Stellen mit `hunt.gd`.

1. Karte als neuer Eintrag am Ende von `Levels.LIST`, damit alte Spielstände gültig bleiben.
2. `Story`: `PATH`, `GENERALS`, `card`, `opening`, Szene mit dem General, Entscheidung, Folge.
3. Eigene Klasse für den Ablauf (Vorlage `tally.gd`), eingehängt in `mission.gd` an allen Stellen mit `tally`: Aufbau, Start, Schritt, Ziele, Held (`_pal`, `_paired`), Ziel der Angriffe.
4. Anzeige in `bars.gd` und `minimap.gd`, verbunden in `main.gd`.
5. Speichern: Felder und Wiederherstellung in `save_game.gd`.
6. Truppenwerte in `squad.gd` (`KINDS`), Freischaltung in `roster.gd`, Figur in `werkzeug/figuren/style/k_troops.gd`, danach `werkzeug/figuren.sh name`.
7. Platz auf der Weltkarte in `world_map.gd`, Titelbildstufe kommt von `Story.stage()`.
8. Texte in `lang.gd`, eigene Prüfung in `selftest.gd` und Zeilen in `werkzeug/pruefen.sh`.

## Werkzeuge

```
bash werkzeug/einrichten.sh            # Godot und Python-Pakete nach /tmp/oathlight, unter einer Minute
bash werkzeug/laden.sh                 # übersetzt alles? "LADEN true"
bash werkzeug/pruefen.sh 'esse g --esse --level 6' 'k6 h --karte --level 6'
bash werkzeug/pruefen.sh alles         # rund zehn Minuten, im Hintergrund starten
STUFE=6 ZEIT=110 bash werkzeug/bots.sh # drei Testspiele für die Schwierigkeit
bash werkzeug/figuren.sh orc           # Figur neu backen
```

- `g` rechnet mit Bild, `h` ohne. Fingertipps gehen nur mit `g`. Während Prüfungen laufen, nichts unter `oathlight/` ändern.
- Harmlose Meldungen ohne Bild: „Cannot set a buffer on a Multimesh“, „resources still in use“, „buff.size() != len“.
- Der Rechner in der Cloud hat keinen Grafikchip. Bildraten dort nur untereinander vergleichen.
- Ansichten zum Prüfen: 823x707 (Fold aufgeklappt) und 930x378 (zugeklappt).

## Eine Version bauen

1. Versionsname in `project.godot`, Name und Code in `export_presets.cfg` erhöhen, `werkzeug/pruefen.sh alles`.
2. `bash werkzeug/einrichten.sh apk`, etwa 2 GB. Die Zustimmung zu den Android-SDK-Bedingungen liegt vor.
3. Den Schlüssel `oathlight-test.keystore` nach `oathlight/` legen und das Passwort als `OATH_KEY_PASS` setzen. Beides steckt im Schlüsselpaket, das der Auftraggeber hat und in den Chat hochlädt. **Nie einen neuen Schlüssel anlegen**, sonst lässt sich die App nicht mehr über die alte installieren.
4. `bash werkzeug/apk.sh`. Der Fingerabdruck muss mit dem der letzten APK in `download/` übereinstimmen.
5. Dateien in `download/` ersetzen, Bildtafeln neu bauen: `cd entwurf/github && python3 seiten.py roh /tmp/oathlight/seiten`. Alt-Texte in `README.md` und `docs/devlog/README.md` von Hand anpassen, `TROOPS.md` entsteht von selbst.
6. APK schicken, dann fragen, ob die Version auf `main` soll. GitHub-Releases sind aus der Cloud gesperrt.

## Offene Rückfragen

- Welches Profilbild: A Tarin, B Leuchtfeuer (Empfehlung) oder C Wappen? Liegen in `entwurf/github/profil`.
- Wie laufen Mittel (Ziel 120) und Ultra auf dem Handy?
- Kapitel 5: zu dunkel oder zu schwer? Kapitel 6: Der einfache Testspieler gewann zwei von sechs Spielen.
- Übung: Kommen auch die anderen Testspieler damit zurecht?
- Wie alt ist Tarin, wenn er schon Vharoths Hilferuf trug? Und soll Vharoth in den ersten Kapiteln schon vorkommen?

## Später

Zweite Stufe für erfahrene Trupps, Frostmagier, Steinschleuderer, Truppen auf der Burgmauer, Filmszene für den Endboss, Baumeister der Horde, Katapult und Rammbock im Feldzug, höhere Schwierigkeitsgrade.

Abgelehnt: breite Leiste unten, winzige Knöpfe, Pergament- und Römerlook, die zehn Texturpakete.

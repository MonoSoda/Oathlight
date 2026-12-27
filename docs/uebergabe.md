# Übergabe

Stand: Version **0.38** (Code 44). Neu sind der gemalte Prolog um Somnar, den Gott der Albträume, mit neuem Schluss der Musik, die Waffen der Hüter (Tarins Schwert, Vharoths violett brennende Glefe), das neue Ende in Kapitel 9 (Vharoth stellt sich Somnar und stirbt, Tarin schließt das Siegel), zwei Endbilder je nach Entscheidungen, angeglichene Texte in allen Kapiteln und neues Verhalten von Fuchs und Kauz. Der Feldzug ist mit neun Kapiteln vollständig. Nächster Schritt: Der Auftraggeber testet auf dem Handy, vor allem Prolog, Kapitel 9 und Akku. Offen ist die Frage, ob Somnar nach jedem Sieg am Horizont zu sehen sein und mit jedem Feuer kleiner werden soll.

**Als Nächstes geplant:** Geschichte und Missionen in einem eigenen Chat prüfen und vielleicht neu schreiben. Dafür zuerst `docs/geschichte-uebergabe.md` lesen.

**Neuer Plan (27. Dezember 2026):** `docs/plan-neue-geschichte.md` fasst den abgesprochenen Umbau von Geschichte, Missionen und Truppen zusammen. Die Geschichte ist freigegeben. Zuerst werden Kapitel 1 und 2 als Test gebaut, geplant in `docs/plan-kapitel-1-2.md`. Die Karten sind noch nicht freigegeben, gebaut ist nichts.

## So arbeiten wir

- Erst planen und mehrere Neuerungen sammeln, dann **eine größere Version** bauen. Keine APK zwischendurch. Wer etwas zeigen will, schickt ein Bild oder ein kurzes Video.
- Jede Neuerung einzeln sichern (Commit und Push auf den Arbeitszweig) und unter „Gesammelt für 0.39“ in `docs/als-naechstes.md` eintragen.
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
| `oathlight/scripts/selftest.gd` | alle Prüfungen |
| `oathlight/scripts/autoplay.gd` | der Testspieler, zugleich der Automodus der Optionen |

Nummern in `Levels.LIST` sind nicht die Kapitelnummern: `Story.PATH = [0, 4, 2, 1, 5, 6, 8, 9, 10]`, 3 ist die Wellenburg, 7 die Übung.

## Entschieden für die Heldengruppe

Vier Generäle, vier Helden, alle Völker des Lichts. Am Ende stehen alle vier gemeinsam gegen Vharoth, das Heer dahinter.

| Kapitel | General | Held |
|---|---|---|
| 1 bis 4 | keiner | Tarin (Mensch), von Anfang an |
| 5, fertig | Ysmeth Halblicht | Sileth (Elfe) |
| 6, fertig | Merrowin der Zähler | Odrun (Zwergin) |
| 7, fertig | Urshka Breitnarbe | **Rauna Grauwind** (Wölfin) |
| 8, fertig | Qarrith, in Vharoths altem Turm | Begleitung nach Wahl |
| 9, fertig | Vharoth, Endkampf | alle vier |

Jeder Held stärkt Trupps in seiner Nähe, hat eine eigene Fähigkeit und muss in seinem Kapitel überleben. Vharoth verdient am Ende Mitleid.

## Kapitel 9

Der Endkampf steht in `relief.gd` und weicht vom Muster ab: Sileth, Odrun und Rauna führt der Computer (`Relief.leads`), der Spieler steuert Tarin und eigene Trupps. Nur Tarin muss überleben. Prüfungen: `--feste --level 10`, mit `--allein` das zweite Ende. Der Testspieler hilft mit, mit `--faul` hilft er nie. Offen ist, wie es sich auf dem Handy anfühlt: Zahl der Hilferufe, Frist und Härte des letzten Teils sind bisher nur mit dem Testspieler abgestimmt.

## Muster für ein Kapitel mit General

Kapitel 6 ist die beste Vorlage. Kapitel 5 nutzt dieselben Stellen mit `hunt.gd`.

1. Karte als neuer Eintrag am Ende von `Levels.LIST`, damit alte Spielstände gültig bleiben.
2. `Story`: `PATH`, `GENERALS`, `card`, `opening`, Szene mit dem General, Entscheidung, Folge.
3. Eigene Klasse für den Ablauf (Vorlage `tally.gd`), eingehängt in `mission.gd` an allen Stellen mit `tally`: Aufbau, Start, Schritt, Ziele, Held (`_pal`, `_paired`), Ziel der Angriffe.
4. Anzeige in `bars.gd` und `minimap.gd`, verbunden in `main.gd`.
5. Speichern: Felder und Wiederherstellung in `save_game.gd`.
6. Truppenwerte in `squad.gd` (`KINDS`), Freischaltung in `roster.gd`, Figur in `werkzeug/figuren/style/k_troops.gd`, danach `werkzeug/figuren.sh name` und `werkzeug/fern.sh` (einfache Fassung für den weiten Blick, Liste `FAR` in `k_game.gd`).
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
5. Dateien in `download/` ersetzen, Bildtafeln neu bauen: `cd entwurf/github && python3 seiten.py roh /tmp/oathlight/seiten`. Die Bildbeschreibungen in `README.md` und im Tagebuch sowie `TROOPS.md` entstehen von selbst, neue Tafeln vorher in `docs/devlog/README.md` eintragen. Figurenbilder: `res://style/ganz.tscn`.
6. APK schicken, dann fragen, ob die Version auf `main` soll. GitHub-Releases sind aus der Cloud gesperrt.

## Offene Rückfragen

- Welches Profilbild: A Tarin, B Leuchtfeuer (Empfehlung) oder C Wappen? Liegen in `entwurf/github/profil`.
- Wie laufen Mittel (Ziel 120) und Ultra auf dem Handy?
- Kapitel 5: zu dunkel oder zu schwer? Kapitel 6: Der Testspieler gewinnt hier am seltensten, zuletzt drei von vier Spielen.
- Übung: Kommen auch die anderen Testspieler damit zurecht?
- Tarin ist Mitte zwanzig und trug Vharoths Hilferuf mit vierzehn, also vor gut zehn Jahren. Soll Vharoth in den ersten Kapiteln schon vorkommen?

## Später

Zweite Stufe für erfahrene Trupps, Frostmagier, Steinschleuderer, Truppen auf der Burgmauer, Filmszene für den Endboss, Baumeister der Horde, Katapult und Rammbock im Feldzug, höhere Schwierigkeitsgrade.

Abgelehnt: breite Leiste unten, winzige Knöpfe, Pergament- und Römerlook, die zehn Texturpakete.

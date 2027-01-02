# Übergabe

Zuerst `ueberblick.md` lesen: Ziel, was es im Spiel gibt, was entschieden und was verworfen ist. Die Arbeitsregeln stehen in `CLAUDE.md`.

**Stand:** Veröffentlicht ist Version **0.38** (Code 44) mit der alten Geschichte. Die neue ist freigegeben und wird Kapitel für Kapitel gebaut.

**Gerade in Arbeit:** Kapitel 1 „Das Flusstal“. Karte 12 in `levels.gd` (`"kind": "reclaim"`), Ablauf in `reclaim.gd`, Prüfung `--tal --level 12`, Film mit `--talfilm --level 12`. Karte, Szenen, Hilfe aus Bachweiler, Aldwins Turm, Gegenangriff und Testspieler sind fertig. Hinterhalte stehen in `lurk.gd`, der Anfang in Eichenhof und die umzingelten Zwerge in `plight.gd` (Prüfung `--rettung`, Film `--rettungfilm`, beide mit `--level 12`). Der Automodus kann Tore und Belagerungsturm. Nächster Schritt: Urteil zur dritten Test-APK (Code 46, Stand Optionen mit Tafel und neuer Erwecker) abwarten. Die nächste braucht Code 47. Zaun und Türme stehen in `rampart.gd`, das Lager in `bivouac.gd`, die Testecke ist Karte 11 (`--zaun`).

**Nächster Schritt:** Belagerungsturm (`belfry` in `squad.gd`, Modell `siege_tower.gd`, Andocken und Wegsuche im letzten Teil von `rampart.gd`) und Schleuderer (`slinger`) stehen in der Testecke (Prüfung `--rollturm`, Film `--rollfilm`, beide mit `--level 11`) und in Karte 12. Fahrbares Gerät nutzt überall das Wegenetz `broad` in `terrain.gd`, das Bäume meidet. Krötenreiter (`toad`) sind in Karte 12 und in der Testecke (Prüfung `--kroeten`, Film `--kroetenfilm`). Die Test-APK entsteht aus einer Kopie des Projekts mit eigenem App-Namen `de.oathlight.probe` und Karte 12 an erster Stelle in `Story.PATH`, beides nicht ins Repository. Sie ist verschickt. Als Nächstes die Rückmeldung zur Test-APK. Bis dahin stehen normale Goblins für die schnellen Trupps. Karte 12 kommt erst nach ausdrücklicher Zustimmung statt Karte 0 in `Story.PATH` (auch Weltkarte, `Kindling` und alte Spielstände bedenken).

## Ablauf

- Jede Neuerung einzeln sichern (Commit und Push auf den Arbeitszweig) und unter „Gesammelt für 0.39“ in `als-naechstes.md` eintragen.
- Knöpfe, Tafeln und Schrift (Jersey 15) sind entschieden. Neues folgt diesem Stil.

## Wo was steht

| Datei | Inhalt |
|---|---|
| `docs/plan-neue-geschichte.md` | die freigegebene Geschichte, Missionen und Truppen. Bei Bedarf nur das betroffene Kapitel lesen |
| `docs/plan-kapitel-1-2.md` | genauer Plan für Kapitel 1 und 2 |
| `docs/als-naechstes.md` | nur die ersten beiden Abschnitte sind aktuell, darunter steht das lange Archiv der Versionen |
| `docs/kampagne.md`, `ideen.md`, `voelker.md`, `geschichte-uebergabe.md` | **alter Stand**, nur zum Nachschlagen |
| `oathlight/scripts/levels.gd` | alle Karten als Zahlen. Die Orte werden mit `GROW` vergrößert |
| `oathlight/scripts/story.gd` | Reihenfolge, Szenen, Entscheidungen, Folgen |
| `oathlight/scripts/mission.gd` | Ablauf einer Mission, Sieg und Niederlage |
| `oathlight/scripts/selftest.gd` | alle Prüfungen |
| `oathlight/scripts/autoplay.gd` | der Testspieler, zugleich der Automodus der Optionen |

Nummern in `Levels.LIST` sind nicht die Kapitelnummern: `Story.PATH = [0, 4, 2, 1, 5, 6, 8, 9, 10]`, 3 ist die Wellenburg, 7 die Übung.

## Alte Kapitel im Spiel

Sie bleiben, bis ihr neues Kapitel fertig ist. Der alte Endkampf steht in `relief.gd` (Prüfungen `--feste --level 10`, mit `--allein` das zweite Ende).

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

## Später

Zweite Stufe für erfahrene Trupps, Frostmagier, Truppen auf der Burgmauer im Wellenmodus, Baumeister der Horde, leichtere und höhere Schwierigkeitsgrade.

Abgelehnt: breite Leiste unten, winzige Knöpfe, Pergament- und Römerlook, die zehn Texturpakete.

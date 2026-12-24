<p align="center"><img src="oathlight/art/icon_192.png" width="120" alt="Logo: goldene und violette Flamme hinter einem Schwert"></p>

# Oathlight

Taktikspiel in Echtzeit für Android, in einer eigenen Fantasywelt. Der Bund aus Menschen, Elfen, Zwergen und Tiervolk stellt sich der Horde. Es zählen Gelände, Verstecke und der richtige Trupp am richtigen Ort. Deutsch und Englisch, im Querformat für Handy und Tablet.

![Titelbild](docs/bilder/titel.jpg)

## Herunterladen

Fertige APKs erscheinen unter [Releases](../../releases). Auf dem Handy herunterladen, öffnen und die Installation aus dieser Quelle erlauben. Eine neue Version einfach über die alte installieren, der Spielstand bleibt erhalten.

## So spielt es sich

- **Dörfer einnehmen:** Vor jedem Dorf steht ein Flaggenturm. Den Turm der Horde einreißen, mit Pionieren einen eigenen bauen, dann zieht der Hauptmann ein und bildet Truppen aus. Die Horde macht es genauso. Ins Dorf selbst dürfen nur Anführer.
- **Hauptmann schützen:** Fällt er, ist die Mission verloren.
- **Anhöhen nutzen:** Von oben sieht und schießt man weiter. Von unten ist man oben nur nah an der Kante zu sehen und zu treffen.
- **Schleichwege finden:** Kleine Steintürme abseits der Straßen verraten versteckte Pfade, oft mit Wachposten.
- **Im Wald lauern:** Wer versteckt angreift, überrumpelt den Feind.
- **Verletzte und Gefallene:** Die Leiste eines Trupps geht von Grün über Gelb nach Rot. Erst im roten Bereich fallen Leute. Heiler versorgen Verletzte von selbst, Gefallene bringt nur der Elfen-Erwecker zurück.
- **Spezialtruppen:** Reiter sind stark und schnell, kommen aber nicht in den Wald. Heiler und Erwecker sind Einzelfiguren. Von allen dreien gibt es nur wenige zugleich.
- **Die Horde denkt mit:** Unter Beschuss stürmt sie die Schützen oder weicht aus. Schwer angeschlagene Trupps weichen dem Beschuss und erholen sich. Aus einem Nahkampf kommt keiner mehr weg.
- **Schützentürme bauen:** Pioniere bauen sie, ein Trupp Bogenschützen kann hinauf. Brennt der Turm nieder, müssen sie fliehen.
- **Knien:** Kniende Bogenschützen schießen ein Drittel weiter.
- **Erkunden:** Hasen-Späher ziehen auf Wunsch allein über die Karte und weichen Feinden aus.
- **Haltungen:** Der Schildwall und ähnliche Fähigkeiten gelten, bis der Trupp einen neuen Befehl bekommt.

| | |
|---|---|
| ![Pfahldorf am Bach](docs/bilder/dorf.jpg) | ![Angriff auf einen Schützenturm](docs/bilder/turm.jpg) |
| Pfahldorf am Bach | Angriff auf einen Schützenturm |
| ![Verteidigung der Burg](docs/bilder/burg.jpg) | ![Karte des Feldzugs](docs/bilder/feldzug.jpg) |
| Wellenmodus in der Burg Eidwacht | Karte des Feldzugs |

## Inhalt

- **Feldzug** mit bisher vier von neun Kapiteln, Wetter, Tag und Nacht, Entscheidungen mit Folgen und einer erzählten Kamerafahrt zu Beginn
- **Landschaften**, die ineinander übergehen: Zauberwald, Bergland, Feuchtland, Goldwald, Blütenwiese und Ödland, dazu Dörfer in fünf Bauweisen
- **Wellenmodus** in der Burg Eidwacht: zerstörbare Tore, feste Bauplätze und Kriegsgerät, Belohnungen nach jeder Welle und dauerhafte Verbesserungen vor dem Start
- **Pioniere** bauen Schützentürme, Katapulte und Rammböcke und richten eingestürzte Brücken wieder auf. Jeder Bau wächst sichtbar Stück für Stück
- **Speichern und Laden** auf drei Plätzen über die Pause, dazu eine automatische Sicherung beim Verlassen der App
- **Grafik-Regler** in den Optionen: fünf Stufen von „Sparsam“ bis „Ultra“ für Gras, Schatten, Wasser und Kantenglättung
- **Pixel-Regler** in den Optionen: sechs Stufen von grob bis sehr fein

## Aufbau

| Ordner | Inhalt |
|---|---|
| `oathlight/` | Das Spiel, gebaut mit Godot 4.8 |
| `docs/als-naechstes.md` | Was als Nächstes kommt und was fertig ist |
| `docs/kampagne.md` | Rahmen des Feldzugs und Stand der Missionen |
| `docs/voelker.md`, `docs/ideen.md` | Ideen für Völker, Geschichte und Spiel |
| `entwurf/` | Entwürfe für Logo, Titelbild, Menüs und Figuren |

## Selbst öffnen

1. Godot 4.8 (Standard-Version) von https://godotengine.org herunterladen und starten.
2. **Importieren** wählen und `oathlight/project.godot` öffnen.
3. Mit **F5** starten. Maus: Klick = tippen, Ziehen = Karte schieben, Mausrad = Zoom.

Selbsttest: `godot --path oathlight -- --test <vorhandener Ordner für Bilder>`. Mit `--bot` spielt ein einfacher Testspieler, mit `--level 0` bis `4` wählt man die Mission, `--waves --level 3` prüft den Wellenmodus, `--neu` Menüs, Armeeformation, Heiler und Pioniere, `--dorf` Flaggentürme und Späher, `--erzaehlt` die Kamerafahrten, `--karte` Wege und Rampen, `--speichern` die Spielstände.

Die Schrift Grenze steht unter der SIL Open Font License (`oathlight/fonts/OFL.txt`). Der Signaturschlüssel liegt absichtlich nicht im Repository.

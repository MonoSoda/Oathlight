# Oathlight

Eigenständiges Strategiespiel für Android in einer eigenen Fantasywelt: Der Bund aus Menschen, Elfen, Zwergen und Tiermenschen stellt sich der Horde aus Goblins, Orks, Untoten, Imps, Dunkelelfen und Ogern. Gelände und Taktik statt Basisbau.

| Ordner | Inhalt |
|---|---|
| `oathlight/` | Das Spiel, gebaut mit Godot 4.8. Startmenü, ein Feldzug mit bisher vier Missionen und Entscheidungen mit Folgen, dazu ein früher Wellenmodus: Dörfer einnehmen, mit dem Hauptmann Truppen ausheben, Anhöhen und Wald nutzen. Englisch und Deutsch. |
| `docs/kampagne.md` | Beschlossener Rahmen des Feldzugs und Stand der Missionen. |
| `docs/voelker.md` | Ideen für weitere Völker auf beiden Seiten und für die Geschichte. |

## Spiel öffnen

1. Godot 4.8 (Standard-Version) von https://godotengine.org herunterladen und starten.
2. **Importieren** wählen und `oathlight/project.godot` öffnen.
3. Mit **F5** starten. Maus: Klick = tippen, Ziehen = Karte schieben, Mausrad = Zoom.

Selbsttest: `godot --path oathlight -- --test <vorhandener Ordner für Bilder>`. Mit `--bot` spielt ein einfacher Testspieler, mit `--level 0` bis `4` wählt man die Mission, `--waves --level 3` prüft den Wellenmodus, `--neu` Menüs, Armeeformation, Heiler und Pioniere.

Die Schrift Grenze steht unter der SIL Open Font License (`oathlight/fonts/OFL.txt`).

Signaturschlüssel und fertige APK-Dateien liegen absichtlich nicht im Repository.

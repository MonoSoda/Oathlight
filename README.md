# Oathlight

Eigenständiges Strategiespiel für Android in einer eigenen Fantasywelt: Der Bund aus Menschen, Elfen und Zwergen stellt sich der Horde aus Goblins, Dunkelelfen und Ogern. Gelände und Taktik statt Basisbau.

| Ordner | Inhalt |
|---|---|
| `oathlight/` | Das Spiel, gebaut mit Godot 4.8. Drei Missionen (erobern, halten, geleiten) und ein Wellenmodus mit Belohnungen: Dörfer einnehmen, mit dem Hauptmann Truppen ausheben, Anhöhen und Wald nutzen. Englisch und Deutsch. |
| `docs/voelker.md` | Ideen für weitere Völker auf beiden Seiten und für die Geschichte. |
| `romulus/` | Alter 2D-Prototyp aus der Zeit vor Oathlight, wird nicht weiterentwickelt. |

## Spiel öffnen

1. Godot 4.8 (Standard-Version) von https://godotengine.org herunterladen und starten.
2. **Importieren** wählen und `oathlight/project.godot` öffnen.
3. Mit **F5** starten. Maus: Klick = tippen, Ziehen = Karte schieben, Mausrad = Zoom.

Selbsttest: `godot --path oathlight -- --test <vorhandener Ordner für Bilder>`. Mit `--bot` spielt ein einfacher Testspieler, mit `--level 0` bis `3` wählt man die Mission, `--waves --level 3` prüft den Wellenmodus.

Signaturschlüssel und fertige APK-Dateien liegen absichtlich nicht im Repository.

# Romulus

Eigenständiges Strategiespiel für Android: römische Trupps, Gelände und Taktik statt Basisbau.

| Ordner | Inhalt |
|---|---|
| `romulus/` | 2D-Prototyp (JavaScript in einer kleinen Android-App). Bauen mit `tools/build.ps1`, im Browser ansehen mit `tools/serve.ps1`. |
| `romulus3d/` | Neue 3D-Version mit Godot 4.8. Drei eigene Missionen (erobern, halten, geleiten) und ein Wellenmodus mit Belohnungen: Dörfer einnehmen, mit dem Centurio Truppen ausheben, Anhöhen und Wald nutzen. Englisch und Deutsch. |

## 3D-Version öffnen

1. Godot 4.8 (Standard-Version) von https://godotengine.org herunterladen und starten.
2. **Importieren** wählen und `romulus3d/project.godot` öffnen.
3. Mit **F5** starten. Maus: Klick = tippen, Ziehen = Karte schieben, Mausrad = Zoom.

Selbsttest: `godot --path romulus3d -- --test <vorhandener Ordner für Bilder>`, mit `--bot` am Ende spielt ein einfacher Testspieler die ganze Mission.

Signaturschlüssel und fertige APK-Dateien liegen absichtlich nicht im Repository.
# Oathlight

Original-Echtzeit-Taktikspiel für Android, Godot 4.8 (gl_compatibility), Spiel in `oathlight/`. **Lies zuerst `docs/ueberblick.md`** (was das Spiel ist, was es gibt, was verworfen ist), dann `docs/uebergabe.md` (Stand, Werkzeuge, nächster Schritt). Mehr nur, wenn die Aufgabe es braucht.

## So arbeiten wir

1. Der Nutzer programmiert nicht. Antworten auf Deutsch, in Alltagssprache. Ergebnisse als Bild oder Video zeigen, keinen Code. Gelesen wird auf dem Handy: Dateien als Bild, PDF, MP3, MP4 oder APK schicken, nie als `.md`.
2. Kleines und Klares direkt bauen. Vor Großem oder Unklarem in höchstens 5 Zeilen sagen, was kommt, was gleich bleibt und woran man den Erfolg sieht. Dann auf ein Ja warten. Vor jedem Kapitel zuerst die offenen Fragen stellen.
3. **Passt es ins Spiel?** Vor jeder Änderung und Idee, auch bei kleinen, mit `docs/ueberblick.md` abgleichen: Gibt es das im Spiel, oder müsste es erst gebaut werden? Was merkt der Spieler auf der Karte? Passt es zu Geschichte, anderen Kapiteln und Entscheidungen? Wenn nicht, vorher ansprechen.
4. Weit schauen, wenig anfassen. Anderes, das auffällt, nur melden, nicht nebenbei umbauen.
5. Neue Spielregeln zuerst klein testen und zeigen. Erst nach einem Ja ins ganze Spiel einbauen.
6. Beim Bauen nur Betroffenes prüfen. Alles prüfen vor jeder Version und wenn sich Grundregeln für alle Kapitel ändern.
7. Bei Figuren, Musik und Oberflächen zwei bis drei Varianten zeigen.
8. Entscheidungen sofort in `docs/ueberblick.md` eintragen, Überholtes dort streichen. Es gilt der zuletzt freigegebene Stand.
9. Fragen mit Auswahl und Empfehlung stellen. Abweichungen vom Wunsch vorher ansprechen.
10. Fehler: Was ist los, woran liegt es, was wird getan? Vermutungen kennzeichnen.
11. Kurz antworten, nichts wiederholen. PDFs nur auf Wunsch neu erstellen.
12. **Von selbst an den Chatwechsel erinnern**, der Nutzer merkt es nicht. Anlässe: ein Thema oder Kapitel ist fertig, das Thema wechselt, der Verlauf wurde zusammengefasst oder ist sehr lang. Dann am Ende der Antwort in ein bis zwei Sätzen: dass ein Wechsel jetzt gut wäre und warum (der ganze Verlauf wird immer wieder mitgelesen, das kostet Tokens, und alte Details gehen verloren). Vorher den Stand sichern und einen fertigen Startsatz zum Kopieren mitgeben. Mitten in einer Arbeit nur den passenden Zeitpunkt nennen. Nicht in jeder Antwort wiederholen.

## Feste Grenzen

- **APK, Windows-Fassung, Versionsnummer, README und Tagebuch erst dann, wenn ausdrücklich eine neue Version gewünscht ist.** Bis dahin sammeln wir Neues und Pläne.
- `main` nur nach ausdrücklicher Zustimmung für genau diese Version anfassen. Keine Pull Requests ohne Auftrag.
- `*.keystore` und Passwörter nie ins Repository. Keinen neuen Schlüssel anlegen.
- Nichts aus anderen Spielen, Filmen oder Musikstücken nachbauen. Vorbilder dienen nur der Stimmung.
- Deutsche Texte im Code sind die Schlüssel für die englische Fassung in `lang.gd`. Jeder neue Text braucht dort einen Eintrag.

Prüfen: `bash werkzeug/einrichten.sh`, dann `werkzeug/laden.sh` (schnell) und `werkzeug/pruefen.sh` (gezielt oder `alles`).

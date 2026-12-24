# Als Nächstes

**In Arbeit, Wellenmodus** (Burg Eidwacht):
- Tore zu und zerstörbar. Sie öffnen sich von selbst, wenn eigene Trupps hinausgeschickt werden. Pioniere reparieren sie.
- Pioniere beider Seiten bauen Rammbock und Katapult: Ein Teil ihrer Leute wird abgezogen und bildet einen neuen Trupp. Gebaute Trupps zählen nicht zur Truppgrenze. Die Horde wählt passend zur Lage.
- Feste Bauplätze an den Toren, dazu frei gebaute Fallen, auch vor der Burg. Freies Bauen gibt es auch im Feldzug.
- Dauerhafter Fortschritt: Währung je nach erreichter Welle, Verbesserungen vor dem Start. Gilt nur im Wellenmodus.
- Verloren ist die Runde wie bisher.

**Danach:**

1. **Tutorial**: freiwillig, eigener Punkt im Hauptmenü. Der Knopf kommt zusammen mit dem Tutorial.
2. **Truppenwahl vor der Mission** mit neuen Starttruppen (Speerträger, Jäger mit Bogen) und angepassten ersten Missionen.
3. **Musik und Klänge** im 8- oder 16-Bit-Stil, wenn das Spiel so weit spielbar ist oder es zwischendurch passt:
   - ruhige Musik im Frieden, Kampfmusik, sobald Truppen kämpfen, mit weichem Übergang
   - eigene Klänge je Truppe

## Titelbild, Menü und Kampagnenkarte (Entwürfe)

- Je drei Varianten liegen in `entwurf/menue/bilder`.
- Wunsch: Das Titelbild ändert sich mit dem Feldzug, nach jedem besiegten General, vor dem Endkampf und nach dem Sieg.
- Entschieden: Titelbild 1A (Lagerfeuer) in sechs Stufen. Die Kampagnenkarte bekommt den Stil von 3A (3D-Landschaft).
- Entschieden: Kampagnenpfad als drehbare Welt, bildfüllend, Hintergrund gern eine Galaxie (Fassung D2: Galaxie, näher dran).
- Entschieden: Knöpfe und Tafeln nach Entwurf 6F (Matt und klar), im Menü und im Spiel gleich.
- Truppen: Schon die erste Mission braucht mehrere Truppenarten. Später freigeschaltete Völker bringen besondere Truppen, die mehr können, andere ersetzen oder aufwerten.
- Hauptmenü und Bedienung im Spiel sollen denselben Stil haben.
- Entschieden: Vor jeder Mission wählt man die Truppen aus, die man mitnimmt. Am Anfang drei Truppenarten, nach jedem besiegten General eine mehr. Der Hauptmann ist immer dabei und zählt nicht mit. Die Auswahl gilt auch für die Ausbildung in den Dörfern.

## Fertig in 0.14

- Karten rund ein Drittel breiter und länger, mehr verteilte Wachen, breitere Anhöhen um Dörfer. Kamera weiter weg, Figuren aus der Ferne schärfer, Schatten flackern nicht mehr.
- Dörfer mit Lebenspunkten und Lichtkreis, Anführer gehen hinein, bis zu drei Unterhauptleute, eigene Figur für den Hauptmann.
- Haltungen ohne Zeitlimit.
- Anhöhen: mehr Sicht und Reichweite statt mehr Schaden, von unten nur an der Kante zu sehen und zu treffen. Zum Ausprobieren, noch nicht endgültig.
- Schützenturm der Pioniere mit Platz für einen Trupp Bogenschützen.
- Wellenmodus in der Burg Eidwacht mit drei Toren.
- Logo 7E.
- Speichern und Laden mit Pausenmenü und automatischer Sicherung. Neue Objektarten müssen in `save_game.gd` eingetragen werden.
- Regler für die Pixelfeinheit, bewegtes Startbild (`title_scene.gd`), belebte Weltkarte.
- Hasen-Späher: zwei Hasen, je ein Tier.
- Zweite Dörfer besser bewacht: Ein Sturm nur mit den Starttrupps misslingt meistens, nach etwas Ausbildung gelingt er.

## Fertig in 0.13

- Knöpfe, Tafeln und Schrift nach 6F (`oathlight/scripts/slab.gd`, `medal.gd`, `plank.gd`).
- Titelbild 1A in sechs Stufen, je einmal breit und einmal hoch. Gesteuert über `Story.GENERALS` und `Story.FINAL`. Beide sind leer, bis es Missionen mit Generälen gibt.
- Kampagne als drehbare Welt mit Galaxie (`world_map.gd`, `mission_menu.gd`).

## Beobachtet

- In Mission 3 (Kristallstraße) gelingt der sofortige Sturm auf Krähenhorst dem Testspieler noch in der Hälfte der Läufe.

# Als Nächstes

**Zuerst der Umbau der Geschichte, siehe `uebergabe.md`.** Danach:

1. **0.38 auf dem Handy spielen**, längere Testphase, vor allem Kapitel 7, 8 und 9. Danach Schwierigkeit und Flüssigkeit nachstellen.
2. **Eigene Musik je Kapitel**, entschieden: jedes Kapitel mit eigenem Stück (ruhig und Kampf, gleiche Melodie, gleicher Takt), dazu überall das kurze Motiv des Eids. Charakter: 1 warm mit Zupfsaiten, 2 frech mit Holz, 3 gläsern, 4 karg mit Spieluhr, 5 Harfe und Flöte, 6 Amboss und tiefer Chor, 7 weit mit Rahmentrommeln, 8 leise und schief, 9 das Motiv groß und traurig. Nur Vharoth bekommt ein eigenes Kampfstück, die Generäle eine gesteigerte Fassung ihrer Kapitelmusik. Rückmeldung zur ersten Hörprobe: Kampfmusik aus großen Trommeln und Trompeten, dazu hohe Streicher und einzelne Klaviertöne, etwas schneller als der Titel, wird immer epischer. **Keine liegenden Dauertöne**, auch nicht in den friedlichen Stücken und im Titel. Zweite Hörprobe `epos.py` war „viel zu fröhlich“, gewünscht ist Schlachtmusik: kein Dur, keine steigenden Fanfaren, keine hüpfenden Rhythmen. Dritte Hörprobe: `entwurf/ton/schlacht.py` (Kampf), `kapitel.py` (friedlich), `titel_orchester.py` (Titel: gleiche Melodie, wenig Trommeln und Bass, Klaviersolo in der Mitte; `titel_klar.py` war zu basslastig). Nach dem Ja die übrigen Kapitel und die 8-Bit-Fassungen. Im Spiel muss die Kampfmusik dann bei jedem Gefecht von vorn beginnen und danach auf Takt 4 zurückspringen, bisher läuft sie stumm mit.
3. **Weitere Fernkämpfer**, die Schleuderer sind der erste. Das schnelle Schießen, das die Bogenschützen bis 0.14 hatten, passt zu ihnen.

**Stand der Musik:** Der Orchesterstil ist angenommen und gilt vorerst statt der eigenen Stücke je Kapitel. Komponiert in `entwurf/ton/varianten.py` (Titel A und B, Schlacht A) und `stuecke.py` (alles andere). Eingebaut sind Titel, Schlacht, Weltkarte, Prolog, Wellenmodus, Sieg und Niederlage. Alle Stücke sind angenommen. Die drei friedlichen wechseln sich ab, nach jedem Gefecht und nach jedem Durchlauf (`CALM` in `sound.gd`). Vharoth hat ein eigenes Kampfstück (`schlacht_vharoth`, `FINAL` in `sound.gd`), das von seinem Auftritt an läuft. Die 8-Bit-Fassungen spielen dieselben Noten (`acht.py`). Geräusche und Musik der 0.35 sind angenommen. Klänge (in README genannt) aus MuseScore_General (S. Christian Collins, MIT, Teile von FluidR3 von Frank Wen und Michael Cowgill).

## Rückmeldung zur zweiten Test-APK (01.01.2027, gebaut)

- **Neuer Anfang in Kapitel 1** (`plight.gd`): Tarin startet mit Falk, Schildträgern und Bogenschützen. Speerträger und Pioniere halten Eichenhof gegen drei Goblin-Trupps, gesteuert vom Computer. Sie halten 60 s allein durch und werden dabei schwächer. Nach der Rettung gehören sie dem Spieler. Zu spät: Eichenhof fällt an die Horde, die Verbündeten weichen zurück und kommen nach dem Sieg über die Goblins dazu. Die Mission ist dadurch nicht verloren.
- **Umzingelte Zwerge** auf einer Felskuppe in der Ecke hinter Bachweiler, freiwillig. Vier Trupps der Horde stehen ringsum und warten, jeder wehrt sich erst, wenn der Spieler näher als 36 m kommt. Sind alle besiegt, holt Falk oder ein Anführer die Zwerge ab. Spitzpfähle verworfen („sieht billig aus“).
- **Stufe Sparsam** für schwache Geräte, Wunsch: Samsung Tab S6 Lite. Einfache Figuren ab 24 m, Schattenflecken statt echter Schatten je Soldat (`blot.gdshader`), grobe Baumschatten, Bildpunkte bis 35 % herunter. Gut 40 bis 60 % weniger Dreiecke (Prüfung `--spar --level 12`). Am Gerät noch nicht gemessen.
- **iPad** angefragt: geht nur mit Mac (Xcode) und Apple-Konto, Alternative zum Ausprobieren wäre eine Browser-Fassung. Nichts entschieden.
- **Falk** bleibt in Kapitel 1 dabei.
- **Unterhauptmann:** Bei Trupps in seiner Nähe (18 m) reicht die Puste doppelt so lange und kommt doppelt so schnell zurück. Gilt in allen Kapiteln.
- **Fuchs** wird nicht müde, wenn der Hase weggeht. **Kauz** kreist gut zwei Sekunden länger.
- **Heiler und Erwecker** suchen Verwundete bis 62 m weit (vorher 38), Heiler heilen auch im Gehen.
- **Kartenrand:** Nebelwand statt gespiegelter Landschaft, in allen Kapiteln.
- **Hammer-Zeichen** ohne gelben Kreis. **Knopf „Alle“** hebt beim zweiten Tippen die Auswahl wieder auf.

## Rückmeldung zur ersten Test-APK (31.12.2026, Schritt 1 bis 4 gebaut)

**Entschieden (31.12.2026):**
- Reihenfolge: 1. Aufstellung, Gegner am Belagerungsturm, Drehen im Stand, Krötenfarbe (Varianten zeigen). 2. Bildrate bei voller Armee messen und beheben. 3. Kapitel 1 schwerer. 4. Automodus lernt Tore und Belagerungsturm, dann neue Test-APK.
- Schritt 1 ist gebaut (höchstens vier nebeneinander, Horde eilt in ihren Hof zurück, Fahrzeuge stehen still, Kröten rosa).
- Schritt 2 (Bildrate) ist gebaut, am Handy noch zu bestätigen.
- Schritt 3 (Kapitel 1 schwerer) ist gebaut, am Handy noch zu bestätigen. Testspieler gewinnt 3 von 3 in 23 bis 27 Minuten, vorher 19 bis 21.
- Schritt 4 (Automodus) ist gebaut: Er baut vor dem Zaun ein Lager, Belagerungsturm und Rammbock, deckt sie mit Schützen, stürmt erst bei offenem Tor und schaltet das Katapult im Hof aus. Gilt nur für das neue Kapitel 1, sonst gibt es keinen Zaun. Als Nächstes zweite Test-APK.
- Aldwins Feuer: Knopf „Feuer entzünden“, nur nach der Eroberung und wenn Tarin am Turm steht. Er löst den Gegenangriff aus, vorher hat man beliebig viel Zeit. Keine feste Frist mehr.
- Drei Hinterhalte mit kleinem Vorzeichen (z. B. auffliegende Vögel), Hasen decken sie auf: hinter der Furt aus dem Wald (dazu Hügel mit Schützen nah genug an die Furt), Krötenreiter am Weg zur Steinkuppe, beide Seiten der Straße zum Südtor.
- Nur Süd- und Westtor. Der Schleichweg endet hinter der Burg an einem Zaunstück, an das der Belagerungsturm passt.
- Bachweiler schickt der Burg laufend Nachschub und stellt zusätzliche Schützen auf den Zaun, solange es der Horde gehört.
- Steinkuppe wird verteidigt. Gehört sie dem Spieler, kommt der Gegenangriff nur von einer Seite.
- Ziel „Zuerst: Eichenhof einnehmen“ fällt weg.

**Kapitel 1 (Karte 12)**
- Insgesamt zu leicht. Steinkuppe (oben links) hat keine echte Verteidigung.
- Gegenangriff auf die Burg zu leicht und beginnt zu früh (75 s nach dem Feuer): mehr Zeit zum Ausbilden und Aufstellen.
- Nur noch zwei Tore: Südtor (Richtung Bachweiler) und Westtor (Richtung Steinkuppe). Folge: Hinterpforte weg, Schleichweg klären.
- Ohne Bachweiler soll die Burg schwerer sein, eingenommene Dörfer sollen sich lohnen.
- Ziel „Zuerst: Eichenhof einnehmen“ streichen, es hat keine Folge.

- Mit einer großen Truppe lässt sich fast alles schnell überrennen, vor allem deshalb zu leicht. Der Belagerungsturm lässt sich gut steuern.
- Aldwins Feuer soll der Abschluss sein und nur nach der Eroberung gehen (geprüft: ist so, Prüfung in `--tal`). Idee: als Aktion, wenn Tarin in der Nähe ist, statt von selbst. Offen: Feuer vor oder nach dem Gegenangriff.
- Mehr echte Hinterhalte. Rund um Bachweiler (Furt, Hügel) ist das schon ansatzweise da und gefällt, soll deutlich mehr werden.
- Die Schützen auf dem Hügel erreichen die Furt nicht, obwohl der Plan das vorsieht: Schleuderer treffen von oben rund 21 m weit, die Furt ist rund 50 m entfernt, die Straßensperre 35 m.

**Gegner**
- Wer über den Belagerungsturm hineinkommt, wird von der Horde draußen nicht angegriffen. Ursache: `battle.gd` `_walled` hält die Besitzer des Zauns auf ihrer Seite.
- Belagerungsturm und Rammböcke sollen im Umkreis bevorzugt angegriffen werden, nicht auf der ganzen Karte.
- Lieber fordernde Gegner, die man strategisch angreifen muss, als mit Masse zu überrollen.
- Automodus überrollt nur mit Masse und kommt mit den Toren schlecht zurecht.

**Bedienung und Bild**
- Aufstellung mehrerer Trupps: höchstens 3 bis 4 nebeneinander, soll auf den Bildschirm passen. Ursache: `main.gd` `_lineup` macht je Truppenart eine Reihe ohne Grenze.
- Krötenreiter heben sich farblich kaum ab.
- Belagerungsturm, Rammbock usw. drehen sich im Stand hin und her, auch mit ausgeklappter Brücke.
- Bildrate auf Ultra bricht ein, wenn die Armee voll ist (Bild: 27 FPS bei 17 von 18 Trupps, 40 FPS bei 8 von 12).

## Gesammelt für 0.39

- **Goblin-Streife** im Flusstal: ein Trupp geht zwischen der Waldlichtung und der Straße vor der Furt hin und her (`stroll` in `levels.gd`).
- **Neue Truppensymbole** für Schleuderer, Krötenreiter, Falk, Rammbock, Katapult, Belagerungsturm und Jäger (1C, 2A, 3B, 4B, 5A, 6A, 7C aus `entwurf/symbol/truppen.js`), in allen Kapiteln.
- **Optionen in vier Reitern:** Bild, Ton, Spiel, Wiki (`title.gd`, `_make_pages`). Name links, Stand golden rechts, ruhiger Runenstein (`TitleButton.calm`). Dahinter eine durchscheinende Tafel mit Goldrand (`Title.BOARD`, `glass` in `title_button.gdshader`).
- **Wiki** (`wiki.gd`): Truppen, Gegner, Gerät, Gelände. Gegner stehen erst darin, wenn man ihnen begegnet ist. Neue Truppen und Gegner dort eintragen.
- **Neuer Erwecker (freigegeben, überall):** Heiler steigt im Dorf für 10 Bewohner zum Erwecker auf. Er heilt einzeln, ohne Lichtkreis, hält 60 statt 90 Lebenspunkte aus und belebt auf Knopfdruck bis zu ein Drittel eines Trupps wieder, danach 90 Sekunden Pause. Zu haben wie bisher nach dem ersten gewonnenen Kapitel. Wer ihn vor dem Kapitel auswählt, beginnt mit einem. Prüfung `--erwecker`.
- Kapitel 1 „Das Flusstal“ (im Spiel noch nicht wählbar): Schartenburg hinter dem Zaun mit zwei Toren, Schleichweg hinter die Burg, drei Hinterhalte, Steinkuppe verteidigt, Bachweiler hilft der Burg, Knopf für Aldwins Feuer, Gegenangriff von einer oder zwei Seiten.
- Alles aus „Rückmeldung zur zweiten Test-APK“ (Prüfung `--rettung --level 12`).
- Automodus greift Zäune mit Belagerungsturm und Rammbock an (Prüfung `--sturm --level 12`).
- Hinterhalte (`lurk.gd`): auffliegende Vögel warnen, Späher decken sie auf.
- Die Horde greift Belagerungsgerät in ihrer Nähe zuerst an, in allen Kapiteln.
- Sind im Hof der Schartenburg nur noch Schützen auf dem Zaun übrig, springen sie herunter und greifen an.
- Belagerungsturm der Pioniere und Goblin-Schleuderer mit Steinen, beide im neuen Kapitel 1.
- Krötenreiter im neuen Kapitel 1, rosa.
- Erkundende Hasen meiden geschlossene Tore der Horde (vorher griffen sie das Tor der Schartenburg allein an und starben). In der ersten Test-APK noch nicht enthalten.
- Belagerungsturm, Rammbock und Katapult fahren um Bäume herum.
- Türme im Zaun für Schützen: antippen, der Trupp steigt hinauf und bleibt oben, nicht zerstörbar.
- Testecke Außenposten (im Spiel nicht wählbar): Pfahlzaun mit Laufgang für Schützen, Tore für beide Seiten, Reparatur nur durch Pioniere, Hammer-Zeichen über Beschädigtem.

- Aufstellung: höchstens vier Trupps nebeneinander, weitere dahinter, gilt in allen Kapiteln.
- Ist jemand im Hof der Horde, eilen ihre Trupps von draußen durch die eigenen Tore zurück.
- Rammbock, Katapult, Belagerungsturm und Wagen drehen sich im Stand nicht mehr.
- Bildrate bei voller Armee: Reichweitenlinie, Sichtprüfung und Nachrücken rechnen viel weniger (Rechenzeit fast halbiert). Fehler behoben: Auf Ultra blieben die feinen Figuren auch von weit weg, wenn man die Stufe bei weiter Kamera umstellte. Ab 380 sichtbaren Soldaten kommt die einfache Fassung früher, und sie hat nur noch halb so viele Ecken. Nachmessen: `pruefen.sh 'mess h --messen --level 12'`. Am Handy noch zu bestätigen.

## Fertig in 0.38

- Fuchs und Kauz: Der Fuchs bleibt am Ziel sitzen, bis man ihn zurückruft (Knopf nochmals tippen). Der Kauz kreist dreimal und kommt heim. Ihre Ausdauer sinkt mit der Entfernung zum Späher, und auf dem Rückweg holen sie ihn auch im Laufen ein. Beide sehen 38 weit, der Späher 42. Versteckte wittert der Fuchs weiter nur auf 14. Solange er Kraft hat, schickt ein Tipp auf sein Zeichen ihn an eine andere Stelle, ein zweiter ruft ihn zurück. Ist die Kraft leer, kehrt er von selbst um.
- **Prolog neu gemalt** (`painting.gd`, Bilder aus `entwurf/prolog/bilder.py`): neun Szenen mit Tiefe statt des 3D-Films, rund 80 Sekunden. Kampf am Turm (`der_sturm`), letzte Flamme (`letzter_turm`), Musik ab Sekunde 55 neu, kein Feuerknistern und kein Textton über der Musik. Neue Geschichte um Somnar, den Gott der Albträume, siehe `ideen.md`.
- **Waffen der Hüter:** Nur sie können Eidfeuer tragen. Tarin nahm die letzte Flamme seines Turms auf sein Schwert. Vharoths Glefe brennt violett, auch im Spiel (`Flame.blade`), weil Hass und Somnar sein Feuer verdorben haben.
- **Neues Ende in Kapitel 9:** Somnar bricht aus und fällt über Dörfer her. Vharoth sieht ein Mädchen nach seinem Vater rufen, erkennt Ilva darin, zerschlägt Somnars Maske und stirbt. Tarin schließt das Siegel. Verziehen wird ihm nicht. Neue Bilder `heimsuchung` und `opfer`.
- **Zwei Endbilder** nach dem letzten Feuer: Tarin mit allen, die nach den Entscheidungen zu ihm halten, oder allein auf Wache.
- **Somnar in den Kapiteln:** gemalte Zwischenbilder in Kapitel 8 (Auge) und Kapitel 9 (Ausbruch, Bann). Texte in Kapitel 2, 3, 5, 7, 8 und 9 angeglichen, die sich mit Turmszenen und Prolog widersprachen.
- **Raunas Schwanz** sticht nicht mehr durch den Umhang.

## Fertig in 0.37

- **Alter Wald neu gemalt** (nach dem Bild vom Handy): Bäume, Büsche, Schilf, Farn und Halme sind gemalte Pixelbilder in drei Schichten (`entwurf/wald_bilder/malen.py`, `art/wald/pflanzen.png`, `look_sprite.gdshaderinc`, `look_plant.gdshaderinc`), aus der Nähe entsteht Tiefe. Truppen sind flach, in acht Blickrichtungen und etwas größer (`flat_of` in `stance.gdshaderinc`), aus der Nähe wieder räumlicher. Pflanzen vor Trupps im Freien werden durchscheinend (Truppenkarte `troop_map`, `tree_ghost.gdshader`), im Wald bleibt alles dicht. Neuer Boden, helles Quaderwerk, eigene Häuser (`old_home.gd`).
- Übung: Heiler wird dort nicht mehr angeboten.

- Waldregel: Jeder Wald zählt für sich.
- Tempo-Knopf im Automodus. Er baut Brücken und freie Türme von selbst und sucht versteckte Feinde auf.
- Flüsse in Kapitel 1 bis 3: eine bewachte Furt, weit weg eine kaputte Brücke zur schwachen Flanke. Beide Seiten können Brücken einreißen.
- Furten sind klar zu erkennen: heller Steinboden, Trittsteine, Pfähle mit Tüchern, Schrift auf der Karte.
- Heiler sind Spezialtruppe wie die Späher: immer dabei, höchstens zwei, zählen nicht mit.
- Alter Wald: eigene gemalte Symbole. Ultra mit feineren Bildpunkten, Licht durchs Laub, Lichtbahnen und Spiegelungen.
- Pixel-Regler wirkt jetzt auch im Alten Wald. Stufe 3 ist das Bild der 0.36, 4 bis 6 sind feiner.
- Option „Text“: normal, schnell, sehr schnell, sofort. Der Textton läuft im selben Tempo mit.
- **Stimmen:** Vor dem Text ein kurzer echter Laut, danach ein gleichmäßiger Textton nach Art klassischer Rollenspiele, selbst erzeugt (`entwurf/ton/textton.py`). Knopf „Stimmen“: „Laute und Textton“ oder „nur Textton“. Laute aus freien Aufnahmen (`entwurf/ton/laute.py`, Herkunft in `laute_quellen.txt`, Nennung in `licenses/sounds.txt`). Welcher Laut zu welcher Zeile gehört, steht als „mood“ in `story.gd`: ernste Stellen bleiben still, Qarrith kichert nur beim Necken. Gesprochene Sätze sind abgelehnt und entfernt.
- **Hauptfiguren bewegen sich eigen:** Atmen, Blicke, Gewicht verlagern, wehender Umhang, dazu Gesten (reden, zornig, lachen, trauern, staunen, denken, rufen, verbeugen, zuhören). `star_of` in `stance.gdshaderinc`, `Squad.act`, Regie in `Intro._direct`. Gilt in beiden Aussehen, bei „Klassischen Figuren“ nicht. Nach Änderungen an einer Hauptfigur neu backen, die Teile stehen in UV2.
- **Mehr Einzelheiten an den Hauptfiguren:** Stickerei an den Säumen, Wappen auf den Umhängen, Nieten, Ketten, Gürtelzeug, Runen, je Figur eigen (`_…_finery` in `k_troops.gd`). Etwa 10 bis 25 % mehr Dreiecke, nur bei Einzelfiguren.
- **Mienen im Gesprächsbild:** fünf je Figur (froh, zorn, trauer, staunt, denkt), je Zeile als „mien“ in `story.gd`, sonst aus „mood“. Im Alten Wald grob gemalt (`face_worn.gdshader`).
- **Hauptfiguren neu gebaut:** Gesichter, Haare und Kleidung aller Hauptfiguren, dazu ihre Symbole und Gesprächsbilder in beiden Aussehen.
- **Prolog als 3D-Film** (`prologue_film.gd`): acht Szenen mit Kamerafahrten und den echten Figuren, Breitbild, Musik wie bisher auf die Schnitte.
- **Vharoths Vorgeschichte:** Unter seinem Turm lag das Tal Hellgrund mit seiner Familie. Der Rat verriegelte den Pass, er hielt sein Feuer und musste zusehen. Ihm folgen alle, die der Bund im Stich ließ. Der Prolog deutet es an, Kapitel 8 und 9 enthüllen es.
- **Eidtürme neu** (`oath_tower.gd`): Klauen, Strebepfeiler, goldene Reifen, leuchtende Rauten. Überall derselbe Turm: Prolog, Titelbild, Weltkarte, Kapitel 9.
- **Vharoths Burg** (`dark_keep.gd`): in zwölf Teilen an seinen alten Turm angebaut, der Turm bleibt die Mitte. Im Prolog wächst sie Teil für Teil, nach dem letzten Sieg sinkt sie wieder.
- **Szene nach jedem Sieg** (`kindling.gd`): Tarin entzündet den Turm des Kapitels, danach geht es auf die Karte.
- **Kartenrand:** Felswall mit Baumsaum, leicht runde Ecken, verschlossene Tore an Straßenenden (`Terrain.beyond`, `wall`). Dahinter ist gesperrt.
- Im Nachtfilm stand ein einzelnes Glühwürmchen als Quadrat im Bild, in Filmen sind sie jetzt aus.

## Fertig in 0.36

- **Hasen-Späher sind Spezialtruppe:** eine einzelne Figur mit Fuchs und Kauz, in jedem Kapitel und im Wellenmodus von Anfang an dabei, höchstens zwei, zählt nicht zur Truppengrenze und belegt keinen Platz der Truppenwahl (`Roster.FIXED`, `Mission.APART`). Eine Figur hält so viel aus und schlägt so hart wie früher beide. Ältere Spielstände werden beim Laden angepasst.
- **Kapitel 2:** Der Späher steht im Film nicht mehr in einem Trupp. Der Platz wurde vorher an gewählte Truppen vergeben.
- **Laden:** Karte und Leisten griffen kurz auf entfernte Spähtiere zu.
- **Türme stehen auf keinem Feld mehr:** `village.gd` meidet Äcker bei der Platzsuche, in Kapitel 2 betraf es Schilfgrund und Zählposten. Die Prüfung `--erzaehlt` achtet darauf.
- **Bildrate Hoch und Ultra:** Reichen weniger Bildpunkte nicht, schaltet `pace.gd` drei Sparstufen dazu (`Gfx.ease`: Schatten, Bewuchs und Figuren, Kanten). Gemessen im Prüfrechner 10, 19 und 21 % weniger Bildzeit. Ultra-Schatten 3072 statt 4096. Auf dem Handy noch nicht gegengeprüft.
- **Zwei Aussehen für das ganze Spiel:** Knopf „Aussehen“ in den Optionen, „Original“ und „Alter Wald“ (`looks.gd`, LOOK 4). Alter Wald ändert Boden, Bäume, Figuren, Wasser, Licht, Markierungen, Knöpfe, Titelbild und Weltkarte, nie die Regeln. Wunsch war die Stimmung von Drova und Divinum, in 3D und ohne lose Bildpunkte. Klötzchenwelt, Bilderbuch und Düstere Sage liegen unfertig im Code und sind nicht wählbar (`Looks.OFFER`).
- **Original ruhiger:** Grün und Türkis gedämpft (`calm` in `look.gdshaderinc`), insgesamt etwas dunkler.
- **Kein Punktmuster an Kronen:** Steht ein Trupp hinter einem freien Baum, zieht sich die Krone zusammen (`tree.gdshader`), im Alten Wald fallen ganze Laubbüschel weg.

## Fertig in 0.35.1

- **Pikk als eigene Figur:** Häuptling mit Hornstab, Flickenmantel und Trommel (`_pikk` in `k_troops.gd`, Art `haeuptling` in `squad.gd`). Er wartet in Krummbach und empfängt Tarin (`Mission.elder`, Szene `krummbach`). `pikk` bleibt der Trupp „Pikks Goblins“. Klassische Figuren zeigen dafür einen alten Goblin.
- **Schlussszenen von Kapitel 9:** Tarin liest aus dem Buch (`vorleser`), Vharoth legt Glefe und Helm ab und geht in den Morgen. Gutes Ende: alle am Feuer, Odrun neben Pikk oder Urshka, danach alle drei Feuer. Allein: Tarin sitzt mit Laterne auf einer Stufe (`wache`). Beide mit eigenem Stück (`ende.ogg`) und Abspann (`Story._credits`).
- **Tarins Kopf neu:** Mitte zwanzig, längeres Gesicht, kleinere Augen, violettes Haar mit Mittelscheitel und Zopf im roten Band (`_hero_head` in `k_troops.gd`, Wahl des Auftraggebers). Stirnband und Stachelhaar sind weg. Dazu ein goldener Kranz aus Flammenblättern mit der Eidflamme vorn (`_wreath`).
- **Ladebildschirm:** Neun Eidfeuer gehen an, während die Karte entsteht, dazu ein Tipp (`veil.gd`). `Terrain.build` macht dafür alle 20 Millisekunden Pause (`_breath`). Er kommt beim Start, beim Wechsel der Mission, beim Laden eines Spielstands, vor der ersten Weltkarte und beim ersten Umschalten auf schöne Bäume (`_travel`, `_behind_veil` in `main.gd`). In Prüfungen ist er aus, außer mit `--laden`.
- **Filmszenen können mehr:** `hour` Tageszeit, `song` Musik, `lamp` Laternenschein, `show` aufgedeckte Orte, `credits` Abspann (`intro.gd`).

- **Lizenzen:** Seite unter Optionen (`license_page.gd`) mit der eigenen Lizenz, Godot samt Bausteinen, Schrift und Instrumentenklängen. Eigene Regeln in `LICENSE.md`: Mods und geänderte Fassungen erlaubt, 1:1-Kopien nicht. Ändert sich dort etwas, auch `OWN` in `license_page.gd` und den Abschnitt in `README.md` anpassen.

- **Automodus in der Pause:** eigener violetter Knopf unten rechts (`PauseMenu.robot_button`), schaltet dasselbe wie der Knopf in den Optionen.
- **Vorspann von Kapitel 9:** Sileth, Rauna und Odrun stehen mit ihren Trupps im Bild (`crew` in `Story.opening`), ihre Lager sind frei von Bäumen (`camps` in `terrain.gd`).
- **Dichte Figuren:** Innenseiten von Kragen, Ärmeln, Helmen und Umhängen werden gezeichnet. Das Titelbild rundet nur noch die klassischen Figuren, bei den neuen riss es Löcher.
- **Ultra sparsamer:** feinste Kronen, dichtes Gras und Eckenschatten nur, wo man sie sieht. In der Pause 30 statt 60 Bilder. Verbrauch auf dem Handy noch nicht gemessen.

## Fertig in 0.35

- **Kein Schieben im Gefecht:** Mehrere eigene Trupps gehen gemeinsam auf einen Gegner und verteilen sich um ihn (`Battle._separate`, `_encircle`). Dadurch gewinnt die Überzahl schneller, Schwierigkeit nachstellen.
- **Eigene Grenzen:** Unterhauptleute (einer je eigenem Dorf), Heiler (3) und Erwecker (2) zählen nicht mehr zur Truppengrenze. Fehlt ein Fußtrupp oder fehlen die Pioniere, lässt sich davon immer einer ausbilden (`Mission.APART`, `FOOT`, `posts`, `_spare`).
- **Hasen-Späher in Kapitel 2** bleiben nach dem Film stehen und gehören zum Heer.
- **Generäle in den Anfangsfilmen** sind zu sehen, wenn sie sprechen.
- **Nebel in Kapitel 8:** Jede Bank kriecht wie eine Raupe aus fünf Ballen, zwei kleine Schwaden zeigen voraus. Man sieht darin weiter als vorher (`moor.gd`, `Battle.MIST`).
- **Vulkan in Kapitel 6** neu gebaut: Krater mit Lavasee, Rinnen, Rauch (`Terrain._build_volcano`).
- **Trauerweiden** statt der Bäume mit abstehenden Pfählen, **Kristallwagen** mit Speichenrädern und Ochsen (`Machines.wagon`), **Dörfer** in Schnee und Salz passend zur Gegend (`village_look.gd`).
- **Schritte und Waffen je Truppentyp:** Rüstung, schwer, leicht, Pfoten; Schwert, Axt, Speer, Krallen (`Sound.STEPS`, `ARMS`). Höchstens zwei Arten von Schritten zugleich. Bogen und Armbrust klingen dunkler, ohne Zischen. Erzeugt mit `entwurf/ton/geraeusche.py`.
- **8 Bit überall neu:** Alle Stücke spielen dieselben Noten wie das Orchester, umgesetzt für fünf Stimmen (`entwurf/ton/acht.py`, Dateien mit `_b`). Die Auswahl heißt jetzt „Orchester“ und „8 Bit“.

## Fertig in 0.34

- **Lebensleiste:** bleibt voll und wechselt von Grün über Gelb zu Rot. Erst im Roten wird sie kürzer, und erst dort fallen Leute (`Squad.bar`).
- **Übung:** 20 statt 15 Schritte. Neu sind Bauen, Halten, Verteidigen, Patrouille und Heilen mit der gelben Leiste, dazu der Hinweis auf mehr Trupps je Dorf (`lesson.gd`).
- **Verteidigen:** Der Trupp bleibt stehen, wo er ist, und eilt erst zum Schützling, wenn dort ein Feind auftaucht. Danach kehrt er an seinen Platz zurück (`Squad.ward_stay`, `Battle._alarm`).
- **Felsrand:** Alle stehen auf der Höhe ihrer Truppmitte. Wer in der Reihe keinen Platz hat, rückt dicht daneben auf (`Squad._perch`, `Terrain.level_with`).
- **Weltkarte:** Von Kapitel 8 zu 9 dreht sich die Welt nicht weiter, die Kamera steigt mit Tarin den Weg hinauf und blickt schräg von oben auf die Feste (`WorldMap.at`, `rise`).
- **Weiter Blick:** Ab Entfernung 52 zeigen 16 Truppen eine einfache Fassung (`*_fern.res`, etwa die Hälfte der Dreiecke), Gras und Kraut werden beim Rauszoomen in kleinen Schritten weniger. Auf Ultra 23 bis 38 % weniger Dreiecke bei weitem Blick. Bildrate auf dem Handy noch messen.
- **Tarins Knopfsymbol** kommt jetzt aus seinem Gesprächsbild (`entwurf/stil_k/src_spiel/tarin_symbol.py`).

## Fertig in 0.33

- **Scharfe Gesprächsbilder:** 16 neue Bilder in `faces/`, gerechnet aus den Spielfiguren mit `werkzeug/gesichter.sh`, eingebunden über `faces.gd`. Nach jeder Änderung an einer sprechenden Figur neu rechnen.
- **Tarin** hat ein markanteres Gesicht: hohle Wangen, kräftige Brauen, Bartschatten.
- **Waffenhalle in der Burgmitte** (`barracks.gd`): Im Wellenmodus steht statt des Dorfes eine steinerne Halle mit zwei Türmen, Schmiede, Vorratshaus, Fechtkreis und Schießbahn auf einem Platz mit niedriger Mauer. Regeln unverändert.
- **Durchgesehene Grafik:** Felder mit Furchen, Weizen, Kohl und Garben statt verwaschener Flecken; Schneedecken auf Winterdächern; Moos nur noch, wo es hinpasst; hinter dem Kartenrand geht das Land weiter und versinkt im Dunst (`outland.gd`); schlanke Windstriche statt weißer Zacken an den Nebelbänken.
- **Umschalter „Figuren: neu / klassisch“** in den Optionen. Die Netze der 0.32 liegen unverändert in `figures/alt`, umgeschaltet wird sofort (`KGame.classic`, `Squad.adorn`).
- **Texturpakete angehalten** auf Wunsch, Zwischenstand auf dem Zweig `arbeit/pakete`. Nicht in der 0.33.
- **Feinere Figuren:** Alle Truppen, Helden und Generäle neu gebaut, jeder Mann im Trupp etwas anders (`mixed.gdshaderinc`, Bausteine in `k_troops.gd` und `k_mold.gd`). Etwa ein Viertel mehr Dreiecke auf Hoch und Ultra, einzelne Truppen bis 40 %, Helden bis 65 %. Bildrate auf dem Handy noch messen. `trim.gd` gilt nur noch für die klassischen Figuren.
- **Rundgang** (`--rundgang`): fotografiert je Kapitel Start und alle Dörfer nah und weit, zum Durchsehen der Grafik.
- **Bauplatz wählen** (`blueprint.gd`, `builder.gd`): In der Bauauswahl der Pioniere steht ein durchsichtiger Vorbau auf der Karte, grün geht, rot geht nicht, mit Grund. Tippen oder Ziehen verschiebt ihn, Punkte ringsum zeigen, wo sonst Platz ist (`Battle.spot`). Die Pioniere gehen hin und stellen sich im Kreis um die Baustelle (`Squad.ring`), das Katapult bleibt genau dort stehen, wo es gebaut wurde.
- **Katapult mit zwei Schussarten** (`Squad.scatter`, Werte `SINGLE` und `SPREAD` in `crafts.gd`): Einzelschuss alle 10 Sekunden, stark gegen Kriegsgerät und Türme der Horde. Streuschuss alle 6,5 Sekunden mit sechs kleinen Steinen gegen Truppen. Katapulte treffen jetzt auch die Türme der Hordendörfer (`Mission._batter`).
- **Verteidigen** (`Squad.protect`, `Battle._stay_by`): Befehl neben Halten. Danach antippen, was beschützt wird: Trupp, Wagen, eigenes Dorf, Schützenturm, Brücke, Tor oder ein Ort. Der Trupp geht mit, wehrt Feinde im Umkreis von 17 Metern ab und kehrt danach zurück.
- **Titelbild:** Die dunkle Feste steht auf einem Berg in verdorbenem, violettem Land (`title_haze.gdshaderinc`). Der Fels fließt beim Flug nicht mehr, sein Muster hing vorher vom Abstand zur Kamera ab.
- **Schlachtmusik** spielt nach dem Kampf noch eine Sekunde und gleitet dann in drei Sekunden aus (`AFTER`, `EBB`, `HUSH` in `sound.gd`). Vorher waren es rund 15 Sekunden.
- **Dörfer lohnen sich:** Ohne Dorf führt man 9 Trupps, jedes eigene Dorf erlaubt 3 mehr (`Mission.most`, `MAX_OWN`, `PER_VILLAGE`). Im Endkampf 4 und 3 je Dorf.
- **Belohnungen im Wellenmodus** neu rund um die Burg (`boons.gd`, `garrison.gd`): Turmwachen, Fallgruben, Ölfässer, Eichentore, Nachtschicht, Mehr Bauplätze, Sturmglocke. Weg sind Waldschatten, Herren der Höhe, Hornsignal, Schreckmoment. Das Angebot richtet sich nach der Lage (`Boons.need`), eine von dreien stärkt immer die Burg selbst. Alte Spielstände werden bereinigt (`Boons.tidy`).
- **Burg schöner:** Mauern aus Quadern (`mason` in `paint.gdshader`), Steinplatten im Hof, Gras und Bäume, Brunnen, Marktstände, Heuwagen, Laternen (`bailey.gd`). Ansichten mit `hof g --hof --level 3`. Auf dem Handy noch nicht gemessen.
- **„Alle“ im Wellenmodus** wählt die ganze Besatzung, im Feldzug weiter nur, was im Bild ist. Wer im Dorf sitzt, bleibt drin.
- **Automodus:** Die Kamera bleibt bei einem Kampf, auch wenn anderswo ein gleich großer läuft (`Autoplay.focus`).
- Prüfung für Bauen, Schussarten und Verteidigen: `--bauen`. Bilder des Rundflugs: `--titelflug`, mit `--film` auch Einzelbilder.

## Fertig in 0.32

- **Absturz behoben:** Fiel ein Trupp durch Blitz oder Kälte, stand er noch in der Liste der Schlacht, obwohl er schon gelöscht war. Das konnte das Spiel beenden (`battle._bury()` in `main.gd`, Prüfung in `--salz`). Alt, seit Kapitel 7.
- **Automodus** (`autoplay.gd`, Schalter in den Optionen, nur für Testphasen): Der Computer spielt Kapitel und Wellenmodus selbst, beantwortet Gespräche und Belohnungen, die Kamera folgt ihm. Wer selbst schiebt, hat zehn Sekunden Vorrang. Abschalten geht jederzeit über Pause und Optionen. Nach einem Kapitel tippt man selbst weiter, im Wellenmodus beendet er die Runde nach zehn Wellen. Gemessen: Kapitel 1 acht von acht, Kapitel 6 drei von vier (einmal steckengeblieben), Kapitel 5 und 7 je vier von vier, die übrigen je zwei von zwei. Im Wellenmodus hält er acht bis neun Wellen. Prüfung `--automodus`.
- **Klötzchen im Titelbild:** Vermutete Ursache ist der dunkle Rand, der die Bildtiefe liest, zusammen mit Kantenglättung. Bei „glatt“ ist er jetzt ganz weg, bei „Pixel“ gibt es keine Kantenglättung. **Auf dem Handy noch zu bestätigen.** Das Titelbild zeigt jetzt immer Stil und Feinheit aus den Optionen.
- **Optionen:** Schalter für die FPS-Anzeige und den Automodus, Zurück und Sound stehen immer in der letzten Reihe.
- **Steine am Boden** von Dörfern und Wegen bleiben auf Hoch und Ultra auch beim Herauszoomen sichtbar, in der Ferne einfacher gerechnet (`stones_far`).
- **Ausbildung:** Neue Trupps kommen an der Seite zur Kartenmitte heraus (`Mission._gate`).
- **Falk** hat ein eigenes Bild und reitet als Einzelner durch Wälder, der Reitertrupp weiter nicht.
- **Anfangstrupps** stehen nicht mehr in Pilzen oder Steinen (`Terrain._manned`).

## Fertig in 0.31

- **Neue Musik mit Orchester:** Beim Titel gehen „Der Schwur“ und „Der Aufbruch“ ineinander über. Die Schlachtmusik hat drei leicht verschiedene Fassungen, jedes Gefecht beginnt mit einer anderen (`WARS` in `sound.gd`). Danach wird sie sieben Sekunden lang leiser, ein kurzer Ausklang führt in die friedliche Musik zurück (`_march`). Geprüft in `--neu`.
- **Neue Flammen** (`flame.gd`, `flame.gdshader`): dasselbe Feuer für Flammenschwert, Feuerschalen, Dörfer, Tore, Brandpfeile, Titelbild und Weltkarte. Auf Hoch kommen Schein und Funken dazu, auf Ultra mehr Zungen und Rauch. Ein Zeichenaufruf je Feuer.
- **Boden im Titelbild** wie im Spiel: Büschel, Halme, Klee, Erde und Kiesel statt einer grünen Fläche, dafür deutlich weniger Gras (`LUSH`, `TUFTS`).
- **Titelanfang:** Beim Start des Spiels sieht man nur Himmel, der Name erscheint, darunter „Als die Eidfeuer erloschen, blieb nur ein Schwur.“ und „Zum Starten tippen“. Ein Tipp schwenkt die Kamera in 5 Sekunden hinunter, dann kommen die Knöpfe nacheinander, erst danach zählt die Ruhezeit bis zur Kamerafahrt. Ein zweiter Tipp kürzt ab. Nur einmal je Spielstart (`greet()` in `title.gd`, `lift` in `title_scene.gd`).
- **Titelbild leichter:** Boden, Wald und Gras liegen in Kacheln (`_tiles`, `_land`), gezeichnet wird nur, was im Blickfeld oder knapp daneben liegt. Halme schrumpfen in der Ferne sanft weg statt aufzuploppen (`HALM`). Wolken werden nur dort berechnet, wo welche sein können. Höchstzahl an Bildpunkten je Grafikstufe (`DOTS`). Bevor der Himmel erscheint, wird alles einmal unsichtbar gezeichnet (`warm`), damit der Schwenk nicht stockt.
- **Menü als Viereck:** Kampagne und Wellenmodus groß untereinander, darunter vier kleine Knöpfe.
- **Burghügel im Titelbild:** Kuppe bis `KEEP_FLAT` eben, die Burg steht ganz auf. Der Fluss macht dort einen Bogen, ein Dorf ist umgezogen.
- **Falk in Kapitel 1:** reitet um die Wachen herum und hält gut sechs Meter vor Tarin, ihm zugewandt. Wer weitertippt, sieht Darsteller mit `stay` trotzdem schon an ihrem Platz (`_arrive` in `intro.gd`).
- **Titelbild mit Kamerafahrt:** Das Bild steht 16 Sekunden, dann fliegt die Kamera knapp eine Minute über Heer, brennendes Dorf, Burg und Eidfeuer zur dunklen Feste und zurück, im Kreis. Bahn in `FLIGHT` in `title_scene.gd`, Prüfung in `--neu`. Das Tal ist für den Flug ausgebaut (Fernwald mit Bodenschatten, Äcker, Uferschilf, Schneegipfel, Lager der Horde): etwa doppelt so viele Dreiecke wie vorher, auf dem Handy noch zu messen.
- **Kapitel 9, Die dunkle Feste** (`relief.gd`): Tarin führt eigene Trupps (höchstens sieben mit ihm), Sileth, Odrun und Rauna halten selbstständig je ein Eidfeuer. Drei brennende Feuer schmelzen das Eistor in 340 Sekunden, jede geschaffte Hilfe spart etwas. Hilferufe haben 70 Sekunden Frist, ein Schild zeigt Weg und Zeit und lässt sich antippen. Danach löscht Vharoth vier Eide nacheinander, zuletzt Tarins. Zwei Enden. Der Testspieler gewinnt in 10 bis 12 Minuten, auch wenn er nie hilft (dann dauert es länger). In zwei von acht Läufen fiel Tarin im letzten Teil.
- **Eisige Böen** (`Relief._wind`): Etwa jede Minute, acht Sekunden vorher angekündigt. Im Freien verlieren Trupps bis zu einem Fünftel Kraft und werden langsamer, auch die Horde.
- **Entscheidungen im Endkampf** (`Relief._old_friends`, `Relief.trust`): Wer vertraut, kommt, wenn Tarin seinen Eid verliert. Die anderen Wahlen helfen von Anfang an: mehr Zeit bei Hilferufen, Reiter, Zwerge, Orks.
- **Kapitel 7, Die Salzebene** (`duel.gd`, `thunder.gd`): Zwei Außenlager einnehmen, dann der Zweikampf Tarin gegen Urshka. Leuchtet der Boden rot, holt sie aus. Weicht Tarin aus, steht sie kurz offen. Danach die Entscheidung Bündnis oder Heimkehr und drei Angriffe von Qarrith. Der Testspieler gewinnt in 15 bis 17 Minuten.
- **Kapitel 8, Der vergessene Turm** (`moor.gd`): Drei Wachlaternen in freier Reihenfolge, dann Tarin zum Turm, dann drei Runden gegen Qarrith. Seine Sprüche verraten, welcher von vieren echt ist und wohin die Dunkelheit fällt. Danach die Szene mit dem Wachbuch. Der Testspieler gewinnt mit jeder Begleitung in 11 bis 13 Minuten, wer nur rät, verlor in beiden Versuchen (vor der letzten Milderung).
- **Wandernder Nebel** (`terrain.drift`): Pfeile am Boden und auf der kleinen Karte zeigen die Richtung. Wer darin steckt, ist unsichtbar und sieht nur 9 m weit, auf beiden Seiten.
- **Heldenwahl** (`Roster.mate()`): Vor Kapitel 8 wählt man Sileth, Odrun oder Rauna. Die Einleitung passt sich an.
- **Gewitter**: Etwa alle 21 Sekunden leuchtet eine Salzsäule, gut vier Sekunden später schlägt der Blitz ein. Er kostet Trupps knapp ein Drittel ihrer Kraft und zeigt vier Sekunden lang alle Feinde. Während Qarriths Angriffen kommt er etwa alle 12 Sekunden.
- **Rauna als Heldin**: Trupps in ihrer Nähe sind etwas schneller. Wolfsform hält 12 Sekunden, ohne Tarin oder einen Trupp in der Nähe verliert sie die Kontrolle.
- **Stimmen**: Rauna, Urshka, Qarrith und Vharoth leihen sich vorhandene Stimmen (`LIKE` in `sound.gd`).
- **Zielmarken unauffälliger** (`_draw_leads` in `bars.gd`): Die Linien zum Ziel sind dünn, nach dem Befehl knapp zwei Sekunden zu sehen und danach nur noch angedeutet. Sie liegen unter den Bannern und fallen weg, sobald ein Trupp am Ziel kämpft. Roter Kreis und Schwerter sind kleiner, die Klammern verblassen.

## Fertig in 0.30

- **Übung mit Falk**: eigener Knopf im Hauptmenü, 15 Schritte in 7 Abschnitten auf eigener Karte, etwa fünf Minuten. Pfeil und goldener Rahmen zeigen, was anzutippen ist. Jeder Schritt lässt sich überspringen, verlieren kann man nicht.
- Vor dem ersten Feldzug fragt Falk einmal, ob man die Übung machen möchte.
- Gespeichert wird in der Übung nicht. Danach geht es mit Prolog und Kapitel 1 weiter.

## Titelbild, Menü und Kampagnenkarte (Entwürfe)

- Je drei Varianten liegen in `entwurf/menue/bilder`.
- Wunsch: Das Titelbild ändert sich mit dem Feldzug, nach jedem besiegten General, vor dem Endkampf und nach dem Sieg.
- Entschieden: Titelbild 1A (Lagerfeuer) in sechs Stufen. Die Kampagnenkarte bekommt den Stil von 3A (3D-Landschaft).
- Entschieden: Kampagnenpfad als drehbare Welt, bildfüllend, Hintergrund gern eine Galaxie (Fassung D2: Galaxie, näher dran).
- Entschieden: Knöpfe und Tafeln nach Entwurf 6F (Matt und klar), im Menü und im Spiel gleich.
- Truppen: Schon die erste Mission braucht mehrere Truppenarten. Später freigeschaltete Völker bringen besondere Truppen, die mehr können, andere ersetzen oder aufwerten.
- Hauptmenü und Bedienung im Spiel sollen denselben Stil haben.
- Entschieden: Vor jeder Mission wählt man die Truppen aus, die man mitnimmt. Am Anfang drei Truppenarten, nach jedem besiegten General eine mehr. Der Hauptmann ist immer dabei und zählt nicht mit. Die Auswahl gilt auch für die Ausbildung in den Dörfern.

## Heldengruppe, entschieden

- Vier Generäle, vier Helden mit Tarin. Bis zum Endkampf sind alle Völker des Lichts dabei: Mensch (Tarin), Elfe (Sileth, seit Kapitel 5), dazu ein Zwerg und ein Tiermensch.
- Jeder Held kommt in einem Kapitel mit einem General dazu, stärkt Trupps in seiner Nähe, hat eine eigene Fähigkeit und muss dort überleben.
- Im Endkampf stehen alle vier gemeinsam gegen Vharoth, mit dem Heer dahinter.
- Tiermensch: **Rauna Grauwind**, die Wölfin, die ihre eigene Tierform fürchtet.
- Zwerg: **Odrun Kettengrund**, Tochter des Schmieds Brumdar. Kommt in Kapitel 6 dazu, sobald sie befreit ist.

## Kapitel 6, entschieden

- Zwergenstadt am Vulkan. General ist Merrowin der Zähler, ein höflicher Untoter, der Buch über jeden Toten führt. Er schickt seine Truppen dorthin, wo eure Linie am dünnsten ist.
- Ablauf: erst Odrun aus dem Kerker befreien, danach gemeinsam den General stellen. Ab der Befreiung muss sie überleben.
- Odrun: Trupps in ihrer Nähe halten mehr aus. Auf Knopfdruck glühen deren Waffen und setzen Feinde in Brand.
- Lava teilt die Stadt. Schleusen lenken sie um, das öffnet und versperrt Wege. Auch die Horde kann sie umstellen.

## Kapitel 7, entschieden

- Salzebene im Gewitter. General ist Urshka Breitnarbe, eine Orkkriegerin, die ihr Wort hält und nie von hinten angreift.
- **Rauna Grauwind** ist von Anfang an dabei und führt euch über ihre Heimat. Ihre Tierform verschweigt sie, bis sie im Kampf hervorbricht. Sie muss überleben.
- Rauna: Trupps in ihrer Nähe sind etwas schneller. Auf Knopfdruck „Wolfsform mit Halt“: kurz sehr stark. Sind Tarin oder ein Trupp nahe, bleibt sie lenkbar. Allein stürzt sie sich auf den nächsten Feind.
- **Gewitter:** Jeder Blitz zeigt kurz alle Feinde auf der Karte. Er schlägt an hohen Salzsäulen ein, das wird vorher angezeigt. Wer dort steht, wird verletzt.
- **Ablauf:** Fallen Urshkas zwei Außenlager, fordert sie Tarin zum Zweikampf. Die Heere bilden einen Kreis. Mischen sich eigene Trupps ein, tut ihr Heer es auch. Verliert Tarin, verschont sie ihn, und nach einer Pause darf man sie erneut fordern. In der Zwischenzeit greift ihr Heer an.
- Danach bittet Urshka um ein Gespräch, weil Vharoth ihr Volk opfern will. **Qarrith**, der freundliche Dämon, schickt Vharoths Truppen gegen beide Seiten.
- **Vierte und letzte Entscheidung:** Bündnis (ihre Orks kämpfen sofort mit) oder Heimkehr (ihr haltet die zweite Hälfte allein, dafür kommt sie im Endkampf unangekündigt zu Hilfe).

## Kapitel 8, entschieden

- Moor bei Nacht rund um Vharoths alten Turm. Gesucht wird sein Wachbuch. General ist Qarrith.
- **Wandernder Nebel:** Nebelbänke ziehen langsam über die Karte, ihre Richtung ist vorher zu sehen. Wer darin steckt, ist unsichtbar und sieht selbst kaum etwas. Gilt für beide Seiten.
- **Drei Wachlaternen** rund ums Moor der Horde abnehmen, Reihenfolge frei. Jede lichtet ein Stück der Dunkelheit um den Turm. Brennen alle drei, ist der Weg frei.
- **Kampf gegen Qarrith:** Er hüllt Gegenden in Dunkelheit und zeigt drei Abbilder. Seine Sprüche verraten, wo der echte steht oder wo er gleich angreift. Ein falsches Abbild platzt, dort erscheint ein Trupp der Horde, und Qarrith entschuldigt sich höflich.
- **Held:** Vor dem Kapitel wählt man Sileth, Odrun oder Rauna. Alle vier zusammen gibt es erst im Endkampf.
- **Danach die Wahrheit:** Auf der letzten Seite steht Tarins Name. Als Laufbote trug er Vharoths Hilferuf aus. Qarrith verrät, dass Vharoth vergessen wurde und alle Eide auslöschen will. Dass man ihn ablösen kann, wird höchstens angedeutet. Qarrith bleibt zurück und kämpft nicht mit.
- Keine Entscheidung in diesem Kapitel, alle vier sind vergeben.

## Kapitel 9, entschieden

- Vharoths dunkle Feste im Schneesturm. Alle vier Helden sind dabei.
- **Wunsch des Nutzers zum Ablauf:** Man steuert Tarin und einen eigenen Trupp. Sileth, Odrun und Rauna sind Verbündete mit eigenen Truppen, die der Computer führt. Alle kämpfen gleichzeitig um die drei Eidfeuer. Die Verbündeten halten sich allein, aber zwischendurch wird einer härter angegriffen und ruft um Hilfe. Dann hat man eine begrenzte Zeit, um hinzukommen und die Welle abzuwehren. Danach geht es zurück zum eigenen Feuer. Man muss alles im Blick behalten. Brennen alle drei Feuer, geht es zu Vharoth.
- **Eigenes Heer:** Tarin und etwa fünf Trupps, Nachschub aus einem eigenen Dorf. Er steht in der Mitte, die drei Verbündeten erobern und halten je ein Feuer.
- **Zu spät beim Hilferuf:** Der Held geht verwundet zu Boden, die Horde löscht sein Feuer. Nach einer Weile steht er wieder auf, das Feuer muss gemeinsam zurückgeholt werden.
- **Gegen Vharoth** ziehen alle Verbündeten mit und kämpfen von selbst. Löscht er einem den Eid, ruft der um Hilfe, und man schützt ihn auf dem Weg zum Feuer.
- **Schneesturm:** In angekündigten Böen verlieren Trupps im Freien langsam Kraft und werden langsamer, auch die Horde. Feuer, Dörfer und Tarins Flammenschwert schützen.
- **Vharoth löscht Eide aus:** Er nimmt den Helden nacheinander ihre Kraft und löscht Eidfeuer. Jeder Held holt sich seinen Eid an einem Feuer zurück. Stehen alle vier wieder, kann Tarin zu ihm vordringen und ihn ablösen. Erschlagen kann man ihn nicht.
- **Letzte Szene:** Tarin liest die letzte Seite des Wachbuchs vor, gibt zu, der Bote gewesen zu sein, und spricht die Worte der Ablösung. Vharoth legt Helm und Waffe ab und darf gehen. Ruhig und traurig.
- **Zwei Enden:** Vertrauen dem Bund mindestens drei von vier, teilen sich alle Völker die Wache, sonst bleibt Tarin allein im Turm. Es zählen: Pikk verschont, Ysmeth laufen gelassen, bei Brumdar die Wahrheit gesagt, Urshka in beiden Fällen.
- **Folgen im Kampf:** Wer dem Bund vertraut, kommt im schwersten Moment zu Hilfe (Pikks Goblins, Ysmeths Schützen, Brumdars Zwerge, Urshkas Orks nach der Heimkehr). Die anderen Wahlen geben einen kleinen Vorteil von Anfang an.
- **Helden:** Nur Tarin muss überleben. Die anderen gehen verwundet zu Boden und stehen nach einer Weile am nächsten Eidfeuer wieder auf.

## Fertig in 0.29

- **Kapitel 6, Die kalte Esse** (`tally.gd`, `lava.gd`, `sluice.gd`, `cage.gd`): Odrun befreien, dann gemeinsam Merrowin den Zähler stellen. Danach die Entscheidung über Brumdars Risse: schweigen oder die Wahrheit sagen. Die Wahl wird gespeichert, ihre Folge kommt im Endkampf.
- **Lava mit zwei Schleusen**: Ein Arm erkaltet und wird zum Weg, der andere füllt sich. Etwa 140 Sekunden nach dem Umlegen schickt die Horde jemanden, der sie zurückstellt.
- **Merrowins Buch**: Je 100 Gefallene beider Seiten (ohne Untote) steht bei ihm ein Trupp Untote auf. Seine Angriffe gehen auf das am schwächsten besetzte Dorf und werden angesagt. Ohne glühende Waffen trifft man ihn nur halb so hart.
- **Odrun als Heldin**: Trupps in ihrer Nähe nehmen ein Viertel weniger Schaden. Glühende Waffen treffen zehn Sekunden lang ein Viertel härter und setzen Feinde in Brand.
- **Folge von Kapitel 5**: Ist Ysmeth gefangen, zeigt die Minikarte die Lager der Horde. Lief sie frei, geht der Kerker doppelt so schnell auf.
- **Prologmusik** Nummer 3 (Spieluhr).
- **Zielmarken**: Was eigene Trupps angreifen, bekommt einen roten Kreis und gekreuzte Schwerter. Von ausgewählten Trupps führen Linien zum Ziel. Gilt für Trupps und Türme.
- **Alle** wählt nur noch Trupps, die im Bild sind, und lässt Anführer auf dem Weg ins Dorf in Ruhe.

## Fertig in 0.28

- **Kapitel 5, Haus Silberlaub** (`hunt.gd`, `brazier.gd`): Jagd auf Ysmeth Halblicht in drei Runden, mit Lebensbalken und Leibwache. Danach die Entscheidung: gefangen nehmen oder laufen lassen. Die Wahl wird gespeichert, ihre Folge kommt erst ab Kapitel 6.
- **Nacht mit Wirkung**: Im Dunkeln sehen alle weniger weit, und die Horde ist ein Fünftel stärker. Sechs Feuerschalen heben das auf: Tarin entzündet sie sofort, Trupps in vier Sekunden, die Horde löscht sie in sieben. Ysmeth flieht nur an dunkle Orte.
- **Sileth als Heldin**: Schützen in ihrer Nähe treffen ein Fünftel härter. Silberlicht macht zwölf Sekunden lang alles um sie hell. Fällt sie, ist das Kapitel verloren.
- **Filmszenen** mitten im Kapitel, bei der ersten Begegnung und wenn Ysmeth gestellt ist.
- **Flaggen** trägt nur noch der Bote.

## Fertig in 0.27

- **Falk (Bote)** bleibt nach dem Vorspann auf der Karte und ist spielbar, aber nicht ausbildbar. Dabei in Kapitel 1 und 3.
- **Verbündete Posten** bewachen Anhöhen und Schleichwege. Sie folgen, sobald Tarin, ein Unterhauptmann oder Falk bei ihnen ist, und zählen nicht zur Truppengrenze. Für den Spieler leuchtet nur ein kleiner Kreis um sie, im Kampf gelten ihre normalen Reichweiten.
- Nur in einigen Kapiteln: In Kapitel 1 steht ein Posten nah am Start, keiner ist bedroht. In Kapitel 3 greift die Horde den Posten im Feindgebiet nach einer Warnung an, mit vorhandenen statt neuen Feinden. Jede Mission bleibt ohne sie schaffbar.

## Fertig in 0.26.1

- **Bis 120 Bilder** auf Sparsam und Mittel, abschaltbar in den Optionen. Reicht es dafür nicht, läuft es ruhig mit 60. Hoch und Ultra zielen auf 60.
- **Weit oben** weniger Gras und einfachere Schatten in Ecken, spart vor allem auf Mittel und Ultra.
- **Lichtkreis um eigene Dörfer** gedämpft und nachts orange statt weiß.

## Fertig in 0.26

- **Bildrate**: Ziel sind 60 Bilder auf Sparsam, Mittel und Hoch, mindestens 30 auf Ultra, auch ganz herausgezoomt. Rechenaufwand herausgezoomt, gemessen am Rechner ohne Grafikchip: Mittel -25 %, Hoch -48 %, Ultra -40 %. Hoch kostet damit weniger als Mittel in 0.25.1. Auf dem Handy noch zu bestätigen.
- **Tempo-Wächter** (`pace.gd`): Wird es zu langsam, rechnet das Spiel mit etwas weniger Bildpunkten, bei Luft wieder mit mehr.
- **Hoch und Ultra** unterscheiden sich deutlich: Ultra hat Lichtbahnen, kräftige Wolkenschatten, Pollen in der Sonne, spiegelndes Wasser und den dichtesten Bewuchs.
- **Geisterschatten** rund um Banner und Stangen sind weg.
- **Tarin beim Kapitelstart**: Er hebt das Schwert, bevor es losgeht.
- **GitHub auf Englisch**: Startseite, neues Entwicklungstagebuch und Truppenseite als Bildtafeln (`entwurf/github/seiten.py`), dazu drei Profilbilder.
- **Entwurf**: drei fliessende Prologmusiken (`entwurf/ton/prolog10.py`). Die Auswahl steht noch aus, im Spiel laeuft noch die alte.
- **Titelbild als Vorschau**: In den Optionen zeigt es Grafikstufe, Schatten, Stil und Feinheit sofort.
- **Truppen im Stehen**: Einzelne Soldaten schauen sich ab und zu um, heben die Waffe, verlagern ihr Gewicht oder wippen. Das rechnet allein die Grafikkarte.
- **Tarin auf der Weltkarte** atmet, schaut sich um, hebt das Schwert, geht auf Reisen und jubelt, wenn man ein Kapitel startet.

## Fertig in 0.25

- Missionsmusik „Glut“ in 16 und 8 Bit (`entwurf/ton/still9.py`): leises Zupfmuster mit Pausen, kein Dauerton. Die Kampfmusik „Wuchtig“ (`entwurf/ton/glut_kampf.py`) nimmt dasselbe Motiv im doppelten Tempo auf, mit kräftigem Bass.
- Truppenwahl vor jedem Kapitel (`roster.gd`, `roster_menu.gd`): drei Plätze am Anfang, nach jedem gewonnenen Kapitel einer mehr und ein neues Volk (Elfen, Zwerge, Tiervolk). Sobald es Generäle gibt, soll das Freischalten an ihnen hängen. Tarin, Unterhauptleute und Pioniere sind immer dabei. Der Wellenmodus bleibt ohne Auswahl.
- Neue Truppen: Speerträger (doppelt so stark gegen große Gegner, Speerwall) und Jäger (kurze Reichweite, Brandpfeile).
- Doppelt tippen heißt rennen (`Squad.dash`). Die Puste reicht 9 Sekunden und kommt im Stehen am schnellsten zurück.
- Die Horde flieht nicht mehr aus Kämpfen (`wits.gd`). Nur wer Schützen nicht erreichen kann, geht aus der Schussbahn.
- Optionen auch in der Pause. Es sind dieselben Tafeln wie im Startmenü, sie ziehen nur um.
- Ab und zu zieht eine Böe über die Karte (`weather.gd`, `gust.gdshaderinc`): Gras legt sich um, Kronen biegen sich, Laub fliegt. Rein fürs Auge.
- Titelbild: Heer und Plünderer stehen, statt auf der Stelle zu gehen.
- Truppenbilder und Bauzeichen als Pixelbilder aus den Spielfiguren (`entwurf/stil_k/src_spiel/icons_pixel.py`).

## Fertig in 0.24

- Kampagnenkarte im Pixel-Stil (`world_map.gd`, `mission_menu.gd`, Shader `world_*.gdshader`): bemaltes Land, harte Pixel nach der Option „Pixel fein“, auf niedrigen Grafikstufen weniger Bäume.
- Titelbild zeigt den Krieg (`title_scene.gd`): brennende Dörfer, Rauch und Hordenbanner, je weiter der Feldzug, desto ernster.
- Schriftzug als eigene Pixelkunst (`art/schriftzug.png`, erzeugt in `entwurf/weltkarte_titelbild/schrift`), Schrift Jersey 15 für alle Texte. Lange Truppennamen werden kleiner statt abgeschnitten.

## Fertig in 0.23

- (Bis 0.36, seit 0.37 ein 3D-Film) Prolog (`prologue.gd`, Bilder aus `entwurf/prolog/film.py`): acht bewegte Pixelbilder mit eigenem Musikstück, das genau auf die Schnitte passt. Läuft beim ersten Start der Kampagne, danach über den Knopf „Prolog“ auf der Karte.
- Neuer Hauptmann mit Flammenschwert, Eidfeuer (Trupps in seiner Nähe schlagen härter zu) und der Fähigkeit Eidflamme. Truppen etwas größer.
- Wichtige Figuren stehen mit Namen da, die Rolle in Klammern: Tarin (Hauptmann), Fennik Langspur (Späher), Dagna (Grubenmeisterin), Pikk (Häuptling von Krummbach).
- Titelbild „Aufbruch im Morgenlicht“, gleiche Knöpfe mit Symbolen in allen Menüs, die Missionen heißen Kapitel.
- Aufstellungen nach Volk (`formation.gd`): Heere in Reihen, Rudel, Halbkreis, Haufen, Keil, Schwarm und Schützenkette.
- Neue Titelmusik mit nahtloser Schleife und kurzem Trommelteil am Übergang. Figuren sprechen mit einem Textton, 8-Bit- und 16-Bit-Rufe gibt es in den Optionen.
- Fassung für Windows mit Tastatur (`desk.gd`).

## Fertig in 0.22

- Einführung jeder Mission neu (`intro.gd`, `story.gd`): Kapiteltafel, Kamerafahrten mit eigenen Darstellern, Erzähler und sprechende Figuren, sanfter Übergang ins Spiel.
- Freie Fallen und Barrikaden gibt es nicht mehr. Der Pfahlgraben bleibt als fester Ausbau vor den Burgtoren.
- Eingestürzte Brücken (`bridge.gd`, Feld `bridges` in `levels.gd`) in den Missionen 1, 2 und 3: Pioniere richten sie auf, danach können beide Seiten hinüber.
- Türme beider Seiten (`tower_look.gd`): Zelttürme mit blauem Dach beim Licht, Palisadentürme bei der Horde. Ist ein Schützenturm besetzt, ist das Dach vorn offen.
- Ton (`sound.gd`, `sound_menu.gd`): Musik, Effekte und Stimmen zum Text. Kampfmusik als Orchester oder 8 Bit.
- Baufortschritt Teil für Teil mit Gerüst und Holzstapel (`rise.gd`) bei Türmen, Katapult, Rammbock und den Bauplätzen der Burg.

## Fertig in 0.21

- Wege sind freier gezeichnet (`_plan_ways` in `terrain.gd`): Sie weiten sich, bilden an Kreuzungen Plätze, haben Grasinseln. Die Wegsuche richtet sich weiter nach der Wegmitte.
- Einzelne Bäume und lockere Gruppen (`_build_loners`) mit Abstand zum Wald. Sie versperren nichts und sind kein Versteck.
- Hoch und Ultra: ruhigere Baumkronen und viel mehr Bewuchs in Gruppen (`clutter.gd`): Buschwerk, Blumenfelder, Heide, hohes Gras, Felsgärten, Totholz, Trümmer, Dornen, Schilf.
- Bäume sind größer (etwa dreimal so hoch wie ein Soldat). Kronen vor einem Trupp werden durchsichtig (`thin_crowns`).
- Karten sind je Seite 20 % länger (`SIZE` in `terrain.gd`, `GROW` in `levels.gd`), nur die Burg bleibt gleich groß.
- Keine Erdflecken mehr in Wiesen, tiefe Mulden sind abgeflacht.
- Anführer gehen um fremde Dörfer herum statt mitten hindurch (`find_path`).
- Pause als eigene Tafel über den ganzen Bildschirm (`pause_menu.gd`). Dahinter lässt sich nichts bedienen.
- Spielstände von vor 0.21 werden beim Start gelöscht (`SaveGame.sweep`), der Fortschritt im Feldzug bleibt.

## Vorgemerkt

- Cinematics bei den vier Generälen und dem Endboss.

## Fertig in 0.20

- Grafikstufen neu: Sparsam, Mittel (wie bisher), Hoch und Ultra. Hoch und Ultra (`fancy` in `gfx.gd`) haben belaubte Bäume (`foliage.gd`), zusätzlichen Schmuck auf der Karte (`clutter.gd`), eigene Muster für Boden, Wasser, Fels und Häuser (`noise.gdshaderinc`) und verzierte Truppen (`trim.gd`).
- „Lauern“ gibt es nicht mehr, „Halten“ reicht.
- Gegner können aus einem laufenden Nahkampf nicht mehr fliehen (`wits.gd`).

## Fertig in 0.19

- Schlanke Handy-Ansicht im Querformat (`slim` in `hud.gd`, unter 480 Punkten Höhe): eine Zeile Ziel, eine Zeile Befehle passend zur Auswahl, kleinere Bilder und Karte. Der Pfeil klappt alles auf, der Stern zeigt Fähigkeiten. Auf dem Tablet bleibt alles wie vorher.

## Fertig in 0.18

- Banner mit Symbol und Leiste über jedem Trupp (antippbar), Bildleiste der Auswahl, Aufgabenliste, Reichweitenring, Befehle Angreifen, Halten und Patrouille.
- Fünf Bauweisen für Dörfer (`village_look.gd`): Lichtbaum, Terrassen, Pfahldorf, Ruinen, Hügelhäuser.
- Landschaften (`_plan_biomes` in `terrain.gd`): Jedes Dorf prägt seine Gegend. Boden, Bäume und Schmuck werden an den Rändern nach Anteilen gemischt, deshalb gibt es keine harten Kanten.
- Pfahldörfer liegen im selben Wasser wie der Bach (`streams` in `levels.gd`, `_wade`). Das Wasser ist seicht und begehbar.
- Berge rund um Terrassendörfer (`_plan_peaks`), unregelmäßige Hügel (`_plan_rims`).
- Schleichwege (`trails` in `levels.gd`), erkennbar an kleinen Steintürmen, mit Wachposten.
- Kamera beim Heranzoomen flacher.

## Fertig in 0.17

- Wälder sind geschlossene Flächen mit klarem Rand und dunklem Boden (`_plan_forest` in `terrain.gd`). Lichtungen gibt es nur noch, wenn sie groß genug sind. Der Selbsttest prüft das auf jeder Karte.
- App-Symbol im Pixel-Stil: Schwert mit heller und dunkler Flamme (`entwurf/symbol/icon.py`).
- Startbildschirm ohne altes Standbild, die bewegte Szene blendet aus dem Dunkeln auf.

## Fertig in 0.16

- Flaggentürme stehen dicht am Dorfzaun und auf derselben Höhe wie das Dorf.
- Schadensstufen Grün, Gelb, Rot (`squad.gd`, `RED`): Leute fallen erst im roten Bereich. Heiler heilen nur noch Verletzte.
- Spezialtruppen mit Obergrenze (`limit` in `Squad.KINDS`): Reiter 2, Heiler 2, Elfen-Erwecker 1. Reiter sind stärker und kommen nicht in den Wald. Heiler und Erwecker sind Einzelfiguren und suchen selbst nach Verwundeten.
- Selbsterhaltung der Horde (`wits.gd`): Schützen stürmen oder ausweichen, Flucht und Erholung.
- Ein angetipptes Dorf ist allein ausgewählt.
- Schönere Grafik mit Regler (`gfx.gd`): glatte Felskanten, Gras und Blumen, Ufer, weiche Schatten in Ecken, Wolkenschatten.
- Trupps machen Wagen Platz. Mission 3 beginnt mit Heiler und Reitern.

## Fertig in 0.15

- Flaggentürme vor jedem Dorf (`village.gd`, `mission.gd`): einreißen, mit Pionieren neu bauen, für beide Seiten gleich. Die Horde baut mit Goblins. Wird ihr Turm angegriffen, macht das Dorf einen Ausfall. Ohne Pioniere und ohne Dorf darf zur Not jeder Trupp bauen.
- Nur Anführer betreten Dörfer, und nur eigene. Hauptmann und Unterhauptleute in der Nähe ziehen von selbst ein. Haupthaus und Sammelpunkt je Dorf.
- Ein Trupp Pioniere gehört zu jedem Start. Schützentürme und Fallen gehen nur abseits der Dörfer.
- Hasen erkunden auf Wunsch allein (`roam.gd`). Bogenschützen knien statt schneller zu schießen.
- Kamerafahrt mit Erzählung vor jeder Mission (`intro.gd`, Texte in `story.gd`).
- Weltkarte dreht sich schon nach einem kurzen Wisch.
- Wellenmodus: zerstörbare Tore, Bauplätze, Fallen, Katapult und Rammbock, Schanzer der Horde, Eidschmiede mit dauerhaften Verbesserungen.
- Mission 1 etwas leichter, weil Dörfer jetzt mehr Arbeit machen.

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
- Die Prüfung `wellen` meldet ab und zu „Gleicher Stand nach dem Laden“ mit `.hidden`. Das kam schon vor Kapitel 7 vor (gleicher Test mit altem Stand). `hidden` wird wie `seen` laufend neu berechnet.

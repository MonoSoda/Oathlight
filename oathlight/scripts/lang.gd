class_name Lang
extends RefCounted
## Deutsch und Englisch. Die deutschen Texte im Code sind zugleich die Schluessel.

const FILE := "user://einstellungen.cfg"
const EN := {
	"Wische, um die Welt zu drehen": "Swipe to turn the world",
	"Menschen-Heiler": "Human Healers",
	"Menschen-Pioniere": "Human Pioneers",
	"Pikks Goblins": "Pikk's Goblins",
	"Lichtkreis": "Circle of light",
	"Zum Bauen müssen die Pioniere stehen und Ruhe haben.": "To build, the pioneers must stand still and be left in peace.",
	"%s brennt! Vertreibe die Horde. Pioniere können die Häuser reparieren.": "%s is burning! Drive off the horde. Pioneers can repair the houses.",
	"brennt: %d %%": "burning: %d %%",
	"%s kämpfen für sich. Sie folgen deinem Hauptmann und helfen, wo Feinde sind.": "%s fight on their own. They follow your captain and help wherever enemies are.",
	"Kampagne": "Campaign",
	"Wellenmodus": "Wave mode",
	"Optionen": "Options",
	"Beenden": "Quit",
	"Zurück": "Back",
	"Speichern": "Save",
	"Laden": "Load",
	"Verlassen": "Leave",
	"Abbrechen": "Cancel",
	"leer": "empty",
	"Automatisch": "Auto",
	"Welle %d": "Wave %d",
	"Spiel speichern": "Save game",
	"Spiel laden": "Load game",
	"Vor dem Verlassen speichern?": "Save before leaving?",
	"Speichern und verlassen": "Save and leave",
	"Ohne Speichern verlassen": "Leave without saving",
	"Platz %s überschreiben? Noch einmal tippen": "Overwrite slot %s? Tap again",
	"Gespeichert auf Platz %s.": "Saved to slot %s.",
	"Speichern hat nicht geklappt. Ist noch Speicherplatz frei?": "Saving failed. Is there any storage space left?",
	"Dieser Spielstand lässt sich nicht laden.": "This saved game cannot be loaded.",
	"Spielstand geladen. Mit „Weiter“ geht es los.": "Game loaded. Tap “Continue”.",
	"Sprache: %s": "Language: %s",
	"Schatten: %s": "Shadows: %s",
	"Grafik: %s": "Graphics: %s",
	"Pixel": "pixel",
	"Pixel fein: %d": "Pixel detail: %d",
	"glatt": "smooth",
	"Alle Missionen offen: %s": "All missions unlocked: %s",
	"an": "on",
	"aus": "off",
	"Weiterspielen": "Resume",
	"Hauptmenü": "Main menu",
	"Noch einmal spielen": "Play again",
	"Entzünde zuerst den Turm davor.": "Light the tower before this one first.",
	"Diesen Teil des Eidlands gibt es noch nicht. Der Feldzug wird weitergebaut.": "This part of the Oathlands does not exist yet. The campaign is still growing.",
	"Klarer Himmel": "Clear skies",
	"Schnee: Abseits der Wege langsamer, jeder Trupp hinterlässt Spuren.": "Snow: slower off the roads, and every squad leaves tracks.",
	"Nebelbänke: Darin sieht man einander erst spät.": "Fog banks: inside, you only see each other late.",
	"Regen: Furten sind tief, dort kommt jeder nur langsam voran.": "Rain: the fords are deep and slow everyone down.",
	"Krummbach": "Crookbrook",
	"Bringe den Hauptmann in das Goblindorf Krummbach": "Bring the captain to the goblin village of Crookbrook",
	"Die Spur der gelöschten Feuer führt über den Fluss zu einem Goblindorf. Die Horde bewacht beide Furten, im Dorf selbst ist es merkwürdig still.": "The trail of the dead beacon fires leads across the river to a goblin village. The horde guards both fords, yet the village itself is strangely quiet.",
	"Zwei Furten führen über den Fluss. Nimm zuerst Schilfgrund ein. In den Furten ist jeder Trupp langsam und ein leichtes Ziel.": "Two fords cross the river. Take Reedham first. In the fords every squad is slow and an easy target.",
	"Schilfgrund": "Reedham",
	"Zählposten": "Tally Post",
	"Krummbach ist geräumt. Die Vorräte der Goblins gehören jetzt dem Bund.": "Crookbrook has been cleared. The goblins' supplies now belong to the alliance.",
	"Die Horde will die Abtrünnigen bestrafen. Verteidige Krummbach zusammen mit Pikk!": "The horde wants to punish the deserters. Defend Crookbrook together with Pikk!",
	"Verteidige Krummbach mit Pikks Goblins": "Defend Crookbrook with Pikk's goblins",
	"Hörner von beiden Seiten! Die Horde wirft alles in die Schlacht.": "Horns from both sides! The horde throws everything into battle.",
	"Trommeln im Süden! Pikk: „Du hast mein Dorf stehen lassen. Heute stehen wir bei dir!“": "Drums in the south! Pikk: “You let my village stand. Today we stand with you!”",
	"Angreifer: %d Trupps": "Attackers: %d squads",
	"Sieg! Krummbach steht noch. Pikk: „Wenn du einmal in Not bist, Mensch, dann hör auf unsere Trommeln.“": "Victory! Crookbrook still stands. Pikk: “If you are ever in need, human, listen for our drums.”",
	"Niederlage. Krummbach ist verbrannt.": "Defeat. Crookbrook has burned down.",
	"Pikk, Häuptling vom Krummbach": "Pikk, chieftain of Crookbrook",
	"„Krieger? Hier? Schau dich um, Mensch. Alte, Kinder und drei Ziegen. Die Horde hat unsere Leute mitgenommen und uns nur den Hunger gelassen. Dein Feuer haben wir nicht gelöscht. Es ging von selbst aus.“": "“Warriors? Here? Look around, human. Old folk, children and three goats. The horde took our people and left us only hunger. We did not put out your fire. It went out by itself.”",
	"Verschonen: „Dann steht ihr ab heute unter unserem Schutz.“": "Spare them: “Then from today you are under our protection.”",
	"Vertreiben: „Packt eure Sachen. Die Vorräte bleiben hier.“": "Drive them out: “Pack your things. The supplies stay here.”",
	"Alle": "All",
	"Lauern": "Ambush",
	"Hauptmann": "Captain",
	"Schatten": "Shadows",
	"Neustart": "Restart",
	"Einklappen": "Hide",
	"Menü": "Menu",
	"Menschen-Schildträger": "Human Shieldbearers",
	"Elfen-Bogenschützen": "Elf Archers",
	"Menschen-Reiter": "Human Riders",
	"Sturmangriff": "Charge",
	"Sturmangriff: Die Reiter preschen los. Der erste Aufprall trifft doppelt so hart.": "Charge: the riders surge forward. Their first impact hits twice as hard.",
	"%s: in Ausbildung, fertig in %d Sekunden.": "%s: in training, ready in %d seconds.",
	"%s: ausgebildet und bereit.": "%s: trained and ready.",
	"Ausbildung: %s · %d s": "Training: %s · %d s",
	"Hier werden schon drei Trupps ausgebildet.": "Three squads are already in training here.",
	"Ziehe in die Richtung, in die der Trupp schauen soll.": "Drag towards where the squad should face.",
	"Dunkelelfen-Bogenschützen": "Dark Elf Archers",
	"Goblins": "Goblins",
	"Zwergen-Axtkämpfer": "Dwarf Axemen",
	"Hasen-Späher": "Hare Scouts",
	"Wolfs-Berserker": "Wolf Berserkers",
	"Katzen-Schleicher": "Cat Stalkers",
	"Fähigkeiten": "Abilities",
	"Mehrere": "Multi",
	"Schildwall": "Shield wall",
	"Ambossstand": "Anvil stance",
	"Zum Banner!": "To the banner!",
	"Zum Banner! Trupps in der Nähe fassen Mut und laufen 8 Sekunden lang schneller.": "To the banner! Nearby squads take heart and move faster for 8 seconds.",
	"Tippe nacheinander auf die Trupps. Nochmal tippen nimmt einen wieder heraus.": "Tap squads one after another. Tap again to remove one.",
	"%d Trupps ausgewählt. Tippe auf den Boden oder merke sie mit 1, 2 oder 3.": "%d squads selected. Tap the ground or store them with 1, 2 or 3.",
	"Gruppe %d gemerkt. Lange drücken belegt sie neu.": "Group %d stored. Hold to overwrite it.",
	"Gruppe geleert.": "Group cleared.",
	"Wähle erst Trupps aus und tippe dann auf eine Ziffer, um sie als Gruppe zu merken.": "Select squads first, then tap a number to store them as a group.",
	"Pause": "Pause",
	"im Nebel": "in fog",
	"Pause. Du kannst weiter Trupps auswählen und Befehle geben.": "Paused. You can still select squads and give orders.",
	"Fuchs": "Fox",
	"Kauz": "Owl",
	"unterwegs": "scouting",
	"Tippe auf den Ort, den der Fuchs durchsuchen soll. Er wittert auch versteckte Feinde.": "Tap where the fox should search. It smells hidden enemies too.",
	"Tippe auf den Ort, den der Kauz überfliegen soll. Unter Bäume und in Nebel sieht er nicht.": "Tap where the owl should fly. It cannot see under trees or into fog.",
	"Der Fuchs wurde verscheucht und läuft zurück. Dort sind Feinde!": "The fox was scared off and is running back. There are enemies!",
	"Dunkelelfen haben auf den Kauz geschossen. Er kehrt um und muss sich erholen.": "Dark elves shot at the owl. It turns back and has to recover.",
	"Raserei": "Frenzy",
	"Schattenpfote": "Shadowpaw",
	"Die Berserker verwandeln sich und stürzen sich auf den nächsten Feind. Befehle hören sie erst danach wieder.": "The berserkers transform and charge the nearest enemy. They take orders again only afterwards.",
	"Orks": "Orcs",
	"Untote": "Undead",
	"Imps": "Imps",
	"Eichenhof": "Oakstead",
	"Steinkuppe": "Stonecrest",
	"Bachweiler": "Brookfold",
	"Schartenburg": "Jagged Hold",
	"Hinterhalt!": "Ambush!",
	"überrumpelt": "surprised",
	"versteckt": "hidden",
	"lauert": "lying in wait",
	"Anhöhe": "high ground",
	"Angriff!": "Attack!",
	"%d Bewohner": "%d villagers",
	"%s · %d Bewohner": "%s · %d villagers",
	"%d FPS  ·  längstes Bild %.0f ms\n%d von %d Trupps, %d Soldaten": "%d FPS  ·  longest frame %.0f ms\n%d of %d squads, %d soldiers",
	"Das Tal am Grauen Fluss": "The Valley of the Grey River",
	"Erobere die Schartenburg im Nordosten": "Capture the Jagged Hold in the north-east",
	"Goblins haben das Tal überrannt. Führe den Bund der freien Völker, nimm Dörfer ein, hebe Truppen aus und stürme die Schartenburg.": "Goblins have overrun the valley. Lead the pact of the free peoples, capture villages, recruit troops and storm the Jagged Hold.",
	"Die Wacht am Raureifhügel": "The Watch on Hoarfrost Hill",
	"Halte die Wacht, bis Verstärkung kommt": "Hold the watch until relief arrives",
	"Im ersten Frost kommt die Horde aus den Bergen. Deine Wacht ist umstellt. Halte sie sieben Minuten, bis der Bund eintrifft.": "With the first frost the horde comes down from the mountains and surrounds your watch. Hold it for seven minutes until the pact arrives.",
	"Die Kristallstraße": "The Crystal Road",
	"Bringe mindestens zwei Kristallwagen zum Wachturm": "Bring at least two crystal wagons to the watchtower",
	"Das Licht der Wachtürme erlischt. Führe drei Wagen voller Leuchtkristalle durch Feindesland. In den Wäldern lauert die Horde.": "The light of the watchtowers is fading. Lead three wagons of glow crystals through hostile country. The horde lurks in the woods.",
	"Die Wagen fahren von selbst und halten, wenn Feinde nahe sind. Schicke deine Trupps voraus. Im Nebel an der Furt sieht man einander erst spät.": "The wagons drive on their own and stop when enemies are near. Send your squads ahead. In the fog at the ford, nobody sees far.",
	"Raureifwacht": "Hoarfrost Watch",
	"Erlenau": "Alderlea",
	"Erzgrund": "Oredell",
	"Rabenstein": "Ravenstone",
	"Wolfsheide": "Wolfheath",
	"Mühlbach": "Millbrook",
	"Wachturm": "Watchtower",
	"Krähenhorst": "Crow's Nest",
	"Kristallwagen": "Crystal wagon",
	"Kristallwagen: %d von 3": "Crystal wagons: %d of 3",
	"Noch %d:%02d": "%d:%02d left",
	"Missionen": "Missions",
	"Wähle deine Mission": "Choose your mission",
	"Spielen": "Play",
	"Gewonnen": "Won · replay",
	"Weiter": "Continue",
	"Die Eidwacht": "The Oathwatch",
	"Überstehe zehn Angriffswellen": "Survive ten waves",
	"Wellenmodus. Verteidige eine Burg mit drei Toren. Die Horde kommt erst durch ein Tor, dann durch zwei, zuletzt durch alle. Nach jeder Welle wählst du eine von drei Belohnungen, jede fünfte führt ein Oger an.": "Wave mode. Defend a castle with three gates. The horde comes through one gate at first, then two, finally all of them. After each wave you choose one of three boons, and an ogre leads every fifth.",
	"Eidwacht": "Oathwatch",
	"Achtung, ein weiteres Tor wird angegriffen: %s! Teile deine Truppen auf.": "Beware, another gate is under attack: %s! Split your troops.",
	"Siedendes Pech": "Boiling Pitch",
	"Feinde, die durch ein Tor stürmen, werden mit heißem Pech übergossen.": "Enemies storming through a gate are doused with hot pitch.",
	"Süden": "south",
	"Westen": "west",
	"Osten": "east",
	"Oger": "Ogre",
	"Welle %d: noch %d Trupps": "Wave %d: %d squads left",
	"Welle %d in %d s aus: %s": "Wave %d in %d s from: %s",
	"Welle %d überstanden. Wähle eine Belohnung.": "Wave %d survived. Choose a boon.",
	"Sieg nach zehn Wellen! Du kannst aufhören oder endlos weiterspielen.": "Victory after ten waves! Stop here or keep going endlessly.",
	"Runde beenden": "End run",
	"Wählen": "Choose",
	"Nächste Welle": "Next wave",
	"Bestwert: Welle %d": "Best: wave %d",
	"Bisher: %s": "So far: %s",
	"Die Horde greift an!": "The horde is attacking!",
	"Ein steinhäutiger Oger führt sie an. Pfeile richten bei ihm wenig aus.": "A stone-skinned ogre leads them. Arrows do little to him.",
	"Ein brüllender Oger treibt sie an. Feinde in seiner Nähe schlagen härter zu.": "A roaring ogre drives them on. Enemies near him hit harder.",
	"Stelle deine Truppen auf. Das Horn ruft die nächste Welle früher.": "Position your troops. The horn calls the next wave early.",
	"Sieg! %d Wellen überstanden. Bestwert: %d": "Victory! %d waves survived. Best: %d",
	"Das Lager ist gefallen. %d Wellen überstanden. Bestwert: %d": "The camp has fallen. %d waves survived. Best: %d",
	"Brandpfeile": "Fire Arrows",
	"Elfenpfeile setzen Feinde vier Sekunden lang in Brand.": "Elven arrows set enemies ablaze for four seconds.",
	"Waldschatten": "Forest Shade",
	"Im Wald verschwinden deine Trupps nach einem Kampf viel schneller.": "In the woods your squads vanish much faster after a fight.",
	"Dornenverhau": "Bramble Barrier",
	"Feinde kommen vor den Toren und in der Burg langsamer voran.": "Enemies move more slowly at the gates and inside the castle.",
	"Blutzoll": "Blood Price",
	"Schildträger und Axtkämpfer teilen ein Viertel mehr aus. Dafür fasst das Lager 16 Bewohner weniger.": "Shieldbearers and axemen deal a quarter more damage. In return the camp holds 16 fewer villagers.",
	"Feldscher": "Field Surgeon",
	"Trupps in der Burg erholen sich zwischen den Kämpfen, Verwundete kehren zurück.": "Squads in the castle recover between fights and the wounded return to the ranks.",
	"Zulauf": "Volunteers",
	"Neue Bewohner kommen deutlich schneller ins Lager.": "New villagers reach the camp much faster.",
	"Herren der Höhe": "Lords of the Heights",
	"Fester Stand": "Firm Footing",
	"Schildträger und Axtkämpfer, die nicht marschieren, stecken weniger Schaden ein.": "Shieldbearers and axemen who are not marching take less damage.",
	"Lange Sehnen": "Long Bowstrings",
	"Elfen-Bogenschützen schießen vier Meter weiter.": "Elven archers shoot four metres farther.",
	"Hornsignal": "Horn Signal",
	"Trupps nahe beim Hauptmann schlagen härter zu.": "Squads near the captain hit harder.",
	"Schreckmoment": "Moment of Dread",
	"Ein Hinterhalt überrumpelt länger und auch Feinde daneben.": "An ambush stuns for longer and also affects enemies nearby.",
	"Kein Zurück": "No Way Back",
	"Trupps unter halber Stärke kämpfen viel härter. Dafür kostet jeder neue Trupp 3 Bewohner mehr.": "Squads below half strength fight much harder. In return every new squad costs 3 more villagers.",
	"Hilfe der Zwerge": "Dwarven Aid",
	"Ein Trupp Zwerge stößt sofort und kostenlos zu dir.": "A squad of dwarves joins you at once, free of charge.",
	"Sieg! Der Bund ist da, die Wacht ist gerettet.": "Victory! The pact is here and the watch is saved.",
	"Sieg! Kein Hordenlager bedroht die Wacht mehr.": "Victory! No horde camp threatens the watch any more.",
	"Niederlage. Das Lager ist gefallen.": "Defeat. The camp has fallen.",
	"Sieg! Die Kristalle sind da, der Wachturm leuchtet wieder.": "Victory! The crystals have arrived and the watchtower shines again.",
	"Niederlage. Zu viele Kristallwagen sind verloren.": "Defeat. Too many crystal wagons were lost.",
	"Wähle zuerst einen Trupp aus.": "Select a squad first.",
	"Der Trupp greift erst an, wenn der Feind ganz nah ist oder du es befiehlst.": "The squad holds until the enemy is very close or you give the order.",
	"%s: Tippe auf den Boden zum Marschieren oder auf Feinde zum Angreifen.": "%s: Tap the ground to march or an enemy to attack.",
	"Im Wald ist der Trupp langsamer, aber versteckt. Rot heißt: Der Feind sieht ihn nicht.": "In the woods the squad is slower but hidden. Red means the enemy cannot see it.",
	"Dort kommt der Trupp nicht hin. Er geht so nah wie möglich heran.": "The squad cannot reach that spot. It will get as close as possible.",
	"Das Dorf gehört dir nicht.": "This village is not yours.",
	"Zu wenige Bewohner.": "Not enough villagers.",
	"Mehr als %d Trupps kannst du nicht führen.": "You cannot lead more than %d squads.",
	"Sieg! Die Schartenburg ist gefallen, das Tal ist wieder frei.": "Victory! The Jagged Hold has fallen and the valley is free again.",
	"Unterhauptmann": "Sub-Captain",
	"Unter-Hauptmann": "Sub-Captain",
	"Dorf verlassen": "Leave village",
	"Sammelpunkt": "Rally point",
	"Tippe auf die Karte: Dort sammeln sich neue Trupps. Tippe auf das Dorf, dann warten sie wieder vor dem Tor.": "Tap the map: new squads will gather there. Tap the village to have them wait outside the gate again.",
	"Neue Trupps aus %s warten vor dem Tor.": "New squads from %s wait outside the gate.",
	"Neue Trupps aus %s gehen jetzt zur Fahne.": "New squads from %s now go to the flag.",
	"Schließen": "Close",
	"zerstört": "destroyed",
	"%s beendet.": "%s ended.",
	"%s ist jetzt in %s. Tippe das Dorf an, um Truppen auszubilden.": "%s is now in %s. Tap the village to train troops.",
	"Zum Ausbilden muss ein Anführer im Dorf sein": "A leader must be inside to train troops",
	"Schicke den Hauptmann oder einen Unterhauptmann in dieses Dorf.": "Send the captain or a sub-captain into this village.",
	"Mehr als drei Unterhauptleute kannst du nicht haben.": "You cannot have more than three sub-captains.",
	"%s: Schicke den Hauptmann oder einen Unterhauptmann auf den Dorfplatz. Vorher müssen alle Feinde dort weg sein.": "%s: Send the captain or a sub-captain to the village square. All enemies there must be gone first.",
	"Angriff auf %s! Ohne Anführer wird das Dorf zerstört, mit Anführer eingenommen.": "Attacking %s! Without a leader the village is destroyed, with one it is captured.",
	"Der Anführer nimmt das Dorf ein, sobald dort keine Feinde mehr sind.": "The leader takes the village once no enemies are left there.",
	"%s gehört jetzt dir. Tippe das Dorf an, um Truppen auszubilden.": "%s is yours now. Tap the village to train troops.",
	"%s ist zerstört. Von dort kommt kein Nachschub mehr.": "%s is destroyed. No more reinforcements will come from there.",
	"%s ist zerstört! Ein Hauptmann oder Unterhauptmann kann es wieder aufbauen.": "%s is destroyed! A captain or sub-captain can rebuild it.",
	"Sieg! Die Schartenburg liegt in Trümmern, das Tal ist wieder frei.": "Victory! Jagged Hold lies in ruins, the valley is free again.",
	"Niederlage. Dein Hauptmann ist gefallen.": "Defeat. Your captain has fallen.",
	"Schildwall: Der Trupp steht fest und nimmt viel weniger Schaden, vor allem durch Pfeile. Ein Marschbefehl löst ihn auf.": "Shield wall: the squad stands firm and takes far less damage, above all from arrows. A move order ends it.",
	"Ambossstand: Der Trupp steht fest und nimmt nur halben Schaden. Ein Marschbefehl löst ihn auf.": "Anvil stance: the squad stands firm and takes only half damage. A move order ends it.",
	"Fester Stand: Die Schützen bleiben stehen und schießen schneller. Ein Marschbefehl löst ihn auf.": "Steady stance: the archers hold their ground and shoot faster. A move order ends it.",
	"Lichtkreis: Die Heiler bleiben stehen und heilen alle Trupps in der Nähe langsam, auch mitten im Kampf. Ein Marschbefehl löst ihn auf.": "Circle of light: the healers stand still and slowly heal all squads nearby, even in battle. A move order ends it.",
	"Die Schleicher sind auch ohne Wald versteckt, bis sie angreifen. Sie bewegen sich dabei langsamer.": "The prowlers stay hidden even outside forests until they attack. They move more slowly meanwhile.",
	"Tippe auf „Alle“ und dann auf das Dorf Eichenhof im Nordosten. Der Hauptmann nimmt es ein und geht hinein. Tippe es dann an, um Truppen auszubilden.": "Tap “All”, then the village of Oakstead to the north-east. The captain takes it and goes inside. Then tap it to train troops.",
	"Der Hauptmann ist im Lager. Tippe es an, um Truppen auszubilden. Schnee bremst abseits der Wege, und jeder Trupp hinterlässt Spuren. Folge ihnen zu versteckten Feinden.": "The captain is in the camp. Tap it to train troops. Snow slows you down off the roads, and every squad leaves tracks. Follow them to hidden enemies.",
	"Warnfeuer über dem Tor und rote Punkte auf der Karte zeigen, woher der Angriff kommt. Tippe die Eidwacht an und bilde Truppen aus. Schützen gehören auf die Wehrgänge neben den Toren.": "Signal fires above a gate and red dots on the map show where the attack comes from. Tap the Oathwatch to train troops. Archers belong on the wall walks beside the gates.",
	"Schützenturm": "Archer Tower",
	"im Turm": "in the tower",
	"Die Pioniere bauen 12 Sekunden lang einen Turm für Bogenschützen. Greift der Feind sie an, brechen sie ab.": "The pioneers build a tower for archers for 12 seconds. They stop if the enemy attacks them.",
	"Mehr als drei Schützentürme könnt ihr nicht halten.": "You cannot hold more than three archer towers.",
	"Hier ist kein Platz für einen Schützenturm.": "There is no room for an archer tower here.",
	"Von Anhöhen und Türmen schießen deine Schützen noch weiter.": "From heights and towers your archers shoot even farther.",
	"Von oben siehst und schießt du weiter. Von unten kann man dich nur am Rand sehen und treffen.": "From above you see and shoot farther. From below you can only be seen and hit near the edge.",
	"Auf den Turm passt ein Trupp Bogenschützen.": "One squad of archers fits on the tower.",
	"Die Bogenschützen steigen auf den Turm. Ein Marschbefehl holt sie wieder herunter.": "The archers climb the tower. A move order brings them back down.",
}


## Gespeicherte Wahl, sonst Englisch.
static func setup() -> void:
	var t := Translation.new()
	t.locale = "en"
	for key: String in EN:
		t.add_message(key, EN[key])
	TranslationServer.add_translation(t)
	var cfg := ConfigFile.new()
	cfg.load(FILE)
	TranslationServer.set_locale(cfg.get_value("spiel", "sprache", "en"))


static func english() -> bool:
	return TranslationServer.get_locale().begins_with("en")


static func toggle() -> void:
	var to := "de" if english() else "en"
	TranslationServer.set_locale(to)
	_store("sprache", to)


static func read(key: String, other: Variant) -> Variant:
	var cfg := ConfigFile.new()
	cfg.load(FILE)
	return cfg.get_value("spiel", key, other)


static func mark_won(index: int) -> void:
	_store("gewonnen_%d" % index, true)


static func won(index: int) -> bool:
	var cfg := ConfigFile.new()
	cfg.load(FILE)
	return cfg.get_value("spiel", "gewonnen_%d" % index, false)


static func best_wave() -> int:
	var cfg := ConfigFile.new()
	cfg.load(FILE)
	return cfg.get_value("spiel", "beste_welle", 0)


static func mark_wave(wave: int) -> void:
	if wave > best_wave():
		_store("beste_welle", wave)


static func _store(key: String, value: Variant) -> void:
	if "--test" in OS.get_cmdline_user_args():
		return
	var cfg := ConfigFile.new()
	cfg.load(FILE)
	cfg.set_value("spiel", key, value)
	cfg.save(FILE)

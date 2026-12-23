class_name Lang
extends RefCounted
## Deutsch und Englisch. Die deutschen Texte im Code sind zugleich die Schluessel.

const FILE := "user://einstellungen.cfg"
const EN := {
	"Alle": "All",
	"Lauern": "Ambush",
	"Centurio": "Centurion",
	"Schatten": "Shadows",
	"Neustart": "Restart",
	"Einklappen": "Hide",
	"Menü": "Menu",
	"Legionäre": "Legionaries",
	"Bogenschützen": "Archers",
	"Gallische Jäger": "Gallic hunters",
	"Gallische Krieger": "Gallic warriors",
	"Eichenhof": "Oakstead",
	"Hochweiler": "Highfold",
	"Bachweiler": "Brookfold",
	"Wallburg": "Hillfort",
	"Hinterhalt!": "Ambush!",
	"überrumpelt": "surprised",
	"versteckt": "hidden",
	"lauert": "lying in wait",
	"Anhöhe": "high ground",
	"Angriff!": "Attack!",
	"%d Bewohner": "%d villagers",
	"%s · %d Bewohner": "%s · %d villagers",
	"Zum Ausheben den Centurio herschicken": "Send the centurion here to recruit",
	"%d FPS  ·  längstes Bild %.0f ms\n%d von %d Trupps, %d Soldaten": "%d FPS  ·  longest frame %.0f ms\n%d of %d squads, %d soldiers",
	"Das Tal am Grauen Fluss": "The Valley of the Grey River",
	"Erobere die Wallburg im Nordosten": "Capture the hillfort in the north-east",
	"58 v. Chr. Ein Centurio soll mit wenigen Männern ein Tal sichern. Nimm Dörfer ein, hebe Truppen aus und stürme die Wallburg.": "58 BC. A centurion must secure a valley with a handful of men. Capture villages, recruit troops and storm the hillfort.",
	"Winterlager am Raureifhügel": "Winter Camp on Hoarfrost Hill",
	"Halte das Lager, bis Verstärkung kommt": "Hold the camp until relief arrives",
	"54 v. Chr. Im Winter erheben sich die Stämme. Dein Lager ist abgeschnitten. Halte es sieben Minuten, bis die Legion eintrifft.": "54 BC. The tribes rise in midwinter and your camp is cut off. Hold it for seven minutes until the legion arrives.",
	"Der Centurio hebt im Lager Truppen aus. Stelle Bogenschützen auf die Anhöhe und sperre die Rampen.": "The centurion recruits inside the camp. Keep archers on the high ground and block the ramps.",
	"Die Kornstraße": "The Grain Road",
	"Bringe mindestens zwei Kornwagen ins Depot": "Bring at least two grain wagons to the depot",
	"52 v. Chr. Die Legionen hungern. Führe drei Kornwagen durch Feindesland. In den Wäldern an der Straße lauern Gallier.": "52 BC. The legions are starving. Lead three grain wagons through hostile country. Gauls lie in wait in the roadside woods.",
	"Die Wagen fahren von selbst und halten, wenn Feinde nahe sind. Schicke deine Trupps voraus und durchsuche die Wälder.": "The wagons drive on their own and stop when enemies are near. Send your squads ahead and search the woods.",
	"Winterlager": "Winter Camp",
	"Erlenau": "Alderlea",
	"Dornfeld": "Thornfield",
	"Rabenstein": "Ravenstone",
	"Wolfsheide": "Wolfheath",
	"Mühlbach": "Millbrook",
	"Depot": "Depot",
	"Krähenhorst": "Crow's Nest",
	"Kornwagen": "Grain wagon",
	"Kornwagen: %d von 3": "Grain wagons: %d of 3",
	"Noch %d:%02d": "%d:%02d left",
	"Missionen": "Missions",
	"Wähle deine Mission": "Choose your mission",
	"Spielen": "Play",
	"Gewonnen": "Won · replay",
	"Weiter": "Continue",
	"Die letzte Palisade": "The Last Palisade",
	"Überstehe zehn Angriffswellen": "Survive ten waves",
	"Wellenmodus. Nach jeder Welle wählst du eine von drei Belohnungen. Jede fünfte Welle führt ein Häuptling an.": "Wave mode. After each wave you choose one of three boons. A chieftain leads every fifth wave.",
	"Die Übersichtskarte zeigt, woher der nächste Angriff kommt. Hebe Truppen aus und stelle sie auf.": "The map shows where the next attack will come from. Recruit troops and position them.",
	"Palisade": "Palisade",
	"Süden": "south",
	"Westen": "west",
	"Osten": "east",
	"Häuptling": "Chieftain",
	"Welle %d: noch %d Trupps": "Wave %d: %d squads left",
	"Welle %d in %d s aus: %s": "Wave %d in %d s from: %s",
	"Welle %d überstanden. Wähle eine Belohnung.": "Wave %d survived. Choose a boon.",
	"Sieg nach zehn Wellen! Du kannst aufhören oder endlos weiterspielen.": "Victory after ten waves! Stop here or keep going endlessly.",
	"Runde beenden": "End run",
	"Wählen": "Choose",
	"Nächste Welle": "Next wave",
	"Bestwert: Welle %d": "Best: wave %d",
	"Bisher: %s": "So far: %s",
	"Die Gallier greifen an!": "The Gauls are attacking!",
	"Ein eiserner Häuptling führt sie an. Pfeile richten bei ihm wenig aus.": "An iron chieftain leads them. Arrows do little to him.",
	"Ein Häuptling treibt sie an. Gallier in seiner Nähe schlagen härter zu.": "A chieftain drives them on. Gauls near him hit harder.",
	"Stelle deine Truppen auf. Das Horn ruft die nächste Welle früher.": "Position your troops. The horn calls the next wave early.",
	"Sieg! %d Wellen überstanden. Bestwert: %d": "Victory! %d waves survived. Best: %d",
	"Das Lager ist gefallen. %d Wellen überstanden. Bestwert: %d": "The camp has fallen. %d waves survived. Best: %d",
	"Brandpfeile": "Fire Arrows",
	"Römische Pfeile setzen Feinde vier Sekunden lang in Brand.": "Roman arrows set enemies ablaze for four seconds.",
	"Waldschatten": "Forest Shade",
	"Im Wald verschwinden deine Trupps nach einem Kampf viel schneller.": "In the woods your squads vanish much faster after a fight.",
	"Dornenverhau": "Bramble Barrier",
	"Feinde kommen rund um das Lager langsamer voran.": "Enemies move more slowly around the camp.",
	"Blutzoll": "Blood Price",
	"Legionäre teilen ein Viertel mehr aus. Dafür fasst das Lager 16 Bewohner weniger.": "Legionaries deal a quarter more damage. In return the camp holds 16 fewer villagers.",
	"Feldscher": "Field Surgeon",
	"Trupps im Lager erholen sich, Verwundete kehren zurück.": "Squads in the camp recover and the wounded return to the ranks.",
	"Zulauf": "Volunteers",
	"Neue Bewohner kommen deutlich schneller ins Lager.": "New villagers reach the camp much faster.",
	"Herren der Höhe": "Lords of the Heights",
	"Der Vorteil von oben herab wird größer.": "The advantage of high ground grows.",
	"Fester Stand": "Firm Footing",
	"Legionäre, die nicht marschieren, stecken weniger Schaden ein.": "Legionaries who are not marching take less damage.",
	"Lange Sehnen": "Long Bowstrings",
	"Bogenschützen schießen vier Meter weiter.": "Archers shoot four metres farther.",
	"Hornsignal": "Horn Signal",
	"Trupps nahe beim Centurio schlagen härter zu.": "Squads near the centurion hit harder.",
	"Schreckmoment": "Moment of Dread",
	"Ein Hinterhalt überrumpelt länger und auch Feinde daneben.": "An ambush stuns for longer and also affects enemies nearby.",
	"Kein Zurück": "No Way Back",
	"Trupps unter halber Stärke kämpfen viel härter. Dafür kostet jeder neue Trupp 3 Bewohner mehr.": "Squads below half strength fight much harder. In return every new squad costs 3 more villagers.",
	"Frische Kohorte": "Fresh Cohort",
	"Ein Trupp Legionäre stößt sofort und kostenlos zu dir.": "A squad of legionaries joins you at once, free of charge.",
	"Sieg! Die Legion ist da, das Lager ist gerettet.": "Victory! The legion is here and the camp is saved.",
	"Sieg! Kein gallisches Dorf bedroht das Lager mehr.": "Victory! No Gallic village threatens the camp any more.",
	"Niederlage. Das Lager ist gefallen.": "Defeat. The camp has fallen.",
	"Sieg! Das Korn ist im Depot, die Legionen können essen.": "Victory! The grain has reached the depot and the legions can eat.",
	"Niederlage. Zu viele Kornwagen sind verloren.": "Defeat. Too many grain wagons were lost.",
	"Tippe auf „Alle“ und dann auf das Dorf Eichenhof im Nordosten. Der Centurio nimmt es ein.": "Tap “All”, then the village of Oakstead to the north-east. The centurion will capture it.",
	"Dein Centurio ist gefallen. Tippe eines deiner Dörfer an, um einen neuen auszuheben.": "Your centurion has fallen. Tap one of your villages to recruit a new one.",
	"%s: ausgehoben und bereit.": "%s: recruited and ready.",
	"Wähle zuerst einen Trupp aus.": "Select a squad first.",
	"Der Trupp greift erst an, wenn der Feind ganz nah ist oder du es befiehlst.": "The squad holds until the enemy is very close or you give the order.",
	"%s: Tippe auf den Boden zum Marschieren oder auf Feinde zum Angreifen.": "%s: Tap the ground to march or an enemy to attack.",
	"%s: Schicke deinen Centurio auf den Dorfplatz. Vorher müssen alle Feinde dort weg sein.": "%s: Send your centurion to the village square. All enemies there must be gone first.",
	"Im Wald ist der Trupp langsamer, aber versteckt. Rot heißt: Der Feind sieht ihn nicht.": "In the woods the squad is slower but hidden. Red means the enemy cannot see it.",
	"Von der Anhöhe schießen Bogenschützen weiter, und alle treffen härter.": "From high ground archers shoot farther and everyone hits harder.",
	"Dort kommt der Trupp nicht hin. Er geht so nah wie möglich heran.": "The squad cannot reach that spot. It will get as close as possible.",
	"Das Dorf gehört dir nicht.": "This village is not yours.",
	"Du hast schon einen Centurio.": "You already have a centurion.",
	"Nur der Centurio kann hier Truppen ausheben.": "Only the centurion can recruit troops here.",
	"Zu wenige Bewohner.": "Not enough villagers.",
	"Mehr als %d Trupps kannst du nicht führen.": "You cannot lead more than %d squads.",
	"Niederlage. Ohne Centurio und ohne Dorf ist das Tal verloren.": "Defeat. Without a centurion or a village, the valley is lost.",
	"Sieg! Die Wallburg ist gefallen, das Tal gehört Rom.": "Victory! The hillfort has fallen and the valley belongs to Rome.",
	"%s gehört jetzt dir. Der Centurio kann hier Truppen ausheben.": "%s is yours now. The centurion can recruit troops here.",
	"Die Gallier haben %s zurückerobert!": "The Gauls have retaken %s!",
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

class_name Story
extends RefCounted
## Feldzug: Reihenfolge der Missionen, Entscheidungen und ihre Folgen.

const PATH: Array[int] = [0, 4, 2, 1] # Feuerkette, Nummern aus Levels.LIST
const BEACONS := 9 # so viele Tuerme hat die Kette, wenn der Feldzug fertig ist
const WAVES := 3
const GENERALS: Array[int] = [] # Missionen, in denen ein General faellt. Noch keine gebaut
const FINAL := -1 # Mission gegen Vharoth. Noch nicht gebaut

static var _now := {}


## Getroffene Entscheidung oder leer.
static func choice(id: String) -> String:
	return _now[id] if id in _now else Lang.read(id, "")


static func choose(id: String, what: String) -> void:
	_now[id] = what
	Lang._store(id, what)


## step ist der Platz auf dem Pfad, nicht die Nummer der Mission.
static func open(step: int) -> bool:
	return step == 0 or Lang.won(PATH[step]) or Lang.won(PATH[step - 1]) or Lang.read("alles_offen", false)


## Titelbild nach Stand des Feldzugs: 0 Anfang, 1 bis 4 besiegte Generaele, 5 Sieg.
static func stage() -> int:
	if "stage" in _now:
		return _now["stage"]
	if FINAL >= 0 and Lang.won(FINAL):
		return 5
	var n := 0
	for i in GENERALS:
		n += int(Lang.won(i))
	return mini(n, 4)


## Die naechste noch nicht gewonnene Mission.
static func next_step() -> int:
	for i in PATH.size():
		if not Lang.won(PATH[i]):
			return i
	return PATH.size() - 1


## Erzaehlung zu Beginn einer Mission: was geschehen ist, wohin es geht, was im Weg steht.
static func opening(level: int, terrain: Terrain, mission: Mission) -> Array:
	var out: Array = []
	for s: Dictionary in _tale(level):
		var shot := s.duplicate()
		if s["at"] is String:
			var name: String = s["at"]
			if name == "start":
				shot["at"] = terrain.start
			else:
				for v in mission.villages:
					if v.title == name:
						shot["at"] = v.at.lerp(v.post, 0.45)
						shot["name_at"] = v.at
						if v.towered and not (level == 4 and v.main) and not (level == 2 and v.main):
							shot["post"] = v.post
							shot["dist"] += 14.0
						shot["mark"] = s.get("mark", name)
		else:
			shot["at"] = s["at"] * Levels.GROW
		out.append(shot)
	return out


static func _tale(level: int) -> Array:
	match level:
		0:
			return [
				{"at": Vector2(0, 10), "dist": 105.0, "turn": 0.3, "text": "Zweihundert Jahre lang brannten die Eidfeuer über dem Tal am Grauen Fluss. Dann ging in einer Nacht das erste aus."},
				{"at": "Bachweiler", "dist": 62.0, "turn": -0.25, "foe": true, "text": "Noch vor dem Morgen kamen die Goblins. In Bachweiler weht seitdem das Banner der Horde."},
				{"at": "Schartenburg", "dist": 72.0, "turn": 0.3, "foe": true, "text": "Ihr Anführer sitzt in der Schartenburg. Reißt den Turm vor ihren Mauern ein und baut dort euren eigenen, dann ist das Tal frei."},
				{"at": "Eichenhof", "dist": 60.0, "turn": -0.2, "text": "Eichenhof hat noch keine Seite gewählt. Baut davor euren Flaggenturm, dann schließen sich die Leute euch an."},
				{"at": "start", "dist": 50.0, "text": "Hauptmann Tarin Wehrfeld hat nur eine Handvoll Leute. Es muss reichen."},
			]
		4:
			return [
				{"at": Vector2(-60, 40), "dist": 95.0, "turn": -0.3, "text": "Das Tal ist frei, doch die Feuer bleiben kalt. Die Spur derer, die zuletzt dort waren, führt nach Osten."},
				{"at": "Schilfgrund", "dist": 60.0, "turn": 0.2, "text": "In Schilfgrund fürchtet man beide Ufer. Mit eurer Flagge vor dem Dorf bekommt ihr Verstärkung."},
				{"at": Vector2(23, 42), "dist": 64.0, "turn": -0.25, "mark": "Die Südfurt", "foe": true, "text": "Zwei Furten führen hinüber, und an beiden wartet die Horde. Wer im Wasser steht, kämpft schlecht."},
				{"at": "Krummbach", "dist": 62.0, "turn": 0.3, "text": "Dahinter liegt Krummbach, ein Goblindorf. Kein Wächter, keine Trommel. Bringt den Hauptmann hin und findet heraus, warum."},
				{"at": "start", "dist": 50.0, "text": "Tarin gibt das Zeichen zum Aufbruch. Etwas an dieser Stille gefällt niemandem."},
			]
		2:
			var way := "Die Goblins aus Krummbach haben euch gewarnt: Im Wald entlang der Straße lauert die Horde. Pikk hält sein Wort."
			if choice("pikk") != "verschont":
				way = "Die Straße führt durch dichte Wälder und Nebel. Wer euch dort auflauert, seht ihr erst spät."
			return [
				{"at": "start", "dist": 80.0, "turn": 0.3, "text": "Ein Eidfeuer braucht Leuchtkristalle. Drei Wagen voll sind alles, was der Bund noch hergeben kann."},
				{"at": "Mühlbach", "dist": 62.0, "turn": -0.25, "text": "In Mühlbach könnt ihr noch einmal Truppen ausbilden, bevor es ernst wird."},
				{"at": Vector2(36, 14), "dist": 70.0, "turn": 0.25, "mark": "Die Nebelfurt", "foe": true, "text": way},
				{"at": "Wachturm", "dist": 62.0, "turn": -0.2, "text": "Am Wachturm wartet man auf euer Licht. Mindestens zwei Wagen müssen ankommen."},
				{"at": "start", "dist": 50.0, "text": "Die Ochsen ziehen an. Bleibt vor den Wagen und haltet den Weg frei."},
			]
		1:
			return [
				{"at": Vector2(0, 20), "dist": 110.0, "turn": -0.3, "text": "Der erste Frost kam früh. Mit ihm kamen Trommeln aus den Bergen, von allen Seiten."},
				{"at": "Rabenstein", "dist": 64.0, "turn": 0.25, "foe": true, "text": "In Rabenstein sammelt die Horde ihre Krieger."},
				{"at": "Wolfsheide", "dist": 64.0, "turn": -0.25, "foe": true, "text": "In Wolfsheide ebenso. Fallen beide Lager, ist die Belagerung vorbei."},
				{"at": "Raureifwacht", "dist": 78.0, "turn": 0.2, "text": "Dazwischen steht nur noch die Raureifwacht. Fällt der Turm vor ihrem Tor, fällt alles."},
				{"at": "start", "dist": 50.0, "text": "Der Bund hat Hilfe versprochen. Sieben Minuten, sagt der Bote. Haltet so lange aus."},
			]
	return [
		{"at": Vector2(0, 0), "dist": 125.0, "turn": 0.35, "text": "Die Eidwacht ist die älteste Burg des Bundes. Noch nie hat jemand ihre Tore aufgebrochen."},
		{"at": Vector2(0, 0), "dist": 80.0, "turn": -0.3, "mark": "Eidwacht", "text": "Drei Tore hat sie, und die Horde kennt jedes davon. Erst greift sie eines an, dann zwei, zuletzt alle."},
		{"at": "start", "dist": 55.0, "text": "Was ihr hier lernt und verdient, hilft auch denen, die nach euch kommen. Zündet die Warnfeuer an!"},
	]

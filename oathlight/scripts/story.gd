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

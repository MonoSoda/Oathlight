class_name Story
extends RefCounted
## Feldzug: Reihenfolge der Missionen, Entscheidungen und ihre Folgen.

const PATH: Array[int] = [0, 4, 2, 1] # Feuerkette, Nummern aus Levels.LIST
const BEACONS := 9 # so viele Tuerme hat die Kette, wenn der Feldzug fertig ist
const WAVES := 3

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


## Die naechste noch nicht gewonnene Mission.
static func next_step() -> int:
	for i in PATH.size():
		if not Lang.won(PATH[i]):
			return i
	return PATH.size() - 1

class_name Roster
extends RefCounted
## Welche Truppen mitkommen. Vor jedem Kapitel waehlt man aus, was von Anfang an dabei ist
## und in den Doerfern ausgebildet werden kann. Jedes gewonnene Kapitel bringt einen Platz und ein Volk dazu.
## Tarin, Unterhauptleute und Pioniere sind immer dabei und zaehlen nicht mit.

const FIXED: Array[String] = ["captain", "officer", "engineer"]
const START := 3 # Plaetze im ersten Kapitel
# Truppe -> so viele Kapitel muessen gewonnen sein. Die Reihenfolge ist auch die der Aufstellung.
const NEED := {
	"guard": 0, "spear": 0, "dwarf": 2, "wolf": 3, "cat": 3, "rider": 0, "hare": 3, "hunter": 0, "archer": 1, "healer": 0, "reviver": 1,
}
const STAGES := 3
const USUAL: Array[String] = ["guard", "hunter", "spear", "archer", "dwarf", "wolf", "healer", "rider", "cat", "reviver", "hare"] # Vorschlag
const LINE: Array[String] = ["guard", "spear", "dwarf", "hunter", "archer", "wolf", "cat"] # davon gibt es auch mehrere
const TEXT := {
	"guard": "Stehen vorn und halten viel aus. Ihr Schildwall schützt auch vor Pfeilen.",
	"spear": "Treffen Oger und andere große Gegner doppelt so hart. Ihr Speerwall lässt niemanden ungestraft heran.",
	"dwarf": "Zäh und stark, aber langsam. Im Ambossstand nehmen sie nur halben Schaden.",
	"wolf": "Schlagen sehr hart zu. In Raserei verwandeln sie sich und hören auf keinen Befehl.",
	"cat": "Schnell und leise. Mit Schattenpfote sind sie auch ohne Wald versteckt.",
	"rider": "Die schnellste Truppe, höchstens zwei Trupps. Der Sturmangriff trifft doppelt so hart. In den Wald können sie nicht.",
	"hare": "Erkunden die Karte. Fuchs und Kauz finden versteckte Feinde.",
	"hunter": "Schnelle Schützen mit kurzer Reichweite. Ihre Brandpfeile setzen Feinde in Flammen.",
	"archer": "Schießen am weitesten, im Knien noch weiter. Im Nahkampf sind sie schwach.",
	"healer": "Heilt verwundete Trupps in der Nähe. Höchstens drei, zählt nicht zur Truppengrenze.",
	"reviver": "Holt Gefallene zurück in ihren Trupp. Höchstens zwei, zählt nicht zur Truppengrenze.",
}

static var on := _usual() # die Selbsttests spielen ohne Auswahl


static func _usual() -> bool:
	var a := OS.get_cmdline_user_args()
	return not "--test" in a or "--bot" in a


## So viele Stufen sind frei: nach gewonnenen Kapiteln, mindestens aber so viele, wie vor diesem Kapitel liegen.
static func stage(step: int) -> int:
	if Lang.read("alles_offen", false):
		return STAGES
	var n := maxi(step, 0)
	for i in Story.PATH.size():
		if Lang.won(Story.PATH[i]):
			n = maxi(n, i + 1)
	return mini(n, STAGES)


static func slots(step: int) -> int:
	return START + stage(step)


static func ready(kind: String, step: int) -> bool:
	return NEED.get(kind, 99) <= stage(step)


## Die gespeicherte Auswahl. Was fehlt, wird vorgeschlagen, damit ein neues Volk gleich mitkommt.
static func picks(step: int) -> Array[String]:
	var out: Array[String] = []
	for kind: String in Lang.read("truppen", []) + USUAL:
		if kind not in out and ready(kind, step) and out.size() < slots(step):
			out.append(kind)
	return sorted(out)


## Wer in Kapitel 8 mitkommt.
static func mate() -> String:
	var who: String = Lang.read("begleitung", "sileth")
	return who if who in Squad.PALS else "sileth"


static func keep(list: Array[String]) -> void:
	Lang._store("truppen", list)


static func sorted(list: Array[String]) -> Array[String]:
	var out: Array[String] = []
	for kind: String in NEED:
		if kind in list:
			out.append(kind)
	return out


## Die Trupps zu Beginn: jede gewaehlte Art einmal, danach reihum, bis alle Plaetze der Karte besetzt sind.
static func muster(list: Array[String], seats: int) -> Array[String]:
	var out := list.duplicate()
	var more: Array[String] = []
	for kind in LINE:
		if kind in list:
			more.append(kind)
	for i in maxi(seats - out.size(), 0) if not more.is_empty() else 0:
		out.append(more[i % more.size()])
	return sorted_all(out)


static func sorted_all(list: Array[String]) -> Array[String]:
	var order := NEED.keys()
	list.sort_custom(func(a: String, b: String) -> bool: return order.find(a) < order.find(b))
	return list

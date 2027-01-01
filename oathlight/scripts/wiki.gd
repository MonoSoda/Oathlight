class_name Wiki
extends VBoxContainer
## Nachschlagen in den Optionen: eigene Truppen, Gegner, Geraet und Gelaende.
## Gegner stehen erst darin, wenn man ihnen begegnet ist.

const CHAPTERS := ["Truppen", "Gegner", "Gerät", "Gelände"]
const TROOPS: Array[String] = ["captain", "officer", "guard", "spear", "hunter", "archer", "rider", "dwarf", "wolf", "cat", "healer", "reviver", "engineer", "hare"]
const FOES := { # Art -> was sie tun, was dagegen hilft
	"goblin": ["Kommen in großen Trupps, sind einzeln aber schwach.", "Schildträger halten sie auf, Schützen dahinter lichten die Reihen."],
	"slinger": ["Werfen schnell Steine, aber nicht so weit wie deine Bogenschützen.", "Im Nahkampf halten sie wenig aus. Reiter oder Bogenschützen aus der Ferne."],
	"toad": ["Fast so schnell wie Reiter. Sie jagen am liebsten deine Schützen.", "Speerträger treffen sie anderthalbmal so hart. Stell sie neben deine Schützen."],
	"orc": ["Jeder Ork ist zäher und schlägt härter zu als ein Goblin, dafür sind es weniger.", "Mit Schützen schwächen, bevor sie heran sind, und im Schildwall empfangen."],
	"sapper": ["Bauen Rammböcke und Katapulte vor deinen Toren. Selbst kämpfen sie kaum.", "Ein schneller Ausfall, bevor das Gerät fertig ist."],
	"darkelf": ["Schießen fast so weit wie deine Bogenschützen.", "Im Nahkampf sind sie schwach. Reiter sind schnell bei ihnen."],
	"undead": ["Langsam und zäh, aber sie schlagen nur schwach zu.", "Beschieß sie lange, sie kommen nur langsam näher."],
	"imp": ["Schnelle, große Schwärme.", "Einzeln halten sie wenig aus. Empfange sie mit einer festen Reihe."],
	"ogre": ["Ein einzelner Riese mit viel Kraft. Die Horde um ihn schlägt härter zu.", "Speerträger treffen ihn doppelt so hart."],
	"hordram": ["Zertrümmert deine Tore. Selbst kämpft er nicht.", "Reiter zerlegen Kriegsgerät am schnellsten."],
	"hurler": ["Wirft Felsen auf deine Trupps, weiter als jeder Schütze.", "Reiter zerlegen Kriegsgerät am schnellsten. Stell deine Trupps nicht zu dicht."],
}
const GEAR := [["fort", "Schützenturm", "tower"], ["catapult", "Katapult", "catapult"], ["ram", "Rammbock", "ram"], ["belfry", "Belagerungsturm", "belfry"]]
const LAND := [
	["tree", "Wald", "Aus dem Wald heraus trifft der erste Schlag besonders hart. Lauert dem Feind dort auf.", "Im selben Wald seht ihr einander. Von draußen bleibt verborgen, wer darin wartet, bis ein Trupp hineingeht."],
	["hill", "Anhöhe", "Von einer Anhöhe sehen und schießen deine Truppen weiter.", ""],
	["camp", "Dörfer", "Jedes eroberte Dorf gibt dir Platz für drei weitere Trupps.", "Mit „Verteidigen“ bewachen deine Trupps ein Dorf, eine Brücke oder andere Trupps."],
	["map", "Geheime Wege", "Kleine Steintürme abseits der Straßen verraten geheime Wege.", ""],
	["owl", "Hinterhalte", "Fliegen Vögel aus dem Wald auf, wartet dort jemand.", "Schick einen Späher voraus. Er deckt Verstecke auf, und der Überraschungsschlag fällt weg."],
	["heal", "Verletzte", "Erst wenn die Leiste rot ist, fallen Leute. Zieh den Trupp vorher zurück.", "Heiler versorgen Verletzte. Gefallene holt nur der Erwecker zurück."],
]
const MORE := { # wer nicht in der Auswahl vor dem Kapitel steht
	"captain": "Dein Anführer. Fällt Tarin, ist die Mission verloren. In Tarins Nähe schlagen Trupps härter zu.",
	"officer": "Führt ein Dorf, damit du dort Truppen ausbilden kannst. Trupps in der Nähe rennen länger und erholen sich schneller.",
	"healer": "Geht von selbst zu Verletzten und versorgt sie. Kämpft kaum, also gut beschützen.",
	"engineer": "Bauen Türme, Brücken und Kriegsgerät und reparieren Beschädigtes. Im Kampf sind sie schwach.",
	"hare": "Sieht am weitesten und deckt Verstecke auf. Fuchs und Kauz spähen auf Knopfdruck voraus.",
}

static var _met := {} # Gegner, denen man begegnet ist
static var _read := false

var chapter := 0
var _tabs: Array[TitleButton] = []
var _list := VBoxContainer.new()
var _scroll := ScrollContainer.new()
var _page := ScrollContainer.new()
var _text := VBoxContainer.new()
var _rows: Array[TitleButton] = []


## Merkt sich neue Gegner, sobald man sie sieht.
static func note(squads: Array[Squad]) -> void:
	_recall()
	for s in squads:
		if s.side == Squad.EVIL and s.seen and not s.dead and s.kind in FOES and not _met.has(s.kind):
			_met[s.kind] = true
			Lang._store("begegnet", _met.keys())


## Wer den Feldzug schon weiter gespielt hat, kennt auch die Gegner dieser Kapitel.
static func _recall() -> void:
	if _read:
		return
	_read = true
	for kind: String in Lang.read("begegnet", []):
		_met[kind] = true
	for i: int in Story.PATH:
		if Lang.won(i):
			for g: Array in Levels.LIST[i].get("troops", []):
				if g[0] in FOES:
					_met[g[0]] = true


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 7)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 7)
	add_child(top)
	for i in CHAPTERS.size():
		var b := TitleButton.new(CHAPTERS[i], 18)
		b.calm = true
		b.custom_minimum_size = Vector2(0, 38)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(turn.bind(i))
		top.add_child(b)
		_tabs.append(b)
	var both := HBoxContainer.new()
	both.size_flags_vertical = Control.SIZE_EXPAND_FILL
	both.add_theme_constant_override("separation", 9)
	add_child(both)
	for s: ScrollContainer in [_scroll, _page]:
		s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.custom_minimum_size.x = 282
	both.add_child(_scroll)
	_list.add_theme_constant_override("separation", 5)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.mouse_filter = Control.MOUSE_FILTER_PASS
	_scroll.add_child(_list)
	var board := PanelContainer.new()
	board.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var room := StyleBoxEmpty.new()
	room.set_content_margin_all(18)
	board.add_theme_stylebox_override("panel", room)
	var stone := TitleButton.stone(board, "Wiki")
	stone.set_shader_parameter("bare", 1.0)
	stone.set_shader_parameter("still", 1.0)
	both.add_child(board)
	board.add_child(_page)
	_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_text.mouse_filter = Control.MOUSE_FILTER_PASS
	_text.add_theme_constant_override("separation", 3)
	_page.add_child(_text)


func turn(to: int) -> void:
	_recall()
	chapter = to
	for i in _tabs.size():
		_tabs[i].hue = "green" if i == to else "blue"
		_tabs[i].star = i == to
	for b in _rows:
		b.queue_free()
	_rows.clear()
	match to:
		0:
			for kind in TROOPS:
				_row(_name(kind), Bars.SIGNS[kind], "amber" if kind in ["captain", "officer"] else "blue")
		1:
			for kind: String in FOES:
				if _met.has(kind):
					_row(_name(kind), Bars.SIGNS[kind], "stop")
				else:
					_row("Noch nicht begegnet", "eye", "grey")
					_rows[-1].disabled = true
		2:
			for g: Array in GEAR:
				_row(g[1], g[0], "violet")
		3:
			for g: Array in LAND:
				_row(g[1], g[0], "green")
	_scroll.scroll_vertical = 0
	var first := 0
	while first < _rows.size() and _rows[first].disabled:
		first += 1
	pick(first if first < _rows.size() else -1)


func _name(kind: String) -> String:
	return Squad.KINDS[kind]["name"]


func _row(name: String, sign: String, hue: String) -> void:
	var b := TitleButton.new(name, 17, hue, sign)
	b.calm = true
	b.custom_minimum_size = Vector2(0, 42)
	b.clip_text = true
	b.mouse_filter = Control.MOUSE_FILTER_PASS # damit sich die Liste mit dem Finger schieben laesst
	b.pressed.connect(pick.bind(_rows.size()))
	_list.add_child(b)
	_rows.append(b)


func pick(n: int) -> void:
	for i in _rows.size():
		_rows[i].star = i == n
	for c in _text.get_children():
		c.queue_free()
	_page.scroll_vertical = 0
	if n < 0:
		_say("", "Hier stehen die Gegner, denen du schon begegnet bist.")
		return
	_head(_rows[n].text)
	match chapter:
		0:
			var kind := TROOPS[n]
			_say("", "Versorgt Verletzte einzeln und belebt Gefallene wieder. Hält wenig aus, also gut beschützen." if kind == "reviver" and Squad.rebirth else Roster.TEXT[kind] if kind in Roster.TEXT else MORE[kind])
			if kind in Squad.SKILLS and (kind != "reviver" or Squad.rebirth):
				_say("Fähigkeit", Squad.SKILLS[kind]["text"])
		1:
			var foe: Array = FOES.values()[n]
			_say("Was sie tun", foe[0])
			_say("Gut dagegen", foe[1])
		2:
			_say("", Crafts.LIST[GEAR[n][2]]["text"])
		3:
			_say("", LAND[n][2])
			if LAND[n][3] != "":
				_say("Gut zu wissen", LAND[n][3])


func _head(text: String) -> void:
	var l := Label.new()
	Hud.style(l, 25)
	l.add_theme_color_override("font_color", Medal.SHINE)
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.add_child(l)


func _say(over: String, text: String) -> void:
	if over != "":
		var h := Label.new()
		Hud.style(h, 17)
		h.add_theme_color_override("font_color", Medal.SHINE)
		h.text = over
		_text.add_child(h)
	var l := Label.new()
	Hud.style(l, 19)
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.add_child(l)

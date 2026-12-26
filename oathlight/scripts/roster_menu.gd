class_name RosterMenu
extends Control
## Truppenwahl vor einem Kapitel: antippen waehlt aus oder ab. Los geht es erst, wenn alle Plaetze besetzt sind.

signal begin(index: int)
signal home

var medals := {}
var picks: Array[String] = []
var index := 0
var step := 0
var go := TitleButton.new("Los geht's", 20, "green", "swords")
var out := TitleButton.new("Zurück", 18, "grey", "door")
var head := Label.new()
var count := Label.new()
var _name := Label.new()
var _text := Label.new()
var _row := HFlowContainer.new()
var _shown := ""
var mates := {} # Kapitel 8: Wer begleitet Tarin?
var mate := ""
var _team := HBoxContainer.new()
const HELP := {
	"sileth": "Sileth: Schützen in ihrer Nähe treffen härter. Ihr Silberlicht vertreibt die Dunkelheit.",
	"odrun": "Odrun: Ihr Ruf lässt die Waffen aller Trupps ringsum glühen und Feinde in Brand geraten.",
	"rauna": "Rauna: Macht Trupps in ihrer Nähe schneller. In Wolfsform ist sie sehr stark, aber lasst sie dabei nie allein.",
}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	var back := ColorRect.new()
	back.color = Color("1b2248")
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(back)
	var mid := MarginContainer.new()
	mid.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right"]:
		mid.add_theme_constant_override("margin_" + side, 24)
	for side: String in ["top", "bottom"]:
		mid.add_theme_constant_override("margin_" + side, 10)
	add_child(mid)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 8)
	mid.add_child(col)
	Hud.style(head, 25)
	head.add_theme_color_override("font_color", Medal.SHINE)
	Hud.style(count, 17)
	Hud.style(_name, 19)
	_name.add_theme_color_override("font_color", Medal.SHINE)
	Hud.style(_text, 17)
	for l: Label in [head, count, _name, _text]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(head)
	col.add_child(count)
	_row.alignment = FlowContainer.ALIGNMENT_CENTER
	_row.add_theme_constant_override("h_separation", 0)
	_row.add_theme_constant_override("v_separation", 8)
	col.add_child(_row)
	for kind: String in Roster.NEED:
		var b := Medal.new(kind, Squad.KINDS[kind]["name"])
		b.split = true
		b.toggle_mode = true
		b.picture = load("res://icons/%s.png" % kind)
		b.pressed.connect(_tap.bind(kind))
		_row.add_child(b)
		medals[kind] = b
	_team.alignment = BoxContainer.ALIGNMENT_CENTER
	_team.add_theme_constant_override("separation", 10)
	col.add_child(_team)
	for who: String in Squad.PALS:
		var b := TitleButton.new(Squad.KINDS[who]["name"], 18, "blue", Hud.SIGNS[who])
		b.custom_minimum_size = Vector2(200, 42)
		b.pressed.connect(func() -> void:
			mate = who
			_shown = who
			refresh())
		_team.add_child(b)
		mates[who] = b
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", Slab.panel(1.0))
	card.custom_minimum_size = Vector2(700, 0)
	card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(card)
	var box := VBoxContainer.new()
	card.add_child(box)
	box.add_child(_name)
	_text.custom_minimum_size.y = 46
	box.add_child(_text)
	var moves := HBoxContainer.new()
	moves.alignment = BoxContainer.ALIGNMENT_CENTER
	moves.add_theme_constant_override("separation", 12)
	col.add_child(moves)
	out.custom_minimum_size = Vector2(210, 50)
	go.custom_minimum_size = Vector2(300, 50)
	moves.add_child(out)
	moves.add_child(go)
	go.pressed.connect(func() -> void:
		Roster.keep(picks)
		if _team.visible:
			Lang._store("begleitung", mate)
		hide()
		begin.emit(index))
	out.pressed.connect(func() -> void:
		hide()
		home.emit())
	resized.connect(_fit)
	_fit()


## Zugeklappt alle in einer Reihe, aufgeklappt groesser in zwei Reihen.
func _fit() -> void:
	var one := size.y < 560.0
	for kind: String in medals:
		var b: Medal = medals[kind]
		b.split = not one # zugeklappt nur die Aufgabe, sonst stossen die Namen aneinander
		b.caption = Squad.KINDS[kind]["name"]
		b.short = one
		b.custom_minimum_size = Vector2(floorf((size.x - 50.0) / medals.size()) if one else 120.0, 90.0)


func open(level: int) -> void:
	index = level
	step = Story.PATH.find(level)
	picks = Roster.picks(step)
	_shown = ""
	mate = Roster.mate()
	_team.visible = Levels.LIST[level]["kind"] == "moor"
	visible = true
	refresh()


func _tap(kind: String) -> void:
	_shown = kind
	if Roster.ready(kind, step):
		if kind in picks:
			picks.erase(kind)
		elif picks.size() < Roster.slots(step):
			picks.append(kind)
	refresh()


func refresh() -> void:
	var most := Roster.slots(step)
	head.text = Story.named(index)
	count.text = tr("Wähle deine Truppen: %d von %d. Tarin, Pioniere, ein Heiler und ein Späher sind immer dabei.") % [picks.size(), most]
	for kind: String in medals:
		var b: Medal = medals[kind]
		var open_now := Roster.ready(kind, step)
		var with := kind in picks
		b.hue = "green" if with else ("blue" if open_now else "grey")
		b.set_pressed_no_signal(with)
		b.tick = with
		b.modulate = (Color.WHITE if with else Color(0.8, 0.8, 0.86)) if open_now else Color(0.62, 0.62, 0.72, 0.75)
		b.badge = str(Mission.COST[kind]) if open_now else ""
		b.queue_redraw()
	if _team.visible:
		count.text += " " + tr("Und wer begleitet Tarin?")
	for who: String in mates:
		mates[who].hue = "green" if who == mate else "blue"
	if _shown in HELP:
		_name.text = tr(Squad.KINDS[_shown]["name"])
		_text.text = tr(HELP[_shown])
	elif _shown == "":
		_name.text = tr("Wer kommt mit?")
		_text.text = tr("Jede gewählte Truppe zieht mit dir los. Nur diese Truppen kannst du in den Dörfern ausbilden. Die Zahl zeigt, wie viele Bewohner ein Trupp kostet.")
	else:
		_name.text = tr(Squad.KINDS[_shown]["name"])
		_text.text = tr(Roster.TEXT[_shown])
		if not Roster.ready(_shown, step):
			_name.text += " · " + tr("ab Kapitel %d") % (int(Roster.NEED[_shown]) + 1)
		elif _shown not in picks and picks.size() >= most:
			_name.text += " · " + tr("alle Plätze belegt, wähle erst eine andere ab")
	go.disabled = picks.size() != most

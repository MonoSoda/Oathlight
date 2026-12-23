class_name MissionMenu
extends Control
## Missionsauswahl. Das Spiel steht, solange sie offen ist.

signal chosen(index: int)
signal language
signal shadows(on: bool)

var close_button: Medal
var plays: Array[Medal] = []
var _head := Label.new()
var _cards: Array[Dictionary] = []
var _panels: Array[Control] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.09, 0.06, 0.04, 0.72)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	var mid := CenterContainer.new()
	mid.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(mid)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	mid.add_child(col)
	Hud.style(_head, 20)
	_head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_head)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	col.add_child(row)
	for i in Levels.LIST.size():
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", Medal.plate(0.9))
		_panels.append(card)
		row.add_child(card)
		var box := VBoxContainer.new()
		card.add_child(box)
		var play := Medal.new(Levels.LIST[i]["symbol"], "Spielen")
		play.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		play.pressed.connect(func() -> void: chosen.emit(i))
		box.add_child(play)
		plays.append(play)
		var title := Label.new()
		Hud.style(title, 16)
		title.add_theme_color_override("font_color", Medal.SHINE)
		var brief := Label.new()
		Hud.style(brief, 13)
		for l: Label in [title, brief]:
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			box.add_child(l)
		_cards.append({"title": title, "brief": brief, "play": play})
	var foot := HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	foot.add_theme_constant_override("separation", 14)
	col.add_child(foot)
	var tongue := Medal.new("tongue", "Sprache")
	tongue.pressed.connect(func() -> void: language.emit())
	foot.add_child(tongue)
	var sun := Medal.new("sun", "Schatten")
	sun.toggle_mode = true
	sun.button_pressed = true
	sun.toggled.connect(func(on: bool) -> void: shadows.emit(on))
	foot.add_child(sun)
	close_button = Medal.new("close", "Weiter")
	close_button.pressed.connect(hide)
	foot.add_child(close_button)
	resized.connect(_fit)
	_fit()
	visible = false


## result ist der Ausgang der letzten Mission oder leer.
func open(result: String, running: bool) -> void:
	_head.text = result if result != "" else tr("Wähle deine Mission")
	close_button.visible = running
	for i in _cards.size():
		_cards[i]["title"].text = tr(Levels.LIST[i]["title"])
		_cards[i]["brief"].text = tr(Levels.LIST[i]["brief"])
		_cards[i]["play"].caption = "Gewonnen" if Lang.won(i) else "Spielen"
		if Levels.LIST[i]["kind"] == "waves" and Lang.best_wave() > 0:
			_cards[i]["brief"].text += "\n" + tr("Bestwert: Welle %d") % Lang.best_wave()
	visible = true


## Alle Karten nebeneinander, so breit es der Bildschirm zulaesst.
func _fit() -> void:
	for card in _panels:
		card.custom_minimum_size = Vector2(clampf((size.x - 60.0) / _panels.size(), 150.0, 240.0), 212)

class_name PauseMenu
extends Control
## Pause ueber den ganzen Bildschirm: links Mission und Ziele, rechts die Knoepfe.
## Solange sie offen ist, laesst sich im Spiel nichts bedienen.

signal go_on
signal keep
signal fetch
signal reset
signal quit

var go_button := TitleButton.new("Weiter", 24, "green", "play")
var save_button := TitleButton.new("Speichern", 19, "blue", "save")
var load_button := TitleButton.new("Laden", 19, "blue", "book")
var reset_button := TitleButton.new("Neustart", 19, "amber", "again")
var quit_button := TitleButton.new("Verlassen", 19, "stop", "door")
var _head := Label.new()
var _name := Label.new()
var _state := Label.new()
var _tasks := VBoxContainer.new()
var _split := BoxContainer.new()
var _sure := false # Neustart erst beim zweiten Tippen


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.06, 0.14, 0.72)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	var mid := CenterContainer.new()
	mid.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(mid)
	mid.add_child(_split)
	_split.add_theme_constant_override("separation", 36)
	var left := VBoxContainer.new()
	left.alignment = BoxContainer.ALIGNMENT_CENTER
	left.add_theme_constant_override("separation", 8)
	left.custom_minimum_size.x = 330
	_split.add_child(left)
	Hud.style(_head, 46)
	_head.text = "Pause"
	_head.add_theme_color_override("font_color", Medal.SHINE)
	Hud.style(_name, 23)
	Hud.style(_state, 16)
	for l: Control in [_head, _name, _state, _tasks]:
		left.add_child(l)
	_tasks.add_theme_constant_override("separation", 6)
	var right := VBoxContainer.new()
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	right.add_theme_constant_override("separation", 10)
	_split.add_child(right)
	go_button.custom_minimum_size = Vector2(430, 66)
	go_button.star = true
	right.add_child(go_button)
	var grid := GridContainer.new()
	grid.columns = 2
	for side: String in ["h", "v"]:
		grid.add_theme_constant_override(side + "_separation", 10)
	right.add_child(grid)
	for b: Plank in [save_button, load_button, reset_button, quit_button]:
		b.custom_minimum_size = Vector2(210, 54)
		grid.add_child(b)
	go_button.pressed.connect(func() -> void: go_on.emit())
	save_button.pressed.connect(func() -> void: keep.emit())
	load_button.pressed.connect(func() -> void: fetch.emit())
	reset_button.pressed.connect(_ask_reset)
	quit_button.pressed.connect(func() -> void: quit.emit())
	resized.connect(_fit)
	_fit()


## Schmal und hoch: untereinander. Breit: nebeneinander.
func _fit() -> void:
	_split.vertical = size.x < 860.0 and size.y > 560.0


func fresh() -> void:
	_sure = false
	reset_button.text = "Neustart"


func _ask_reset() -> void:
	if not _sure:
		_sure = true
		reset_button.text = "Wirklich neu?"
		return
	reset.emit()


func show_for(on: bool, m: Mission) -> void:
	if on:
		_name.text = Story.named(Levels.current)
		_state.text = m.status()
		_state.visible = _state.text != ""
		var list := m.goals()
		while _tasks.get_child_count() < list.size():
			_tasks.add_child(TaskLine.new())
		for i in _tasks.get_child_count():
			var line: TaskLine = _tasks.get_child(i)
			line.visible = i < list.size()
			if line.visible:
				line.tell(list[i][0], list[i][1])
	visible = on

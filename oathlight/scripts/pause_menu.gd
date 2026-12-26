class_name PauseMenu
extends Control
## Pause ueber den ganzen Bildschirm: links Mission und Ziele, rechts die Knoepfe.
## Solange sie offen ist, laesst sich im Spiel nichts bedienen.

signal go_on
signal keep
signal fetch
signal reset
signal quit

const SHADE := Color(0.05, 0.06, 0.14, 0.72)

var go_button := TitleButton.new("Weiter", 24, "green", "play")
var save_button := TitleButton.new("Speichern", 19, "blue", "save")
var load_button := TitleButton.new("Laden", 19, "blue", "book")
var reset_button := TitleButton.new("Neustart", 19, "amber", "again")
var options_button := TitleButton.new("Optionen", 19, "green", "gear")
var robot_button := TitleButton.new("", 19, "violet", "eye") # Automodus, unten rechts in der Ecke
var title: Title: set = _set_title
var _opts := CenterContainer.new() # hierhin ziehen die Optionen des Startbildschirms um
var _pages := VBoxContainer.new()
var _dim := ColorRect.new()
var _homes := {} # Seite -> wo sie sonst haengt
var quit_button := TitleButton.new("Verlassen", 19, "stop", "door")
var _head := Label.new()
var _name := Label.new()
var _state := Label.new()
var _tasks := VBoxContainer.new()
var _split := BoxContainer.new()
var _mid := CenterContainer.new()
var _sure := false # Neustart erst beim zweiten Tippen


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_dim.color = SHADE
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dim)
	_opts.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_opts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_opts.visible = false
	_opts.add_child(_pages)
	add_child(_opts)
	var mid := _mid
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
	options_button.custom_minimum_size = Vector2(430, 54)
	right.add_child(options_button)
	options_button.pressed.connect(_open_options)
	go_button.pressed.connect(func() -> void: go_on.emit())
	save_button.pressed.connect(func() -> void: keep.emit())
	load_button.pressed.connect(func() -> void: fetch.emit())
	reset_button.pressed.connect(_ask_reset)
	quit_button.pressed.connect(func() -> void: quit.emit())
	robot_button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	robot_button.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	robot_button.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(robot_button)
	robot_button.custom_minimum_size = Vector2(250, 54) # erst im Baum, sonst merkt der Stein die Groesse nicht
	robot_button.pressed.connect(func() -> void:
		title.robot.pressed.emit()
		_name_robot())
	resized.connect(_fit)
	_fit()


## Schmal und hoch: untereinander. Breit: nebeneinander.
func _fit() -> void:
	_split.vertical = size.x < 860.0 and size.y > 560.0
	_mid.offset_bottom = -78.0 if not _split.vertical and size.y < 430.0 else 0.0 # flacher Bildschirm: Platz fuer die Ecke
	robot_button.offset_right = -24.0
	robot_button.offset_bottom = -20.0


func _name_robot() -> void:
	robot_button.text = tr("Automodus: %s") % (tr("an") if Autoplay.on else tr("aus"))


func _set_title(to: Title) -> void:
	title = to
	title.folded.connect(_close_options)


## Dieselben Optionen wie im Startbildschirm. Das Spiel dahinter wird heller, damit man die Wirkung sieht.
func _open_options() -> void:
	for page: Control in [title.options, title.sounds]:
		_homes[page] = page.get_parent()
		page.reparent(_pages, false)
	title.unlock.visible = false
	title._show(true)
	_split.visible = false
	robot_button.visible = false
	_opts.visible = true
	_dim.color.a = 0.25


func _close_options() -> void:
	if _homes.is_empty():
		return
	for page: Control in _homes:
		page.reparent(_homes[page], false)
	_homes.clear()
	title.unlock.visible = true
	_split.visible = true
	robot_button.visible = true
	_name_robot()
	_opts.visible = false
	_dim.color = SHADE


## Zurueck-Taste: erst die Optionen schliessen
func back() -> bool:
	return not _homes.is_empty() and title.back()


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
	if not on and not _homes.is_empty():
		title._show(false)
	if on:
		_name_robot()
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

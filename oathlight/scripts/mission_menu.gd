class_name MissionMenu
extends Control
## Feldzugskarte: eine Kette von Wachtuermen, die von Mission zu Mission aufleuchtet.

signal chosen(index: int)
signal home

var close_button := Plank.new("Weiterspielen", 16)
var home_button := Plank.new("Hauptmenü", 16)
var play := Plank.new("Spielen", 20)
var nodes: Array[Button] = []
var step := 0
var _land := Control.new()
var _head := Label.new()
var _title := Label.new()
var _brief := Label.new()
var _sky := Label.new()

# Lage der Tuerme, 0 bis 1
const SPOTS: Array[Vector2] = [Vector2(0.09, 0.80), Vector2(0.23, 0.62), Vector2(0.17, 0.33), Vector2(0.36, 0.24), Vector2(0.45, 0.50), Vector2(0.43, 0.82), Vector2(0.62, 0.80), Vector2(0.70, 0.50), Vector2(0.84, 0.27)]


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var back := ColorRect.new()
	back.color = Color("131a33")
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(back)
	var edge := MarginContainer.new()
	edge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right"]:
		edge.add_theme_constant_override("margin_" + side, 36)
	for side: String in ["top", "bottom"]:
		edge.add_theme_constant_override("margin_" + side, 12)
	add_child(edge)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	edge.add_child(row)
	_land.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_land.draw.connect(_draw_land)
	_land.resized.connect(_place)
	_land.clip_contents = true
	row.add_child(_land)
	for i in Story.BEACONS:
		var b := Button.new()
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		b.size = Vector2(64, 76)
		for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
			b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		b.pressed.connect(pick.bind(i))
		_land.add_child(b)
		nodes.append(b)
	var side := PanelContainer.new()
	side.custom_minimum_size.x = 330
	side.add_theme_stylebox_override("panel", Medal.plate(0.9))
	row.add_child(side)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	side.add_child(col)
	Hud.style(_head, 15)
	_head.add_theme_color_override("font_color", Color("9df08a"))
	Hud.style(_title, 21)
	_title.add_theme_color_override("font_color", Medal.SHINE)
	Hud.style(_brief, 14)
	Hud.style(_sky, 14)
	_sky.add_theme_color_override("font_color", Color("a9d4ff"))
	for l: Label in [_head, _title, _brief, _sky]:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(l)
	var air := Control.new()
	air.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(air)
	col.add_child(play)
	var foot := HBoxContainer.new()
	col.add_child(foot)
	for b: Plank in [home_button, close_button]:
		b.custom_minimum_size = Vector2(150, 44)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		foot.add_child(b)
	play.pressed.connect(func() -> void: chosen.emit(Story.PATH[step]))
	close_button.pressed.connect(hide)
	home_button.pressed.connect(func() -> void: home.emit())
	visible = false


## result ist der Ausgang der letzten Mission oder leer.
func open(result: String, running: bool) -> void:
	_head.text = result
	_head.visible = result != ""
	close_button.visible = running
	var here := Story.PATH.find(Levels.current)
	pick(here if running and here >= 0 else Story.next_step())
	visible = true


func pick(i: int) -> void:
	step = i
	var ready := i < Story.PATH.size()
	play.disabled = not ready or not Story.open(i)
	_sky.visible = ready
	if ready:
		var l := Levels.LIST[Story.PATH[i]]
		_title.text = "%d. %s" % [i + 1, tr(l["title"])]
		_brief.text = tr(l["brief"]) if Story.open(i) else tr("Entzünde zuerst den Turm davor.")
		_sky.text = tr(l.get("sky", "Klarer Himmel"))
		play.text = tr("Noch einmal spielen") if Lang.won(Story.PATH[i]) else tr("Spielen")
	else:
		_title.text = "%d. ???" % (i + 1)
		_brief.text = tr("Diesen Teil des Eidlands gibt es noch nicht. Der Feldzug wird weitergebaut.")
		play.text = tr("Spielen")
	_land.queue_redraw()


func _place() -> void:
	for i in nodes.size():
		nodes[i].position = SPOTS[i] * _land.size - Vector2(32, 52)
	_land.queue_redraw()


func _draw_land() -> void:
	var z := _land.size
	var font := get_theme_default_font()
	_land.draw_rect(Rect2(Vector2.ZERO, z), Color("24406a"))
	# Land in Schichten: Kueste, Wiesen, dunkler Osten
	var shape := func(points: Array, color: Color) -> void:
		var out := PackedVector2Array()
		for p: Vector2 in points:
			out.append(p * z)
		_land.draw_colored_polygon(out, color)
	shape.call([Vector2(0, 0.12), Vector2(0.14, 0.05), Vector2(0.4, 0.09), Vector2(0.62, 0.02), Vector2(1, 0.05), Vector2(1, 1), Vector2(0.72, 0.96), Vector2(0.5, 1), Vector2(0.2, 0.95), Vector2(0.03, 1), Vector2(0, 0.9)], Color("3f7a55"))
	shape.call([Vector2(0.56, 0.05), Vector2(1, 0.05), Vector2(1, 1), Vector2(0.74, 0.96), Vector2(0.56, 0.7), Vector2(0.62, 0.38)], Color("4a4a68"))
	shape.call([Vector2(0.74, 0.05), Vector2(1, 0.05), Vector2(1, 0.8), Vector2(0.8, 0.62), Vector2(0.75, 0.3)], Color("382d50"))
	# Fluss
	var river := PackedVector2Array()
	for i in 24:
		var t := i / 23.0
		river.append(Vector2(0.29 + 0.035 * sin(t * 9.0), 0.07 + t * 0.9) * z)
	_land.draw_polyline(river, Color("3f8fc0"), 9.0, true)
	for m: Vector3 in [Vector3(0.52, 0.2, 1.0), Vector3(0.57, 0.27, 0.8), Vector3(0.28, 0.14, 0.7), Vector3(0.78, 0.68, 0.9), Vector3(0.9, 0.6, 1.1), Vector3(0.93, 0.85, 0.8)]:
		var p := Vector2(m.x, m.y) * z
		var h := 34.0 * m.z
		_land.draw_colored_polygon(PackedVector2Array([p + Vector2(-h, h * 0.6), p + Vector2(0, -h * 0.7), p + Vector2(h, h * 0.6)]), Color("6c7490") if m.x < 0.6 else Color("574766"))
		_land.draw_colored_polygon(PackedVector2Array([p + Vector2(-h * 0.3, -h * 0.3), p + Vector2(0, -h * 0.7), p + Vector2(h * 0.3, -h * 0.3), p + Vector2(0, -h * 0.12)]), Color("eef3ff") if m.x < 0.6 else Color("8b6f94"))
	for f: Vector2 in [Vector2(0.05, 0.5), Vector2(0.09, 0.45), Vector2(0.13, 0.55), Vector2(0.34, 0.66), Vector2(0.37, 0.61), Vector2(0.52, 0.66), Vector2(0.55, 0.9), Vector2(0.23, 0.87), Vector2(0.48, 0.35), Vector2(0.07, 0.2)]:
		var p := f * z
		_land.draw_colored_polygon(PackedVector2Array([p + Vector2(-9, 9), p + Vector2(0, -13), p + Vector2(9, 9)]), Color("2c5f4c"))
	# Weg der Feuer
	for i in Story.BEACONS - 1:
		var lit := i < Story.PATH.size() and Lang.won(Story.PATH[i])
		var a := SPOTS[i] * z
		var b := SPOTS[i + 1] * z
		_land.draw_dashed_line(a, b, Color("ffcf5a") if lit else Color("cfd6e8", 0.35), 4.0 if lit else 3.0, 10.0)
	for i in Story.BEACONS:
		var p := SPOTS[i] * z
		var there := i < Story.PATH.size()
		var won := there and Lang.won(Story.PATH[i])
		var ready := there and Story.open(i)
		var stone := Color("d9cfb4") if ready else Color("6e7288")
		if i == step:
			_land.draw_circle(p + Vector2(0, 4), 25.0, Color("ffe08a", 0.3), true, -1.0, true)
			_land.draw_arc(p + Vector2(0, 4), 25.0, 0, TAU, 40, Color("ffe08a"), 2.5, true)
		if won:
			_land.draw_circle(p + Vector2(0, -26), 24.0, Color("ffb52e", 0.28), true, -1.0, true)
		if i == Story.BEACONS - 1:
			# Die dunkle Feste am Ende
			_land.draw_colored_polygon(PackedVector2Array([p + Vector2(-20, 16), p + Vector2(-20, -14), p + Vector2(-13, -26), p + Vector2(-6, -12), p + Vector2(0, -38), p + Vector2(6, -12), p + Vector2(13, -26), p + Vector2(20, -14), p + Vector2(20, 16)]), Color("1c1430"))
			_land.draw_rect(Rect2(p.x - 3, p.y - 14, 6, 9), Color("d06bff"))
			continue
		_land.draw_colored_polygon(PackedVector2Array([p + Vector2(-11, 16), p + Vector2(-7, -14), p + Vector2(7, -14), p + Vector2(11, 16)]), stone)
		_land.draw_rect(Rect2(p.x - 10, p.y - 18, 20, 5), stone.darkened(0.25))
		if won:
			_land.draw_colored_polygon(PackedVector2Array([p + Vector2(-8, -19), p + Vector2(-4, -30), p + Vector2(0, -42), p + Vector2(5, -29), p + Vector2(8, -19)]), Color("ff9a2e"))
			_land.draw_colored_polygon(PackedVector2Array([p + Vector2(-4, -19), p + Vector2(0, -32), p + Vector2(4, -19)]), Color("ffe88a"))
		var tag := str(i + 1) if there else "?"
		_land.draw_string(font, p + Vector2(-20, 9), tag, HORIZONTAL_ALIGNMENT_CENTER, 40, 17, Color("20283c"))

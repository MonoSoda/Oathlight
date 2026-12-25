class_name LessonView
extends Control
## Tafel mit Falks Worten oben links und ein Zeiger auf das, was als Naechstes anzutippen ist.

const GOLD := Color("ffd45c")

var lesson: Lesson
var cam: CameraRig
var terrain: Terrain
var skip_button := TitleButton.new("Überspringen", 15, "grey")
var board := PanelContainer.new()
var _face := TextureRect.new()
var _head := Label.new()
var _text := Label.new()
var _dots := Control.new()
var _t := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	board.add_theme_stylebox_override("panel", Slab.panel(0.94))
	add_child(board)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 12)
	board.add_child(row)
	_face.texture = load("res://icons/rider.png")
	_face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_face.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_face)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 3)
	row.add_child(col)
	Hud.style(_head, 15)
	col.add_child(_head)
	Hud.style(_text, 17)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(_text)
	var low := HBoxContainer.new()
	low.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(low)
	_dots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dots.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_dots.draw.connect(_draw_dots)
	low.add_child(_dots)
	skip_button.custom_minimum_size = Vector2(130, 32)
	skip_button.pressed.connect(func() -> void: lesson.skip())
	low.add_child(skip_button)


## edge: Rand der Anzeige, slim: zugeklapptes Handy
func tick(delta: float, edge: Vector2, slim: bool) -> void:
	_t += delta
	visible = true
	board.position = edge
	board.custom_minimum_size.x = 430.0 if slim else 460.0
	board.size = Vector2.ZERO
	_face.custom_minimum_size = Vector2.ONE * (54.0 if slim else 72.0)
	_text.add_theme_font_size_override("font_size", 15 if slim else 17)
	var praise := lesson.good > 0.0
	_head.text = tr("Gut gemacht!") if praise else tr("Schritt %d von %d: %s") % [lesson.step + 1, Lesson.STEPS.size(), tr(Lesson.PARTS[lesson.part()])]
	_head.add_theme_color_override("font_color", Color("9df08a") if praise else Medal.SHINE)
	_text.text = lesson.text()
	skip_button.disabled = praise
	_dots.queue_redraw()
	queue_redraw()


func _draw_dots() -> void:
	for i in Lesson.STEPS.size():
		var p := Vector2(6 + i * 13, _dots.size.y / 2.0)
		var now := i == lesson.step
		var tone := Color("9df08a") if i < lesson.step or (now and lesson.good > 0.0) else (GOLD if now else Color(1, 1, 1, 0.25))
		var r := 5.0 if now else 3.5
		_dots.draw_rect(Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), tone)


func _draw() -> void:
	var what: Variant = lesson.target()
	if what == null:
		return
	var beat := 0.5 + 0.5 * sin(_t * 5.0)
	if what is Control:
		if not what.is_visible_in_tree():
			return
		var r: Rect2 = what.get_global_rect().grow(3.0 + 4.0 * beat)
		draw_rect(r, Color(Slab.INK, 0.8), false, 7.0)
		draw_rect(r, GOLD, false, 3.5)
		if what.get_parent() is HFlowContainer or what.get_parent() is HBoxContainer:
			return # in der Dorftafel wuerde der Pfeil Text verdecken
		_arrow(Vector2(r.get_center().x, r.position.y - 6.0 - 7.0 * beat), Vector2.DOWN)
		return
	var spot: Vector3 = what
	var ground := Vector3(spot.x, maxf(terrain.height(spot.x, spot.y), 0.0) + 0.3, spot.y)
	var room := Rect2(Vector2.ZERO, size).grow(-34.0)
	var on := not cam.is_position_behind(ground)
	var p := cam.unproject_position(ground) if on else Vector2.INF
	if on and room.has_point(p) and not board.get_rect().has_point(p):
		var pts := PackedVector2Array()
		var r := spot.z * (1.0 + 0.08 * beat)
		for i in 41:
			var q := Vector2(spot.x, spot.y) + Vector2.from_angle(i * TAU / 40.0) * r
			pts.append(cam.unproject_position(Vector3(q.x, maxf(terrain.height(q.x, q.y), 0.0) + 0.3, q.y)))
		draw_polyline(pts, Color(Slab.INK, 0.8), 8.0, true)
		draw_polyline(pts, GOLD, 4.0, true)
		var top := cam.unproject_position(ground + Vector3(0, 4.5, 0))
		_arrow(top - Vector2(0, 26.0 + 8.0 * beat), Vector2.DOWN)
		return
	# Ausserhalb des Bildes: Pfeil am Rand, die Kamera schaut immer nach Norden
	var way := (Vector2(spot.x, spot.y) - Vector2(cam.target.x, cam.target.z)).normalized()
	var mid := size / 2.0
	var far := minf((room.size.x / 2.0) / maxf(absf(way.x), 0.001), (room.size.y / 2.0) / maxf(absf(way.y), 0.001))
	var tip := mid + way * (far - 8.0 * beat)
	var shut := board.get_rect().grow(30.0)
	if shut.has_point(tip):
		tip = Vector2(maxf(tip.x, shut.end.x) if way.y < -0.7 else tip.x, tip.y if way.y < -0.7 else shut.end.y)
	_arrow(tip, way)


## Dicker Pfeil in Pixelart-Form, die Spitze liegt auf tip.
func _arrow(tip: Vector2, way: Vector2) -> void:
	var side := way.orthogonal()
	var shape := PackedVector2Array([tip, tip - way * 17.0 + side * 16.0, tip - way * 17.0 + side * 6.5, tip - way * 34.0 + side * 6.5,
		tip - way * 34.0 - side * 6.5, tip - way * 17.0 - side * 6.5, tip - way * 17.0 - side * 16.0])
	draw_colored_polygon(PackedVector2Array([shape[0], shape[1], shape[6]]), GOLD)
	draw_colored_polygon(PackedVector2Array([shape[2], shape[3], shape[4], shape[5]]), GOLD)
	shape.append(shape[0])
	draw_polyline(shape, Slab.INK, 3.0, true)

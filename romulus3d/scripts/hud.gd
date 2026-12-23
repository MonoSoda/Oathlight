class_name Hud
extends CanvasLayer
## Anzeige und Knoepfe der Testszene.

signal more_squads
signal reset
signal shadows(on: bool)
signal all_squads
signal hold_toggled

var stats := Label.new()
var hint := Label.new()
var goal := Label.new()
var hold_button: Button
var bars := Bars.new()
var _box := MarginContainer.new()
var _worst := 0.0
var _clock := 0.0


func _ready() -> void:
	bars.set_anchors_preset(Control.PRESET_FULL_RECT)
	bars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bars)
	_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_box)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(col)
	_label(goal, 17)
	goal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(goal)
	_label(stats, 13)
	stats.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	col.add_child(stats)
	var space := Control.new()
	space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(space)
	_label(hint, 16)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(hint)
	var row := HFlowContainer.new()
	row.alignment = FlowContainer.ALIGNMENT_END
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("h_separation", 8)
	row.add_theme_constant_override("v_separation", 8)
	col.add_child(row)
	_button(row, "Alle").pressed.connect(func() -> void: all_squads.emit())
	hold_button = _button(row, "Lauern")
	hold_button.toggle_mode = true
	hold_button.pressed.connect(func() -> void: hold_toggled.emit())
	_button(row, "+10 Trupps").pressed.connect(func() -> void: more_squads.emit())
	var sh := _button(row, "Schatten")
	sh.toggle_mode = true
	sh.button_pressed = true
	sh.toggled.connect(func(on: bool) -> void: shadows.emit(on))
	_button(row, "Neu starten").pressed.connect(func() -> void: reset.emit())
	get_window().size_changed.connect(_fit)
	_fit()


func _label(l: Label, size: int) -> void:
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Color("fff6dc"))
	l.add_theme_color_override("font_outline_color", Color("20281a"))
	l.add_theme_constant_override("outline_size", 6)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _button(row: Control, text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(96, 50)
	b.add_theme_font_size_override("font_size", 16)
	for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
		var s := StyleBoxFlat.new()
		s.bg_color = Color("8f2c21") if state.contains("pressed") else Color("2a3322e6")
		s.set_corner_radius_all(8)
		s.set_content_margin_all(10)
		b.add_theme_stylebox_override(state, s)
	row.add_child(b)
	return b


## Groesse an die Pixeldichte anpassen und Kamera-Aussparungen freihalten.
func _fit() -> void:
	var win := get_window()
	var f := 1.0
	var pad := [12.0, 12.0, 12.0, 12.0]
	if OS.has_feature("mobile"):
		f = clampf(DisplayServer.screen_get_dpi() / 160.0, 1.0, 4.0)
		var safe := DisplayServer.get_display_safe_area()
		pad = [maxf(12, safe.position.x / f), maxf(12, safe.position.y / f), maxf(12, (win.size.x - safe.end.x) / f), maxf(12, (win.size.y - safe.end.y) / f)]
	if not is_equal_approx(win.content_scale_factor, f):
		win.content_scale_factor = f
	var sides := ["left", "top", "right", "bottom"]
	for i in 4:
		_box.add_theme_constant_override("margin_" + sides[i], int(pad[i]))


func tick(delta: float, squads: int, men: int) -> void:
	_worst = maxf(_worst, delta)
	_clock += delta
	if _clock < 0.5:
		return
	stats.text = "%d FPS  ·  längstes Bild %.0f ms\n%d %s, %d Soldaten" % [Engine.get_frames_per_second(), _worst * 1000.0, squads, "Trupp" if squads == 1 else "Trupps", men]
	_clock = 0.0
	_worst = 0.0
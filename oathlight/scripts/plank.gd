class_name Plank
extends Button
## Breiter Knopf fuer Menues, auf Wunsch mit Bildfeld am linken Rand.

var hue := "blue": set = _set_hue
var _art: Texture2D
var symbol := "": set = _set_symbol


func _init(label := "", px := 20, color := "blue", sign := "") -> void:
	text = label
	focus_mode = Control.FOCUS_NONE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	custom_minimum_size = Vector2(230, 48)
	add_theme_font_size_override("font_size", px)
	add_theme_constant_override("outline_size", 7)
	add_theme_color_override("font_outline_color", Medal.DARK)
	for state: String in ["font_color", "font_hover_color", "font_focus_color"]:
		add_theme_color_override(state, Medal.PALE)
	for state: String in ["font_pressed_color", "font_hover_pressed_color"]:
		add_theme_color_override(state, Color.WHITE)
	add_theme_color_override("font_disabled_color", Medal.DIM)
	symbol = sign
	hue = color
	pressed.connect(Sound.play.bind("klick"))


func _set_symbol(to: String) -> void:
	symbol = to
	_art = Medal.image(to)
	alignment = HORIZONTAL_ALIGNMENT_LEFT if to != "" else HORIZONTAL_ALIGNMENT_CENTER
	_paint()


func _set_hue(to: String) -> void:
	hue = to
	_paint()


func _paint() -> void:
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var s := Slab.make(hue, "pressed" in state, state == "disabled")
		s.set_content_margin(SIDE_LEFT, 62 if symbol != "" else 14)
		s.set_content_margin(SIDE_RIGHT, 14)
		s.set_content_margin(SIDE_TOP, 7 if s.down else 4)
		s.set_content_margin(SIDE_BOTTOM, 6 if s.down else 9)
		add_theme_stylebox_override(state, s)
	add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	queue_redraw()


func _draw() -> void:
	if symbol == "":
		return
	var on := get_draw_mode() in [DRAW_PRESSED, DRAW_HOVER_PRESSED]
	var slab := Slab.make(hue, on, disabled)
	var rect := Rect2(0, 0, size.y - 3.0, size.y)
	draw_style_box(slab, rect)
	var r := size.y * 0.41
	draw_texture_rect(Looks.art(_art), Rect2(slab.face(rect).get_center() - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(1, 1, 1, 0.55) if disabled else Color.WHITE)

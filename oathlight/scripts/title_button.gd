class_name TitleButton
extends Plank
## Breiter Knopf aller Menues: Runenstein mit Goldrand, links ein Edelstein mit dem Zeichen.

const HUES := {"red": Color("f29a34"), "amber": Color("f29a34"), "stop": Color("e2504a"), "violet": Color("a45cf0"), "blue": Color("3f9cf0"), "green": Color("38c08c"), "grey": Color("8a88b4")}
const PAD := 8.0

var star := false: set = _set_star # der wichtigste Knopf
var calm := false: # ruhiger Stein fuer volle Seiten
	set(to):
		calm = to
		_mat.set_shader_parameter("still", float(to))
var value := "": # steht golden am rechten Rand
	set(to):
		value = to
		alignment = HORIZONTAL_ALIGNMENT_LEFT
		queue_redraw()
var _mat: ShaderMaterial


func _init(label := "", px := 20, color := "blue", sign := "") -> void:
	_mat = stone(self, label)
	super(label, px, color, sign)
	var heavy := FontVariation.new()
	heavy.base_font = load("res://fonts/Jersey15.ttf")
	heavy.spacing_glyph = 1
	add_theme_font_override("font", heavy)


## Legt den Stein hinter ein Bedienfeld, auch hinter die Tafeln der Schieberegler.
static func stone(host: Control, name: String, grow := 0.0) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://scripts/title_button.gdshader")
	mat.set_shader_parameter("pad", PAD)
	mat.set_shader_parameter("seed", float(hash(name) % 97) / 10.0)
	mat.set_shader_parameter("hue", TitleScene._vec(HUES["blue"]))
	var under := Node2D.new() # sonst wuerde ein Container den Stein mit einsortieren
	under.show_behind_parent = true
	var back := ColorRect.new()
	back.material = mat
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.position = -Vector2.ONE * (PAD + grow)
	under.add_child(back)
	host.add_child(under)
	host.resized.connect(func() -> void:
		back.size = host.size + Vector2.ONE * (PAD + grow) * 2.0
		mat.set_shader_parameter("room", host.size + Vector2.ONE * grow * 2.0))
	return mat


func _set_star(to: bool) -> void:
	star = to
	_mat.set_shader_parameter("main", float(to))
	_paint()


func _paint() -> void:
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		var s := StyleBoxEmpty.new()
		s.set_content_margin(SIDE_LEFT, 14.0 if symbol == "" else maxf(58.0, custom_minimum_size.y + 6.0))
		s.set_content_margin(SIDE_RIGHT, 12)
		s.set_content_margin(SIDE_TOP, 3)
		s.set_content_margin(SIDE_BOTTOM, 4)
		add_theme_stylebox_override(state, s)
	queue_redraw()


func _draw() -> void:
	var on := get_draw_mode() in [DRAW_PRESSED, DRAW_HOVER_PRESSED]
	_mat.set_shader_parameter("hue", TitleScene._vec(HUES[hue]))
	_mat.set_shader_parameter("down", float(on))
	_mat.set_shader_parameter("off", float(disabled))
	_mat.set_shader_parameter("bare", float(symbol == ""))
	if value != "":
		var font := get_theme_font("font")
		var px := get_theme_font_size("font_size")
		var at := Vector2(size.x - (24.0 if Looks.now == Looks.WILDS else 16.0) - font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x, (size.y + font.get_ascent(px) - font.get_descent(px)) / 2.0 - 0.5 + (1.5 if on else 0.0))
		draw_string_outline(font, at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 7, Medal.DARK)
		draw_string(font, at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Medal.SHINE)
	if symbol == "":
		return
	var r := Vector2.ONE * size.y * 0.29
	var mid := Vector2(size.y / 2.0 + 4.0, size.y / 2.0 + (1.5 if on else 0.0))
	draw_texture_rect(Looks.art(_art), Rect2(mid - r + Vector2(0, 2), r * 2.0), false, Color(0, 0, 0, 0.35))
	draw_texture_rect(Looks.art(_art), Rect2(mid - r, r * 2.0), false, Color(1, 1, 1, 0.55) if disabled else Color.WHITE)

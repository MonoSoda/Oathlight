class_name TitleName
extends Control
## Schriftzug "Oathlight" in Metall, mit der Eidflamme im O und einer Zierleiste.

const LOOK := {"top": Color("fff6c8"), "mid": Color("f8bc48"), "low": Color("a8581a"), "edge": Color("fffce8"), "ink": Color("2a1030"), "rim": Color("7c2430"), "deco": Color("ffd873"), "split": 0.6}
var _font := FontVariation.new()
var _px := 84


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(330, 90)
	_font.base_font = load("res://fonts/Grenze.ttf")
	_font.variation_opentype = {2003265652: 800}
	_font.spacing_glyph = 1
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/title_name.gdshader")
	for key: String in ["top", "mid", "low", "edge", "split"]:
		m.set_shader_parameter(key, TitleScene._vec(LOOK[key]))
	m.set_shader_parameter("base", 64.0)
	m.set_shader_parameter("tall", 54.0)
	material = m


func _flame(at: Vector2, h: float, tone: Color) -> void:
	for part: Array in [[1.0, Color(LOOK["ink"], 1.0), 2.5], [1.0, tone, 0.0], [0.58, Color("fffbe6"), 0.0]]:
		var pts := PackedVector2Array()
		for i in 29:
			var a := i / 28.0 * TAU
			var y := cos(a)
			var x := sin(a) * (0.36 if y < 0.0 else 0.36 * pow(1.0 - y, 0.75))
			if y > 0.0:
				x += 0.10 * sin(y * 3.0) * y
			pts.append(at + Vector2(x, -y * (0.62 if y > 0.0 else 0.36)) * h * part[0] + Vector2(0, h * 0.10 * (1.0 - part[0])))
		draw_colored_polygon(pts, part[1])
		pts.append(pts[0])
		draw_polyline(pts, part[1], 1.0 + part[2] * 2.0, true)


func _draw() -> void:
	var word := "Oathlight"
	var long := _font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, _px).x
	var at := Vector2((custom_minimum_size.x - long) / 2.0, 64.0)
	# Schatten, dunkler Grund, farbiger Saum, dann die Metallflaeche
	draw_string_outline(_font, at + Vector2(0, 5), word, HORIZONTAL_ALIGNMENT_LEFT, -1, _px, 16, Color(0, 0, 0, 0.35))
	draw_string_outline(_font, at + Vector2(0, 2), word, HORIZONTAL_ALIGNMENT_LEFT, -1, _px, 17, LOOK["ink"])
	draw_string_outline(_font, at, word, HORIZONTAL_ALIGNMENT_LEFT, -1, _px, 10, LOOK["rim"])
	draw_string_outline(_font, at, word, HORIZONTAL_ALIGNMENT_LEFT, -1, _px, 5, LOOK["ink"])
	draw_string(_font, at, word, HORIZONTAL_ALIGNMENT_LEFT, -1, _px, Color(1, 0, 1))
	var o := _font.get_string_size("O", HORIZONTAL_ALIGNMENT_LEFT, -1, _px).x
	_flame(at + Vector2(o * 0.47, -_px * 0.27), _px * 0.27, LOOK["deco"])
	_line(at.x, at.x + long, 83.0)


## Zierleiste mit Raute
func _line(from: float, to: float, y: float) -> void:
	var mid := (from + to) / 2.0
	for under: bool in [true, false]:
		var tone: Color = LOOK["ink"] if under else LOOK["deco"]
		var fat := 5.0 if under else 1.8
		for s: float in [-1.0, 1.0]:
			draw_line(Vector2(mid + s * 15.0, y), Vector2(mid + s * 118.0, y), tone, fat, true)
			draw_circle(Vector2(mid + s * 122.0, y), fat * 0.5 + 1.6, tone, true, -1.0, true)
		var r := 8.6 if under else 7.0
		draw_colored_polygon(PackedVector2Array([Vector2(mid, y - r), Vector2(mid + r * 1.2, y), Vector2(mid, y + r), Vector2(mid - r * 1.2, y)]), tone)

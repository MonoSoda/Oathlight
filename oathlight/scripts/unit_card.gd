class_name UnitCard
extends Button
## Bild eines ausgewaehlten Trupps mit Lebensleiste und Zahl der Leute. Antippen waehlt nur ihn aus.

const DARK := Color("171022")
const BOX := Vector2(46, 58)

var squad: Squad
var slim := false: set = _set_slim # kleiner in der Handy-Ansicht
var _art: Texture2D


func _init(s: Squad, art: Texture2D) -> void:
	squad = s
	_art = art
	focus_mode = Control.FOCUS_NONE
	custom_minimum_size = BOX
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())


static func box(tight: bool) -> Vector2:
	return BOX * (0.76 if tight else 1.0)


func _set_slim(to: bool) -> void:
	slim = to
	custom_minimum_size = box(to)


func _draw() -> void:
	if not is_instance_valid(squad) or squad.dead:
		return
	if slim:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * 0.76)
	var low := squad.health() <= Squad.RED + 0.02 or squad.men < squad._full * 0.5
	var face := Rect2(0, 0, 46, 46)
	draw_rect(face, DARK)
	draw_rect(face.grow(-1.5), Color("ff5a44") if low else Color("a9b6f0"))
	draw_rect(face.grow(-3.5), Color("5a2436") if low else Color("39457e"))
	if _art:
		draw_texture_rect(Looks.art(_art), face.grow(-3.5), false)
	if squad._full > 1:
		var font := get_theme_default_font()
		var at := Vector2(0, 42)
		draw_string_outline(font, at, str(squad.men), HORIZONTAL_ALIGNMENT_RIGHT, 42, 15, 5, DARK)
		draw_string(font, at, str(squad.men), HORIZONTAL_ALIGNMENT_RIGHT, 42, 15, Color("fff3d2"))
	var bar := Rect2(0, 48, 46, 9)
	draw_rect(bar, DARK)
	bar = bar.grow(-2.0)
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * minf(squad.bar(), float(squad.men) / squad._full), bar.size.y)), Bars.tone(squad))

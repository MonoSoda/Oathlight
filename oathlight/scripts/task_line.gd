class_name TaskLine
extends Control
## Eine Zeile der Zielliste: offen mit Punkt, erledigt gruen mit Haken.

const PX := 15

var text := ""
var done := false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func tell(what: String, ready: bool) -> void:
	if what == text and ready == done:
		return
	text = what
	done = ready
	custom_minimum_size = Vector2(get_theme_default_font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, PX).x + 20.0, 19)
	queue_redraw()


func _draw() -> void:
	var font := get_theme_default_font()
	var color := Color("8fe07a") if done else Color("fff6dc")
	if done:
		var tick := PackedVector2Array([Vector2(1, 10), Vector2(5, 15), Vector2(13, 4)])
		draw_polyline(tick, Color("20281a"), 6.0)
		draw_polyline(tick, color, 3.0)
	else:
		draw_circle(Vector2(7, 10), 4.5, Color("20281a"))
		draw_circle(Vector2(7, 10), 3.0, Color("ffd45c"))
	draw_string_outline(font, Vector2(19, 15), text, HORIZONTAL_ALIGNMENT_LEFT, -1, PX, 5, Color("20281a"))
	draw_string(font, Vector2(19, 15), text, HORIZONTAL_ALIGNMENT_LEFT, -1, PX, color)

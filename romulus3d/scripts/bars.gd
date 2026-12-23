class_name Bars
extends Control
## Zeichnet Lebensbalken und Zustand ueber die Trupps.

var cam: Camera3D
var squads: Array[Squad] = []


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var font := get_theme_default_font()
	for s in squads:
		if not s.visible or s.dead:
			continue
		var w := s.position + Vector3(0, 4.6, 0)
		if cam.is_position_behind(w):
			continue
		var p := cam.unproject_position(w)
		var full: float = s.stats["men"] * s.stats["hp"]
		draw_rect(Rect2(p.x - 27, p.y - 1, 54, 8), Color("20281acc"))
		draw_rect(Rect2(p.x - 26, p.y, 52.0 * clampf(s.hp / full, 0, 1), 6), Color("e4533f") if s.side == Squad.ROME else Color("6fb562"))
		var note := ""
		if s.ambush_t > 0.0:
			note = "Hinterhalt!"
		elif s.shaken_t > 0.0:
			note = "überrumpelt"
		elif s.hidden:
			note = "versteckt"
		if s.hold and s.side == Squad.ROME:
			note += " · lauert" if note != "" else "lauert"
		if note != "":
			var at := Vector2(p.x - 60, p.y - 6)
			draw_string_outline(font, at, note, HORIZONTAL_ALIGNMENT_CENTER, 120, 13, 5, Color("20281a"))
			draw_string(font, at, note, HORIZONTAL_ALIGNMENT_CENTER, 120, 13, Color("ffe08a") if s.ambush_t > 0.0 else Color("fff6dc"))
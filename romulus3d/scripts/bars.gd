class_name Bars
extends Control
## Zeichnet Lebensbalken und Zustand ueber die Trupps.

var cam: Camera3D
var squads: Array[Squad] = []
var villages: Array[Village] = []


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var font := get_theme_default_font()
	for v in villages:
		_draw_village(v, font)
	for s in squads:
		if not s.visible or s.dead:
			continue
		var w := s.position + Vector3(0, 4.6, 0)
		if cam.is_position_behind(w):
			continue
		var p := cam.unproject_position(w)
		var full: float = s.stats["men"] * s.stats["hp"]
		if s.kind == "chief":
			_text(font, Vector2(p.x, p.y + 20), tr("Häuptling"), 14, Color("ffb0a0"))
		if s.kind == "wagon":
			_text(font, Vector2(p.x, p.y + 20), tr("Kornwagen"), 13, Color("ffd45c"))
		if s.kind == "centurion":
			_text(font, Vector2(p.x, p.y + 20), tr("Centurio"), 13, Color("ffd45c"))
		draw_rect(Rect2(p.x - 27, p.y - 1, 54, 8), Color("20281acc"))
		draw_rect(Rect2(p.x - 26, p.y, 52.0 * clampf(s.hp / full, 0, 1), 6), Color("e4533f") if s.side == Squad.ROME else Color("6fb562"))
		var note := ""
		if s.ambush_t > 0.0:
			note = tr("Hinterhalt!")
		elif s.shaken_t > 0.0:
			note = tr("überrumpelt")
		elif s.hidden:
			note = tr("versteckt")
		elif s.side == Squad.ROME and s.position.y > 4.5:
			note = tr("Anhöhe")
		if s.hold and s.side == Squad.ROME:
			note += " · " + tr("lauert") if note != "" else tr("lauert")
		if note != "":
			_text(font, Vector2(p.x, p.y - 6), note, 13, Color("ffe08a") if s.ambush_t > 0.0 else Color("fff6dc"))


func _draw_village(v: Village, font: Font) -> void:
	var w := v.position + Vector3(0, 8.6, 0)
	if cam.is_position_behind(w):
		return
	var p := cam.unproject_position(w)
	_text(font, p, tr(v.title), 16, Color("fff6dc"))
	if v.side == Squad.ROME:
		_text(font, p + Vector2(0, 16), tr("%d Bewohner") % int(v.folk), 13, Color("ffe08a"))
	if v.progress > 0.0:
		draw_rect(Rect2(p.x - 41, p.y + 21, 82, 10), Color("20281acc"))
		draw_rect(Rect2(p.x - 40, p.y + 22, 80.0 * v.progress, 8), Color("e4533f") if v.taker == Squad.ROME else Color("6fb562"))


func _text(font: Font, mid: Vector2, text: String, px: int, color: Color) -> void:
	var at := mid - Vector2(90, 0)
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, 180, px, 5, Color("20281a"))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, 180, px, color)

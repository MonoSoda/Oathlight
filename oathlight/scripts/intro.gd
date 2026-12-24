class_name Intro
extends CanvasLayer
## Kamerafahrt zu Beginn einer Mission: Eine Erzaehlstimme sagt, worum es geht, und die Kamera
## zeigt die Orte dazu. Ein Tipp geht weiter, "Ueberspringen" beendet sie.

signal finished

const RIDE := 2.6 # Sekunden von Ort zu Ort
const PACE := 17.0 # gelesene Zeichen je Sekunde

var cam: CameraRig
var terrain: Terrain
var sight: Sight
var skip := Plank.new("Überspringen", 16, "grey")
var step := -1
var _shots: Array = []
var _t := 0.0
var _hold := 0.0
var _from := Vector4.ZERO # Ort, Abstand, Schwenk
var _to := Vector4.ZERO
var _bars := Control.new()
var _text := Label.new()
var _who := Label.new()
var _more := Label.new()
var _mark := Control.new()
var _open := 0.0


func _ready() -> void:
	layer = 5
	var all := Control.new()
	all.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	all.gui_input.connect(_tapped)
	add_child(all)
	for c: Control in [_mark, _bars]:
		c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		all.add_child(c)
	_bars.draw.connect(_draw_bars)
	_mark.draw.connect(_draw_mark)
	Hud.style(_who, 15)
	_who.add_theme_color_override("font_color", Medal.SHINE)
	Hud.style(_text, 20)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	Hud.style(_more, 14)
	_more.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	for l: Label in [_who, _text, _more]:
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		all.add_child(l)
	skip.custom_minimum_size = Vector2(170, 44)
	skip.pressed.connect(finish)
	all.add_child(skip)
	visible = false


## shots: at, dist und Text, dazu wahlweise mark (Beschriftung) und turn (Schwenk)
func play(shots: Array) -> void:
	_shots = shots
	step = -1
	_open = 0.0
	visible = true
	var s: Dictionary = shots[0]
	_to = Vector4(s["at"].x, s["at"].y + 16.0, float(s["dist"]) * 1.5, float(s.get("turn", 0.0)) + 0.25)
	_next()


func finish() -> void:
	if not visible:
		return
	visible = false
	sight.shown.clear()
	cam.swing = 0.0
	cam.lean = 0.0
	cam.dist = 50.0
	cam.look_to(terrain.start)
	finished.emit()


func _next() -> void:
	step += 1
	if step >= _shots.size():
		finish()
		return
	var s: Dictionary = _shots[step]
	_from = _now()
	_to = Vector4(s["at"].x, s["at"].y, s["dist"], s.get("turn", 0.0))
	_t = 0.0
	_text.text = tr(s["text"])
	_who.text = tr("Aus der Eidchronik")
	_hold = RIDE + maxf(3.0, _text.text.length() / PACE)
	sight.shown.append(Vector3(s["at"].x, s["at"].y, 58.0))


func _now() -> Vector4:
	return _from.lerp(_to, smoothstep(0.0, 1.0, _t / RIDE)) if step > 0 else _to


func _tapped(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed and _t > 0.3:
		_next()


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	_open = minf(_open + delta * 1.6, 1.0)
	if _t > _hold:
		_next()
		if not visible:
			return
	var v := _from.lerp(_to, smoothstep(0.0, 1.0, _t / RIDE))
	# Weite Wege fliegt sie in einem Bogen, danach gleitet sie langsam weiter
	var arc := sin(clampf(_t / RIDE, 0.0, 1.0) * PI) * Vector2(_from.x, _from.y).distance_to(Vector2(_to.x, _to.y)) * 0.22
	cam.swing = v.w + sin(_t * 0.25) * 0.05
	cam.lean = 13.0
	cam.dist = v.z + arc - _t * 0.35
	cam.target = Vector3(v.x, lerpf(cam.target.y, maxf(terrain.height(v.x, v.y), 0.0), 1.0 - exp(-3.0 * delta)), v.y)
	cam.apply()
	var size := _bars.size
	var low := _low()
	var wide := minf(size.x - 90.0, 860.0)
	var left := (size.x - wide) / 2.0
	_who.position = Vector2(left, size.y - low + 8.0)
	_text.position = Vector2(left, size.y - low + 29.0)
	_text.size = Vector2(wide, 60)
	_text.visible_ratio = clampf((_t - 0.4) * 42.0 / maxf(_text.text.length(), 1.0), 0.0, 1.0)
	_more.text = tr("Tippen: weiter") + "  %d/%d" % [step + 1, _shots.size()]
	_more.size = Vector2(220, 20)
	_more.position = Vector2(size.x - 245.0, size.y - low + 8.0)
	skip.position = Vector2(size.x - skip.size.x - 24.0, 32.0 + (_open - 1.0) * 70.0)
	_bars.queue_redraw()
	_mark.queue_redraw()


func _low() -> float:
	return 98.0 * _open


func _draw_bars() -> void:
	var s := _bars.size
	var dark := Color("141226")
	for bar: Rect2 in [Rect2(0, 0, s.x, 22.0 * _open), Rect2(0, s.y - _low(), s.x, _low())]:
		_bars.draw_rect(bar, dark)
	_bars.draw_rect(Rect2(0, 22.0 * _open, s.x, 3), Color("c9973f"))
	_bars.draw_rect(Rect2(0, s.y - _low() - 3.0, s.x, 3), Color("c9973f"))


## Pulsierender Ring und Name am gezeigten Ziel
func _draw_mark() -> void:
	var s: Dictionary = _shots[step] if step < _shots.size() else {}
	var on := smoothstep(RIDE * 0.75, RIDE * 1.1, _t)
	if s.get("mark", "") == "" or on <= 0.0:
		return
	var at: Vector2 = s.get("name_at", s["at"])
	var mid := Vector3(at.x, terrain.height(at.x, at.y) + 0.5, at.y)
	if cam.is_position_behind(mid):
		return
	var color := Color("ff7a5a") if s.get("foe", false) else Color("ffd45c")
	var r := 21.0 + sin(_t * 3.0) * 1.2
	var ring := mid
	if s.has("post"):
		# Bei Doerfern zeigt der Ring auf den Flaggenturm, um den es geht
		ring = Vector3(s["post"].x, terrain.height(s["post"].x, s["post"].y) + 0.5, s["post"].y)
		r *= 0.27
	var line := PackedVector2Array()
	for i in 49:
		var q := ring + Vector3(cos(i * TAU / 48.0), 0, sin(i * TAU / 48.0)) * r
		line.append(cam.unproject_position(q))
	_mark.draw_polyline(line, Color(Medal.DARK, on * 0.7), 8.0, true)
	_mark.draw_polyline(line, Color(color, on), 4.0, true)
	var p := cam.unproject_position(mid + Vector3(0, 15.0, 0))
	var font := _mark.get_theme_default_font()
	_mark.draw_string_outline(font, p - Vector2(200, 0), tr(s["mark"]), HORIZONTAL_ALIGNMENT_CENTER, 400, 26, 9, Color(Medal.DARK, on))
	_mark.draw_string(font, p - Vector2(200, 0), tr(s["mark"]), HORIZONTAL_ALIGNMENT_CENTER, 400, 26, Color(color, on))

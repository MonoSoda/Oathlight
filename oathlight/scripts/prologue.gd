class_name Prologue
extends CanvasLayer
## Vorgeschichte als bewegte Pixelbilder. Laeuft beim ersten Start der Kampagne, spaeter ueber die
## Karte. Ein Tipp geht weiter, "Ueberspringen" beendet alles. Die Bilder baut entwurf/prolog/film.py.

signal finished

const W := 320.0
const H := 180.0
const FADE := 0.7
const LOW := 96.0 # Hoehe des Textfelds
# secs: Die Schnitte passen zur Musik (audio/prolog_*.ogg). from und to: Blickpunkt im Bild (0 bis 1). Breite Bildschirme fahren senkrecht, hohe waagrecht.
const SCENES := [
	{"secs": 9.5, "text": "Vor zweihundert Jahren schworen die Völker einander einen Eid. Neun Feuer sollten das Land beschützen.", "from": Vector2(0.1, 0.0), "to": Vector2(0.9, 0.85)},
	{"secs": 7.5, "text": "Wer im Turm wacht, wird abgelöst. Von diesem Versprechen lebte jede Flamme.", "from": Vector2(0.3, 0.35), "to": Vector2(0.6, 1.0)},
	{"secs": 7.0, "text": "Am Rand der Welt hielt einer die Wache, treuer als alle anderen.", "from": Vector2(1.0, 0.1), "to": Vector2(0.45, 1.0), "snow": 1.0},
	{"secs": 7.0, "text": "Er schrieb Briefe. Er zählte die Winter. Niemand kam.", "from": Vector2(0.2, 1.0), "to": Vector2(0.85, 0.2), "snow": 2.2},
	{"secs": 7.5, "text": "Dann erlosch sein Feuer. Und in einer einzigen Nacht auch alle anderen.", "from": Vector2(0.0, 0.6), "to": Vector2(1.0, 0.45), "frames": 32},
	{"secs": 7.5, "text": "Aus der Dunkelheit kam die Horde. Und mit ihr einer, den sie Vharoth nennen.", "from": Vector2(0.5, 1.0), "to": Vector2(0.5, 0.0), "sparks": 0.5},
	{"secs": 7.0, "text": "Nachbarn wurden zu Feinden. Dorf um Dorf ging in Flammen auf.", "from": Vector2(0.0, 1.0), "to": Vector2(1.0, 0.75), "sparks": 1.0},
	{"secs": 9.0, "text": "Doch Hauptmann Tarin stellte sich ihnen entgegen. Er hob die Fackel auf, und mit ihr den alten Eid.", "from": Vector2(1.0, 1.0), "to": Vector2(0.0, 0.5), "sparks": 0.15},
]

var step := 0
var skip := TitleButton.new("Überspringen", 16, "grey")
var _t := 0.0
var _hold := 0.0
var _clock := 0.0
var _page := Control.new()
var _text := Label.new()
var _more := Label.new()
var _art: Texture2D


func _ready() -> void:
	layer = 6
	_page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_page.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_page.mouse_filter = Control.MOUSE_FILTER_STOP
	_page.gui_input.connect(_tapped)
	_page.draw.connect(_draw_page)
	add_child(_page)
	Hud.style(_text, 21)
	_text.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Hud.style(_more, 14)
	_more.text = "Tippen: weiter"
	_more.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	for l: Label in [_text, _more]:
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_page.add_child(l)
	skip.custom_minimum_size = Vector2(170, 44)
	skip.pressed.connect(finish)
	_page.add_child(skip)
	visible = false


## Beim allerersten Mal von selbst
static func due() -> bool:
	return not Lang.read("prolog", false) and not "--test" in OS.get_cmdline_user_args()


func play() -> void:
	Lang._store("prolog", true)
	visible = true
	_clock = 0.0
	_show(0)


func finish() -> void:
	if not visible:
		return
	visible = false
	_art = null
	Sound.hush()
	finished.emit()


func _show(i: int) -> void:
	if i >= SCENES.size():
		finish()
		return
	step = i
	_t = 0.0
	_art = load("res://art/prolog/szene_%d.png" % (i + 1))
	_text.text = tr(SCENES[i]["text"])
	Sound.voice("chronik", _text.text)
	_hold = maxf(SCENES[i]["secs"], Sound.left() + 0.5)
	_place()


func _tapped(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed and _t > 0.3:
		_show(step + 1)
		var at := 0.0
		for i in step:
			at += SCENES[i]["secs"]
		if visible:
			Sound.seek("prolog", at)


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	_clock += delta
	if _t > _hold:
		_show(step + 1)
		return
	_place()


func _place() -> void:
	var s := _page.size
	var wide := minf(s.x - 90.0, 820.0)
	_text.position = Vector2((s.x - wide) / 2.0, s.y - LOW + 14.0)
	_text.size = Vector2(wide, 58)
	_text.visible_ratio = Sound.shown()
	_more.size = Vector2(220, 20)
	_more.position = Vector2(s.x - 245.0, s.y - 24.0)
	skip.position = Vector2(s.x - skip.size.x - 24.0, 24.0)
	_page.queue_redraw()


func _draw_page() -> void:
	var s := _page.size
	_page.draw_rect(Rect2(Vector2.ZERO, s), Color("0b0914"))
	if _art == null:
		return
	var scene: Dictionary = SCENES[step]
	var room := Vector2(s.x, s.y - LOW)
	var px := maxf(room.x / W, room.y / H) # Bildpunkt auf dem Schirm, fuellt das Feld immer aus
	var view := room / px
	var part := clampf(_t / _hold, 0.0, 1.0)
	var eye: Vector2 = scene["from"].lerp(scene["to"], lerpf(part, smoothstep(0.0, 1.0, part), 0.6))
	var from := (Vector2(W, H) - view) * eye
	from = (from * px).round() / px # ganze Schirmpunkte, sonst flimmert das Raster
	var count: int = scene.get("frames", 8)
	var frame := int(_t * 8.0) % 8
	if count > 8: # laeuft einmal ab, danach wiederholt sich das Ende
		frame = int(maxf(_t - 0.5, 0.0) * 5.5)
		if frame >= count:
			frame = count - 8 + frame % 8
	var cols := _art.get_width() / int(W)
	_page.draw_texture_rect_region(_art, Rect2(Vector2.ZERO, room), Rect2(Vector2(frame % cols * W, frame / cols * H) + from, view))
	_flakes(scene.get("snow", 0.0), from, px, room, false)
	_flakes(scene.get("sparks", 0.0), from, px, room, true)
	var dim := maxf(1.0 - _t / FADE, 1.0 - (_hold - _t) / FADE)
	if dim > 0.0:
		_page.draw_rect(Rect2(Vector2.ZERO, room), Color(Color("0b0914"), clampf(dim, 0.0, 1.0)))
	_page.draw_rect(Rect2(0, room.y, s.x, 3), Color("c9973f"))


## Schnee faellt, Funken steigen. Beides liegt im Raster des Bildes.
func _flakes(much: float, from: Vector2, px: float, room: Vector2, up: bool) -> void:
	for i in int(much * 90.0):
		var a := fposmod(i * 0.6180339, 1.0)
		var b := fposmod(i * 0.7548776, 1.0)
		var near := 0.5 + fposmod(i * 0.5698402, 1.0)
		var y := fposmod(b * H + _clock * near * (-26.0 if up else 22.0), H)
		var x := fposmod(a * W + sin(_clock * near + i) * 4.0 + _clock * near * (5.0 if up else -7.0), W)
		var at := ((Vector2(x, y).floor() - from) * px).round()
		if at.x < -px or at.y < 0.0 or at.x > room.x or at.y > room.y - px:
			continue
		var tone: Color = Color("e8eeff") if not up else [Color("ffb040"), Color("ffe08a"), Color("ff7030")][i % 3]
		tone.a = (0.55 + 0.4 * fposmod(near * 7.0, 1.0)) * (y / H if up else 1.0)
		_page.draw_rect(Rect2(at, Vector2.ONE * ceilf(px * (2.0 if near > 1.42 and not up else 1.0))), tone)

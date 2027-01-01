class_name Medal
extends Button
## Knopf mit Bild und Beschriftung darunter. Jeder Befehl hat seine eigene Farbe.

const DARK := Color("171022")
const SHINE := Color("ffd873")
const PALE := Color("fff3d2")
const DIM := Color("b9b6c4")
const FACE := Vector2(56, 57) # Knopf samt Sockel
# Zeichen: Datei in icons/ui und Farbe
const SIGNS := {
	"all": ["all", "blue"], "multi": ["multi", "green"], "captain": ["crown", "amber"], "spark": ["star", "red"],
	"close": ["arrow", "grey"], "open": ["arrow", "grey"], "pause": ["pause", "grey"], "play": ["play", "grey"], "map": ["map", "green"], "again": ["again", "amber"],
	"horn": ["horn", "amber"], "fox": ["fox", "red"], "owl": ["owl", "red"], "wall": ["wall", "red"], "anvil": ["anvil", "red"], "volley": ["volley", "red"],
	"cross": ["heal", "red"], "life": ["life", "red"], "strike": ["swords", "red"], "firm": ["halt", "blue"], "patrol": ["patrol", "green"], "ward": ["guard", "amber"], "fort": ["fort", "red"], "banner": ["banner", "red"], "claw": ["claw", "red"], "paw": ["paw", "red"],
}

var symbol := "": set = _set_symbol
var caption := "": set = _set_caption
var who := "": set = _set_who # Truppe, zu der eine Faehigkeit gehoert
var split := false # Truppennamen auf zwei Zeilen
var progress := 0.0 # Fortschritt der Ausbildung
var badge := ""
var small := false # ohne Truppennamen, wenn viele Faehigkeiten nebeneinander stehen
var tiny := false # kleiner Knopf nur mit Ziffer, fuer die Gruppen
var short := false # Truppe ohne ihr Volk
var tick := false # Haken: ausgewaehlt
var bare := false: set = _set_bare # nur das Zeichen ohne Beschriftung, fuer die Handy-Ansicht
var picture: Texture2D # rundes Truppenbild statt Symbol
var _art: Texture2D # muss gehalten werden, sonst bleibt die Flaeche weiss
var hue := "" # Farbe, sonst nach dem Zeichen


func _init(what := "", label := "") -> void:
	symbol = what
	caption = label
	focus_mode = Control.FOCUS_NONE
	custom_minimum_size = Vector2(75, 78)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	pressed.connect(Sound.play.bind("klick"))


static func image(what: String) -> Texture2D:
	var file := "res://icons/ui/%s.png" % what
	return load(file) if ResourceLoader.exists(file) else null


func _set_symbol(to: String) -> void:
	symbol = to
	_art = image(SIGNS.get(to, [to])[0])
	queue_redraw()


func _set_bare(to: bool) -> void:
	if bare == to:
		return
	bare = to
	if to:
		set_meta("full", custom_minimum_size)
	custom_minimum_size = Vector2(58, 58) if to else get_meta("full")
	queue_redraw()


func _set_who(to: String) -> void:
	who = to
	queue_redraw()


func _set_caption(to: String) -> void:
	if caption == to:
		return
	caption = to
	queue_redraw()


## Zweiter Teil eines Truppennamens, also die Aufgabe.
static func trade(name: String) -> String:
	return name.get_slice("-", 1) if "-" in name else (name.substr(name.find(" ") + 1) if " " in name else name)


func _draw() -> void:
	var on := button_pressed or get_draw_mode() in [DRAW_PRESSED, DRAW_HOVER_PRESSED]
	var font := get_theme_default_font()
	var sign: Array = SIGNS.get(symbol, [symbol, "blue"])
	if tiny:
		_draw_tiny(on, font)
		return
	var slab := Slab.make(hue if hue != "" else sign[1], on, disabled)
	var rect := Rect2(Vector2((size.x - FACE.x) / 2.0, 0), FACE)
	draw_style_box(slab, rect)
	var mid := slab.face(rect).get_center()
	var tint := Color(1, 1, 1, 0.55) if disabled else Color.WHITE
	var art := Looks.art(picture if picture else _art)
	if art:
		var r := 21.5 if picture else 23.0
		draw_set_transform(mid, PI if symbol == "open" else 0.0)
		draw_texture_rect(art, Rect2(-r, -r, 2.0 * r, 2.0 * r), false, tint)
		draw_set_transform(Vector2.ZERO)
	if progress > 0.0:
		var bar := Rect2(rect.position + Vector2(7, FACE.y - 17), Vector2(FACE.x - 14, 8))
		draw_rect(bar, DARK)
		draw_rect(Rect2(bar.position + Vector2(1.5, 1.5), Vector2((bar.size.x - 3.0) * progress, 5)), Color("8fe07a"))
	if badge != "":
		_draw_badge(Vector2(rect.end.x - 5.0, 10.0), 11.0, 14, font)
	if tick:
		var c := Vector2(rect.position.x + 6.0, 11.0)
		draw_circle(c, 12.0, DARK, true, -1.0, true)
		draw_circle(c, 10.0, Color("58c04a"), true, -1.0, true)
		draw_polyline(PackedVector2Array([c + Vector2(-5, 0), c + Vector2(-1, 4), c + Vector2(5, -4)]), Color.WHITE, 3.0, true)
	if bare:
		return
	var text := tr(caption)
	var top := tr(who)
	if small:
		top = ""
	elif short:
		text = trade(text)
	elif who != "":
		top = trade(top)
	elif split and ("-" in text or " " in text):
		top = text.substr(0, text.length() - trade(text).length())
		text = trade(text)
	var at := Vector2(-10, size.y - 4.0)
	if top != "":
		_write(font, at - Vector2(0, 14), top, 14, SHINE)
	_write(font, at, text, 11 if small else 15, DIM if disabled else PALE)


func _write(font: Font, at: Vector2, text: String, px: int, color: Color) -> void:
	while px > 10 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > size.x + 4.0:
		px -= 1 # lange Namen kleiner statt abgeschnitten
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, size.x + 20, px, 6, DARK)
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, size.x + 20, px, color)


func _draw_badge(at: Vector2, r: float, px: int, font: Font) -> void:
	draw_circle(at, r, DARK, true, -1.0, true)
	draw_circle(at, r - 1.5, PALE, true, -1.0, true)
	draw_string(font, at + Vector2(-r, px * 0.34), badge, HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, px, DARK)


## Gruppenknopf: blau mit Zahl der Trupps, leer grau.
func _draw_tiny(on: bool, font: Font) -> void:
	var full := badge != ""
	var slab := Slab.make("blue" if full else "grey", on)
	slab.depth = 4.0
	slab.radius = 8.0
	var rect := Rect2((size - Vector2(35, 38)) / 2.0, Vector2(35, 38))
	draw_style_box(slab, rect)
	var at := slab.face(rect).get_center() + Vector2(-20, 6.5)
	draw_string_outline(font, at, symbol, HORIZONTAL_ALIGNMENT_CENTER, 40, 20, 5, DARK)
	draw_string(font, at, symbol, HORIZONTAL_ALIGNMENT_CENTER, 40, 20, PALE if full else DIM)
	if full:
		_draw_badge(rect.position + Vector2(rect.size.x - 2.0, 4.0), 8.5, 12, font)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		queue_redraw()

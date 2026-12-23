class_name Medal
extends Button
## Runde Schaltflaeche wie ein gefasster Edelstein, mit selbst gezeichnetem Symbol.

const R := 27.0
const DARK := Color("161c2c")
const RED := Color("203f6b")
const LIT := Color("3a78b8")
const BRONZE := Color("c8964a")
const SHINE := Color("f0cf86")
const PALE := Color("f6e7c1")

var symbol := ""
var caption := "": set = _set_caption
var who := "": set = _set_who # Truppe, zu der eine Faehigkeit gehoert
var split := false # Truppennamen auf zwei Zeilen
var progress := 0.0 # Fortschritt der Ausbildung
var badge := ""
var tiny := false # kleiner Knopf nur mit Ziffer, fuer die Gruppen
var picture: Texture2D # rundes Truppenbild statt Symbol


func _init(what := "", label := "") -> void:
	symbol = what
	caption = label
	focus_mode = Control.FOCUS_NONE
	custom_minimum_size = Vector2(78, 76)
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())


func _set_who(to: String) -> void:
	who = to
	queue_redraw()


## Zweiter Teil eines Truppennamens, also die Aufgabe.
static func trade(name: String) -> String:
	return name.get_slice("-", 1) if "-" in name else (name.substr(name.find(" ") + 1) if " " in name else name)


func _set_caption(to: String) -> void:
	caption = to
	queue_redraw()


func _draw() -> void:
	var on := button_pressed or get_draw_mode() in [DRAW_PRESSED, DRAW_HOVER_PRESSED]
	var c := Vector2(size.x / 2.0, R + 3.0)
	if tiny:
		_draw_tiny(on)
		return
	var ink := PALE
	draw_circle(c + Vector2(0, 2.5), R + 1.0, Color(0, 0, 0, 0.4), true, -1.0, true)
	draw_circle(c, R, SHINE if on else BRONZE, true, -1.0, true)
	draw_circle(c, R - 3.0, DARK, true, -1.0, true)
	draw_circle(c, R - 4.5, LIT if on else RED, true, -1.0, true)
	draw_arc(c, R - 1.5, PI * 1.05, PI * 1.6, 16, PALE, 1.4, true)
	for i in 24:
		draw_circle(c + Vector2.from_angle(i * TAU / 24.0) * (R - 7.0), 0.8, BRONZE)
	draw_set_transform(c)
	if picture:
		draw_texture_rect(picture, Rect2(-R + 2.5, -R + 2.5, 2.0 * R - 5.0, 2.0 * R - 5.0), false)
	else:
		_symbol(ink)
	draw_set_transform(Vector2.ZERO)
	if disabled:
		draw_circle(c, R, Color(0.1, 0.09, 0.07, 0.62), true, -1.0, true)
	var font := get_theme_default_font()
	if badge != "":
		var b := c + Vector2(R - 6.0, -R + 8.0)
		draw_circle(b, 11.0, DARK, true, -1.0, true)
		draw_circle(b, 9.8, PALE, true, -1.0, true)
		draw_string(font, b + Vector2(-11, 4.5), badge, HORIZONTAL_ALIGNMENT_CENTER, 22, 12, DARK)
	var at := Vector2(-10, size.y - 3.0)
	# Der Sprachknopf nennt die Sprache, zu der er wechselt
	var text := ("Deutsch" if Lang.english() else "English") if symbol == "tongue" else tr(caption)
	var top := tr(who)
	if who != "":
		top = trade(top)
	elif split and ("-" in text or " " in text):
		top = text.substr(0, text.length() - trade(text).length())
		text = trade(text)
	if top != "":
		draw_string_outline(font, at - Vector2(0, 14), top, HORIZONTAL_ALIGNMENT_CENTER, size.x + 20, 12, 5, Color("20281a"))
		draw_string(font, at - Vector2(0, 14), top, HORIZONTAL_ALIGNMENT_CENTER, size.x + 20, 12, SHINE)
	if progress > 0.0:
		draw_arc(c, R - 1.5, -PI / 2.0, -PI / 2.0 + TAU * progress, 40, Color("8fe07a"), 5.0, true)
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, size.x + 20, 13, 5, Color("20281a"))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, size.x + 20, 13, Color("a59c86") if disabled else PALE)


## Gruppenknopf: gefuellt mit Zahl der Trupps, leer blass.
func _draw_tiny(on: bool) -> void:
	var mid := size / 2.0
	var full := badge != ""
	draw_circle(mid, 18.0, SHINE if on or full else Color(BRONZE, 0.55), true, -1.0, true)
	draw_circle(mid, 15.8, LIT if on else (RED if full else Color(DARK, 0.75)), true, -1.0, true)
	var font := get_theme_default_font()
	draw_string(font, mid + Vector2(-16, 6), symbol, HORIZONTAL_ALIGNMENT_CENTER, 32, 17, PALE if full else Color("a59c86"))
	if full:
		var b := mid + Vector2(13, -12)
		draw_circle(b, 8.5, DARK, true, -1.0, true)
		draw_circle(b, 7.5, PALE, true, -1.0, true)
		draw_string(font, b + Vector2(-9, 4), badge, HORIZONTAL_ALIGNMENT_CENTER, 18, 11, DARK)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		queue_redraw()


func _symbol(ink: Color) -> void:
	match symbol:
		"all":
			for x: float in [-9.0, 9.0, 0.0]:
				var y := 2.0 if x == 0.0 else -2.0
				draw_rect(Rect2(x - 5.5, y - 9.5, 11, 19), DARK)
				draw_rect(Rect2(x - 4.5, y - 8.5, 9, 17), ink)
				draw_circle(Vector2(x, y), 2.2, RED)
		"pause":
			for x: float in [-9.0, 3.0]:
				draw_rect(Rect2(x, -11, 6, 22), ink)
		"play":
			draw_colored_polygon(PackedVector2Array([Vector2(-8, -12), Vector2(13, 0), Vector2(-8, 12)]), ink)
		"fox":
			draw_colored_polygon(PackedVector2Array([Vector2(-14, -14), Vector2(-5, -7), Vector2(5, -7), Vector2(14, -14), Vector2(12, 0), Vector2(0, 14), Vector2(-12, 0)]), ink)
			for x: float in [-1.0, 1.0]:
				draw_colored_polygon(PackedVector2Array([Vector2(x * 12, 0), Vector2(x * 3, 3), Vector2(0, 14)]), Color("e08a3c"))
				draw_circle(Vector2(x * 5, -1), 1.8, DARK)
			draw_circle(Vector2(0, 12), 2.2, DARK)
		"owl":
			draw_colored_polygon(PackedVector2Array([Vector2(-12, -15), Vector2(0, -9), Vector2(12, -15), Vector2(12, 6), Vector2(0, 15), Vector2(-12, 6)]), ink)
			for x: float in [-5.0, 5.0]:
				draw_circle(Vector2(x, -2), 5.0, DARK, true, -1.0, true)
				draw_circle(Vector2(x, -2), 3.4, Color("f2b63c"), true, -1.0, true)
				draw_circle(Vector2(x, -2), 1.6, DARK)
			draw_colored_polygon(PackedVector2Array([Vector2(-2.5, 3), Vector2(2.5, 3), Vector2(0, 8)]), Color("e08a3c"))
		"multi":
			for x: float in [-7.0, 7.0]:
				draw_rect(Rect2(x - 5.5, -11, 11, 16), ink)
				draw_circle(Vector2(x, -4), 2.2, RED)
			draw_rect(Rect2(-1.6, 6, 3.2, 10), Color("8fd66a"))
			draw_rect(Rect2(-5, 9.4, 10, 3.2), Color("8fd66a"))
		"spark":
			var star := PackedVector2Array()
			for i in 10:
				star.append(Vector2.from_angle(-PI / 2.0 + i * PI / 5.0) * (15.0 if i % 2 == 0 else 6.2))
			draw_colored_polygon(star, ink)
		"wall":
			for x: float in [-10.0, 0.0, 10.0]:
				draw_colored_polygon(PackedVector2Array([Vector2(x - 4.4, -12), Vector2(x + 4.4, -12), Vector2(x + 4.4, 4), Vector2(x, 12), Vector2(x - 4.4, 4)]), ink)
		"anvil":
			draw_colored_polygon(PackedVector2Array([Vector2(-15, -8), Vector2(12, -8), Vector2(12, 0), Vector2(4, 2), Vector2(4, 7), Vector2(9, 12), Vector2(-9, 12), Vector2(-4, 7), Vector2(-4, 2), Vector2(-10, 0)]), ink)
		"volley":
			for y: float in [-8.0, 0.0, 8.0]:
				draw_line(Vector2(-13, y), Vector2(8, y), ink, 2.2)
				draw_colored_polygon(PackedVector2Array([Vector2(6, y - 4), Vector2(15, y), Vector2(6, y + 4)]), ink)
		"banner":
			draw_rect(Rect2(-10, -15, 2.6, 30), ink)
			draw_colored_polygon(PackedVector2Array([Vector2(-7, -14), Vector2(13, -14), Vector2(8, -6), Vector2(13, 2), Vector2(-7, 2)]), ink)
		"paw":
			draw_circle(Vector2(0, 5), 7.0, ink, true, -1.0, true)
			for v: Vector2 in [Vector2(-10, -2), Vector2(-4, -9), Vector2(4, -9), Vector2(10, -2)]:
				draw_circle(v, 3.4, ink, true, -1.0, true)
		"claw":
			for x: float in [-9.0, 0.0, 9.0]:
				draw_colored_polygon(PackedVector2Array([Vector2(x + 5, -14), Vector2(x + 2, 2), Vector2(x - 6, 14), Vector2(x - 1, 0)]), ink)
		"hare":
			for x: float in [-5.0, 5.0]:
				draw_colored_polygon(PackedVector2Array([Vector2(x - 3, 0), Vector2(x * 1.3 - 3, -14), Vector2(x * 1.3, -17), Vector2(x * 1.3 + 3, -14), Vector2(x + 3, 0)]), ink)
			draw_circle(Vector2(0, 5), 9.0, ink, true, -1.0, true)
			for x: float in [-3.6, 3.6]:
				draw_circle(Vector2(x, 3), 1.7, DARK)
			draw_circle(Vector2(0, 8), 1.6, LIT)
		"wolf":
			draw_colored_polygon(PackedVector2Array([Vector2(-13, -15), Vector2(-4, -8), Vector2(4, -8), Vector2(13, -15), Vector2(12, 1), Vector2(4, 9), Vector2(0, 15), Vector2(-4, 9), Vector2(-12, 1)]), ink)
			draw_line(Vector2(-8, -2), Vector2(-3, 1), DARK, 2.4)
			draw_line(Vector2(8, -2), Vector2(3, 1), DARK, 2.4)
			draw_circle(Vector2(0, 12), 2.0, DARK)
		"cat":
			draw_colored_polygon(PackedVector2Array([Vector2(-11, -14), Vector2(-4, -7), Vector2(4, -7), Vector2(11, -14), Vector2(12, 3), Vector2(6, 11), Vector2(-6, 11), Vector2(-12, 3)]), ink)
			for x: float in [-1.0, 1.0]:
				draw_circle(Vector2(x * 5, 0), 2.2, DARK)
				for y: float in [5.0, 8.0]:
					draw_line(Vector2(x * 6, y), Vector2(x * 16, y - 1), SHINE, 1.2)
			draw_circle(Vector2(0, 5), 1.6, LIT)
		"hold":
			var lid := PackedVector2Array()
			for i in 13:
				lid.append(Vector2(-13.0 + i * 26.0 / 12.0, -8.0 * sin(i * PI / 12.0)))
			for i in range(11, 0, -1):
				lid.append(Vector2(-13.0 + i * 26.0 / 12.0, 8.0 * sin(i * PI / 12.0)))
			draw_colored_polygon(lid, ink)
			draw_circle(Vector2.ZERO, 5.6, DARK, true, -1.0, true)
			draw_circle(Vector2(1.6, -1.8), 1.7, ink)
		"captain":
			# Helm mit Zackenreif
			draw_colored_polygon(PackedVector2Array([Vector2(-10, -5), Vector2(-11, -15), Vector2(-5, -9), Vector2(0, -16), Vector2(5, -9), Vector2(11, -15), Vector2(10, -5)]), SHINE)
			draw_colored_polygon(PackedVector2Array([Vector2(-9, -4), Vector2(9, -4), Vector2(9, 7), Vector2(4, 13), Vector2(-4, 13), Vector2(-9, 7)]), ink)
			draw_line(Vector2(-7, 2), Vector2(7, 2), DARK, 2.6)
			draw_line(Vector2(0, 2), Vector2(0, 12), DARK, 2.0)
		"sun":
			draw_circle(Vector2.ZERO, 6.0, ink, true, -1.0, true)
			for i in 8:
				var d := Vector2.from_angle(i * TAU / 8.0)
				draw_line(d * 9.0, d * 14.0, ink, 2.6, true)
		"again":
			draw_arc(Vector2.ZERO, 9.5, -PI * 0.3, PI * 1.35, 24, ink, 3.2, true)
			var tip := Vector2.from_angle(-PI * 0.3) * 9.5
			draw_colored_polygon(PackedVector2Array([tip + Vector2(-7.5, -1), tip + Vector2(3.5, -6.5), tip + Vector2(3, 5.5)]), ink)
		"guard":
			draw_line(Vector2(11, -14), Vector2(11, 14), ink, 2.0, true)
			draw_colored_polygon(PackedVector2Array([Vector2(8.5, -11), Vector2(11, -17), Vector2(13.5, -11)]), SHINE)
			draw_colored_polygon(PackedVector2Array([Vector2(-12, -11), Vector2(7, -11), Vector2(7, 2), Vector2(-2.5, 14), Vector2(-12, 2)]), SHINE)
			draw_colored_polygon(PackedVector2Array([Vector2(-10, -9), Vector2(5, -9), Vector2(5, 1), Vector2(-2.5, 10.5), Vector2(-10, 1)]), LIT)
			draw_colored_polygon(PackedVector2Array([Vector2(-2.5, -7), Vector2(1, -1), Vector2(-2.5, 6), Vector2(-6, -1)]), ink)
		"archer":
			draw_arc(Vector2(-6, 0), 14.0, -PI * 0.4, PI * 0.4, 20, SHINE, 3.0, true)
			var a := Vector2(-6, 0) + Vector2.from_angle(-PI * 0.4) * 14.0
			draw_polyline(PackedVector2Array([a, Vector2(-8, 0), Vector2(a.x, -a.y)]), ink, 1.2, true)
			draw_line(Vector2(-10, 0), Vector2(12, 0), ink, 2.0, true)
			draw_colored_polygon(PackedVector2Array([Vector2(10, -4), Vector2(16, 0), Vector2(10, 4)]), ink)
		"fort":
			for i in 4:
				var x := -10.5 + i * 7.0
				draw_colored_polygon(PackedVector2Array([Vector2(x - 3, 11), Vector2(x - 3, -7), Vector2(x, -13), Vector2(x + 3, -7), Vector2(x + 3, 11)]), ink)
			draw_line(Vector2(-14, 4), Vector2(14, 4), BRONZE, 3.0)
			draw_line(Vector2(-14, -3), Vector2(14, -3), BRONZE, 3.0)
		"wagon":
			draw_colored_polygon(PackedVector2Array([Vector2(-13, 3), Vector2(-13, -6), Vector2(-9, -11), Vector2(9, -11), Vector2(13, -6), Vector2(13, 3)]), ink)
			for x: float in [-7.0, 7.0]:
				draw_circle(Vector2(x, 6), 5.4, SHINE, true, -1.0, true)
				draw_circle(Vector2(x, 6), 2.6, DARK, true, -1.0, true)
		"horn":
			# Gebogenes Horn, vom Mundstueck links zum Trichter rechts breiter werdend
			var curve := PackedVector2Array()
			for i in 15:
				curve.append(Vector2(-1, -5) + Vector2.from_angle(PI * (0.98 - i * 0.9 / 14.0)) * (12.0 + i * 0.32))
			for i in range(14, -1, -1):
				curve.append(Vector2(-1, -5) + Vector2.from_angle(PI * (0.98 - i * 0.9 / 14.0)) * (9.5 - i * 0.28))
			draw_colored_polygon(curve, ink)
			draw_line(Vector2(3, -5), Vector2(19, -5), SHINE, 3.4, true)
			draw_line(Vector2(-16, -7), Vector2(-9, -7), SHINE, 3.0, true)
			for x: float in [5.0, 11.0, 17.0]:
				draw_line(Vector2(x, -9), Vector2(11 + (x - 11) * 1.4, -14), ink, 1.8, true)
		"flame":
			draw_colored_polygon(PackedVector2Array([Vector2(0, -15), Vector2(5, -6), Vector2(9, -8), Vector2(10, 4), Vector2(5, 12), Vector2(-5, 12), Vector2(-10, 4), Vector2(-7, -5), Vector2(-3, -3)]), SHINE)
			draw_colored_polygon(PackedVector2Array([Vector2(1, -3), Vector2(5, 5), Vector2(2, 11), Vector2(-3, 11), Vector2(-5, 5)]), LIT)
		"tree":
			draw_rect(Rect2(-2, 6, 4, 8), SHINE)
			draw_colored_polygon(PackedVector2Array([Vector2(0, -15), Vector2(7, -4), Vector2(-7, -4)]), ink)
			draw_colored_polygon(PackedVector2Array([Vector2(0, -8), Vector2(11, 8), Vector2(-11, 8)]), ink)
		"thorn":
			draw_line(Vector2(-13, 9), Vector2(13, -9), ink, 2.6, true)
			draw_line(Vector2(-13, -9), Vector2(13, 9), ink, 2.6, true)
			for p: Vector2 in [Vector2(-8, 5.5), Vector2(8, -5.5), Vector2(-8, -5.5), Vector2(8, 5.5)]:
				draw_line(p, p + Vector2(0, -8), SHINE, 2.2, true)
		"cross":
			draw_rect(Rect2(-9, -3, 18, 17), SHINE)
			draw_rect(Rect2(-7.5, -1.5, 15, 14), ink)
			draw_arc(Vector2(0, -3), 6.0, PI, TAU, 12, SHINE, 2.4, true)
			draw_colored_polygon(PackedVector2Array([Vector2(0, 11), Vector2(-5, 5), Vector2(-3, 1.5), Vector2(0, 3.5), Vector2(3, 1.5), Vector2(5, 5)]), LIT)
		"hill":
			draw_colored_polygon(PackedVector2Array([Vector2(-15, 11), Vector2(-3, -9), Vector2(3, -1), Vector2(6, -5), Vector2(15, 11)]), ink)
			draw_line(Vector2(-3, -9), Vector2(-3, -17), SHINE, 1.8)
			draw_colored_polygon(PackedVector2Array([Vector2(-3, -17), Vector2(6, -14.5), Vector2(-3, -12)]), SHINE)
		"map":
			draw_colored_polygon(PackedVector2Array([Vector2(-13, -8), Vector2(-4, -11), Vector2(4, -8), Vector2(13, -11), Vector2(13, 8), Vector2(4, 11), Vector2(-4, 8), Vector2(-13, 11)]), ink)
			draw_polyline(PackedVector2Array([Vector2(-9, 5), Vector2(-3, -2), Vector2(3, 3), Vector2(7, -4)]), LIT, 2.2, true)
			draw_circle(Vector2(8, -5), 2.8, LIT, true, -1.0, true)
		"tongue":
			var font := get_theme_default_font()
			draw_string(font, Vector2(-20, 7), "DE" if Lang.english() else "EN", HORIZONTAL_ALIGNMENT_CENTER, 40, 19, ink)
		"close":
			draw_polyline(PackedVector2Array([Vector2(-5, -9), Vector2(5, 0), Vector2(-5, 9)]), ink, 3.6, true)
		"open":
			for y: float in [-7.0, 0.0, 7.0]:
				draw_line(Vector2(-9, y), Vector2(9, y), ink, 3.2, true)


## Dunkle Tafel mit Bronzerand fuer Texte.
static func plate(alpha := 0.72) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(DARK, alpha)
	s.border_color = BRONZE
	s.set_border_width_all(2)
	s.set_corner_radius_all(6)
	s.content_margin_left = 10
	s.content_margin_right = 10
	s.content_margin_top = 6
	s.content_margin_bottom = 6
	return s

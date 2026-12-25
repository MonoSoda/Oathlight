class_name Slab
extends StyleBox
## Runenstein mit Goldrand wie auf der Startseite. Gilt fuer alle runden Knoepfe und Tafeln im Spiel.

const INK := Color("171022")
const STONE := Color("23142f")
# Flaeche, Sockel, Innenrand
const HUES := {
	"blue": [Color("5b8ee8"), Color("1f3f96"), Color("a9d2ff")],
	"green": [Color("4fb07c"), Color("1d5c41"), Color("a4f2c4")],
	"violet": [Color("a067d6"), Color("4c2284"), Color("dcb4ff")],
	"amber": [Color("eaa844"), Color("96580f"), Color("ffe09a")],
	"red": [Color("e8594c"), Color("8c1a24"), Color("ffb0a0")],
	"grey": [Color("7f86a4"), Color("363b55"), Color("d4dcf4")],
	"panel": [Color("35284f"), Color("1a1230"), Color("d9a531")],
}

var hue := "blue"
var down := false # gedrueckt oder eingeschaltet
var off := false # gesperrt
var alpha := 1.0
var depth := 4.0
var radius := 12.0
static var _spots := {}


static func make(what: String, pressed := false, locked := false) -> Slab:
	var s := Slab.new()
	s.hue = what
	s.down = pressed
	s.off = locked
	return s


## Tafel fuer Texte
static func panel(see := 1.0) -> Slab:
	var s := make("panel")
	s.alpha = see
	s.depth = 3.0
	for side in [SIDE_LEFT, SIDE_RIGHT]:
		s.set_content_margin(side, 14)
	s.set_content_margin(SIDE_TOP, 9)
	s.set_content_margin(SIDE_BOTTOM, 12)
	return s


## Sichtbare Flaeche ohne Rand und Sockel
func face(rect: Rect2) -> Rect2:
	var sink := depth - 2.0 if down else 0.0
	return Rect2(rect.position + Vector2(2, 2 + sink), rect.size - Vector2(4, 4 + depth))


func _draw(to: RID, rect: Rect2) -> void:
	var tone: Array = HUES["grey"] if off else HUES[hue]
	if Looks.now != Looks.PLAIN:
		SlabLook.draw(self, to, rect, tone)
		return
	var top := face(rect).grow(2.0)
	var cut := minf(radius, minf(top.size.x, top.size.y) * 0.3) * 0.72
	var board := hue == "panel"
	# Schatten, dunkle Kante, Goldrand, Fuge, Stein
	_plate(to, Rect2(top.position + Vector2(0, depth - (3.0 if down else 0.0)), top.size), cut, Color(INK, 0.6), Color(INK, 0.6))
	_plate(to, top, cut, INK, INK)
	var bright := Color("fff0b4") if down else Color("ffdd8c")
	var deep := Color("e9a93c") if down else Color("9a5f1c")
	if off:
		bright = Color("a59a8c")
		deep = Color("5f5660")
	_plate(to, top.grow(-1.4), cut - 0.6, bright, deep)
	_plate(to, top.grow(-3.4), cut - 1.4, Color("2a1420"), Color("2a1420"))
	var high: Color = tone[0]
	var low: Color = tone[1]
	if off:
		high = high.darkened(0.45)
		low = low.darkened(0.25)
	elif down:
		high = high.lightened(0.3)
		low = low.lightened(0.2)
	var stone := top.grow(-4.2)
	_plate(to, stone, cut - 1.7, high, low)
	if not board:
		# Schliff: oben faellt Licht auf die Kante, die Mitte ist dunkler Stein
		_plate(to, stone.grow(-3.2), cut - 3.0, high.lerp(STONE, 0.42), low.lerp(STONE, 0.5))
		for f: Vector2 in _flecks(stone.size):
			var p := stone.position + f
			RenderingServer.canvas_item_add_rect(to, Rect2(p, Vector2(1.4, 1.4)), Color(1.0, 0.92, 0.75, 0.16 if off else 0.4))
	else:
		_line(to, stone.grow(-2.2), cut - 2.6, Color(tone[2], 0.55))


## Achteckige Flaeche mit Verlauf von oben nach unten
func _plate(to: RID, rect: Rect2, cut: float, high: Color, low: Color) -> void:
	var pts := _shape(rect, cut)
	var tint := PackedColorArray()
	for p in pts:
		var c := high.lerp(low, clampf((p.y - rect.position.y) / maxf(rect.size.y, 1.0), 0.0, 1.0))
		c.a *= alpha
		tint.append(c)
	RenderingServer.canvas_item_add_polygon(to, pts, tint)


func _line(to: RID, rect: Rect2, cut: float, color: Color) -> void:
	var pts := _shape(rect, cut)
	pts.append(pts[0])
	RenderingServer.canvas_item_add_polyline(to, pts, PackedColorArray([color]), 1.0, true)


static func _shape(r: Rect2, cut: float) -> PackedVector2Array:
	var c := maxf(cut, 1.0)
	var a := r.position
	var b := r.end
	return PackedVector2Array([Vector2(a.x + c, a.y), Vector2(b.x - c, a.y), Vector2(b.x, a.y + c), Vector2(b.x, b.y - c),
		Vector2(b.x - c, b.y), Vector2(a.x + c, b.y), Vector2(a.x, b.y - c), Vector2(a.x, a.y + c)])


## Funken im Stein, fuer jede Groesse immer an denselben Stellen
static func _flecks(size: Vector2) -> PackedVector2Array:
	var key := size.round()
	if key not in _spots:
		var rng := RandomNumberGenerator.new()
		rng.seed = int(key.x * 131.0 + key.y)
		var out := PackedVector2Array()
		for i in clampi(int(size.x * size.y / 260.0), 3, 40):
			out.append(Vector2(rng.randf_range(5, size.x - 6), rng.randf_range(5, size.y - 6)))
		_spots[key] = out
	return _spots[key]

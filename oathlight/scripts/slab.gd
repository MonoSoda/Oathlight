class_name Slab
extends StyleBox
## Dicker, matter Knopf mit Sockel. Gilt fuer alle Knoepfe und Tafeln im Spiel.

const INK := Color("171022")
# Flaeche, Sockel, Innenrand
const HUES := {
	"blue": [Color("5b8ee8"), Color("1f3f96"), Color("a9d2ff")],
	"green": [Color("4fb07c"), Color("1d5c41"), Color("a4f2c4")],
	"violet": [Color("a067d6"), Color("4c2284"), Color("dcb4ff")],
	"amber": [Color("eaa844"), Color("96580f"), Color("ffe09a")],
	"red": [Color("e8594c"), Color("8c1a24"), Color("ffb0a0")],
	"grey": [Color("7f86a4"), Color("363b55"), Color("d4dcf4")],
	"panel": [Color("39457e"), Color("1b2248"), Color("a9b6f0")],
}

var hue := "blue"
var down := false # gedrueckt oder eingeschaltet
var off := false # gesperrt
var alpha := 1.0
var depth := 5.0
var radius := 12.0
static var _flat := {}
static var _bands := {}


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
	var top := face(rect)
	var a: Color = tone[0]
	if off:
		a = a.darkened(0.25)
	elif down:
		a = a.lightened(0.22)
	_box(INK, radius + 2.0).draw(to, rect if not down else rect.grow_side(SIDE_TOP, 2.0 - depth))
	var base := rect.grow(-2.0)
	base = base.grow_side(SIDE_TOP, base.position.y - top.position.y)
	_box(tone[1], radius).draw(to, base)
	_box(a, radius).draw(to, top)
	if hue != "panel":
		for band: Array in _pattern(top.size, radius):
			var pts := PackedVector2Array()
			for p: Vector2 in band[0]:
				pts.append(p + top.position)
			RenderingServer.canvas_item_add_polygon(to, pts, PackedColorArray([Color(tone[1], 0.35) if band[1] else Color(1, 1, 1, 0.08)]))
	var rim := _box(Color.TRANSPARENT, radius - 1.5, Color("ffe9a8") if down else Color(tone[2], 0.4 if off else 0.9))
	rim.draw(to, top.grow(-1.8))


func _box(color: Color, r: float, line := Color.TRANSPARENT) -> StyleBoxFlat:
	color.a *= alpha
	var key := [color, r, line]
	if key not in _flat:
		var s := StyleBoxFlat.new()
		s.bg_color = color
		s.draw_center = color.a > 0.0
		s.set_corner_radius_all(int(maxf(r, 2.0)))
		s.corner_detail = 8
		if line.a > 0.0:
			s.border_color = line
			s.set_border_width_all(2)
		_flat[key] = s
	return _flat[key]


## Schraege Streifen und dunklere untere Haelfte, auf die runde Form zugeschnitten
static func _pattern(size: Vector2, r: float) -> Array:
	var key := [size.round(), r]
	if key in _bands:
		return _bands[key]
	var shape := PackedVector2Array()
	r = minf(r, minf(size.x, size.y) / 2.0)
	for c: Array in [[Vector2(size.x - r, r), -PI / 2.0], [size - Vector2(r, r), 0.0], [Vector2(r, size.y - r), PI / 2.0], [Vector2(r, r), PI]]:
		for i in 7:
			shape.append(c[0] + Vector2.from_angle(c[1] + i * PI / 12.0) * r)
	var out: Array = []
	var h := size.y
	var x := -h
	while x < size.x:
		for part: PackedVector2Array in Geometry2D.intersect_polygons(shape, PackedVector2Array([Vector2(x, h), Vector2(x + h, 0), Vector2(x + h + 5.0, 0), Vector2(x + 5.0, h)])):
			out.append([part, false])
		x += 12.0
	for part: PackedVector2Array in Geometry2D.intersect_polygons(shape, PackedVector2Array([Vector2(0, h * 0.55), Vector2(size.x, h * 0.55), size, Vector2(0, h)])):
		out.append([part, true])
	_bands[key] = out
	return out

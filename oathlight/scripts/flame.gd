class_name Flame
extends MeshInstance3D
## Ein Feuer aus gemalten Zungen, dazu Schein und Funken (Hoch) und Rauch (Ultra). Ein einziger Zeichenaufruf,
## auch wenn viele Stellen zugleich brennen. Bewegung und Grafikstufe erledigt flame.gdshader.

const TINTS := {
	"camp": [Color("ffe68c"), Color("ff941c"), Color("d92e0a")],
	"oath": [Color("fff0a6"), Color("ffae24"), Color("ee5a10")],
	"cold": [Color("f2e6ff"), Color("a978ff"), Color("5a24d6")]}

const GRIP := Vector3(-0.4, 1.1, 0.31) # Tarins Schwert, wie in k_troops.gd
const EDGE := Vector3(-0.3015, 0.9045, 0.3015)
const HILT := Vector3(-1.436, 2.982, 0.531) # Klinge von Vharoths Glefe
const POINT := Vector3(-0.2016, 0.9776, 0.0605)

static var _looks := {}
static var _blades := {}

var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()
var _uv := PackedVector2Array()
var _uv2 := PackedVector2Array()
var _box := AABB()
var _luck := RandomNumberGenerator.new()


## Fertiges Feuer an einer Stelle: Breite und Hoehe in Metern
static func fire(at: Vector3, wide: float, tall: float, tint := "camp", rich := true) -> Flame:
	var f := Flame.new()
	f.place(at, wide, tall, rich)
	return f.done(tint)


## Eine Feuerstelle dazu. rich: mit Schein, Funken und Rauch
func place(at: Vector3, wide: float, tall: float, rich := true) -> void:
	_luck.seed = hash(at) + _v.size()
	if rich:
		_card(at + Vector3(0, tall * 0.42, 0), Vector2(wide, tall) * 2.4, 0.25, 0.5)
	# Hinten breite Zungen, vorn die helle in der Mitte. Auf kleinen Stufen reichen drei
	_card(at + Vector3(-wide * 0.24, 0, -wide * 0.10), Vector2(wide * 0.72, tall * 0.68), 0.0, 0.0)
	_card(at + Vector3(wide * 0.25, 0, -wide * 0.06), Vector2(wide * 0.66, tall * 0.60), 0.0, 0.0)
	if rich:
		_card(at + Vector3(wide * 0.05, tall * 0.10, -wide * 0.2), Vector2(wide * 0.8, tall * 0.98), 0.0, 1.0)
	_card(at, Vector2(wide * 1.06, tall), 0.0, 0.0)
	if rich:
		_card(at + Vector3(-wide * 0.13, 0, wide * 0.2), Vector2(wide * 0.5, tall * 0.44), 0.0, 0.5)
		_card(at + Vector3(wide * 0.17, 0, wide * 0.22), Vector2(wide * 0.42, tall * 0.36), 0.0, 0.5)
		for i in 12:
			_card(at + Vector3(_luck.randf_range(-0.3, 0.3) * wide, tall * 0.35, _luck.randf_range(-0.2, 0.2) * wide), Vector2(0.09 * sqrt(wide), tall * 1.5), 0.5, 0.5 if i < 5 else 1.0)
		for i in 3:
			_card(at + Vector3(0, tall * 0.75, 0), Vector2(wide * 1.1, tall * 1.5), 0.75, 1.0)


func done(tint := "camp") -> Flame:
	mesh = _build(look(tint))
	custom_aabb = _box
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return self


func _card(at: Vector3, room: Vector2, kind: float, from: float, way := Vector3.UP) -> void:
	var color := Color(_luck.randf(), kind, from)
	for k: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
		_v.append(at)
		_n.append(way)
		_c.append(color)
		_uv.append(k)
		_uv2.append(room)
	var reach := maxf(room.x, room.y)
	var one := AABB(at - Vector3(reach, reach * 0.6, reach), Vector3(reach * 2.0, reach * 2.0, reach * 2.0))
	_box = one if _v.size() == 6 else _box.merge(one)


func _build(mat: Material) -> ArrayMesh:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = _v
	arr[Mesh.ARRAY_NORMAL] = _n
	arr[Mesh.ARRAY_COLOR] = _c
	arr[Mesh.ARRAY_TEX_UV] = _uv
	arr[Mesh.ARRAY_TEX_UV2] = _uv2
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	out.surface_set_material(0, mat)
	return out


## Gemeinsames Material je Farbe und Traeger. Alle Feuer einer Farbe werden zusammen gezeichnet.
## tall: Traeger mit der Schulter in dieser Hoehe, sonst Tarin
static func look(tint: String, bearer := 0, tall := 0.0) -> ShaderMaterial:
	var key := "%s%s%d" % [tint, "_hoch" if tall > 0.0 else "", bearer]
	if key not in _looks:
		var m := ShaderMaterial.new()
		m.shader = load("res://scripts/flame.gdshader")
		for i in 3:
			var c: Color = TINTS[tint][i]
			m.set_shader_parameter(["core", "mid", "rim"][i], Vector3(c.r, c.g, c.b))
		m.set_shader_parameter("bearer", bearer)
		if tall > 0.0:
			m.set_shader_parameter("joint", Vector2(tall, tall))
		m.render_priority = 1 # nach Gras und Laub, sonst scheinen sie durch die Flamme
		_looks[key] = m
	return _looks[key]


## Feuer an der Waffe eines Hueters: Tarins Schwert oder Vharoths Glefe. Es steckt in einer Schar mit einer Figur, damit es dieselbe Haltung bekommt wie er.
## wild: waehrend der Eidflamme schlaegt es hoch.
static func blade(wild := false, glaive := false) -> ArrayMesh:
	var key := Vector2i(int(wild), int(glaive))
	if key not in _blades:
		var f := Flame.new()
		f._luck.seed = 5
		var grip := HILT if glaive else GRIP
		var edge := POINT * 1.35 if glaive else EDGE
		var more := 1.55 if wild else (1.35 if glaive else 1.0)
		f._card(grip + edge * 0.75, Vector2.ONE * 1.9 * more, 0.25, 0.5)
		# Eine lange Flamme huellt die Klinge ein, kleinere zuengeln daran nach oben
		f._card(grip + edge * 0.12, Vector2(0.50, 1.62 if not glaive else 1.45) * Vector2(more, lerpf(1.0, more, 0.6)), 0.0, 0.0, edge)
		for i in 7:
			var t := 0.25 + i * 0.145
			var way := (edge + Vector3(0.35 * sin(i * 2.4), 0.55, 0.35 * cos(i * 2.4))).normalized()
			f._card(grip + edge * t, Vector2(0.34, 0.58 + 0.12 * (i % 3)) * more, 0.0, 0.0 if i % 3 == 1 else 0.5, way)
		for i in 9:
			f._card(grip + edge * (0.3 + 0.1 * i), Vector2(0.055, 0.9 * more), 0.5, 0.5 if i % 3 == 0 else 1.0)
		_blades[key] = f._build(null)
		f.free()
	return _blades[key]


## Spielzeit, damit Feuer in der Pause stillsteht. Die Titel- und Weltkartenfeuer laufen mit der echten Zeit.
static func tell_time(clock: float) -> void:
	for key: String in _looks:
		if not key.ends_with("2") and not key.ends_with("3"):
			_looks[key].set_shader_parameter("clock", clock)


static func _near() -> ShaderMaterial:
	if "nah0" not in _looks:
		_looks["nah0"] = look("camp").duplicate()
		_looks["nah0"].set_shader_parameter("ahead", 0.7)
	return _looks["nah0"]


## Viele kleine Flammen als eine Schar, fuer brennende Trupps und Brandpfeile
static func crowd(many: int, wide := 1.0, tall := 1.5) -> MultiMeshInstance3D:
	var f := Flame.new()
	f.place(Vector3.ZERO, wide, tall, false)
	var node := MultiMeshInstance3D.new()
	node.multimesh = MultiMesh.new()
	node.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	node.multimesh.use_colors = true # sonst rechnet der Kompatibilitaetsmodus mit Schwarz
	node.multimesh.use_custom_data = true # der Shader fragt danach
	node.multimesh.mesh = f._build(_near())
	node.multimesh.instance_count = many
	for i in many:
		node.multimesh.set_instance_color(i, Color.WHITE)
	node.custom_aabb = AABB(Vector3(-14, -6, -14), Vector3(28, 14, 28))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f.free()
	return node

class_name Squad
extends Node3D
## Ein Trupp. Befehle, Wege und Kampfwerte gelten fuer den ganzen Trupp,
## die Soldaten folgen nur ihrem Platz in der Formation.

const GAP := 1.25
const FLOATS := 20 # 12 Lage, 4 Farbe, 4 Schrittdaten
const ROME := 0
const GAUL := 1
const KINDS := {
	"legion": {"name": "Legionäre", "side": ROME, "men": 24, "cols": 8, "hp": 12.0, "atk": 0.62, "speed": 4.2, "range": 0.0, "shot": 0.0},
	"archer": {"name": "Bogenschützen", "side": ROME, "men": 16, "cols": 8, "hp": 6.0, "atk": 0.2, "speed": 4.6, "range": 24.0, "shot": 0.42},
	"centurion": {"name": "Centurio", "side": ROME, "men": 1, "cols": 1, "hp": 150.0, "atk": 7.0, "speed": 5.0, "range": 0.0, "shot": 0.0},
	"wagon": {"name": "Kornwagen", "side": ROME, "men": 1, "cols": 1, "hp": 400.0, "atk": 0.0, "speed": 3.0, "range": 0.0, "shot": 0.0},
	"chief": {"name": "Häuptling", "side": GAUL, "men": 1, "cols": 1, "hp": 300.0, "atk": 11.0, "speed": 4.4, "range": 0.0, "shot": 0.0},
	"hunter": {"name": "Gallische Jäger", "side": GAUL, "men": 14, "cols": 7, "hp": 6.0, "atk": 0.2, "speed": 4.6, "range": 22.0, "shot": 0.36},
	"gaul": {"name": "Gallische Krieger", "side": GAUL, "men": 24, "cols": 8, "hp": 10.0, "atk": 0.55, "speed": 4.6, "range": 0.0, "shot": 0.0},
}

static var _meshes := {}
static var _banners := {}
static var _disc: Mesh
static var _covers := {} # Einfaerbungen im Wald

var terrain: Terrain
var kind := ""
var stats := {}
var side := ROME
var pos := Vector2.ZERO
var yaw := 0.0
var path := PackedVector2Array()
var selected := false: set = _set_selected
var roaming := false
var pace := 1.0

# Kampfzustand, wird von Battle gepflegt
var men := 0
var hp := 0.0
var foe: Squad
var home := Vector2.ZERO
var drag := 1.0 # Bremse durch Hindernisse
var burn_t := 0.0
var burn := 0.0
var trait_name := "" # Besonderheit eines Haeuptlings
var wave := false # gehoert zu einem gallischen Angriff
var marching := false
var chasing := false
var hold := false
var hidden := false
var seen := true
var dead := false
var fighting := false
var combat_t := 0.0
var flee_t := 0.0
var ambush_t := 0.0
var shaken_t := 0.0 # ueberrumpelt: teilt kaum aus
var hidden_t := 0.0
var volley_t := 0.0
var repath_t := 0.0

var _cols := 8
var _full := 0 # Sollstaerke
var _speed := 4.2
var _men := PackedVector2Array()
var _yaws := PackedFloat32Array()
var _walk := PackedFloat32Array()
var _phase := PackedFloat32Array()
var _buf := PackedFloat32Array()
var _disc_buf := PackedFloat32Array()
var _mm := MultiMesh.new()
var _discs := MultiMesh.new()
var _disc_node := MultiMeshInstance3D.new()
var _banner := MeshInstance3D.new()
var _settled := false
var _swing := 0.0
var _crouch := 0.0
var _body := MultiMeshInstance3D.new()


func setup(t: Terrain, type: String, at: Vector2, facing: float) -> void:
	terrain = t
	kind = type
	stats = KINDS[type]
	side = stats["side"]
	men = stats["men"]
	hp = men * stats["hp"]
	_full = men
	_cols = stats["cols"]
	_speed = stats["speed"]
	pos = at
	home = at
	yaw = facing
	if _meshes.is_empty():
		_make_meshes()
	for i in men:
		_men.append(_slot(i))
		_yaws.append(yaw)
		_walk.append(0.0)
		_phase.append(randf() * 0.9 + (i % 2) * 0.3)
	_buf.resize(men * FLOATS)
	_disc_buf.resize(men * 12)
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	# Farbe ausdruecklich auf Weiss: sonst multipliziert der Kompatibilitaets-Renderer Zufallswerte
	_mm.use_colors = true
	_mm.use_custom_data = true
	_mm.mesh = _meshes[type]
	_mm.instance_count = men
	_discs.transform_format = MultiMesh.TRANSFORM_3D
	_discs.mesh = _disc
	_discs.instance_count = men
	_body.multimesh = _mm
	_body.custom_aabb = AABB(Vector3(-14, -6, -14), Vector3(28, 14, 28))
	add_child(_body)
	_disc_node.multimesh = _discs
	_disc_node.custom_aabb = _body.custom_aabb
	_disc_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_disc_node.visible = false
	add_child(_disc_node)
	_banner.mesh = _banners[side]
	_banner.visible = type != "wagon"
	add_child(_banner)
	_place(0.0)


## Marschbefehl des Spielers.
func order(target: Vector2) -> bool:
	path = terrain.find_path(pos, target)
	_settled = false
	foe = null
	chasing = false
	marching = not path.is_empty()
	if marching:
		home = path[-1]
		if combat_t > 0.0:
			flee_t = 3.0
	return marching


## Marsch ohne Rueckzugsverhalten, fuer die Gallier.
func go(target: Vector2) -> void:
	home = target
	path = terrain.find_path(pos, target)
	_settled = false


## Im Wald bleiben die Baeume stehen, dafuer scheint der Trupp einfarbig durch.
## Rot heisst versteckt, helle Farben heissen im Wald, aber entdeckt.
func set_cover(in_wood: bool) -> void:
	var look: Material = null
	if hidden and side == ROME:
		look = _covers["hidden"]
	elif in_wood:
		look = _covers[side]
	if _body.material_overlay != look:
		_body.material_overlay = look
		_settled = false


func attack(target: Squad) -> void:
	foe = target
	marching = false
	flee_t = 0.0
	repath_t = 0.0


func face(target: Vector2, delta: float) -> void:
	yaw = rotate_toward(yaw, atan2(target.x - pos.x, target.y - pos.y), 3.0 * delta)
	_settled = false


## Zieht Schaden ab und liefert die Plaetze der Gefallenen.
func hurt(damage: float) -> PackedVector2Array:
	var fallen := PackedVector2Array()
	hp -= damage
	combat_t = 3.0
	var left := maxi(0, ceili(hp / float(stats["hp"]) - 0.0001))
	while men > left:
		var i := randi_range(0, men - 1)
		fallen.append(_men[i])
		_men.remove_at(i)
		_yaws.remove_at(i)
		_walk.remove_at(i)
		_phase.remove_at(i)
		men -= 1
	if not fallen.is_empty():
		_mm.visible_instance_count = men
		_discs.visible_instance_count = men
		_settled = false
	dead = men <= 0
	return fallen


## Heilt den Trupp. Verwundete kehren in die Reihen zurueck.
func heal(amount: float) -> void:
	if dead:
		return
	hp = minf(hp + amount, _full * float(stats["hp"]))
	var before := men
	while men < _full and men < ceili(hp / float(stats["hp"]) - 0.0001):
		_men.append(pos)
		_yaws.append(yaw)
		_walk.append(0.0)
		_phase.append(randf() * 0.9 + (men % 2) * 0.3)
		men += 1
	if men != before:
		_mm.visible_instance_count = men
		_discs.visible_instance_count = men
		_settled = false


## Staerkere Gegner in spaeten Wellen.
func toughen(factor: float) -> void:
	stats = stats.duplicate()
	stats["hp"] *= factor
	hp *= factor


func _set_selected(on: bool) -> void:
	selected = on
	_disc_node.visible = on


func _slot(i: int) -> Vector2:
	var rows := ceili(float(men) / _cols)
	var row := i / _cols
	var in_row := _cols if row < rows - 1 else men - row * _cols
	var across := (i % _cols - (in_row - 1) / 2.0) * GAP
	var back := (row - (rows - 1) / 2.0) * GAP * 1.15
	if fighting:
		# Im Nahkampf ruecken die Reihen vor und geraten etwas durcheinander
		back -= 0.7 + sin(_phase[i] * 31.0 + _swing) * 0.35
		across += cos(_phase[i] * 47.0 + _swing * 0.8) * 0.3
	var fwd := Vector2(sin(yaw), cos(yaw))
	return pos + Vector2(fwd.y, -fwd.x) * across - fwd * back


func step(delta: float) -> void:
	if not path.is_empty():
		var to := path[0] - pos
		var go := _speed * pace * drag * delta
		if terrain.in_forest(pos):
			go *= 0.65
		if terrain.height(pos.x, pos.y) < Terrain.WATER:
			go *= 0.6
		var want := atan2(to.x, to.y)
		if to.length() > 0.5:
			yaw = rotate_toward(yaw, want, 2.6 * delta)
		# In engen Kurven langsamer, damit die Reihen zusammenbleiben
		go *= clampf(1.15 - absf(angle_difference(yaw, want)) * 0.6, 0.25, 1.0)
		if to.length() <= go:
			pos = path[0]
			path.remove_at(0)
			if path.is_empty():
				marching = false
		else:
			pos += to.normalized() * go
		_settled = false
	elif roaming:
		order(Vector2(randf_range(-55, 55), randf_range(-55, 55)))
	if fighting:
		_swing += delta * 2.0
		_settled = false
	if not _settled:
		_place(delta)


func _place(delta: float) -> void:
	var ground := terrain.height(pos.x, pos.y)
	position = Vector3(pos.x, ground, pos.y)
	var busy := not path.is_empty() or fighting
	var rage := 1.0 if fighting else 0.0
	var low := 1.0 if hidden else 0.0
	_crouch = move_toward(_crouch, low, 2.5 * delta) if delta > 0.0 else low
	if _crouch != low:
		busy = true
	for i in men:
		var p := _men[i]
		var to := _slot(i) - p
		var d := to.length()
		var speed := 0.0
		if d > 0.03:
			var move := minf(d, minf(_speed * 1.7, d * 5.0 + 0.4) * delta)
			p += to / d * move
			_men[i] = p
			speed = clampf(move / maxf(delta, 0.0001) / _speed, 0.0, 1.0)
		var want := atan2(to.x, to.y) if d > 0.9 else yaw
		_yaws[i] = rotate_toward(_yaws[i], want, 6.0 * delta)
		_walk[i] = move_toward(_walk[i], speed, 5.0 * delta)
		if d > 0.03 or _walk[i] > 0.0 or absf(angle_difference(_yaws[i], yaw)) > 0.01:
			busy = true
		var h := terrain.height(p.x, p.y) - ground
		var s := sin(_yaws[i])
		var c := cos(_yaws[i])
		var o := i * FLOATS
		_buf[o] = c
		_buf[o + 2] = s
		_buf[o + 3] = p.x - pos.x
		_buf[o + 5] = 1.0
		_buf[o + 7] = h
		_buf[o + 8] = -s
		_buf[o + 10] = c
		_buf[o + 11] = p.y - pos.y
		for k in 4:
			_buf[o + 12 + k] = 1.0
		_buf[o + 16] = _phase[i]
		_buf[o + 17] = _walk[i]
		_buf[o + 18] = rage
		_buf[o + 19] = _crouch
		if selected:
			o = i * 12
			_disc_buf[o] = 1.0
			_disc_buf[o + 3] = p.x - pos.x
			_disc_buf[o + 5] = 1.0
			_disc_buf[o + 7] = h + 0.12
			_disc_buf[o + 10] = 1.0
			_disc_buf[o + 11] = p.y - pos.y
	_mm.buffer = _buf
	if selected:
		_discs.buffer = _disc_buf
	if men > 0:
		var lead := _men[mini(_cols / 2, men - 1)] + Vector2(sin(yaw), cos(yaw)) * 1.1
		_banner.position = Vector3(lead.x - pos.x, terrain.height(lead.x, lead.y) - ground, lead.y - pos.y)
		_banner.rotation.y = yaw
	_settled = not busy


## Nach dem Auswaehlen einmal neu setzen, damit die Ringe an der richtigen Stelle liegen.
func wake() -> void:
	_settled = false


static func _soldier_base(k: MeshKit, legs: Color, shoes: Color, hips: Color, chest: Color) -> void:
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(s * 0.13, 0.45, 0), Vector3(0.18, 0.75, 0.2), legs, Vector2(s, 0.85))
		k.box(Vector3(s * 0.13, 0.07, 0.04), Vector3(0.19, 0.14, 0.32), shoes, Vector2(s, 0.85))
	k.box(Vector3(0, 0.88, 0), Vector3(0.52, 0.34, 0.36), hips)
	k.box(Vector3(0, 1.26, 0), Vector3(0.56, 0.48, 0.38), chest)
	k.box(Vector3(0, 1.65, 0.01), Vector3(0.27, 0.28, 0.27), Color("d3a077"))


static func _make_meshes() -> void:
	var skin := Color("d3a077")
	var red := Color("ab3427")
	var steel := Color("a9afb0")
	var brass := Color("d6ae55")
	var wood := Color("7a5a38")
	var leather := Color("5a3d27")
	var arm := Vector2(2.0, 1.4)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://scripts/soldier.gdshader")

	var k := MeshKit.new()
	_soldier_base(k, skin, leather, red, steel)
	k.box(Vector3(0, 1.08, 0), Vector3(0.58, 0.08, 0.4), leather)
	k.box(Vector3(0, 1.8, 0), Vector3(0.35, 0.18, 0.36), brass)
	k.box(Vector3(0, 1.66, -0.19), Vector3(0.36, 0.12, 0.1), brass)
	k.box(Vector3(-0.37, 1.2, 0.05), Vector3(0.15, 0.5, 0.18), skin, arm)
	k.box(Vector3(-0.42, 1.15, 0.2), Vector3(0.05, 2.0, 0.05), wood, arm)
	k.box(Vector3(-0.42, 2.35, 0.2), Vector3(0.035, 0.5, 0.035), steel, arm)
	k.box(Vector3(0.24, 1.02, 0.34), Vector3(0.7, 1.08, 0.07), brass)
	k.box(Vector3(0.24, 1.02, 0.36), Vector3(0.62, 1.0, 0.08), red)
	k.box(Vector3(0.24, 1.02, 0.41), Vector3(0.08, 0.9, 0.03), brass)
	k.box(Vector3(0.24, 1.02, 0.43), Vector3(0.22, 0.22, 0.08), brass)
	_meshes["legion"] = k.build(mat)

	k = MeshKit.new()
	_soldier_base(k, skin, leather, Color("c9bb93"), Color("d8cba6"))
	k.box(Vector3(0, 1.1, 0), Vector3(0.58, 0.1, 0.4), red)
	k.box(Vector3(0, 1.8, 0), Vector3(0.33, 0.14, 0.34), leather)
	k.box(Vector3(0.12, 1.3, -0.26), Vector3(0.18, 0.6, 0.16), leather)
	k.box(Vector3(0.12, 1.68, -0.26), Vector3(0.12, 0.18, 0.1), Color("efe6cf"))
	k.box(Vector3(-0.35, 1.25, 0.08), Vector3(0.14, 0.45, 0.18), skin)
	k.box(Vector3(0.32, 1.35, 0.26), Vector3(0.13, 0.14, 0.5), skin)
	k.box(Vector3(0.32, 1.35, 0.55), Vector3(0.06, 0.6, 0.07), wood)
	k.add(_plain_box(Vector3(0.05, 0.55, 0.06)), Transform3D(Basis(Vector3.RIGHT, -0.5), Vector3(0.32, 1.86, 0.43)), wood)
	k.add(_plain_box(Vector3(0.05, 0.55, 0.06)), Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(0.32, 0.84, 0.43)), wood)
	_meshes["archer"] = k.build(mat)

	# Der Centurio steht allein und ist deshalb etwas groesser
	k = MeshKit.new()
	_soldier_base(k, skin, steel, Color("e8dcc0"), brass)
	k.box(Vector3(0, 1.08, 0), Vector3(0.6, 0.1, 0.42), leather)
	k.box(Vector3(0, 1.8, 0), Vector3(0.35, 0.18, 0.36), steel)
	k.box(Vector3(0, 1.98, 0), Vector3(0.72, 0.22, 0.1), red)
	k.box(Vector3(0, 1.02, -0.26), Vector3(0.66, 1.0, 0.08), red)
	k.box(Vector3(0.36, 1.2, 0.05), Vector3(0.15, 0.5, 0.18), skin)
	k.box(Vector3(-0.37, 1.2, 0.05), Vector3(0.15, 0.5, 0.18), skin, arm)
	k.box(Vector3(-0.4, 1.0, 0.14), Vector3(0.2, 0.05, 0.1), brass, arm)
	k.box(Vector3(-0.4, 1.4, 0.14), Vector3(0.09, 0.75, 0.03), Color("d9dedf"), arm)
	_meshes["centurion"] = k.build(mat, 1.5)

	var hair := Color("d9a441")
	var green := Color("4c7a4a")
	k = MeshKit.new()
	_soldier_base(k, Color("5b6f94"), leather, Color("7d5f3c"), skin)
	k.box(Vector3(0, 1.45, -0.02), Vector3(0.6, 0.12, 0.42), Color("8a6a44"))
	k.box(Vector3(0, 1.82, -0.02), Vector3(0.33, 0.13, 0.34), hair)
	k.box(Vector3(0, 1.58, -0.18), Vector3(0.33, 0.45, 0.1), hair)
	k.box(Vector3(0, 1.57, 0.15), Vector3(0.24, 0.07, 0.06), hair)
	k.box(Vector3(-0.37, 1.2, 0.05), Vector3(0.16, 0.5, 0.19), skin, arm)
	k.box(Vector3(-0.4, 1.0, 0.14), Vector3(0.2, 0.05, 0.1), leather, arm)
	k.box(Vector3(-0.4, 1.5, 0.14), Vector3(0.09, 0.95, 0.03), Color("c4c9ca"), arm)
	var shield := CylinderMesh.new()
	shield.top_radius = 0.5
	shield.bottom_radius = 0.5
	shield.height = 0.08
	shield.radial_segments = 8
	shield.rings = 0
	var tall := Basis(Vector3.RIGHT, PI / 2.0).scaled(Vector3(0.62, 1.1, 1.0))
	k.add(shield, Transform3D(tall, Vector3(0.26, 1.02, 0.34)), green)
	k.box(Vector3(0.26, 1.02, 0.4), Vector3(0.07, 0.8, 0.05), wood)
	k.box(Vector3(0.26, 1.02, 0.43), Vector3(0.18, 0.2, 0.06), steel)
	_meshes["gaul"] = k.build(mat)

	# Haeuptling mit Umhang, Halsreif und langem Schwert
	k = MeshKit.new()
	_soldier_base(k, Color("7a3f5c"), leather, brass, Color("6f8f8a"))
	k.box(Vector3(0, 1.1, 0), Vector3(0.6, 0.1, 0.42), leather)
	k.box(Vector3(0, 0.98, -0.27), Vector3(0.8, 1.25, 0.1), Color("5a3f7a"))
	k.box(Vector3(0, 1.5, 0), Vector3(0.44, 0.08, 0.42), brass)
	k.cone(Vector3(0, 1.93, 0), 0.24, 0.05, 0.34, 7, brass)
	k.box(Vector3(0, 1.56, 0.15), Vector3(0.26, 0.18, 0.08), hair)
	k.box(Vector3(0.38, 1.2, 0.05), Vector3(0.17, 0.5, 0.2), skin)
	k.box(Vector3(-0.38, 1.2, 0.05), Vector3(0.17, 0.5, 0.2), skin, arm)
	k.box(Vector3(-0.41, 1.0, 0.14), Vector3(0.26, 0.06, 0.1), brass, arm)
	k.box(Vector3(-0.41, 1.6, 0.14), Vector3(0.11, 1.15, 0.03), Color("dfe5e6"), arm)
	_meshes["chief"] = k.build(mat, 1.65)

	k = MeshKit.new()
	_soldier_base(k, Color("6d6a4c"), leather, green, Color("6f8a55"))
	k.box(Vector3(0, 1.82, -0.02), Vector3(0.33, 0.13, 0.34), hair)
	k.box(Vector3(0, 1.58, -0.18), Vector3(0.33, 0.4, 0.1), hair)
	k.box(Vector3(0.12, 1.3, -0.28), Vector3(0.18, 0.6, 0.16), leather)
	k.box(Vector3(-0.35, 1.25, 0.08), Vector3(0.14, 0.45, 0.18), skin)
	k.box(Vector3(0.32, 1.35, 0.26), Vector3(0.13, 0.14, 0.5), skin)
	k.box(Vector3(0.32, 1.35, 0.5), Vector3(0.06, 1.5, 0.07), wood)
	_meshes["hunter"] = k.build(mat)

	# Ochsenkarren mit Plane
	k = MeshKit.new()
	k.box(Vector3(0, 1.0, -0.6), Vector3(1.7, 0.5, 3.0), wood)
	k.box(Vector3(0, 1.75, -0.6), Vector3(1.6, 1.1, 2.7), Color("e6dcc0"))
	k.box(Vector3(0, 2.4, -0.6), Vector3(1.1, 0.3, 2.7), Color("f2ead2"))
	k.box(Vector3(0, 0.9, 1.9), Vector3(0.12, 0.12, 2.4), leather)
	for x: float in [-0.98, 0.98]:
		for z: float in [-1.5, 0.4]:
			var wheel := CylinderMesh.new()
			wheel.top_radius = 0.62
			wheel.bottom_radius = 0.62
			wheel.height = 0.16
			wheel.radial_segments = 10
			wheel.rings = 0
			k.add(wheel, Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(x, 0.62, z)), leather)
		k.box(Vector3(x * 0.55, 1.05, 2.3), Vector3(0.7, 0.75, 1.5), Color("8d6847"))
		k.box(Vector3(x * 0.55, 1.3, 3.2), Vector3(0.45, 0.45, 0.55), Color("7a583b"))
		k.box(Vector3(x * 0.55, 1.6, 3.2), Vector3(0.95, 0.1, 0.1), Color("efe6cf"))
		for z: float in [1.75, 2.85]:
			k.box(Vector3(x * 0.55, 0.38, z), Vector3(0.4, 0.76, 0.2), Color("6b4d31"))
	_meshes["wagon"] = k.build(mat)

	for c: Array in [["hidden", Color(0.95, 0.12, 0.08, 0.72), true], [ROME, Color(1.0, 0.86, 0.55, 0.45), false], [GAUL, Color(0.3, 0.75, 0.35, 0.5), false]]:
		var cover := ShaderMaterial.new()
		cover.shader = load("res://scripts/cover.gdshader")
		cover.set_shader_parameter("tint", c[1])
		cover.set_shader_parameter("fade_in", c[2])
		_covers[c[0]] = cover

	for s in 2:
		var cloth: Color = [red, green][s]
		var b := MeshKit.new()
		b.box(Vector3(0, 1.7, 0), Vector3(0.08, 3.4, 0.08), wood)
		if s == ROME:
			b.box(Vector3(0, 3.2, 0), Vector3(1.1, 0.07, 0.07), wood)
			b.box(Vector3(0, 2.7, 0.03), Vector3(0.95, 0.9, 0.05), cloth)
			b.box(Vector3(0, 2.32, 0.03), Vector3(0.97, 0.12, 0.07), brass)
			b.box(Vector3(0, 2.75, 0.03), Vector3(0.3, 0.3, 0.08), brass)
		else:
			b.box(Vector3(0.55, 2.95, 0), Vector3(1.05, 0.6, 0.05), cloth)
			b.box(Vector3(0.55, 2.95, 0), Vector3(1.07, 0.14, 0.07), Color("e0c56a"))
		b.cone(Vector3(0, 3.55, 0), 0.13, 0.0, 0.35, 4, brass)
		_banners[s] = b.build(MeshKit.paint_material())

	var ring := TorusMesh.new()
	ring.inner_radius = 0.4
	ring.outer_radius = 0.54
	ring.rings = 12
	ring.ring_segments = 3
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color("ffd45c")
	ring.material = glow
	_disc = ring


static func _plain_box(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b
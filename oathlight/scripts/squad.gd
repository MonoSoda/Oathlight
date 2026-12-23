class_name Squad
extends Node3D
## Ein Trupp. Befehle, Wege und Kampfwerte gelten fuer den ganzen Trupp,
## die Soldaten folgen nur ihrem Platz in der Formation.

const GAP := 1.25
const FLOATS := 20 # 12 Lage, 4 Farbe, 4 Schrittdaten
const GOOD := 0
const EVIL := 1
const KINDS := {
	"guard": {"name": "Menschen-Schildträger", "side": GOOD, "men": 24, "cols": 8, "hp": 12.0, "atk": 0.62, "speed": 4.2, "range": 0.0, "shot": 0.0},
	"dwarf": {"name": "Zwergen-Axtkämpfer", "side": GOOD, "men": 20, "cols": 7, "hp": 14.0, "atk": 0.8, "speed": 3.6, "range": 0.0, "shot": 0.0},
	"hare": {"name": "Hasen-Späher", "side": GOOD, "men": 16, "cols": 8, "hp": 8.0, "atk": 0.6, "speed": 7.0, "range": 0.0, "shot": 0.0},
	"wolf": {"name": "Wolfs-Berserker", "side": GOOD, "men": 18, "cols": 6, "hp": 11.0, "atk": 0.95, "speed": 5.2, "range": 0.0, "shot": 0.0},
	"cat": {"name": "Katzen-Schleicher", "side": GOOD, "men": 16, "cols": 8, "hp": 8.0, "atk": 0.8, "speed": 5.8, "range": 0.0, "shot": 0.0},
	"archer": {"name": "Elfen-Bogenschützen", "side": GOOD, "men": 16, "cols": 8, "hp": 6.0, "atk": 0.2, "speed": 4.6, "range": 24.0, "shot": 0.42},
	"rider": {"name": "Menschen-Reiter", "side": GOOD, "men": 14, "cols": 7, "hp": 13.0, "atk": 0.9, "speed": 8.4, "range": 0.0, "shot": 0.0, "gap": 1.9},
	"captain": {"name": "Hauptmann", "side": GOOD, "men": 1, "cols": 1, "hp": 150.0, "atk": 7.0, "speed": 5.0, "range": 0.0, "shot": 0.0},
	"wagon": {"name": "Kristallwagen", "side": GOOD, "men": 1, "cols": 1, "hp": 650.0, "atk": 0.0, "speed": 3.0, "range": 0.0, "shot": 0.0},
	"ogre": {"name": "Oger", "side": EVIL, "men": 1, "cols": 1, "hp": 300.0, "atk": 11.0, "speed": 4.4, "range": 0.0, "shot": 0.0},
	"darkelf": {"name": "Dunkelelfen-Bogenschützen", "side": EVIL, "men": 14, "cols": 7, "hp": 6.0, "atk": 0.2, "speed": 4.6, "range": 22.0, "shot": 0.36},
	"goblin": {"name": "Goblins", "side": EVIL, "men": 24, "cols": 8, "hp": 10.0, "atk": 0.55, "speed": 4.6, "range": 0.0, "shot": 0.0},
	"orc": {"name": "Orks", "side": EVIL, "men": 18, "cols": 6, "hp": 13.0, "atk": 0.72, "speed": 4.2, "range": 0.0, "shot": 0.0},
	"undead": {"name": "Untote", "side": EVIL, "men": 24, "cols": 8, "hp": 11.5, "atk": 0.42, "speed": 3.4, "range": 0.0, "shot": 0.0},
	"imp": {"name": "Imps", "side": EVIL, "men": 28, "cols": 7, "hp": 6.5, "atk": 0.54, "speed": 5.6, "range": 0.0, "shot": 0.0},
}

# Faehigkeiten auf Knopfdruck: Dauer und Abklingzeit in Sekunden
const SKILLS := {
	"guard": {"name": "Schildwall", "time": 8.0, "wait": 35.0, "text": "Schildwall: 8 Sekunden lang viel weniger Schaden, vor allem durch Pfeile."},
	"dwarf": {"name": "Ambossstand", "time": 7.0, "wait": 45.0, "text": "Ambossstand: 7 Sekunden lang nur halber Schaden, dafür bewegt sich der Trupp nicht."},
	"archer": {"name": "Schnelle Sehne", "time": 3.2, "wait": 30.0, "text": "Schnelle Sehne: drei Salven kurz nacheinander, danach eine Pause."},
	"captain": {"name": "Zum Banner!", "time": 8.0, "wait": 45.0, "text": "Zum Banner! Trupps in der Nähe fassen Mut und laufen 8 Sekunden lang schneller."},
	"rider": {"name": "Sturmangriff", "time": 6.0, "wait": 35.0, "text": "Sturmangriff: Die Reiter preschen los. Der erste Aufprall trifft doppelt so hart."},
	"wolf": {"name": "Raserei", "time": 10.0, "wait": 45.0, "text": "Die Berserker verwandeln sich und stürzen sich auf den nächsten Feind. Befehle hören sie erst danach wieder."},
	"cat": {"name": "Schattenpfote", "time": 8.0, "wait": 40.0, "text": "Die Schleicher sind auch ohne Wald versteckt, bis sie angreifen."},
}

static var _meshes := {}
static var _banners := {}
static var _disc: Mesh
static var _covers := {} # Einfaerbungen im Wald
static var _paint: ShaderMaterial

var terrain: Terrain
var kind := ""
var stats := {}
var side := GOOD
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
var trait_name := "" # Besonderheit eines Ogers
var wave := false # gehoert zu einem Angriff der Horde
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

var misty := false # steht im Nebel
var skill_t := 0.0 # so lange wirkt die Faehigkeit noch
var skill_wait := 0.0
var charge_t := 0.0 # Aufprall der Reiter
var stand_yaw := NAN # Blickrichtung, die der Spieler vorgegeben hat
var behind := false # hinter einem Berg, scheint durch
var _gap := GAP
var haste_t := 0.0 # schneller durch den Ruf des Hauptmanns
var tired_t := 0.0 # erschoepft nach der Raserei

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
	_gap = stats.get("gap", GAP)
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
	if raging():
		return false
	stand_yaw = NAN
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


## Der Trupp dreht sich auf der Stelle oder nach dem Marsch in diese Richtung.
func turn_to(angle: float) -> void:
	stand_yaw = angle
	_settled = false


## Marsch ohne Rueckzugsverhalten, fuer die Horde.
func go(target: Vector2) -> void:
	home = target
	path = terrain.find_path(pos, target)
	_settled = false


## Im Wald bleiben die Baeume stehen, dafuer scheint der Trupp einfarbig durch.
## Rot heisst versteckt, helle Farben heissen im Wald, aber entdeckt.
func set_cover(in_wood: bool) -> void:
	var look: Material = null
	if hidden and side == GOOD:
		look = _covers["hidden"]
	elif in_wood or behind:
		look = _covers[side]
	if _body.material_overlay != look:
		_body.material_overlay = look
		_settled = false


func raging() -> bool:
	return kind == "wolf" and skill_t > 0.0


func use_skill() -> bool:
	if dead or kind not in SKILLS or skill_wait > 0.0:
		return false
	skill_t = SKILLS[kind]["time"]
	skill_wait = SKILLS[kind]["wait"]
	if kind == "guard":
		shaken_t = 0.0
	elif kind == "archer":
		volley_t = 0.0
	elif kind == "wolf":
		_mm.mesh = _meshes["wolf_beast"]
		marching = false
		path.clear()
		flee_t = 0.0
		_settled = false
	return true


func tick_skill(delta: float) -> void:
	skill_wait = maxf(skill_wait - delta, 0.0)
	tired_t = maxf(tired_t - delta, 0.0)
	haste_t = maxf(haste_t - delta, 0.0)
	charge_t = maxf(charge_t - delta, 0.0)
	if skill_t <= 0.0:
		return
	skill_t -= delta
	if skill_t <= 0.0 and kind == "archer":
		volley_t = 5.0
	elif skill_t <= 0.0 and kind == "wolf":
		_mm.mesh = _meshes["wolf"]
		tired_t = 8.0
		foe = null
		home = pos


func attack(target: Squad) -> void:
	if raging():
		return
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


## Spielzeit fuer die Bewegungen, damit in der Pause alles stillsteht.
static func tell_time(clock: float) -> void:
	if _paint == null:
		return
	_paint.set_shader_parameter("clock", clock)
	for cover: ShaderMaterial in _covers.values():
		cover.set_shader_parameter("clock", clock)


func _set_selected(on: bool) -> void:
	selected = on
	_disc_node.visible = on


func _slot(i: int) -> Vector2:
	var rows := ceili(float(men) / _cols)
	var row := i / _cols
	var in_row := _cols if row < rows - 1 else men - row * _cols
	var across := (i % _cols - (in_row - 1) / 2.0) * _gap
	var back := (row - (rows - 1) / 2.0) * _gap * 1.15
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
			go *= 0.4 if kind == "rider" else 0.65
		if terrain.snow and not terrain.on_road(pos):
			go *= 0.85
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
	elif not is_nan(stand_yaw) and not fighting and foe == null:
		yaw = rotate_toward(yaw, stand_yaw, 2.2 * delta)
		if absf(angle_difference(yaw, stand_yaw)) > 0.01:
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
	var tight := terrain.near_cliff(pos)
	for i in men:
		var p := _men[i]
		var to := (terrain.keep(pos, _slot(i)) if tight else _slot(i)) - p
		var d := to.length()
		var speed := 0.0
		if d > 0.03:
			var move := minf(d, minf(_speed * 1.7, d * 5.0 + 0.4) * delta)
			var q := p + to / d * move
			if tight and terrain.is_cliff(q):
				# Um die Felskante herum statt hindurch
				q = p.move_toward(pos, move * 1.5)
			p = q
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


static func _soldier_base(k: MeshKit, legs: Color, shoes: Color, hips: Color, chest: Color, skin := Color("d3a077")) -> void:
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(s * 0.13, 0.45, 0), Vector3(0.18, 0.75, 0.2), legs, Vector2(s, 0.85))
		k.box(Vector3(s * 0.13, 0.07, 0.04), Vector3(0.19, 0.14, 0.32), shoes, Vector2(s, 0.85))
	k.box(Vector3(0, 0.88, 0), Vector3(0.52, 0.34, 0.36), hips)
	k.box(Vector3(0, 1.26, 0), Vector3(0.56, 0.48, 0.38), chest)
	k.box(Vector3(0, 1.65, 0.01), Vector3(0.27, 0.28, 0.27), skin)


## Waffenarm mit Hand, schwingt im Kampf.
static func _arms(k: MeshKit, sleeve: Color, skin: Color) -> void:
	k.box(Vector3(0.37, 1.22, 0.05), Vector3(0.16, 0.46, 0.19), sleeve)
	k.box(Vector3(-0.37, 1.22, 0.05), Vector3(0.16, 0.46, 0.19), sleeve, Vector2(2.0, 1.4))
	k.box(Vector3(-0.39, 0.97, 0.12), Vector3(0.14, 0.14, 0.16), skin, Vector2(2.0, 1.4))


## Schraeg abstehende Ohren, je nach Volk kurz oder lang.
static func _ears(k: MeshKit, length: float, skin: Color) -> void:
	for s: float in [-1.0, 1.0]:
		var tip := Vector3(s * (0.13 + length), 1.7 + length * 0.55, -0.1)
		k.tri(Vector3(s * 0.13, 1.76, 0.03), tip, Vector3(s * 0.13, 1.6, 0.03), skin)
		k.tri(Vector3(s * 0.13, 1.6, 0.03), tip, Vector3(s * 0.13, 1.76, 0.03), skin)


## Dreieck, das von beiden Seiten zu sehen ist.
static func _flap(k: MeshKit, a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	k.tri(a, b, c, color)
	k.tri(a, c, b, color)


## Gedrehter Quader oder Kegel fuer Hoerner, Schwaenze und Klingen.
static func _tilt(k: MeshKit, at: Vector3, size: Vector3, turn: Vector3, color: Color, limb := Vector2.ZERO, spike := false) -> void:
	var prim: PrimitiveMesh
	if spike:
		var horn := CylinderMesh.new()
		horn.bottom_radius = size.x / 2.0
		horn.top_radius = 0.0
		horn.height = size.y
		horn.radial_segments = 5
		horn.rings = 0
		prim = horn
	else:
		var bar := BoxMesh.new()
		bar.size = size
		prim = bar
	k.add(prim, Transform3D(Basis.from_euler(turn), at), color, limb)


static func _bow(k: MeshKit, wood: Color, tall: float) -> void:
	k.box(Vector3(0.32, 1.35, 0.55), Vector3(0.06, tall, 0.07), wood)
	for s: float in [-1.0, 1.0]:
		var limb := BoxMesh.new()
		limb.size = Vector3(0.05, tall, 0.06)
		k.add(limb, Transform3D(Basis(Vector3.RIGHT, -0.5 * s), Vector3(0.32, 1.35 + s * tall * 0.9, 0.55 - tall * 0.22)), wood)


## Grundkoerper des Tiervolks mit Fell, Pfoten und Kopf.
static func _beast_base(k: MeshKit, fur: Color, cloth: Color, wide := 1.0) -> void:
	var dark := fur.darkened(0.35)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(s * 0.14 * wide, 0.45, 0), Vector3(0.19 * wide, 0.75, 0.22), fur, Vector2(s, 0.85))
		k.box(Vector3(s * 0.14 * wide, 0.07, 0.07), Vector3(0.2, 0.14, 0.4), dark, Vector2(s, 0.85))
		k.box(Vector3(s * 0.1, 1.76, 0.195), Vector3(0.07, 0.07, 0.03), Color("241f22"))
		k.box(Vector3(s * 0.38 * wide, 1.2, 0.06), Vector3(0.16 * wide, 0.5, 0.19), fur, Vector2(2.0, 1.4) if s < 0.0 else Vector2.ZERO)
	k.box(Vector3(0, 0.9, 0), Vector3(0.5 * wide, 0.3, 0.36), cloth)
	k.box(Vector3(0, 1.26, 0), Vector3(0.54 * wide, 0.48, 0.36), cloth)
	k.box(Vector3(0, 1.72, 0.02), Vector3(0.36, 0.34, 0.34), fur)


static func _make_beastfolk(mat: Material) -> void:
	var arm := Vector2(2.0, 1.4)
	var hide := Color("8a5a34")
	var blue := Color("2f69b3")
	var blade := Color("e9edf0")
	var wood := Color("7a5a38")

	# Hasen: schlank, sehr lange Ohren, langer Speer mit blauem Wimpel
	var k := MeshKit.new()
	var fur := Color("f1e6d2")
	_beast_base(k, fur, Color("5f8fc4"), 0.85)
	k.box(Vector3(0, 1.05, 0), Vector3(0.5, 0.1, 0.4), hide)
	k.box(Vector3(0, 1.64, 0.21), Vector3(0.18, 0.15, 0.12), Color.WHITE)
	k.box(Vector3(0, 0.92, -0.26), Vector3(0.22, 0.22, 0.2), Color.WHITE)
	for s: float in [-1.0, 1.0]:
		_tilt(k, Vector3(s * 0.15, 2.24, -0.08), Vector3(0.13, 0.75, 0.09), Vector3(-0.2, 0, -s * 0.18), fur)
		_tilt(k, Vector3(s * 0.15, 2.24, -0.03), Vector3(0.07, 0.6, 0.05), Vector3(-0.2, 0, -s * 0.18), Color("d98f86"))
	k.box(Vector3(-0.38, 1.45, 0.2), Vector3(0.05, 2.7, 0.05), wood, arm)
	k.box(Vector3(-0.38, 2.95, 0.2), Vector3(0.1, 0.36, 0.04), blade, arm)
	k.box(Vector3(-0.38, 2.6, 0.05), Vector3(0.04, 0.2, 0.3), blue, arm)
	_meshes["hare"] = k.build(mat, Vector3(0.95, 0.95, 0.95))

	# Woelfe: breit, Nackenfell, zwei kurze Aexte
	k = MeshKit.new()
	fur = Color("8b95a3")
	_beast_base(k, fur, hide, 1.2)
	k.box(Vector3(0, 1.05, 0), Vector3(0.68, 0.14, 0.44), blue)
	_wolf_head(k, fur, Color("241f22"))
	for s: float in [-1.0, 1.0]:
		var limb := arm if s < 0.0 else Vector2.ZERO
		k.box(Vector3(s * 0.5, 0.98, 0.35), Vector3(0.07, 0.07, 0.75), wood, limb)
		k.box(Vector3(s * 0.5, 1.06, 0.66), Vector3(0.05, 0.36, 0.22), blade, limb)
	_meshes["wolf"] = k.build(mat, Vector3(1.1, 1.05, 1.1))

	# Tierform: gross und gebeugt, Pranken statt Waffen, gluehende Augen
	k = MeshKit.new()
	fur = Color("5f6876")
	var dark := fur.darkened(0.35)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(s * 0.2, 0.42, -0.1), Vector3(0.26, 0.8, 0.32), fur, Vector2(s, 0.8))
		k.box(Vector3(s * 0.2, 0.08, 0.05), Vector3(0.26, 0.16, 0.5), dark, Vector2(s, 0.8))
		var limb := arm if s < 0.0 else Vector2.ZERO
		k.box(Vector3(s * 0.56, 1.0, 0.3), Vector3(0.26, 0.9, 0.28), fur, limb)
		k.box(Vector3(s * 0.56, 0.5, 0.42), Vector3(0.32, 0.22, 0.34), dark, limb)
		for c: float in [-0.1, 0.0, 0.1]:
			k.box(Vector3(s * 0.56 + c, 0.4, 0.66), Vector3(0.05, 0.07, 0.2), blade, limb)
	k.box(Vector3(0, 0.95, -0.12), Vector3(0.6, 0.45, 0.5), fur)
	k.box(Vector3(0, 1.32, 0.05), Vector3(0.95, 0.6, 0.66), fur)
	k.box(Vector3(0, 1.62, -0.1), Vector3(0.75, 0.24, 0.6), dark)
	k.box(Vector3(0, 0.82, -0.1), Vector3(0.64, 0.16, 0.54), blue)
	k.box(Vector3(0, 1.72, 0.32), Vector3(0.42, 0.36, 0.4), fur)
	_wolf_head(k, fur, Color("ffb52e"), 0.3)
	_meshes["wolf_beast"] = k.build(mat, Vector3(1.45, 1.35, 1.45))

	# Katzen: schmal, kurzer Umhang, zwei Dolche, hochgestellter Schwanz
	k = MeshKit.new()
	fur = Color("c99a5e")
	dark = fur.darkened(0.4)
	_beast_base(k, fur, Color("34496b"), 0.88)
	k.box(Vector3(0, 1.05, 0), Vector3(0.5, 0.1, 0.4), Color("e0b85a"))
	k.box(Vector3(0, 1.22, -0.22), Vector3(0.52, 0.55, 0.06), blue)
	k.box(Vector3(0, 1.64, 0.21), Vector3(0.2, 0.13, 0.12), fur.lightened(0.5))
	for z: float in [-0.1, 0.06]:
		k.box(Vector3(0, 1.9, z), Vector3(0.3, 0.03, 0.06), dark)
	_tilt(k, Vector3(0, 0.95, -0.42), Vector3(0.09, 0.09, 0.5), Vector3(0.45, 0, 0), fur)
	k.box(Vector3(0, 1.4, -0.64), Vector3(0.09, 0.75, 0.09), fur)
	k.box(Vector3(0, 1.82, -0.64), Vector3(0.1, 0.16, 0.1), dark)
	for s: float in [-1.0, 1.0]:
		_flap(k, Vector3(s * 0.02, 1.86, 0), Vector3(s * 0.24, 1.8, 0), Vector3(s * 0.22, 2.12, -0.03), dark)
		_flap(k, Vector3(s * 0.02, 1.86, 0), Vector3(s * 0.22, 2.12, -0.03), Vector3(s * 0.12, 1.86, -0.14), fur)
		k.box(Vector3(s * 0.36, 1.0, 0.42), Vector3(0.05, 0.1, 0.5), blade, arm if s < 0.0 else Vector2.ZERO)
	_meshes["cat"] = k.build(mat, Vector3(0.98, 0.97, 0.98))


## Schnauze, Ohren, Nackenfell und Rute. push schiebt den Kopf der Tierform nach vorn.
static func _wolf_head(k: MeshKit, fur: Color, eyes: Color, push := 0.0) -> void:
	var dark := fur.darkened(0.35)
	var light := fur.lightened(0.55)
	k.box(Vector3(0, 1.65, 0.3 + push), Vector3(0.19, 0.16, 0.32), light)
	k.box(Vector3(0, 1.71, 0.46 + push), Vector3(0.1, 0.07, 0.06), Color("2a2a30"))
	k.box(Vector3(0, 1.58, -0.14), Vector3(0.56, 0.36, 0.26), dark)
	_tilt(k, Vector3(0, 0.88, -0.48), Vector3(0.24, 0.24, 0.75), Vector3(-0.5, 0, 0), dark)
	_tilt(k, Vector3(0, 0.68, -0.84), Vector3(0.16, 0.16, 0.22), Vector3(-0.5, 0, 0), light)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(s * 0.12, 1.78, 0.2 + push * 1.1), Vector3(0.09, 0.07, 0.04), eyes)
		_tilt(k, Vector3(s * 0.13, 2.0, -0.02 + push), Vector3(0.2, 0.36, 0.2), Vector3(0, 0, -s * 0.12), dark, Vector2.ZERO, true)


## Orks: breit und gebeugt, ziegelrote Haut, Borstenkamm, Eisenplatten und Langaxt.
static func _make_orc(mat: Material) -> void:
	var k := MeshKit.new()
	var arm := Vector2(2.0, 1.4)
	var skin := Color("b05a41")
	var iron := Color("4b5058")
	var bristle := Color("221d22")
	var bone := Color("ede3c8")
	_soldier_base(k, Color("4a3a30"), bristle, Color("5a3b2b"), iron, skin)
	_arms(k, skin, skin)
	k.box(Vector3(0, 1.42, -0.1), Vector3(0.78, 0.3, 0.46), skin)
	# Grosser Kopf mit Wulststirn, gelben Augen und Hauern
	k.box(Vector3(0, 1.74, 0.12), Vector3(0.38, 0.34, 0.34), skin)
	k.box(Vector3(0, 1.62, 0.28), Vector3(0.32, 0.14, 0.12), skin.darkened(0.25))
	k.box(Vector3(0, 1.85, 0.29), Vector3(0.36, 0.07, 0.08), skin.darkened(0.35))
	k.box(Vector3(0, 1.0, 0), Vector3(0.62, 0.1, 0.44), bone)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(s * 0.09, 1.77, 0.295), Vector3(0.09, 0.07, 0.03), Color("ffd95a"))
		_tilt(k, Vector3(s * 0.13, 1.73, 0.36), Vector3(0.08, 0.24, 0.08), Vector3(0.3, 0, -s * 0.25), bone, Vector2.ZERO, true)
		k.box(Vector3(s * 0.46, 1.52, -0.02), Vector3(0.36, 0.2, 0.48), iron)
		_tilt(k, Vector3(s * 0.62, 1.68, -0.02), Vector3(0.14, 0.26, 0.14), Vector3(0, 0, -s * 0.6), bone, Vector2.ZERO, true)
	# Kamm von der Stirn bis in den Ruecken
	for i in 4:
		_tilt(k, Vector3(0, 1.98 - i * i * 0.05, -0.02 - i * 0.15), Vector3(0.12, 0.3, 0.2), Vector3(-0.5 - i * 0.3, 0, 0), bristle)
	k.box(Vector3(-0.42, 1.45, 0.22), Vector3(0.08, 1.9, 0.08), Color("5d4631"), arm)
	k.box(Vector3(-0.42, 2.1, 0.42), Vector3(0.07, 0.62, 0.38), Color("9aa0a6"), arm)
	k.box(Vector3(-0.42, 2.1, 0.62), Vector3(0.05, 0.8, 0.08), Color("d9dde0"), arm)
	k.box(Vector3(-0.42, 2.1, 0.06), Vector3(0.07, 0.22, 0.24), iron, arm)
	_meshes["orc"] = k.build(mat, Vector3(1.3, 1.06, 1.25))


## Untote: duerre Knochen, Leichentuch, Sargdeckel als Schild und rostige Sense.
static func _make_undead(mat: Material) -> void:
	var k := MeshKit.new()
	var arm := Vector2(2.0, 1.4)
	var bone := Color("e6e0c4")
	var hollow := Color("26231f")
	var shroud := Color("56685c")
	var lid := Color("4a3a32")
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(s * 0.13, 0.45, 0), Vector3(0.1, 0.8, 0.1), bone, Vector2(s, 0.85))
		k.box(Vector3(s * 0.13, 0.05, 0.07), Vector3(0.12, 0.1, 0.3), bone, Vector2(s, 0.85))
	k.box(Vector3(0, 0.86, 0), Vector3(0.38, 0.14, 0.22), bone)
	k.box(Vector3(0, 1.15, 0), Vector3(0.1, 0.6, 0.1), bone)
	k.box(Vector3(0, 1.27, 0), Vector3(0.34, 0.36, 0.2), hollow)
	for i in 3:
		k.box(Vector3(0, 1.14 + i * 0.13, 0.01), Vector3(0.44, 0.06, 0.28), bone)
	k.box(Vector3(0.33, 1.2, 0.1), Vector3(0.09, 0.5, 0.1), bone)
	k.box(Vector3(-0.35, 1.2, 0.08), Vector3(0.09, 0.5, 0.1), bone, arm)
	# Schaedel mit glimmenden Augen
	k.box(Vector3(0, 1.78, 0.08), Vector3(0.36, 0.3, 0.36), bone)
	k.box(Vector3(0, 1.59, 0.13), Vector3(0.22, 0.1, 0.22), bone)
	k.box(Vector3(0, 1.78, 0.25), Vector3(0.28, 0.1, 0.04), hollow)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(s * 0.08, 1.78, 0.275), Vector3(0.07, 0.07, 0.03), Color("8dffb0"))
	# Zerrissenes Tuch ueber Schultern und Ruecken
	k.box(Vector3(0, 1.5, -0.06), Vector3(0.66, 0.1, 0.34), shroud)
	for i in 3:
		k.box(Vector3((i - 1) * 0.22, 1.16 - (i % 2) * 0.12, -0.2), Vector3(0.2, 0.66 + (i % 2) * 0.24, 0.05), shroud.darkened(0.12 * (i % 2)))
	# Sargdeckel: oben breit, unten schmal, mit hellem Rand
	k.box(Vector3(0.3, 1.32, 0.33), Vector3(0.6, 0.5, 0.06), lid)
	k.box(Vector3(0.3, 0.84, 0.33), Vector3(0.42, 0.56, 0.06), lid)
	k.box(Vector3(0.3, 1.58, 0.33), Vector3(0.44, 0.1, 0.08), Color("9c8f74"))
	k.box(Vector3(0.3, 1.1, 0.37), Vector3(0.1, 0.8, 0.03), Color("9c8f74"))
	# Sense
	k.box(Vector3(-0.38, 1.35, 0.14), Vector3(0.06, 1.9, 0.06), Color("6d5a44"), arm)
	_tilt(k, Vector3(-0.38, 2.28, 0.44), Vector3(0.05, 0.16, 0.66), Vector3(0.12, 0, 0), Color("b06a3c"), arm)
	_tilt(k, Vector3(-0.38, 2.14, 0.88), Vector3(0.05, 0.11, 0.36), Vector3(0.75, 0, 0), Color("b06a3c"), arm)
	_meshes["undead"] = k.build(mat, Vector3(1.08, 1.0, 1.08))


## Imps: kniehohe Quaelgeister mit Fluegeln, Hoernern, Schwanz und Dreizack.
static func _make_imp(mat: Material) -> void:
	var k := MeshKit.new()
	var arm := Vector2(2.0, 1.4)
	var skin := Color("e8743a")
	var wing := Color("5b2030")
	var horn := Color("2c2226")
	_soldier_base(k, skin, horn, horn, skin, skin)
	_arms(k, skin, skin)
	k.box(Vector3(0, 1.72, 0.03), Vector3(0.46, 0.4, 0.4), skin)
	k.box(Vector3(0, 1.22, 0.2), Vector3(0.32, 0.4, 0.05), Color("f6b36a"))
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(s * 0.12, 1.76, 0.24), Vector3(0.1, 0.1, 0.03), Color("ffe66b"))
		_tilt(k, Vector3(s * 0.22, 2.06, 0.02), Vector3(0.17, 0.46, 0.17), Vector3(0, 0, -s * 0.5), horn, Vector2.ZERO, true)
		# Gezackte Fluegel, nach hinten oben gespreizt
		var root := Vector3(s * 0.12, 1.42, -0.2)
		var tip := Vector3(s * 1.0, 1.95, -0.62)
		_flap(k, root, tip, Vector3(s * 0.82, 1.25, -0.58), wing)
		_flap(k, root, Vector3(s * 0.78, 1.5, -0.55), Vector3(s * 0.46, 0.92, -0.46), wing.lightened(0.12))
		_flap(k, root, Vector3(s * 0.45, 1.15, -0.44), Vector3(s * 0.12, 0.85, -0.3), wing)
	_tilt(k, Vector3(0, 0.75, -0.42), Vector3(0.07, 0.07, 0.6), Vector3(-0.35, 0, 0), skin)
	_flap(k, Vector3(-0.14, 0.62, -0.7), Vector3(0.14, 0.62, -0.7), Vector3(0, 0.6, -1.0), horn)
	k.box(Vector3(-0.4, 1.3, 0.2), Vector3(0.06, 1.5, 0.06), horn, arm)
	k.box(Vector3(-0.4, 2.02, 0.2), Vector3(0.4, 0.06, 0.06), Color("c9ced2"), arm)
	for x: float in [-0.17, 0.0, 0.17]:
		k.box(Vector3(-0.4 + x, 2.18, 0.2), Vector3(0.05, 0.3, 0.05), Color("c9ced2"), arm)
	_meshes["imp"] = k.build(mat, Vector3(0.88, 0.66, 0.88))


static func _make_meshes() -> void:
	var skin := Color("d3a077")
	var blue := Color("2f69b3")
	var steel := Color("aab4c0")
	var gold := Color("e0b85a")
	var wood := Color("7a5a38")
	var leather := Color("5a3d27")
	var pale := Color("e9edf0")
	var arm := Vector2(2.0, 1.4)
	var mat := ShaderMaterial.new()
	_paint = mat
	mat.shader = load("res://scripts/soldier.gdshader")

	# Menschen: Schildtraeger mit spitz zulaufendem Schild und Speer
	var k := MeshKit.new()
	_soldier_base(k, Color("4d5a70"), leather, blue, steel)
	_arms(k, steel, skin)
	k.box(Vector3(0, 1.08, 0), Vector3(0.58, 0.08, 0.4), leather)
	k.box(Vector3(0, 1.79, -0.01), Vector3(0.34, 0.16, 0.35), steel)
	k.cone(Vector3(0, 1.96, -0.01), 0.18, 0.02, 0.2, 6, steel)
	k.box(Vector3(0, 1.66, 0.16), Vector3(0.05, 0.2, 0.04), steel)
	k.box(Vector3(-0.42, 1.2, 0.2), Vector3(0.05, 2.0, 0.05), wood, arm)
	k.box(Vector3(-0.42, 2.38, 0.2), Vector3(0.09, 0.4, 0.04), pale, arm)
	k.box(Vector3(0.24, 1.25, 0.36), Vector3(0.68, 0.5, 0.07), pale)
	var point := PrismMesh.new()
	point.size = Vector3(0.68, 0.6, 0.07)
	k.add(point, Transform3D(Basis(Vector3.BACK, PI), Vector3(0.24, 0.7, 0.36)), pale)
	k.box(Vector3(0.24, 1.15, 0.41), Vector3(0.2, 0.68, 0.04), blue)
	k.box(Vector3(0.24, 1.3, 0.42), Vector3(0.6, 0.14, 0.04), blue)
	_meshes["guard"] = k.build(mat)

	# Zwerge: kurz und breit, mit Bart, Rundschild und Axt
	k = MeshKit.new()
	var copper := Color("b9753f")
	var beard := Color("b5562c")
	_soldier_base(k, Color("4a4540"), leather, blue, copper, skin)
	_arms(k, steel, skin)
	k.box(Vector3(0, 1.08, 0), Vector3(0.6, 0.12, 0.42), gold)
	k.box(Vector3(0, 1.38, 0.2), Vector3(0.34, 0.5, 0.14), beard)
	k.box(Vector3(0, 1.1, 0.23), Vector3(0.2, 0.22, 0.1), beard)
	k.box(Vector3(0, 1.8, -0.01), Vector3(0.36, 0.16, 0.36), copper)
	k.box(Vector3(0, 1.91, -0.01), Vector3(0.1, 0.12, 0.38), gold)
	k.box(Vector3(-0.4, 1.35, 0.2), Vector3(0.07, 1.25, 0.07), wood, arm)
	k.box(Vector3(-0.4, 1.86, 0.32), Vector3(0.06, 0.42, 0.34), pale, arm)
	var disc := CylinderMesh.new()
	disc.top_radius = 0.42
	disc.bottom_radius = 0.42
	disc.height = 0.09
	disc.radial_segments = 8
	disc.rings = 0
	var front := Basis(Vector3.RIGHT, PI / 2.0)
	k.add(disc, Transform3D(front, Vector3(0.25, 1.06, 0.36)), blue)
	k.add(disc, Transform3D(front.scaled(Vector3(0.45, 0.45, 1.4)), Vector3(0.25, 1.06, 0.38)), gold)
	_meshes["dwarf"] = k.build(mat, Vector3(1.28, 0.74, 1.22))

	# Elfen: hoch und schlank, langes Haar, heller Langbogen
	k = MeshKit.new()
	var leaf := Color("3f8f86")
	var fair := Color("e6c79f")
	_soldier_base(k, Color("d9dccb"), leather, leaf, leaf, fair)
	_arms(k, Color("d9dccb"), fair)
	_ears(k, 0.17, fair)
	k.box(Vector3(0, 1.1, 0), Vector3(0.58, 0.08, 0.4), gold)
	k.box(Vector3(0, 1.82, -0.02), Vector3(0.3, 0.1, 0.31), Color("f0e0a8"))
	k.box(Vector3(0, 1.5, -0.18), Vector3(0.3, 0.62, 0.09), Color("f0e0a8"))
	k.box(Vector3(0, 1.0, -0.25), Vector3(0.56, 0.95, 0.06), blue)
	_bow(k, pale, 0.68)
	_meshes["archer"] = k.build(mat, Vector3(0.9, 1.1, 0.9))

	# Der Hauptmann steht allein und ist deshalb groesser
	k = MeshKit.new()
	_soldier_base(k, steel, steel, pale, steel)
	_arms(k, gold, skin)
	k.box(Vector3(0, 1.26, 0.2), Vector3(0.3, 0.44, 0.04), blue)
	k.box(Vector3(0, 1.8, -0.01), Vector3(0.34, 0.14, 0.34), steel)
	for i in 5:
		var a := i * TAU / 5.0
		k.cone(Vector3(sin(a) * 0.15, 1.97, cos(a) * 0.15), 0.06, 0.0, 0.24, 4, gold)
	k.box(Vector3(0, 1.0, -0.27), Vector3(0.78, 1.15, 0.08), blue)
	k.box(Vector3(0, 0.46, -0.27), Vector3(0.8, 0.08, 0.1), gold)
	k.box(Vector3(-0.4, 1.0, 0.14), Vector3(0.3, 0.06, 0.1), gold, arm)
	k.box(Vector3(-0.4, 1.55, 0.14), Vector3(0.1, 1.05, 0.03), pale, arm)
	_meshes["captain"] = k.build(mat, Vector3.ONE * 1.5)

	# Goblins: klein, grosse Ohren, Kapuze und zusammengeflickte Ausruestung
	k = MeshKit.new()
	var moss := Color("93a653")
	var rust := Color("8f4a2e")
	_soldier_base(k, moss, Color("3d3128"), Color("5e4636"), rust, moss)
	_arms(k, moss, moss)
	_ears(k, 0.38, moss)
	k.box(Vector3(0, 1.62, 0.18), Vector3(0.08, 0.1, 0.16), moss)
	k.cone(Vector3(0, 1.92, -0.06), 0.23, 0.03, 0.34, 5, Color("5c3f63"))
	k.box(Vector3(0.05, 1.42, 0.02), Vector3(0.6, 0.12, 0.42), Color("5c3f63"))
	k.box(Vector3(-0.4, 1.3, 0.14), Vector3(0.07, 0.7, 0.07), wood, arm)
	k.box(Vector3(-0.4, 1.75, 0.2), Vector3(0.05, 0.4, 0.24), Color("8d8f92"), arm)
	k.box(Vector3(0.26, 1.05, 0.36), Vector3(0.56, 0.6, 0.07), wood)
	k.box(Vector3(0.18, 1.12, 0.41), Vector3(0.24, 0.3, 0.04), Color("8d8f92"))
	_meshes["goblin"] = k.build(mat, Vector3(0.95, 0.8, 0.95))

	# Dunkelelfen: schlank, violette Haut, weisses Haar, schwarzer Bogen
	k = MeshKit.new()
	var dusk := Color("7a6a9c")
	var night := Color("33283f")
	_soldier_base(k, night, night, Color("4b2f52"), night, dusk)
	_arms(k, dusk, dusk)
	_ears(k, 0.2, dusk)
	k.box(Vector3(0, 1.82, -0.02), Vector3(0.3, 0.1, 0.31), Color("eef0f6"))
	k.box(Vector3(0, 1.45, -0.18), Vector3(0.28, 0.72, 0.09), Color("eef0f6"))
	k.box(Vector3(0, 1.1, 0), Vector3(0.58, 0.07, 0.4), Color("c2456b"))
	k.box(Vector3(0, 0.95, -0.25), Vector3(0.6, 0.85, 0.06), Color("5a2a50"))
	_bow(k, Color("1f1a26"), 0.62)
	_meshes["darkelf"] = k.build(mat, Vector3(0.9, 1.08, 0.9))

	_meshes["rider"] = _meshes["guard"]
	_make_beastfolk(mat)
	_make_orc(mat)
	_make_undead(mat)
	_make_imp(mat)

	# Oger mit Bauch, Hauern, Steinplatten auf den Schultern und Keule
	k = MeshKit.new()
	var hide := Color("a3826c")
	var stone := Color("7d8288")
	var bone := Color("ede3c8")
	_soldier_base(k, hide, Color("6f5748"), Color("5a3b2b"), hide, hide)
	_arms(k, hide, hide)
	k.box(Vector3(0, 1.1, 0.12), Vector3(0.6, 0.5, 0.42), Color("b8967d"))
	k.box(Vector3(0, 0.82, 0.2), Vector3(0.36, 0.44, 0.06), Color("5c3f63"))
	k.box(Vector3(0, 1.57, 0.12), Vector3(0.24, 0.1, 0.12), Color("8a6a56"))
	for s: float in [-1.0, 1.0]:
		k.cone(Vector3(s * 0.09, 1.66, 0.19), 0.035, 0.0, 0.16, 4, bone)
		k.box(Vector3(s * 0.4, 1.5, 0), Vector3(0.34, 0.16, 0.42), stone)
		k.cone(Vector3(s * 0.44, 1.65, 0), 0.09, 0.0, 0.2, 4, stone)
	k.box(Vector3(-0.4, 1.3, 0.16), Vector3(0.1, 0.8, 0.1), wood, arm)
	k.box(Vector3(-0.4, 1.85, 0.16), Vector3(0.28, 0.6, 0.28), Color("5d4631"), arm)
	k.box(Vector3(-0.4, 1.95, 0.16), Vector3(0.4, 0.08, 0.4), bone, arm)
	_meshes["ogre"] = k.build(mat, Vector3(2.5, 2.05, 2.4))

	# Ochsenkarren voller Leuchtkristalle
	k = MeshKit.new()
	k.box(Vector3(0, 1.0, -0.6), Vector3(1.7, 0.5, 3.0), wood)
	for i in 7:
		var lean := Basis(Vector3.RIGHT, 0.35 * sin(i * 2.1)) * Basis(Vector3.BACK, 0.3 * cos(i * 1.7))
		var gem := CylinderMesh.new()
		gem.bottom_radius = 0.34
		gem.top_radius = 0.0
		gem.height = 1.3 + 0.35 * (i % 3)
		gem.radial_segments = 5
		gem.rings = 0
		k.add(gem, Transform3D(lean, Vector3(0.45 * (i % 3 - 1), 1.75, -1.6 + i * 0.33)), [Color("6fe3f2"), Color("a7f3ff"), Color("8fb4ff")][i % 3])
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

	for c: Array in [["hidden", Color(0.95, 0.12, 0.08, 0.72), true], [GOOD, Color(1.0, 0.86, 0.55, 0.45), false], [EVIL, Color(0.65, 0.25, 0.75, 0.5), false]]:
		var cover := ShaderMaterial.new()
		cover.shader = load("res://scripts/cover.gdshader")
		cover.set_shader_parameter("tint", c[1])
		cover.set_shader_parameter("fade_in", c[2])
		_covers[c[0]] = cover

	for s in 2:
		var b := MeshKit.new()
		b.box(Vector3(0, 1.7, 0), Vector3(0.08, 3.4, 0.08), wood)
		if s == GOOD:
			# Langes Banner mit goldener Raute
			b.box(Vector3(0, 3.2, 0), Vector3(1.0, 0.07, 0.07), gold)
			b.box(Vector3(0, 2.62, 0.03), Vector3(0.85, 1.05, 0.05), blue)
			var gem := BoxMesh.new()
			gem.size = Vector3(0.36, 0.36, 0.09)
			b.add(gem, Transform3D(Basis(Vector3.BACK, PI / 4.0), Vector3(0, 2.68, 0.03)), gold)
		else:
			# Zerfetztes Tuch und Hoerner
			for i in 3:
				b.box(Vector3(0.22 + i * 0.3, 2.95 - i * 0.05, 0), Vector3(0.28, 0.85 - i * 0.2, 0.05), Color("7a2f5c"))
			for side_x: float in [-1.0, 1.0]:
				b.box(Vector3(side_x * 0.22, 3.4, 0), Vector3(0.4, 0.09, 0.09), Color("ede3c8"))
		b.cone(Vector3(0, 3.55, 0), 0.13, 0.0, 0.35, 4, gold if s == GOOD else Color("ede3c8"))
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

class_name Brazier
extends Node3D
## Feuerschale an einem Waldweg. Brennt sie, sieht dort jeder normal, nichts bleibt versteckt,
## und die Horde verliert ihre Staerke der Nacht.

const LIGHT := 28.0 # so weit reicht der Feuerschein
const NEAR := 8.0 # so nah steht, wer anzuendet oder loescht
const FREE := 13.0 # Gegner so nah verhindern beides
const KINDLE := 1.0 / 4.0 # Trupps brauchen vier Sekunden, Tarin nur einen Schwerthieb
const QUENCH := 1.0 / 7.0

var at := Vector2.ZERO
var title := ""
var lit := false
var lamp := false # Wachlaterne im Moor: bleibt an, wenn sie einmal brennt
var work := 0.0 # Fortschritt beim Anzuenden oder Loeschen
var _flames: Array[MeshInstance3D] = []
var _glow := MultiMeshInstance3D.new()
var _t := 0.0


func setup(terrain: Terrain, name_: String, place: Vector2) -> void:
	title = name_
	at = place
	position = Vector3(at.x, terrain.height(at.x, at.y), at.y)
	var k := MeshKit.new()
	var stone := Color("8b8a9c")
	var iron := Color("4a4660")
	if lamp:
		_post(k, stone, iron)
	else:
		k.cone(Vector3(0, 0.2, 0), 1.5, 1.3, 0.4, 8, stone.darkened(0.15))
		k.cone(Vector3(0, 0.55, 0), 1.05, 0.9, 0.4, 8, stone)
		k.cone(Vector3(0, 1.4, 0), 0.42, 0.34, 1.4, 6, stone.lightened(0.08))
		k.cone(Vector3(0, 2.4, 0), 0.4, 1.25, 0.7, 8, iron)
		k.cone(Vector3(0, 2.8, 0), 1.3, 1.3, 0.14, 8, Color("d9a544"))
		k.cone(Vector3(0, 2.86, 0), 1.05, 0.7, 0.14, 8, Color("2a2030"))
		for i in 3:
			k.box(Vector3(0.3 * (i - 1), 2.98, 0.12 * (i % 2)), Vector3(0.18, 0.18, 1.2), Color("6b4a2e"))
		for i in 4:
			var side := Vector2.from_angle(i * TAU / 4.0 + 0.4)
			k.box(Vector3(side.x * 1.75, 0.18, side.y * 1.75), Vector3(0.5, 0.36, 0.42), stone.darkened(0.08 * i))
	var body := MeshInstance3D.new()
	body.mesh = k.build(MeshKit.paint_material())
	add_child(body)
	# Zungen: aussen rot, innen hell. Der helle Kern liegt zur Kamera hin
	for f: Array in [[Vector3(0, 0, -0.15), 0.95, 2.5, "f0441c"], [Vector3(-0.55, 0, 0.1), 0.5, 1.7, "ff7a1c"], [Vector3(0.6, 0, 0.05), 0.48, 1.45, "ff7a1c"], [Vector3(0.12, 0, 0.35), 0.62, 1.85, "ffa92c"], [Vector3(-0.18, 0, 0.62), 0.36, 1.15, "ffd84a"], [Vector3(0.1, 0, 0.78), 0.24, 0.75, "fff6c8"]]:
		var tongue := MeshKit.new()
		tongue.cone(Vector3(0, f[2] * 0.14, 0), f[1] * 0.62, f[1], f[2] * 0.28, 6, Color.WHITE)
		tongue.cone(Vector3(0, f[2] * 0.64, 0), f[1], 0.0, f[2] * 0.72, 6, Color.WHITE)
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color(f[3])
		var node := MeshInstance3D.new()
		node.mesh = tongue.build(mat)
		node.position = f[0] * (0.7 if lamp else 1.0) + Vector3(0, 6.0 if lamp else 2.8, 0)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		_flames.append(node)
	var quad := PlaneMesh.new()
	quad.size = Vector2(2, 2)
	var shine := ShaderMaterial.new()
	shine.shader = load("res://scripts/halo.gdshader")
	quad.material = shine
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = quad
	mm.instance_count = 1
	mm.set_instance_transform(0, Transform3D(Basis().scaled(Vector3(22, 1, 22)), Vector3(0, 1.4, 0)))
	mm.set_instance_color(0, Color("ffb060"))
	_glow.multimesh = mm
	_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_glow)
	look()


## Hohe Laterne mit Dach auf einem gemauerten Fuss.
func _post(k: MeshKit, stone: Color, iron: Color) -> void:
	k.cone(Vector3(0, 0.4, 0), 2.0, 1.7, 0.8, 8, stone.darkened(0.15))
	k.cone(Vector3(0, 1.1, 0), 1.3, 1.1, 0.7, 8, stone)
	k.cone(Vector3(0, 3.4, 0), 0.5, 0.4, 4.4, 6, stone.lightened(0.08))
	k.cone(Vector3(0, 5.7, 0), 0.5, 1.5, 0.5, 6, iron)
	for i in 6:
		var side := Vector2.from_angle(i * TAU / 6.0) * 1.3
		k.box(Vector3(side.x, 7.0, side.y), Vector3(0.16, 2.3, 0.16), Color("d9a544"))
	k.cone(Vector3(0, 8.5, 0), 2.0, 0.3, 1.2, 6, iron)
	k.cone(Vector3(0, 9.4, 0), 0.25, 0.0, 0.8, 5, Color("d9a544"))


## Standplatz daneben, auf der Seite, von der jemand kommt.
func beside(terrain: Terrain, from: Vector2) -> Vector2:
	var way := (from - at).normalized() if from.distance_to(at) > 0.5 else Vector2.DOWN
	for turn: float in [0.0, 0.6, -0.6, 1.2, -1.2, 2.0, -2.0, PI]:
		var q := at + way.rotated(turn) * 5.0
		if terrain.walkable(q):
			return q
	return at


func reset() -> void:
	lit = false
	work = 0.0
	look()


func look() -> void:
	for f in _flames:
		f.visible = lit
	_glow.visible = lit


## Liefert 1, wenn die Schale gerade angezuendet wurde, -1, wenn sie geloescht wurde, sonst 0.
func step(delta: float, squads: Array[Squad]) -> int:
	_t += delta
	if lit:
		for i in _flames.size():
			var q := 1.0 + 0.16 * sin(_t * (7.0 + 2.3 * i) + at.x + i * 1.9)
			_flames[i].scale = Vector3(1.0 / sqrt(q), q, 1.0 / sqrt(q)) * (0.62 if lamp else 1.0)
		if lamp:
			return 0
	var mine := Squad.EVIL if lit else Squad.GOOD
	var speed := 0.0
	for s in squads:
		if s.dead:
			continue
		var d := s.pos.distance_to(at)
		if s.side != mine:
			if d < FREE:
				speed = -1.0
				break
			continue
		if d > NEAR or s.fighting or s.combat_t > 0.0 or s.kind == "wagon" or s.stats.has("machine") or s.post:
			continue
		if s.kind == "captain":
			speed = 10.0 / maxf(delta, 0.01)
		elif s.path.is_empty() and s.foe == null:
			speed = maxf(speed, QUENCH if lit else KINDLE)
	if speed <= 0.0:
		work = maxf(work - delta * 0.25, 0.0)
		return 0
	work += speed * delta
	if work < 1.0:
		return 0
	work = 0.0
	lit = not lit
	look()
	return 1 if lit else -1

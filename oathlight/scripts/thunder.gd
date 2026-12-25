class_name Thunder
extends Node3D
## Gewitter auf der Salzebene. Blitze schlagen nur an den hohen Salzsaeulen ein und kuendigen sich dort an.
## Wer dann daneben steht, wird verletzt, egal auf welcher Seite. Jeder Blitz zeigt kurz alle Feinde.

const REACH := 10.0 # so weit um die Saeule trifft der Blitz
const WARN := 4.5 # so lange leuchtet sie vorher
const SHOW := 4.0 # so lange sind danach alle Feinde zu sehen
const HARM := 0.3 # Anteil der vollen Lebenspunkte, den ein Trupp verliert
const SINGLE := 75.0 # Schaden an einzelnen Figuren

var mission: Mission
var pillars: Array[Vector2] = []
var every := 21.0
var next_t := 14.0
var mark := -1 # Saeule, die gerade leuchtet
var left := 0.0
var show_t := 0.0
var flash := 0.0
var strikes := 0
var hits := 0 # getroffene Trupps der Horde
var _since := 9.0
var _bolt := MeshInstance3D.new()
var _glow := MeshInstance3D.new()
var _ring := MeshInstance3D.new()
var _luck := RandomNumberGenerator.new()


func setup(of: Mission) -> void:
	mission = of
	var t := mission.terrain
	pillars.assign(mission.level["pillars"])
	_luck.seed = mission.level["seed"]
	for i in pillars.size():
		_raise(pillars[i], i)
		t._fell(pillars[i], 8.0)
		t.block(pillars[i], 2.2)
	_glow.mesh = _shape(1.07, _light(Color(0.75, 0.9, 1.0, 0.55)))
	_ring.mesh = _circle(REACH, 0.6, _light(Color(1.0, 0.86, 0.35, 0.9)))
	for n: MeshInstance3D in [_bolt, _glow, _ring]:
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.visible = false
		add_child(n)


func start() -> void:
	every = 21.0
	next_t = 14.0
	mark = -1
	left = 0.0
	show_t = 0.0
	flash = 0.0
	strikes = 0
	hits = 0
	_since = 9.0
	_luck.seed = mission.level["seed"]
	_draw()


static func _light(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = color
	return m


static func _circle(r: float, wide: float, mat: Material) -> Mesh:
	var kit := MeshKit.new()
	for i in 48:
		var a := Vector3(sin(i * TAU / 48.0), 0, cos(i * TAU / 48.0))
		var b := Vector3(sin((i + 1) * TAU / 48.0), 0, cos((i + 1) * TAU / 48.0))
		kit.tri(a * (r - wide), a * r, b * r, Color.WHITE)
		kit.tri(a * (r - wide), b * r, b * (r - wide), Color.WHITE)
	return kit.build(mat)


## Eine Salzsaeule aus versetzten Stufen mit schmaler Spitze.
static func _shape(big: float, mat: Material) -> Mesh:
	var kit := MeshKit.new()
	var pale := [Color("fbf4ee"), Color("f1d6d6"), Color("e4e9f6"), Color("fbf4ee"), Color("f6dfd2")]
	var y := -0.4
	for i in 5:
		var r := (2.3 - i * 0.4) * big
		var tall := 2.6 - i * 0.1
		kit.cone(Vector3(0.22 * sin(i * 2.3), y + tall / 2.0, 0.18 * cos(i * 1.7)), r, r * 0.78, tall, 7, pale[i])
		y += tall - 0.15
	kit.cone(Vector3(0.1, y + 1.1, 0.1), 0.62 * big, 0.0, 2.6, 6, Color("ffffff"))
	for i in 5:
		var a := i * TAU / 5.0 + 0.5
		kit.cone(Vector3(cos(a) * 2.3, 0.7 + 0.25 * (i % 2), sin(a) * 2.3), 0.75 * big, 0.06, 2.0 + 0.7 * (i % 2), 5, pale[i].darkened(0.05))
	return kit.build(mat)


func _raise(at: Vector2, i: int) -> void:
	var n := MeshInstance3D.new()
	n.mesh = _shape(1.0, MeshKit.paint_material())
	n.position = _ground(at)
	n.rotation.y = i * 1.3
	add_child(n)


func _ground(at: Vector2) -> Vector3:
	return Vector3(at.x, mission.terrain.height(at.x, at.y), at.y)


func step(delta: float) -> void:
	_since += delta
	show_t = maxf(show_t - delta, 0.0)
	# Zwei schnelle Zuckungen, dann klingt das Licht ab
	flash = maxf(1.0 - _since / 0.16, 0.0) + 0.7 * maxf(1.0 - absf(_since - 0.3) / 0.12, 0.0) + 0.25 * maxf(1.0 - _since / 1.2, 0.0)
	flash = minf(flash, 1.0)
	if mark >= 0:
		left -= delta
		if left <= 0.0:
			_strike()
	else:
		next_t -= delta
		if next_t <= 0.0:
			_choose()
	mission.battle.flare = show_t > 0.0
	_draw()


## Meist trifft es dort, wo gerade jemand steht.
func _choose() -> void:
	var busy: Array[int] = []
	for i in pillars.size():
		if mission.battle.squads.any(func(s: Squad) -> bool: return not s.dead and s.pos.distance_to(pillars[i]) < REACH + 14.0):
			busy.append(i)
	mark = busy[_luck.randi() % busy.size()] if not busy.is_empty() and _luck.randf() < 0.65 else _luck.randi_range(0, pillars.size() - 1)
	left = WARN
	if mission.battle.nearby(pillars[mark], REACH + 8.0, Squad.GOOD) > 0:
		Sound.play("knistern", pillars[mark], 1.3)
	else:
		Sound.play("knistern", pillars[mark], 0.6)


func _strike() -> void:
	var at := pillars[mark]
	mark = -1
	next_t = every * _luck.randf_range(0.75, 1.25)
	show_t = SHOW
	strikes += 1
	_since = 0.0
	Sound.play("donner", at, 1.4)
	_bolt.mesh = _fork()
	_bolt.position = _ground(at) + Vector3(0, 12.0, 0)
	for s: Squad in mission.battle.squads.duplicate():
		if s.dead or s.truce == Squad.DUEL or s.pos.distance_to(at) > REACH:
			continue
		s.shaken_t = maxf(s.shaken_t, 2.5)
		mission.battle._wound(s, SINGLE if s._full == 1 else s._full * float(s.stats["hp"]) * HARM)
		if s.side == Squad.EVIL:
			hits += 1
			if s.dead or hits == 1:
				mission.news.emit(tr("Der Blitz trifft die Horde!"))
		elif not s.ally:
			mission.news.emit(tr("%s: vom Blitz getroffen! Haltet Abstand, wenn eine Salzsäule leuchtet.") % tr(s.stats["name"]))


## Gezackter Blitz mit zwei Aesten.
func _fork() -> Mesh:
	var kit := MeshKit.new()
	var lines := [[Vector3.ZERO, 13, 0.34, 1.0], [Vector3(0, 14, 0), 6, 0.18, 2.0], [Vector3(0, 24, 0), 5, 0.16, -2.2]]
	for l: Array in lines:
		var p: Vector3 = l[0]
		for i in l[1]:
			var q := p + Vector3(_luck.randf_range(-2.2, 2.2) + (l[3] if l[3] != 1.0 else 0.0), 3.6, _luck.randf_range(-1.4, 1.4))
			if l[3] != 1.0:
				q.y = p.y + 2.0
			for side: Vector3 in [Vector3(l[2], 0, 0), Vector3(0, 0, l[2])]:
				kit.tri(p - side, p + side, q + side, Color.WHITE)
				kit.tri(p - side, q + side, q - side, Color.WHITE)
			p = q
	return kit.build(_light(Color("f4f8ff")))


func _draw() -> void:
	_bolt.visible = _since < 0.14 or (_since > 0.2 and _since < 0.42)
	_glow.visible = mark >= 0
	_ring.visible = mark >= 0
	if mark < 0:
		return
	var part := 1.0 - left / WARN
	var beat := 0.5 + 0.5 * sin(left * (6.0 + 10.0 * part))
	_glow.position = _ground(pillars[mark])
	_glow.rotation.y = mark * 1.3
	(_glow.mesh.surface_get_material(0) as StandardMaterial3D).albedo_color.a = 0.25 + 0.55 * beat
	_ring.position = _ground(pillars[mark]) + Vector3(0, 0.55, 0)
	_ring.scale = Vector3(1, 1, 1) * lerpf(1.25, 1.0, smoothstep(0.0, 0.25, part))
	(_ring.mesh.surface_get_material(0) as StandardMaterial3D).albedo_color.a = 0.45 + 0.5 * beat


func restored() -> void:
	_draw()

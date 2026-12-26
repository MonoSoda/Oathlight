class_name Moor
extends Node3D
## Kapitel 8: Vharoths alter Turm im Moor. Nebelbaenke wandern, wer darin steht, ist unsichtbar.
## Drei Wachlaternen vertreiben die Dunkelheit um den Turm. Dort zeigt Qarrith sich viermal zugleich,
## und seine Sprueche verraten, wo er wirklich steht.

enum {LAMPS, ROAD, MASKS, OPEN, DONE}

const GLOOM := [0.0, 34.0, 44.0, 54.0] # Halbmesser der Dunkelheit, je nachdem wie viele Laternen fehlen
const NEAR := 40.0 # so nah am Turm beginnt der Kampf
const DRIFT := 1.9 # so schnell ziehen die Baenke, langsamer als jeder Trupp
const STRIDE := 7.0 # so weit rutscht die Raupe mit jedem Schub
const SLIDE := 0.6 # Anteil der Zeit, in der sie rutscht, sonst ruht sie
const LAG := 0.13 # um so viel spaeter folgt der naechste Ballen
const SCOUTS := 2 # die ersten Ballen sind nur Vorboten
const MIDDLE := 3
# Ballen von vorn nach hinten: Abstand zur Mitte und Halbmesser (mal Groesse der Bank), Dichte, Schichten
const PARTS := [[2.02, 0.20, 1.9, 2], [1.66, 0.29, 1.7, 2], [0.95, 0.66, 1.15, 2], [0.0, 0.88, 1.0, 3], [-0.98, 0.64, 1.1, 2]]
const ROUNDS := 3
const TALK := 13.0 # alle so viele Sekunden plappert er
const VEIL := 15.0 # so gross ist die Dunkelheit, die er wirft
const WARN := 7.0 # so lange vorher verraet er, wohin
const LAST := 9.0 # so lange bleibt sie liegen
const EVERY := 25.0
const BLOW := 0.16 # Anteil des Lebens, den sie kostet
const PLACES := ["Weide", "Brunnen", "Steine", "Kahn"]
# Je Platz: Woran man den echten erkennt
const HINTS := [
	["Qarrith: „Ihr findet mich nie. Au! Schon wieder ein Zweig im Gesicht.“", "Qarrith: „Hier hängt alles so traurig herunter. Oh, das war ein Hinweis, oder?“"],
	["Qarrith: „Ratet nur! Ich lehne hier ganz bequem am Rand. Es geht erstaunlich tief hinunter.“", "Qarrith: „Hallo-o! Hört ihr das Echo? Vergesst bitte, dass ihr es gehört habt.“"],
	["Qarrith: „Sucht in Ruhe. Ich lese solange, wer hier begraben liegt.“", "Qarrith: „So viele Namen, und alle in Granit gemeißelt. Das bleibt aber unter uns.“"],
	["Qarrith: „Ich bin überall! Nur meine Füße sind nass, und alles schaukelt so.“", "Qarrith: „Hat jemand ein Ruder? Nein? Dann habe ich auch nichts gesagt.“"],
]
const WARNS := [
	"Qarrith: „An der Weide würde ich jetzt nicht stehen bleiben. Ach, warum sage ich das immer?“",
	"Qarrith: „Gleich wird es am Brunnen sehr dunkel. Das sollte eine Überraschung sein.“",
	"Qarrith: „Bitte alle bei den Steinen bleiben! Nein, wartet, das war zu auffällig.“",
	"Qarrith: „Ich ziele auf den Kahn. Auf gar nichts, meine ich. Auf gar nichts!“",
]
const SORRY := [
	"Das Abbild platzt, und ein Trupp der Horde steht da. Qarrith: „Verzeihung, das war ich gar nicht.“",
	"Wieder nur ein Abbild! Qarrith: „Es tut mir wirklich leid. Und die da sind gar nicht nett.“",
	"Falsch geraten, und die Horde ist da. Qarrith: „Ich hätte lauter sprechen sollen. Entschuldigung.“",
]
const FOUND := [
	"Das ist der echte Qarrith! „Ihr habt mir zugehört? Das macht sonst nie jemand.“",
	"Gefunden! Qarrith: „Ich rede zu viel. Das sagt Vharoth auch immer.“",
	"Ihr habt ihn! Qarrith: „Schon wieder? Na gut, das war jetzt wirklich meine Schuld.“",
]

var mission: Mission
var lamps: Array[Brazier] = []
var boss: Squad
var fakes: Array[Squad] = []
var stage := LAMPS
var met := false
var turn := 1 # die wievielte Runde
var spots: Array[int] = [] # Platz des echten, dann die der Abbilder
var hint := 0
var talk_t := 0.0
var veil_t := EVERY
var veil_i := -1 # Platz, den die Dunkelheit trifft
var veil_left := 0.0 # bis sie faellt
var veil_stay := 0.0 # so lange liegt sie noch
var wrong := 0
var right := 0
var quick := 0 # beim ersten Versuch gefunden
var misses := 0 # Fehlgriffe in dieser Runde
var ran := 0.0 # so weit sind die Baenke gezogen
var held := true
var _banks: Array = [] # je Bank: Weg, Laenge, Groesse, Ballen
var _dark := MeshInstance3D.new()
var _veil := MeshInstance3D.new()
var _sign := MeshInstance3D.new()
var _shut := [] # gesperrte Felder je Wegenetz
var _r := 0.0
var _puff := CPUParticles3D.new()
var _wisps: Array[MeshInstance3D] = [] # Lichtschein an den vier Plaetzen


func setup(of: Mission) -> void:
	mission = of
	_build()
	for name_: String in mission.level["bowls"]:
		var b := Brazier.new()
		b.lamp = true
		mission.add_child(b)
		b.setup(mission.terrain, name_, mission.level["bowls"][name_])
		lamps.append(b)
	for route: Array in mission.level["banks"]:
		_make_bank(route)
	_dark = _cloud(1.0, Color("1c1438"), 1.0, 5, 2.6)
	_veil = _cloud(VEIL, Color("241446"), 0.9, 4, 1.5)
	_sign.mesh = Thunder._circle(VEIL, 0.6, Thunder._light(Color(0.72, 0.4, 1.0, 0.9)))
	_sign.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_sign)
	for i in PLACES.size():
		var w := MeshInstance3D.new()
		w.mesh = Thunder._circle(7.0, 7.0, Thunder._light(Color(0.66, 0.42, 1.0, 0.20)))
		w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		w.position = _ground(place(i), 0.8)
		add_child(w)
		_wisps.append(w)
	var dot := QuadMesh.new()
	dot.size = Vector2(0.6, 0.6)
	dot.material = Thunder._light(Color("b98cff"))
	(dot.material as StandardMaterial3D).billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_puff.mesh = dot
	_puff.amount = 44
	_puff.lifetime = 1.2
	_puff.one_shot = true
	_puff.explosiveness = 0.95
	_puff.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_puff.emission_sphere_radius = 1.5
	_puff.direction = Vector3.UP
	_puff.spread = 80.0
	_puff.gravity = Vector3(0, 1.0, 0)
	_puff.initial_velocity_min = 2.0
	_puff.initial_velocity_max = 6.0
	_puff.emitting = false
	add_child(_puff)


func tower() -> Vector2:
	return mission.level["tower"]


func place(i: int) -> Vector2:
	return mission.level["masks"][i]


func burning() -> int:
	return lamps.filter(func(b: Brazier) -> bool: return b.lit).size()


func _ground(p: Vector2, up := 0.0) -> Vector3:
	return Vector3(p.x, maxf(mission.terrain.height(p.x, p.y), Terrain.WATER) + up, p.y)


## Flache Schwaden uebereinander, gleiche Bauart wie die festen Baenke.
func _cloud(radius: float, tint: Color, thick: float, layers: int, gap: float) -> MeshInstance3D:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://scripts/fog.gdshader")
	mat.set_shader_parameter("tint", tint)
	mat.set_shader_parameter("thick", thick)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for layer in layers:
		for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
			var p := (c * 2.0 - Vector2.ONE) * radius * 1.15
			st.set_uv(c)
			st.set_uv2(Vector2(layer, 0))
			st.add_vertex(Vector3(p.x, 0.9 + layer * gap, p.y))
	st.set_material(mat)
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m


func _make_bank(route: Array) -> void:
	var line: Array = route.slice(1)
	line.append(line[0])
	var long := 0.0
	for i in line.size() - 1:
		long += (line[i] as Vector2).distance_to(line[i + 1])
	var r: float = route[0]
	var clouds: Array[MeshInstance3D] = []
	for part: Array in PARTS:
		clouds.append(_cloud(r * part[1], Color("8fa3cf"), part[2], part[3], 1.5))
	_banks.append({"line": line, "long": long, "r": r, "clouds": clouds})


## Ort auf dem Rundweg einer Bank, far Meter hinter ihrem Anfang.
func _along(b: Dictionary, far: float) -> Vector2:
	far = fposmod(far, b["long"])
	for i in b["line"].size() - 1:
		var step_: float = b["line"][i].distance_to(b["line"][i + 1])
		if far <= step_:
			return b["line"][i].lerp(b["line"][i + 1], far / step_)
		far -= step_
	return b["line"][0]


## Schub fuer Schub: Jeder Ballen wartet kurz und rutscht dann nach, vorn zuerst, wie eine Raupe.
func _crawl(late: float) -> float:
	var u := ran / STRIDE - late
	return (floorf(u) + smoothstep(1.0 - SLIDE, 1.0, u - floorf(u)) + late) * STRIDE


## Ein Ballen der Raupe: Ort und Halbmesser.
func _part(i: int, k: int) -> Vector3:
	var b: Dictionary = _banks[i]
	var p := _along(b, _crawl(k * LAG) + PARTS[k][0] * b["r"])
	return Vector3(p.x, p.y, b["r"] * PARTS[k][1])


## Die Mitte einer Bank.
func bank(i: int) -> Vector3:
	return _part(i, MIDDLE)


## Alle Ballen, die verbergen. Die kleinen Schwaden davor zeigen nur die Richtung.
func body(i: int) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for k in range(SCOUTS, PARTS.size()):
		out.append(_part(i, k))
	return out


## Die kleinen Schwaden, die der Bank vorauskriechen.
func scouts(i: int) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for k in SCOUTS:
		out.append(_part(i, k))
	return out


func banks() -> int:
	return _banks.size()


func _place_banks() -> void:
	mission.terrain.drift.clear()
	for i in _banks.size():
		mission.terrain.drift.append_array(body(i))
		for k in PARTS.size():
			var at := _part(i, k)
			var cloud: MeshInstance3D = _banks[i]["clouds"][k]
			cloud.position = _ground(Vector2(at.x, at.y))
			# Beim Nachrutschen zieht sich der Ballen zusammen und wird hoeher
			var u := fposmod(ran / STRIDE - k * LAG, 1.0)
			var hump := sin(PI * clampf((u - 1.0 + SLIDE) / SLIDE, 0.0, 1.0))
			cloud.scale = Vector3(1.0 - 0.10 * hump, 1.0 + 0.7 * hump, 1.0 - 0.10 * hump)
	if veil_stay > 0.0:
		var v := place(veil_i)
		mission.terrain.drift.append(Vector3(v.x, v.y, VEIL))


## Turm, die vier Plaetze und tote Baeume.
func _build() -> void:
	var t := mission.terrain
	var k := MeshKit.new()
	var stone := Color("6f6c86")
	var at := _ground(tower(), -0.4)
	k.cone(at + Vector3(0, 1.0, 0), 7.6, 6.6, 2.6, 12, stone.darkened(0.25))
	k.cone(at + Vector3(0, 9.0, 0), 5.6, 4.6, 14.0, 12, stone)
	k.cone(at + Vector3(0, 6.4, 0), 5.55, 5.35, 0.8, 12, stone.lightened(0.14))
	k.cone(at + Vector3(0, 12.0, 0), 5.1, 5.0, 0.8, 12, stone.lightened(0.14))
	k.cone(at + Vector3(0, 16.6, 0), 4.7, 6.1, 1.4, 12, stone.darkened(0.12))
	k.cone(at + Vector3(0, 17.6, 0), 6.1, 6.1, 0.7, 12, stone.lightened(0.06))
	for i in 12:
		if i in [2, 3, 7]:
			continue # hier ist die Krone eingestuerzt
		var a := i * TAU / 12.0
		k.box(at + Vector3(cos(a) * 5.4, 18.8 - 0.3 * (i % 3), sin(a) * 5.4), Vector3(1.5, 2.0, 1.5), stone.lightened(0.05 * (i % 2)))
	k.box(at + Vector3(0, 3.4, 5.9), Vector3(3.2, 5.0, 1.2), stone.lightened(0.2))
	k.box(at + Vector3(0, 3.0, 6.4), Vector3(2.0, 4.0, 0.5), Color("15101f"))
	for y: float in [8.8, 14.2]:
		k.box(at + Vector3(0, y, 5.0 - (y - 8.0) * 0.07), Vector3(1.0, 2.0, 0.5), Color("15101f"))
	# Das erloschene Wachfeuer
	k.cone(at + Vector3(0, 18.6, 0), 0.9, 2.2, 1.6, 8, Color("3d3a4c"))
	k.cone(at + Vector3(0, 19.4, 0), 1.9, 1.4, 0.2, 8, Color("16131f"))
	for i in 9:
		var p := tower() + Vector2.from_angle(i * 2.4) * (8.6 + 2.4 * (i % 3))
		k.box(_ground(p, 0.4), Vector3(1.3 + 0.4 * (i % 2), 1.0, 1.2), stone.darkened(0.1 * (i % 3)))
	t.block(tower(), 6.6)
	var wood := Color("4a3b3f")
	# Weide
	var w := place(0) + Vector2(-5.5, -5.5)
	var g := _ground(w)
	k.cone(g + Vector3(0, 3.0, 0), 1.3, 0.7, 6.4, 7, wood)
	for i in 34:
		var a := i * 2.4
		var far := 1.6 + 3.2 * sqrt((i + 1) / 34.0)
		var long := 3.4 + 2.2 * fposmod(i * 0.37, 1.0)
		k.cone(g + Vector3(cos(a) * far, 7.0 - far * 0.35 - long / 2.0, sin(a) * far), 0.1, 0.42, long, 4, [Color("5c8248"), Color("76964f"), Color("4a6f45")][i % 3])
	k.cone(g + Vector3(0, 6.6, 0), 4.9, 3.2, 1.0, 10, Color("5c8248"))
	k.cone(g + Vector3(0, 7.7, 0), 3.2, 0.9, 1.3, 9, Color("76964f"))
	t.block(w, 1.6)
	# Brunnen
	w = place(1) + Vector2(-5.5, -4.5)
	g = _ground(w)
	k.cone(g + Vector3(0, 0.9, 0), 2.4, 2.2, 1.9, 10, stone.lightened(0.18))
	k.cone(g + Vector3(0, 1.9, 0), 1.7, 1.7, 0.1, 10, Color("101725"))
	for side: float in [-1.9, 1.9]:
		k.box(g + Vector3(side, 2.8, 0), Vector3(0.35, 4.0, 0.35), wood)
	k.box(g + Vector3(0, 4.3, 0), Vector3(4.2, 0.3, 0.3), wood)
	k.cone(g + Vector3(0, 5.4, 0), 3.3, 0.3, 1.8, 4, Color("7a4a4a"))
	k.box(g + Vector3(0, 3.0, 0), Vector3(0.8, 0.8, 0.8), Color("8a6a48"))
	t.block(w, 2.4)
	# Grabsteine
	for i in 7:
		w = place(2) + Vector2(-7.0 + i * 2.6, -6.0 - 1.8 * (i % 2))
		g = _ground(w)
		var high := 2.4 + 0.9 * (i % 3)
		k.box(g + Vector3(0, high / 2.0, 0), Vector3(1.6, high, 0.6), stone.lightened(0.22 - 0.05 * (i % 3)))
		k.cone(g + Vector3(0, high + 0.2, 0), 0.8, 0.45, 0.6, 6, stone.lightened(0.26))
		for line in 3:
			k.box(g + Vector3(0, high * (0.4 + 0.18 * line), 0.33), Vector3(1.0 - 0.2 * line, 0.12, 0.06), stone.darkened(0.35))
		t.block(w, 0.9)
	# Kahn
	w = place(3) + Vector2(5.0, -5.0)
	g = _ground(w, 0.2)
	k.cone(g + Vector3(0, 0.02, 0), 5.2, 5.2, 0.05, 14, Color("1d3346"))
	for i in 7:
		var far := (i - 3) / 3.0
		var half := 1.5 * sqrt(1.05 - far * far)
		k.box(g + Vector3(far * 3.6, 0.35, 0), Vector3(1.15, 0.25, half * 2.0), Color("5b3f30"))
		for side: float in [-1.0, 1.0]:
			k.box(g + Vector3(far * 3.6, 0.85 + 0.5 * far * far, half * side), Vector3(1.2, 1.0, 0.22), Color("8a6242").darkened(0.12 * (i % 2)))
	k.box(g + Vector3(-0.8, 1.0, 0), Vector3(0.6, 0.2, 2.7), Color("a57a52"))
	t.block(w, 3.6)
	# Kahle Baeume und Schilf im ganzen Moor
	var rng := RandomNumberGenerator.new()
	rng.seed = mission.level["seed"] + 9
	var trees := 0
	for i in 1500:
		var p := Vector2(rng.randf_range(14.0 - Terrain.HALF, Terrain.HALF - 14.0), rng.randf_range(14.0 - Terrain.HALF, Terrain.HALF - 14.0))
		if t.near_road(p, 5.0) or t.trail_dist(p) < 5.0 or t._special(p, 0.0) or p.distance_to(t.start) < 22.0 or t.places.any(func(v: Vector2) -> bool: return p.distance_to(v) < 25.0) or t.in_forest(p) or t.near_cliff(p):
			continue
		g = _ground(p)
		if t.height(p.x, p.y) < 0.35:
			for q in 5:
				var o := Vector3(rng.randf_range(-1.6, 1.6), 0.7, rng.randf_range(-1.6, 1.6))
				k.cone(g + o, 0.1, 0.03, 2.2, 4, Color("7f8f5a"))
				if q % 2 == 0:
					k.cone(g + o + Vector3(0, 0.9, 0), 0.2, 0.2, 0.7, 5, Color("6b442e"))
		elif trees < 70 and i % 4 == 0 and t.walkable(p):
			if t._loners.any(func(l: Array) -> bool: return l[2].distance_to(p) < 4.0):
				continue
			trees += 1
			var tone := Color("574a56").lightened(rng.randf() * 0.12)
			var high := rng.randf_range(4.5, 7.5)
			k.cone(g + Vector3(0, high / 2.0, 0), 0.6, 0.16, high, 6, tone)
			for q in 4:
				var a := rng.randf() * TAU
				var foot := g + Vector3(0, high * (0.45 + 0.13 * q), 0)
				var tip := foot + Vector3(cos(a) * 2.2, 1.3, sin(a) * 2.2)
				var wide := Vector3(-sin(a), 0, cos(a)) * 0.17
				k.tri(foot - wide, tip, foot + wide, tone)
				k.tri(foot + wide, tip, foot - wide, tone)
				k.tri(foot - Vector3(0, 0.2, 0), tip, foot + Vector3(0, 0.2, 0), tone)
				k.tri(foot + Vector3(0, 0.2, 0), tip, foot - Vector3(0, 0.2, 0), tone)
			t.block(p, 0.8)
	var body := MeshInstance3D.new()
	body.mesh = k.build(MeshKit.paint_material())
	add_child(body)


func start() -> void:
	for b in lamps:
		b.reset()
	stage = LAMPS
	met = false
	turn = 1
	spots.clear()
	fakes.clear()
	boss = null
	hint = 0
	talk_t = 0.0
	veil_t = EVERY
	veil_i = -1
	veil_left = 0.0
	veil_stay = 0.0
	wrong = 0
	right = 0
	quick = 0
	misses = 0
	ran = 0.0
	held = true
	_close()
	_draw()


## Sperrt den Boden unter der Dunkelheit oder gibt ihn wieder frei.
func _close() -> void:
	var t := mission.terrain
	for a: Array in _shut:
		a[0].set_point_solid(a[1], false)
	_shut.clear()
	_r = GLOOM[lamps.size() - burning()]
	if _r <= 0.0:
		return
	var mid := t.cell_of(tower())
	var n := ceili(_r / Terrain.CELL)
	for net: AStarGrid2D in [t.grid, t.outer, t.meadow]:
		for z in range(-n, n + 1):
			for x in range(-n, n + 1):
				var c := mid + Vector2i(x, z)
				if net.is_in_boundsv(c) and t.cell_pos(c).distance_to(tower()) < _r and not net.is_point_solid(c):
					net.set_point_solid(c)
					_shut.append([net, c])


func step(delta: float) -> void:
	ran += DRIFT * delta
	for b in lamps:
		if b.step(delta, mission.battle.squads) > 0:
			_lit(b)
	var r := mission.friend()
	if r and r.kind == "rauna":
		if held and r.raging():
			mission.news.emit(tr("Rauna ist allein und verliert die Kontrolle! Schickt einen Trupp oder Tarin zu ihr."))
		held = not r.raging()
	if stage in [MASKS, OPEN]:
		mission._raid_t = maxf(mission._raid_t, 30.0) # solange kommt nur, was Qarrith ruft
	match stage:
		ROAD:
			var c := mission.captain()
			if c and c.inside == null and c.pos.distance_to(tower()) < NEAR:
				_meet()
		MASKS:
			_guess(delta)
			_shade(delta)
		OPEN:
			boss.spotted_t = 1.0 # er bleibt zu sehen, auch wenn eure Trupps zurueckweichen
			_shade(delta)
			if boss.hp <= boss.floor_hp:
				_slip()
	_draw()


func _lit(b: Brazier) -> void:
	Sound.play("eidlicht", b.at)
	_close()
	if burning() < lamps.size():
		mission.news.emit(tr("Die Laterne brennt: %s! Die Dunkelheit um den Turm weicht zurück (%d von %d). Und die Horde hat es gesehen.") % [tr(b.title), burning(), lamps.size()])
		mission._storm([["goblin", "undead"], ["imp", "orc"]][burning() - 1], mission.level["gates_moor"])
		return
	stage = ROAD
	mission.scene.emit("laternen")
	mission.news.emit(tr("Alle drei Laternen brennen, der Weg ist frei. Führt Tarin zum Turm!"))


func _meet() -> void:
	stage = MASKS
	met = true
	boss = mission.spawn.call("qarrith", place(1), 0.0)
	boss.floor_hp = _floor()
	mission.scene.emit("turm")
	_show()


func _floor() -> float:
	return maxf(1.0, float(boss.stats["hp"]) * (1.0 - turn / float(ROUNDS)))


## Alle vier tauchen auf, einer davon ist echt.
func _show() -> void:
	stage = MASKS
	misses = 0
	talk_t = 3.0
	hint = randi() % 2
	veil_t = maxf(veil_t, 16.0)
	var before := spots[0] if not spots.is_empty() else -1
	spots.assign([0, 1, 2, 3])
	spots.shuffle()
	if spots[0] == before:
		spots.reverse()
	_stand(boss, spots[0])
	fakes.clear()
	for i in 3:
		var f: Squad = mission.spawn.call("qarrith", place(spots[i + 1]), 0.0)
		f.set_meta("fake", true)
		f.hp = boss.hp
		_stand(f, spots[i + 1])
		fakes.append(f)
	if turn > 1:
		mission._storm([["imp"], ["imp", "undead"]][turn - 2], mission.level["gates_moor"])
	mission.news.emit(tr("Vier Qarriths, aber nur einer ist echt. Hört genau zu, was er sagt, und schickt dann einen Trupp auf den richtigen."))


func _stand(s: Squad, i: int) -> void:
	s.truce = Squad.PEACE
	s.pos = place(i)
	s._men[0] = s.pos
	s.home = s.pos
	s.path.clear()
	s.foe = null
	s.chasing = false
	s.fighting = false
	s.combat_t = 0.0
	s.burn_t = 0.0
	s.yaw = 0.0
	s.stand_yaw = 0.0
	s.spotted_t = 1.0
	s._place(0.0)
	_burst(s.pos)


func _burst(p: Vector2) -> void:
	_puff.position = _ground(p, 1.6)
	_puff.restart()


func figures() -> Array[Squad]:
	var out: Array[Squad] = []
	if is_instance_valid(boss) and not boss.dead:
		out.append(boss)
	for f in fakes:
		if is_instance_valid(f) and not f.dead:
			out.append(f)
	return out


func _guess(delta: float) -> void:
	for f in figures():
		f.spotted_t = 1.0 # er will gesehen werden
		for s in mission.battle.squads:
			if s.side != Squad.GOOD or s.dead or s.foe != f:
				continue
			if s.pos.distance_to(f.pos) < maxf(9.0, mission.battle.range_of(s)):
				if f == boss:
					_reveal()
					return
				_pop(f)
				break
	talk_t -= delta
	if talk_t <= 0.0 and veil_left <= 0.0:
		talk_t = TALK
		hint += 1
		Sound.play("horde_ruf", boss.pos, 1.7)
		mission.news.emit(tr(riddle()))


## Der Spruch, der den echten verraet.
func riddle() -> String:
	return HINTS[spots[0]][hint % 2]


func _pop(f: Squad) -> void:
	wrong += 1
	misses += 1
	_burst(f.pos)
	Sound.play("erwecken", f.pos, 1.3)
	_vanish(f)
	var kinds: Array = [["undead"], ["orc"], ["orc"]][turn - 1]
	for i in kinds.size():
		var s: Squad = mission.spawn.call(kinds[i], mission._free_near(f.pos + Vector2(i * 7.0, 0)), 0.0)
		s.home = s.pos
	talk_t = 5.0
	mission.news.emit(tr(SORRY[(wrong - 1) % SORRY.size()]))


func _vanish(f: Squad) -> void:
	for s in mission.battle.squads:
		if s.foe == f:
			s.foe = null
			s.forced = false
			s.path.clear()
	f.dead = true # loest sich auf, ohne Gefallene


func _reveal() -> void:
	stage = OPEN
	right += 1
	quick += int(misses == 0)
	for f in figures():
		if f != boss:
			_vanish(f)
	fakes.clear()
	boss.truce = Squad.NONE
	boss.stand_yaw = NAN
	_burst(boss.pos)
	Sound.play("eidlicht", boss.pos)
	mission.news.emit(tr(FOUND[turn - 1]))


func _slip() -> void:
	_burst(boss.pos)
	Sound.play("erwecken", boss.pos, 1.4)
	for s in mission.battle.squads:
		if s.foe == boss:
			s.foe = null
			s.chasing = false
			s.forced = false
			s.path.clear()
	if turn >= ROUNDS:
		_beaten()
		return
	turn += 1
	boss.floor_hp = _floor()
	_show()


func _beaten() -> void:
	stage = DONE
	veil_left = 0.0
	veil_stay = 0.0
	boss.truce = Squad.PEACE
	boss.foe = null
	boss.path.clear()
	for s in mission.battle.squads:
		if s.side == Squad.EVIL and s != boss:
			s.dead = true
	mission.scene.emit("wachbuch")
	mission._end(true, tr("Sieg! Das Wachbuch gehört dem Bund. Auf seiner letzten Seite steht Tarins Name, und jetzt wisst ihr, was Vharoth vorhat."))


## Er wirft Dunkelheit auf einen der vier Plaetze. Vorher verspricht er sich.
func _shade(delta: float) -> void:
	veil_stay = maxf(veil_stay - delta, 0.0)
	if veil_left > 0.0:
		veil_left -= delta
		if veil_left <= 0.0:
			_drop()
		return
	veil_t -= delta
	if veil_t > 0.0:
		return
	veil_t = EVERY
	veil_left = WARN
	veil_stay = 0.0
	var most := 0
	var c := mission.captain()
	veil_i = 0
	for i in PLACES.size():
		if c and place(i).distance_to(c.pos) < place(veil_i).distance_to(c.pos):
			veil_i = i
	for i in PLACES.size():
		var n := mission.battle.nearby(place(i), VEIL, Squad.GOOD)
		if n > most:
			most = n
			veil_i = i
	Sound.play("horde_ruf", place(veil_i), 1.5)
	mission.news.emit(tr(WARNS[veil_i]))


func _drop() -> void:
	veil_stay = LAST
	talk_t = maxf(talk_t, 4.0)
	Sound.play("erwecken", place(veil_i), 0.7)
	var hit := 0
	for s in mission.battle.squads:
		if s.side == Squad.GOOD and not s.dead and s.pos.distance_to(place(veil_i)) < VEIL:
			s.hurt(s.cap() * BLOW)
			s.shaken_t = maxf(s.shaken_t, 2.5)
			hit += 1
	if hit > 0:
		mission.news.emit(tr("Die Dunkelheit fällt auf eure Trupps! Qarrith verrät vorher, wohin sie kommt. Zieht euch rechtzeitig zurück."))


func _draw() -> void:
	_place_banks()
	_dark.visible = _r > 0.0
	for w in _wisps:
		w.visible = stage == MASKS
	_dark.position = _ground(tower())
	_dark.scale = Vector3(_r, 1.0, _r)
	_veil.visible = veil_stay > 0.0 or (veil_left > 0.0 and veil_left < 2.5)
	_sign.visible = veil_left > 0.0 and veil_left < 2.5
	if veil_i >= 0:
		_veil.position = _ground(place(veil_i))
		_veil.scale = Vector3.ONE * (1.0 if veil_stay > 0.0 else clampf(1.0 - veil_left / 2.5, 0.05, 1.0))
		_sign.position = _ground(place(veil_i), 0.4)


func status() -> String:
	match stage:
		LAMPS:
			return tr("Wachlaternen: %d von %d") % [burning(), lamps.size()]
		ROAD:
			return tr("Der Weg zum Turm ist frei")
		MASKS:
			return tr("Welcher Qarrith ist echt? Runde %d von %d") % [turn, ROUNDS]
	return tr("Qarrith ist gefunden: Runde %d von %d") % [turn, ROUNDS]


func aim() -> String:
	match stage:
		LAMPS:
			return tr("Zündet die drei Wachlaternen an (%d von %d)") % [burning(), lamps.size()]
		ROAD:
			return tr("Führt Tarin zu Vharoths altem Turm")
		MASKS:
			return tr("Hört auf Qarriths Sprüche und greift den echten an (%d von %d)") % [turn, ROUNDS]
	return tr("Besiegt Qarrith, bevor er wieder verschwindet (%d von %d)") % [turn, ROUNDS]


func restored() -> void:
	for b in lamps:
		b.look()
	_close()
	_draw()

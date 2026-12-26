class_name Kindling
extends PrologueFilm
## Kurze Szene nach jedem gewonnenen Kapitel: Tarin steigt zum erloschenen Turm hinauf, hebt das lodernde Schwert,
## und das Feuer des Eids springt an. Dahinter brennen alle Tuerme, die schon wieder leuchten.
## Nach dem letzten Kapitel wird das kalte Feuer der Feste wieder golden, und ihre Mauern sinken in den Boden.

const SECS := 11.5
const LAST := 8 # die Feste
## Je Kapitel: Boden (zwei Toene), Laub, Anteil Tannen, Baumgroesse, Baeume, Stimmung, ab hier Schnee
const LANDS := [
	{"soil": ["6d9a4a", "a8a050"], "leaf": ["c9803a", "a8883a", "8f9a48"], "fir": 0.35, "big": 1.0, "woods": 1.0, "mood": "abend"},
	{"soil": ["5c8c52", "8a9a4c"], "leaf": ["8f9a48", "7a9a4a", "b08a3c"], "fir": 0.5, "big": 1.0, "woods": 1.0, "mood": "regen"},
	{"soil": ["8a7a4c", "a8894c"], "leaf": ["b8642c", "c9803a", "a85a30"], "fir": 0.3, "big": 1.0, "woods": 0.9, "mood": "abend"},
	{"soil": ["dfe8f6", "cfdcf0"], "leaf": ["c8d4e4", "b8c8dc", "d8e2ee"], "fir": 0.95, "big": 1.0, "woods": 0.9, "mood": "wache", "snow": true},
	{"soil": ["4a8a5a", "6fa04e"], "leaf": ["3f9a68", "5aa85a", "7fb050"], "fir": 0.15, "big": 1.9, "woods": 1.0, "mood": "wache"},
	{"soil": ["55484e", "6a5450"], "leaf": ["6a5a4c", "7a5a48", "5a4c4c"], "fir": 0.8, "big": 0.9, "woods": 0.35, "mood": "glut"},
	{"soil": ["e2dccf", "cfc6b8"], "leaf": ["a8a070", "b0a060", "98946c"], "fir": 0.0, "big": 0.8, "woods": 0.12, "mood": "abend"},
	{"soil": ["47604a", "5c6a48"], "leaf": ["5a7050", "4c6448", "6c7448"], "fir": 0.55, "big": 1.1, "woods": 0.8, "mood": "regen"},
]
const LIGHTS := {
	"abend": {"sky": ["c87850", "7c4468", "2e2a5c", "12143a"], "hi": "ffb888", "lo": "4a3a6c", "orb": "ffd8a0", "at": Vector3(-0.42, 0.05, -1), "disc": 0.05, "glare": 0.30, "stars": 0.5, "cover": 0.45,
		"sun": ["ffa878", 0.62], "way": Vector3(-0.6, 0.45, 0.35), "all": ["7c78c0", 0.46], "fog": ["5c4468", 0.0036], "rim": 0.6, "own": 0.05, "bloom": 0.32, "rays": 0.05},
	"regen": {"sky": ["66748c", "46547a", "2a345c", "141a38"], "hi": "93a2bc", "lo": "333e60", "orb": "dce6f4", "at": Vector3(0.5, 0.35, -1), "disc": 0.03, "glare": 0.18, "stars": 0.1, "cover": 0.75,
		"sun": ["b8c8e4", 0.55], "way": Vector3(-0.3, 0.7, 0.6), "all": ["7484b4", 0.52], "fog": ["46546e", 0.0060], "rim": 0.45, "own": 0.05, "bloom": 0.32, "rays": 0.0},
	"glut": {"sky": ["c8502c", "6c2838", "2c1a38", "100c20"], "hi": "ff9058", "lo": "40203a", "orb": "ff9850", "at": Vector3(0.3, 0.03, -1), "disc": 0.05, "glare": 0.40, "stars": 0.3, "cover": 0.6,
		"sun": ["ff8a58", 0.70], "way": Vector3(-0.5, 0.5, 0.4), "all": ["8a6090", 0.46], "fog": ["5c2c38", 0.0045], "rim": 0.7, "own": 0.05, "bloom": 0.34, "rays": 0.05},
}

var chapter := 0
var _site := {}


func make(rich: int) -> void:
	level = rich
	_site = LANDS[mini(chapter, LANDS.size() - 1)]
	_run += 1
	var run := _run
	_root = Node3D.new()
	_root.visible = false
	add_child(_root)
	_where = EDGE if chapter == LAST else HILL
	_rng.seed = 40 + chapter
	_noise.seed += chapter * 7 # jeder Huegel hat andere Mulden
	_until = Time.get_ticks_usec() + SLICE
	var whole: bool = await _make_keep(run) if chapter == LAST else await _make_beacon(run)
	if not whole:
		return
	_lands.append(_root)
	done = HILL


func ready_for(_step: int) -> bool:
	return done >= 0


func _soil(p: Vector3, flat: float) -> Array:
	if chapter == LAST:
		return super(p, flat)
	var tone := Color(_site["soil"][0]).lerp(Color(_site["soil"][1]), clampf(0.5 + 0.9 * _noise.get_noise_2d(p.x * 3.0, p.z * 3.0), 0.0, 1.0))
	# Ein Weg fuehrt zum Turm hinauf
	var b: Vector3 = CHAIN[0]
	var way := absf(p.x - b.x - 1.2 * sin(p.z * 0.25)) - 1.1 if p.z > b.y + 3.0 else 9.0
	return [tone, way, smoothstep(0.86, 0.6, flat)]


func _make_beacon(run: int) -> bool:
	if not await _bed(run, 0.0, 34.0, 6.0, [70, 100, 140, 170], [70, 100, 150, 180]):
		return false
	var snow: bool = _site.has("snow")
	_grounds[-1].set_shader_parameter("snow", -400.0 if snow else 58.0)
	var b: Vector3 = CHAIN[0]
	for i in int([260, 480, 800, 1300][level] * _site["woods"]):
		if i % 30 == 0 and not await _pause(run):
			return false
		var d := 20.0 + 210.0 * pow(_rng.randf(), 1.3)
		var x := _rng.randf_range(-1.0, 1.0) * (d + 26.0)
		if _noise.get_noise_2d(x * 1.5 + 40.0, d * 1.5) < -0.02 or CHAIN.any(func(c: Vector3) -> bool: return Vector2(c.x, c.y).distance_to(Vector2(x, -d)) < 6.5 * c.z):
			continue
		var y := _h(x, -d)
		if y > 22.0:
			continue
		var fir: bool = _rng.randf() < _site["fir"]
		_tree("far_fir" if fir else "far_oak", Vector3(x, y, -d), _rng.randf_range(1.2, 1.9) * _site["big"], (Color("dce6f4") if snow else Color.WHITE) if fir else Color(_site["leaf"][i % 3]))
	for i in 12: # Rahmen am Fuss des Huegels
		var side := -1.0 if i % 2 else 1.0
		var x := b.x + side * (11.0 + 1.6 * i)
		var z := b.y + 13.0 - i * 1.4
		if _site["woods"] < 0.2 and i > 1:
			break
		var fir: bool = i % 10 < _site["fir"] * 10.0
		_tree("fir1" if fir else "oak1", Vector3(x, _h(x, z), z), _rng.randf_range(1.2, 1.7) * lerpf(1.0, _site["big"], 0.6), (Color("dce6f4") if snow else Color.WHITE) if fir else Color(_site["leaf"][i % 3]))
	for i in 7:
		var a := i * 2.4
		var p := Vector2(b.x, b.y) + Vector2(cos(a), sin(a)) * (6.4 + i * 0.6)
		if absf(p.x - b.x) > 2.6:
			_plant(Clutter.ROCK, Vector3(p.x, _h(p.x, p.y), p.y), 0.6 + 0.12 * (i % 4), Color("d8d0d0"))
	if not snow and _site["woods"] > 0.2:
		var tones := [Color(_site["soil"][0]).lightened(0.08), Color(_site["soil"][1]).lightened(0.08)]
		if not await _carpet(run, 2600, b.x, 13.0, -b.y - 12.0, 26.0, tones, func(x: float, z: float) -> bool: return absf(x - b.x) > 1.9 and z < b.y + 12.5 and Vector2(x - b.x, z - b.y).length() > 5.4, []):
			return false
	if not await _grow(run):
		return false
	for c: Vector3 in CHAIN:
		_oath_tower(Vector3(c.x, _h(c.x, c.y), c.y), c.z)
	if not await _pause(run):
		return false
	_people("tarin", "hero", [[b.x, b.y + 7.4, 180.0, 1.12]])
	for i in 4:
		_mist(Vector3([-30.0, 30.0, -10.0, 40.0][i], -8.0 + i * 1.5, -60.0 - i * 40.0), Vector2(160.0 + i * 40.0, 10.0 + i * 3.0), Color(0.74, 0.72, 0.86, 0.30), i, 0.04)
	return true


func _make_keep(run: int) -> bool:
	if not await _make_edge(run):
		return false
	for id: String in _cast:
		_see(id, false)
	_people("tarin", "hero", [[TOWER.x - 1.0, TOWER.y + 11.0, 180.0, 1.12]])
	return true


func roll(_step_no: int, t: float, part: float, delta: float) -> void:
	long = t / maxf(part, 0.001)
	_clock += delta
	_sky.set_shader_parameter("clock", _clock)
	_root.visible = true
	# Immer gleich schnell, auch wenn der Text laenger steht
	if chapter == LAST:
		_keep(t)
	else:
		_kindle(t)



func _kindle(t: float) -> void:
	_light(_site["mood"])
	var b: Vector3 = CHAIN[0]
	var lit := _ease(4.9, 5.5, t)
	var burst := lit * (1.0 + 0.7 * _ease(6.6, 5.4, t))
	wind = 0.35
	fire = 0.8 * lit
	_burn(_lights[HILL][0], burst)
	for i in range(1, CHAIN.size()): # was schon wieder brennt
		_burn(_lights[HILL][i], 1.0 if i <= chapter else 0.0)
	_tarin(t)
	var foot := Vector3(b.x, _h(b.x, b.y + 7.4), b.y + 7.4)
	var top := Vector3(b.x, _h(b.x, b.y) + 17.0, b.y)
	if t < 2.7: # er kommt den Weg herauf, vor ihm der dunkle Turm
		_ride_to(foot + Vector3(-3.4, 0.8, 9.6), foot + Vector3(-2.7, 1.1, 7.6), top + Vector3(0, -8.0, 0), top + Vector3(0, -6.0, 0), 56.0, 54.0, t / 2.7)
	elif t < 4.7: # das Schwert lodert auf
		_ride_to(foot + Vector3(-0.9, 1.5, -2.9), foot + Vector3(-1.7, 1.0, -2.9), foot + Vector3(0, 1.8, 0), foot + Vector3(0, 2.7, 0), 44.0, 50.0, (t - 2.7) / 2.0)
	elif t < 7.0: # die Flamme springt hoch
		_ride_to(foot + Vector3(3.0, 0.9, 4.6), foot + Vector3(3.8, 1.6, 6.0), top + Vector3(0, -4.0, 0), top + Vector3(0, -1.0, 0), 56.0, 60.0, (t - 4.7) / 2.3)
	else: # und mit ihr leuchtet die Kette bis zum Horizont
		_ride_to(foot + Vector3(-7.0, 7.0, 14.0), foot + Vector3(-10.0, 22.0, 20.0), Vector3(b.x - 5.0, top.y - 9.0, b.y - 10.0), Vector3(2.0, 4.0, -90.0), 52.0, 56.0, minf((t - 7.0) / 5.0, 1.0))


## Er steigt herauf, haelt inne, hebt das Schwert
func _tarin(t: float) -> void:
	var come := 1.0 - minf(t / 2.4, 1.0)
	_pose("tarin", Vector2(0.0, 5.0 * come), 0.7 if t < 2.4 else 0.0, 0.0, Squad.CALL, _ease(3.0, 3.9, t))
	_cast["tarin"]["blade"].visible = t > 3.7
	# Im Gegenlicht waere das Gesicht schwarz, die Klinge wirft ihren Schein darauf
	var near := 1.0 if t > 2.7 and t < 4.7 else 0.0
	_act.set_shader_parameter("own_light", Vector3.ONE * 0.05 + near * Vector3(0.34, 0.26, 0.22).lerp(Vector3(0.62, 0.42, 0.24), _ease(3.7, 4.1, t)))


func _keep(t: float) -> void:
	_light("finster" if t < 7.0 else "morgen")
	_snow[1].visible = false
	var turned := _ease(4.9, 5.4, t)
	var k := 1.0 - 0.95 * _ease(5.2, 8.6, t)
	_edge_lights(turned * (1.0 + 0.7 * _ease(6.6, 5.4, t)), 0.09 * _ease(8.8, 9.4, t), 0.0, 0.0)
	_raise(k)
	if k < 0.10:
		_raise(0.0)
	_burn(_cold, 1.0 - _ease(4.3, 4.9, t))
	_burst.visible = t > 5.2
	_burst.emitting = t > 5.2 and t < 8.4
	wind = 0.6
	fire = 0.8 * turned
	_tarin(t)
	var foot := Vector3(TOWER.x - 1.0, _h(TOWER.x - 1.0, TOWER.y + 11.0), TOWER.y + 11.0)
	var tower := Vector3(TOWER.x, _h(TOWER.x, TOWER.y), TOWER.y)
	if t < 2.7:
		_ride_to(foot + Vector3(-3.4, 1.0, 11.0), foot + Vector3(-2.7, 1.3, 9.0), tower + Vector3(0, 10, 0), tower + Vector3(0, 12, 0), 60.0, 58.0, t / 2.7)
	elif t < 4.7:
		_ride_to(foot + Vector3(-0.9, 1.5, -2.9), foot + Vector3(-1.7, 1.0, -2.9), foot + Vector3(0, 1.8, 0), foot + Vector3(0, 2.7, 0), 44.0, 50.0, (t - 2.7) / 2.0)
	else:
		_ride_to(foot + Vector3(-5.0, 2.0, 9.0), foot + Vector3(-9.0, 9.0, 17.0), tower + Vector3(0, 11, 0), tower + Vector3(-1.0, 7, 0), 60.0, 56.0, minf((t - 4.7) / 6.0, 1.0))
		if t > 5.2 and t < 8.2:
			eye.position += Vector3(sin(t * 47.0), cos(t * 53.0), 0.0) * 0.06

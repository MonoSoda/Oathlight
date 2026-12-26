class_name TitleScene
extends SubViewport
## Lebendiges Titelbild "Aufbruch im Morgenlicht": Der Hauptmann steht auf dem Felsen, unter ihm zieht das Heer ins Tal
## zur Burg am Fluss, am Horizont die dunkle Feste. Je nach Stand des Feldzugs anders.
## Wird in kleinen Stuecken aufgebaut, damit das Menue dabei bedienbar bleibt.

signal built

const SLICE := 14000 # so viele Mikrosekunden je Bild wird gebaut
const LUSH := [0.20, 0.34, 0.52, 0.90] # Bewuchs je Grafikstufe. Er steht in Bueschen, dazwischen sieht man den Boden
const WOODS := [420, 800, 1200, 2200] # so viele Versuche, im Tal einen Baum zu setzen
const DENSE := [7.4, 5.2, 4.1, 3.5] # Abstand der Baeume im Fernwald in Metern
const TUFTS := [300, 1600, 3400, 5200] # Gras, Blumen und Buesche entlang des Rundflugs
const HALM := 132.0 # so weit reichen Gras und Blumen, vorher schrumpfen sie sanft
const DOOM_AT := Vector2(150.0, -225.0)
const STONE := Color("a9a5b2")
const ROOF := Color("2f69b3")
const GOLD := Color("e0b85a")
const TROPHIES := [Color("8e2b2b"), Color("a35a1c"), Color("28658f"), Color("5d2489")] # erbeutete Banner der Generaele

var stage := -1 # fertig aufgebauter Stand
var eye := Camera3D.new()
var wide := true # zugeklappt: breites Bild
var level := 3 # Grafikstufe 0 bis 3
var _rim: MeshInstance3D # dunkler Rand
var crisp := false: set = _set_crisp # volle Aufloesung mit Kantenglaettung statt Pixel-Stil
var sun_to := Vector3(0, 0.3, -1).normalized() # Richtung zum Licht am Himmel
var show := {"rays": 0.0, "ray_tint": Color.WHITE, "bloom": 0.4, "quiet": 0.16, "vivid": 1.1}
var _g := 0
var _ink: ShaderMaterial
var _ground: ShaderMaterial
var _run := 0
var _until := 0
var _clock := 0.0
var _ride := 0.0 # Zeit des Rundflugs, beginnt erst mit dem Menue
const DOTS := [0.9e6, 1.4e6, 2.2e6, 3.2e6] # so viele Bildpunkte hoechstens, je Grafikstufe
var unseen := false # das Bild ist noch dunkel, wir duerfen vorwaermen
var warm := 0 # Bilder, die noch unsichtbar vorgezeichnet werden
var lift := 0.0 # 1: Blick in den Himmel, 0: das Titelbild
var _root: Node3D
var _lamp: DirectionalLight3D
var _halos: Array[Node3D] = []
var _birds: Array[Node3D] = []
var _shapes := {}
var _burns := {}
var _woods := {}
var _spots: Array = [] # Schatten unter fernen Baeumen
var _path := PackedVector3Array() # Bahn des Rundflugs, halbe Sekunden
var _plants := {}
var _noise := FastNoiseLite.new()
var _rng := RandomNumberGenerator.new()
var _sky := ShaderMaterial.new()
var _body := _shader("title_body")
var _built := _shader("title_built")
var _raw := _shader("title_built") # Felsen, ohne Fugen
var _leaf := _shader("title_leaf")
var _blade := _shader("title_blade")
var _bright := StandardMaterial3D.new() # leuchtet von selbst
const FIRES := {
	"oath": [Color("fff8cf"), Color("ffc93f"), Color("ff8a1e"), Color(1.0, 0.70, 0.25)],
	"camp": [Color("ffe68c"), Color("ff941c"), Color("d92e0a"), Color(1.0, 0.52, 0.16)],
	"horde": [Color("ffe0ff"), Color("e46bff"), Color("8a22d8"), Color(0.62, 0.20, 0.95)],
	"crystal": [Color("eaffff"), Color("6ff0ff"), Color("2a9ae0"), Color(0.25, 0.75, 1.0)]}
const ROCK_AT := Vector2(5.2, -0.6)
## Doerfer im Tal: Ort und ab welchem Stand sie brennen. Beim Sieg stehen sie wieder.
const HAMLETS := [[Vector2(-13.0, -50.0), 0], [Vector2(33.0, -62.0), 0], [Vector2(-34.0, -92.0), 1], [Vector2(62.0, -96.0), 2], [Vector2(46.0, -152.0), 3], [Vector2(88.0, -140.0), 4]]
const KEEP_AT := Vector2(20.0, -118.0)
const KEEP_FLAT := 24.0 # so weit ist die Kuppe eben, die Tuerme der Burg reichen bis 22
const RISE := 0.86 # so viele Bildhoehen liegt der Himmel ueber dem Titelbild
const REST := 16.0 # so lange steht das Titelbild
## Rundflug: Sekunde, Standort, Blickziel. Erster und letzter Eintrag sind das stehende Titelbild.
const FLIGHT := [
	[0.0],
	[6.0, Vector3(1.0, 5.5, -8.0), Vector3(2.0, -9.0, -42.0)], # ueber die Schulter des Hauptmanns
	[12.0, Vector3(4.0, 0.0, -30.0), Vector3(31.0, -15.0, -66.0)], # das Heer auf der Strasse, dahinter das brennende Dorf
	[18.0, Vector3(-4.0, 1.0, -66.0), Vector3(20.0, 0.0, -118.0)], # die Burg
	[24.0, Vector3(36.0, 9.0, -80.0), Vector3(26.0, 3.0, -118.0)], # rechts um sie herum
	[30.0, Vector3(60.0, 15.0, -112.0), Vector3(84.0, -2.0, -180.0)], # Eidfeuer
	[36.0, Vector3(80.0, 18.0, -150.0), Vector3(134.0, 23.0, -225.0)], # die dunkle Feste
	[40.0, Vector3(84.0, 19.0, -153.0), Vector3(136.0, 25.0, -225.0)],
	[49.0, Vector3(34.0, 36.0, -70.0), Vector3(70.0, 0.0, -170.0)], # hoch ueber dem Tal zurueck
	[58.0]]
const GRASS := [["4a9446", "78b04a"], ["8fa83e", "cfae48"], ["9ab8a4", "c4d2dc"], ["4f9a72", "7fb06c"], ["8a8a4a", "a8844e"], ["74b545", "bcd95a"]]
const CROWN := [["6fa04a", "8fb84e", "d9b04e"], ["e0a63a", "d9742e", "b8b048"], ["9fc4b8", "c4dcdc", "7fae9a"], ["3fa58c", "6f8ac4", "5fb59a"], ["a5653f", "8a4a5c", "b0793c"], ["8fd04a", "f3a6bf", "ffd0dc"]]


static func _shader(file: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/%s.gdshader" % file)
	return m


func _init() -> void:
	own_world_3d = true
	msaa_3d = Viewport.MSAA_DISABLED
	positional_shadow_atlas_size = 0
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(eye)
	eye.near = 0.2
	eye.far = 900.0
	eye.make_current()
	_raw.set_shader_parameter("raw", 1.0)
	_noise.seed = 9
	_noise.frequency = 0.022
	_sky.shader = load("res://scripts/title_dome.gdshader")
	_bright.vertex_color_use_as_albedo = true
	_bright.vertex_color_is_srgb = true
	_bright.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_bright.cull_mode = BaseMaterial3D.CULL_DISABLED
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	var edge := _shader("title_edge")
	edge.render_priority = -100
	_ink = edge
	quad.material = edge
	var node := MeshInstance3D.new()
	node.mesh = quad
	node.position.z = -2.0
	node.extra_cull_margin = 2000.0
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	eye.add_child(node)
	_rim = node


func _set_crisp(on: bool) -> void:
	crisp = on
	msaa_3d = [Viewport.MSAA_2X, Viewport.MSAA_4X][int(level > 2)] if on else Viewport.MSAA_DISABLED
	# Glatt gibt es keine schwarzen Raender. Der Rand muss ganz weg, nicht nur durchsichtig sein: Er liest die
	# Tiefe des Bildes, und zusammen mit Kantenglaettung zerfaellt das Bild auf Handys in Kloetzchen.
	_rim.visible = not on
	for m: ShaderMaterial in [_body, _built, _raw, _leaf, _blade, _ground]:
		if m:
			m.set_shader_parameter("crisp", float(on))


## Mitte der Strasse
func _way(z: float) -> float:
	var d := -z
	return -3.2 + 9.0 * sin(d * 0.055 + 0.3) * smoothstep(4.0, 26.0, d) + smoothstep(60.0, 112.0, d) * 22.0


func _river(z: float) -> float:
	return -2.0 + 26.0 * sin(z * 0.021 + 1.9) + smoothstep(-150.0, -300.0, z) * 34.0 - 15.0 * exp(-pow((z + 102.0) / 24.0, 2.0)) # Bogen um den Burghuegel


func _h(x: float, z: float) -> float:
	var d := -z
	# Kuppe vorn, danach ein langer, von oben gut sichtbarer Hang
	var y := -0.27 * maxf(d - 2.0, 0.0) + _noise.get_noise_2d(x * 1.5, z * 1.5) * lerpf(0.5, 2.6, smoothstep(2.0, 30.0, d))
	var low := -17.0 + _noise.get_noise_2d(x * 0.8 + 50.0, z * 0.8) * 5.0
	y = maxf(y, low) if d < 45.0 else lerpf(maxf(y, low), low, smoothstep(45.0, 60.0, d))
	# Fels unter dem Hauptmann
	var r := Vector2(x, z).distance_to(ROCK_AT)
	y = lerpf(y, 1.25, smoothstep(2.6, 1.7, r + _noise.get_noise_2d(x * 14.0, z * 14.0) * 0.9))
	# Haenge am Rand und Berge
	y += smoothstep(0.42, 1.25, absf(x - 12.0) / (d + 24.0)) * smoothstep(20.0, 120.0, d) * (26.0 + 46.0 * absf(_noise.get_noise_2d(x * 1.3 + 90.0, z * 1.3)))
	var back := smoothstep(230.0, 330.0, d)
	y += back * (10.0 + 66.0 * absf(_noise.get_noise_2d(x * 0.9, z * 0.9 + 33.0)))
	# Grate und Rinnen, damit die Berge auch von nahem nach Fels aussehen
	var steep := maxf(back, smoothstep(0.55, 1.1, absf(x - 12.0) / (d + 24.0)) * smoothstep(40.0, 120.0, d))
	if steep > 0.0:
		y += steep * (15.0 * (0.5 - absf(_noise.get_noise_2d(x * 2.6 - 40.0, z * 2.6))) + 6.0 * _noise.get_noise_2d(x * 6.5, z * 6.5 + 70.0))
	# Burghuegel
	var k := Vector2(x, z).distance_to(KEEP_AT)
	y = lerpf(y, -7.0, smoothstep(41.0, KEEP_FLAT, k))
	# Schroffer Berg unter der dunklen Feste, sonst schwebt sie
	var f := Vector2(x, z).distance_to(DOOM_AT) + 9.0 * _noise.get_noise_2d(x * 3.0, z * 3.0)
	if f < 74.0:
		y = lerpf(y, maxf(y, -3.0 + 5.0 * _noise.get_noise_2d(x * 5.0, z * 5.0)), smoothstep(74.0, 34.0, f))
	# Fluss
	if d > 62.0 and d < 300.0:
		y = lerpf(y, -20.0, smoothstep(10.0, 5.0, absf(x - _river(z))) * smoothstep(62.0, 72.0, d))
	return y


func _soil(p: Vector3, flat: float) -> Array:
	var d := -p.z
	var tone := Color(GRASS[_g][0]).lerp(Color(GRASS[_g][1]), 0.5 + 0.9 * _noise.get_noise_2d(p.x * 3.0, p.z * 3.0))
	var wood := _wood(p.x, p.z)
	tone = tone.lerp(Color(0.16, 0.27, 0.17).lerp(Color(CROWN[_g][0]).darkened(0.45), 0.4), 0.62 * wood) # Waldboden
	tone.a = 1.0 - _field(p.x, p.z) * (1.0 - wood) # im Shader werden daraus Aecker
	var way := absf(p.x - _way(p.z)) - lerpf(1.25, 2.4, smoothstep(0.0, 60.0, d)) if d < 112.0 else 9.0
	var rock := smoothstep(0.88, 0.62, flat)
	return [tone, way, rock]


## Aecker rund um die Doerfer, 0 bis 1
func _field(x: float, z: float) -> float:
	var on := 0.0
	for v: Array in HAMLETS:
		var far: float = v[0].distance_to(Vector2(x, z)) + 9.0 * _noise.get_noise_2d(x * 2.0 + 17.0, z * 2.0)
		on = maxf(on, smoothstep(27.0, 24.0, far) * smoothstep(8.5, 10.0, far))
	if on <= 0.0:
		return 0.0
	return on * smoothstep(12.0, 14.0, absf(x - _river(z))) * smoothstep(3.0, 5.0, absf(x - _way(z))) * smoothstep(38.0, 43.0, Vector2(x, z).distance_to(KEEP_AT)) * smoothstep(-44.0, -50.0, z)


## Wie dicht der Wald hier steht, 0 bis 1
func _wood(x: float, z: float) -> float:
	var d := -z
	if d < 50.0 or absf(x - _river(z)) < 12.0:
		return 0.0
	var on := smoothstep(-0.02, 0.16, _noise.get_noise_2d(x * 1.5 + 40.0, z * 1.5) + 0.14 * smoothstep(90.0, 200.0, d))
	return on * smoothstep(28.0, 35.0, Vector2(x, z).distance_to(KEEP_AT)) * (1.0 if d >= 66.0 or x <= _way(z) - 16.0 or x >= _way(z) + 21.0 else 0.0)


## Fernwald, dicht an dicht, dazu Bodenschatten. Die Flugbahn bleibt frei.
func _forest(g: int, run: int) -> bool:
	var gap: float = DENSE[level]
	var n := 0
	var d := 52.0
	while d < 300.0:
		var half := minf(d * 1.05 + 22.0, 215.0)
		var x := 10.0 - half
		while x < 10.0 + half:
			x += gap
			n += 1
			if n % 60 == 0 and not await _pause(run):
				return false
			var at := Vector2(x + _rng.randf_range(-0.48, 0.48) * gap, -d + _rng.randf_range(-0.48, 0.48) * gap)
			var wood := _wood(at.x, at.y)
			if _rng.randf() > wood * 0.9 + 0.012 or HAMLETS.any(func(v: Array) -> bool: return v[0].distance_to(at) < 11.0) or Vector2(at).distance_to(KEEP_AT) < 28.0 or absf(at.x - _river(at.y)) < 11.5:
				continue
			var y := _h(at.x, at.y)
			if y > 27.0 or not _clear(Vector3(at.x, y, at.y), 9.0):
				continue
			# Auf spitzen Gipfeln ist das ferne Gelaende grober als die Hoehenformel, dort schwebten Baeume
			var foot := minf(minf(_h(at.x - 4.0, at.y), _h(at.x + 4.0, at.y)), minf(_h(at.x, at.y - 4.0), _h(at.x, at.y + 4.0)))
			if d > 110.0 and y - foot > 4.5:
				continue
			var foul := g < 5 and at.distance_to(DOOM_AT) + 34.0 * _noise.get_noise_2d(at.x, at.y) < 125.0
			if foul and _rng.randf() < 0.4:
				continue
			var fir := _noise.get_noise_2d(at.x * 0.7 - 200.0, at.y * 0.7) + _rng.randf_range(-0.12, 0.12) + smoothstep(2.0, 16.0, y) * 0.3 > -0.02
			var tone := Color.WHITE.lerp(Color("e8c890"), _rng.randf() * 0.45) if fir else Color(CROWN[g][_rng.randi() % 3])
			if foul:
				tone = Color("5a4678").lerp(Color("3d2f58"), _rng.randf())
			_tree("far_fir" if fir else "far_oak", Vector3(at.x, y, at.y), _rng.randf_range(1.15, 1.95), tone)
		d += gap
	return true


## Haelt die Flugbahn frei: tall ist die Hoehe dessen, was hier stehen soll
func _clear(at: Vector3, tall: float) -> bool:
	for p in _path:
		if p.y < at.y + tall and absf(p.x - at.x) < 7.0 and absf(p.z - at.z) < 7.0:
			return false
	return true


## Gras, Blumen, Buesche und Steine dort, wo die Kamera tief fliegt
func _verge(g: int, run: int) -> bool:
	var low: Array[Vector3] = []
	for p in _path:
		if p.z < -6.0 and p.y - _h(p.x, p.z) < 34.0:
			low.append(p)
	for i in int(TUFTS[level] * _sparse()):
		if i % 50 == 0 and not await _pause(run):
			return false
		var from: Vector3 = low[_rng.randi() % low.size()]
		var x := from.x + _rng.randfn(4.0, 17.0)
		var z := from.z - 26.0 + _rng.randfn(0.0, 17.0)
		if i % 3 == 0: # die offene Wiese neben der Heerstrasse
			z = _rng.randf_range(-68.0, -26.0)
			x = _way(z) + _rng.randf_range(-20.0, 34.0)
		var bank := absf(x - _river(z)) if z < -62.0 else 99.0 # erst dort beginnt der Fluss
		if z > -24.0 or not _free(x, z) or bank < 9.6 or z > -60.0 and absf(x - _way(z)) < 5.0 or Vector2(x, z).distance_to(KEEP_AT) < 25.0 or HAMLETS.any(func(v: Array) -> bool: return v[0].distance_to(Vector2(x, z)) < 9.0):
			continue
		var p := Vector3(x, _h(x, z), z)
		var tone := Color(GRASS[g][0]).lerp(Color(GRASS[g][1]), _rng.randf())
		var luck := _rng.randf()
		if bank < 12.5:
			_plant(Clutter.REED, p, _rng.randf_range(1.3, 2.2), tone)
		elif _field(x, z) > 0.5:
			continue
		elif luck < 0.022:
			_tree("bush", p, _rng.randf_range(0.9, 1.7), Color(CROWN[g][_rng.randi() % 3]).lerp(Color("4f8f45"), 0.35))
		elif luck < 0.030:
			_plant(Clutter.ROCK, p, _rng.randf_range(0.8, 2.0), Color("e6dccf"))
		elif luck < 0.24 and g != 4:
			_plant(Clutter.HEATHER if luck < 0.12 else Clutter.DAISY, p, _rng.randf_range(1.5, 2.3), [Color("fff3dc"), Color("ffcf4a"), Color("c78bff")][_rng.randi() % 3])
		else:
			_plant(Clutter.TALL if luck > 0.86 else Clutter.GRASS, p, _rng.randf_range(1.2, 2.1), tone)
	return true


func _free(x: float, z: float) -> bool:
	return absf(x - _way(z)) > 1.9 and Vector2(x, z).distance_to(ROCK_AT) > 1.2 and (z > -62.0 or absf(x - _river(z)) > 13.0)


func show_stage(g: int, rich := Gfx.stored()) -> void:
	if g == stage and level == rich:
		built.emit()
		return
	if level != rich:
		_shapes.clear()
	level = rich
	_run += 1
	var run := _run
	stage = -1
	if _root:
		_root.queue_free()
	_root = Node3D.new()
	add_child(_root)
	for list: Array in [_halos, _birds]:
		list.clear()
	_woods.clear()
	_spots.clear()
	_plants.clear()
	_rng.seed = 5
	_until = Time.get_ticks_usec() + SLICE
	if not await _compose(g, run):
		return
	crisp = crisp # Kantenglaettung haengt an der Grafikstufe
	stage = g
	warm = 4 if unseen else 0
	step(0.0)
	built.emit()


func _pause(run: int) -> bool:
	if not is_inside_tree():
		return false
	if Time.get_ticks_usec() > _until:
		await get_tree().process_frame
		_until = Time.get_ticks_usec() + SLICE
	return run == _run and is_inside_tree()


func step(delta: float) -> void:
	if stage < 0:
		return
	_clock += delta
	var t := _clock
	wide = float(size.x) / size.y > 1.8
	_sky.set_shader_parameter("clock", t)
	if lift <= 0.0:
		_ride += delta
	_drive(_ride)
	if warm > 0: # einmal alles zeichnen, sonst stockt der Schwenk, wenn etwas zum ersten Mal ins Bild kommt
		warm -= 1
		if warm % 2:
			eye.position = Vector3(20.0, 120.0, 20.0)
			eye.look_at(Vector3(20.0, -20.0, -120.0))
			eye.fov = 110.0
	elif lift > 0.0:
		eye.position.y += 9.0 * lift
		eye.rotate_object_local(Vector3.RIGHT, deg_to_rad(eye.fov * RISE) * lift)
	for i in _halos.size():
		_halos[i].scale = Vector3.ONE * (1.0 + 0.05 * sin(t * 6.0 + i * 2.1) + 0.03 * sin(t * 17.0 + i))
	for i in _birds.size():
		var b := _birds[i]
		var at: Vector3 = b.get_meta("at")
		b.position = at + Vector3(fposmod(t * b.get_meta("speed") + 30.0, 170.0) - 70.0, sin(t * 0.7 + i) * 0.8, 0)
		b.rotation.y = PI / 2.0
		flap(b, t * 7.0 + i * 1.9)


func _compose(g: int, run: int) -> bool:
	_g = g
	show = {"rays": 0.36, "ray_tint": Vector3(1.0, 0.82, 0.58), "bloom": 0.45, "quiet": 0.10, "vivid": 1.12}
	var storm := g == 4
	var dread: float = [0.55, 0.62, 0.7, 0.82, 1.0, 0.0][g] # wie ernst die Lage aussieht
	show["rays"] = lerpf(0.36, 0.16, dread)
	show["vivid"] = lerpf(1.12, 1.0, dread)
	show["ray_tint"] = Vector3(1.0, 0.82, 0.58).lerp(Vector3(1.0, 0.50, 0.28), dread)
	_air({"c0": Color("ffdc9c").lerp(Color("ff8a3c"), dread), "c1": Color("f6c3a4").lerp(Color("b8483c"), dread), "c2": Color("74b2e4").lerp(Color("6a4668"), dread), "c3": Color("3a86d8").lerp(Color("2a2650"), dread),
		"hi": Color("fff0d0").lerp(Color("ffae78"), dread), "lo": Color("b99ac0").lerp(Color("4a3450"), dread), "orb": Color("fff3c0"), "lift": 1.7, "at": Vector3(0.30, 0.175, -1.0), "disc": 0.05, "glare": lerpf(0.72, 0.5, dread), "stars": 0.0, "moon": 0.0, "cover": lerpf(0.40, 0.80, dread), "bank": 0.26,
		"omen_at": Vector3(0.67, 0.08, -1.0), "omen": Color(0.36, 0.18, 0.52, [0.35, 0.42, 0.5, 0.6, 0.85, 0.0][g])},
		[Color("ffdfb4").lerp(Color("ffab70"), dread), lerpf(1.22, 0.98, dread), 0.85], [Color("8fa6e0").lerp(Color("7a72a8"), dread), lerpf(0.62, 0.52, dread)], [Color("ffc9a0").lerp(Color("8a5058"), dread), lerpf(0.0024, 0.0034, dread)], Vector3(0.55, 0.42, -0.55))
	_body.set_shader_parameter("rim_tint", Vector3(1.0, 0.78, 0.42))
	_body.set_shader_parameter("rim_power", 0.75)
	_body.set_shader_parameter("own_light", Vector3.ONE * 0.10)
	_leaf.set_shader_parameter("back", Vector3(0.62, 0.50, 0.14))
	var land := _shader("title_land")
	land.set_shader_parameter("road", Vector3(0.90, 0.76, 0.52))
	land.set_shader_parameter("stone", Vector3(0.62, 0.55, 0.62))
	land.set_shader_parameter("snow", 24.0)
	for m: ShaderMaterial in [land, _leaf]:
		m.set_shader_parameter("doom", DOOM_AT)
		m.set_shader_parameter("foul", float(g < 5))
		m.set_shader_parameter("haze", _dusk(Color("ffc9a0").lerp(Color("8a5058"), dread), 0.50))
		m.set_shader_parameter("thick", lerpf(0.0024, 0.0034, dread))
	_path.clear()
	for i in int(FLIGHT[-1][0] * 2.0):
		_drive(REST + i * 0.5)
		_path.append(eye.position)
	if not await _land(run, land, 2.0, 12.0, 4.0, 420.0, [64, 96, 150, 180][level], [70, 104, 170, 200][level]):
		return false
	var wet := _shader("title_wet")
	wet.set_shader_parameter("deep", Vector3(0.10, 0.34, 0.55))
	wet.set_shader_parameter("sky", Vector3(0.62, 0.80, 0.95).lerp(Vector3(0.52, 0.34, 0.42), dread))
	wet.set_shader_parameter("far_sky", Vector3(1.0, 0.80, 0.58).lerp(Vector3(1.0, 0.46, 0.26), dread))
	wet.set_shader_parameter("sun", sun_to)
	wet.set_shader_parameter("sparkle", lerpf(1.0, 0.5, minf(dread * 1.5, 1.0)))
	var line := PackedVector3Array()
	var half := PackedFloat32Array()
	for i in 50:
		var z := -64.0 - i * 4.6
		line.append(Vector3(_river(z), -18.2, z))
		half.append(8.6)
	_stream(line, half, wet)
	# Wald im Tal
	for i: int in WOODS[level] / 4:
		if i % 40 == 0 and not await _pause(run):
			return false
		var d := 24.0 + 36.0 * _rng.randf() # dahinter uebernimmt der Fernwald
		var x := 8.0 + _rng.randf_range(-1.15, 1.15) * (d + 12.0)
		var z := -d
		if _noise.get_noise_2d(x * 1.5 + 40.0, z * 1.5) < lerpf(0.10, -0.06, smoothstep(40.0, 120.0, d)) or absf(x - _river(z)) < 12.0 or Vector2(x, z).distance_to(KEEP_AT) < 28.0:
			continue
		if d < 66.0 and x > _way(z) - 16.0 and x < _way(z) + 21.0:
			continue
		if HAMLETS.any(func(v: Array) -> bool: return v[0].distance_to(Vector2(x, z)) < 9.0):
			continue
		if _h(x, z) > 14.0:
			continue
		var fir := _noise.get_noise_2d(x * 0.7 - 200.0, z * 0.7) > 0.05
		var tone := Color.WHITE.lerp(Color("e8c890"), _rng.randf() * 0.5) if fir else Color(CROWN[g][_rng.randi() % 3])
		var near: bool = d < [30.0, 42.0, 60.0, 60.0][level]
		_tree(("fir1" if near else "far_fir") if fir else ("oak1" if near else "far_oak"), Vector3(x, _h(x, z), z), _rng.randf_range(1.35, 1.9), tone)
	if not await _forest(g, run) or not await _verge(g, run):
		return false
	# Rahmen: alte Eiche rechts, Buesche links
	_tree("grand", Vector3(15.8, _h(15.8, -3.4), -3.4), 1.9, Color(CROWN[g][0]))
	_tree("grand", Vector3(21.0, _h(21.0, -11.0), -11.0), 1.7, Color(CROWN[g][1]))
	_tree("grand", Vector3(-15.5, _h(-15.5, -7.0), -7.0), 1.8, Color(CROWN[g][1]))
	_tree("oak", Vector3(-20.0, _h(-20.0, -13.0), -13.0), 1.9, Color(CROWN[g][2]))
	for b: Array in [[8.9, 0.4, 1.0], [10.4, -1.6, 1.3], [2.3, 0.9, 0.8], [-7.6, 0.6, 1.2], [-9.4, -1.4, 1.4]]:
		_tree("bush", Vector3(b[0], _h(b[0], b[1]), b[1]), b[2], Color(CROWN[g][0]).lerp(Color("4f8f45"), 0.4))
	for b: Array in [[7.6, 0.9, 0.9], [3.0, 0.3, 0.7], [6.6, 1.3, 0.6], [-5.6, -2.0, 0.8], [11.6, 2.0, 1.0]]:
		_plant(Clutter.ROCK, Vector3(b[0], _h(b[0], b[1]), b[1]), b[2], Color("e6dccf"))
	var bloom: Array = [Color("fff3dc"), Color("ffcf4a"), Color("c78bff"), Color("ff86a8"), Color("7fb0ff")]
	if not await _carpet(run, 5200, 3.0, 12.0, 4.5, 44.0, [Color(GRASS[g][0]), Color(GRASS[g][1])], _free, bloom if g not in [2, 4] else []):
		return false
	if not await _grow(run):
		return false
	_castle(Vector3(KEEP_AT.x, -7.2, KEEP_AT.y), g)
	_doom(Vector3(150.0, 6.0, -225.0), [0.8, 0.95, 1.1, 1.3, 1.7, 1.1][g], g)
	if not await _army(g, run):
		return false
	_war(g)
	# Feuerkette den Fluss hinauf
	for i in 5:
		var s: Vector2 = [Vector2(-24, -58), Vector2(44, -84), Vector2(-20, -140), Vector2(62, -170), Vector2(104, -215)][i]
		_beacon(Vector3(s.x, _h(s.x, s.y), s.y), 1.25 + i * 0.14, i < mini(g + 1, 5))
	for i in 5:
		_mist(Vector3([-20.0, 30.0, -10.0, 60.0, 10.0][i], -13.0 + i * 1.6, -76.0 - i * 36.0), Vector2(150.0 + i * 40.0, 11.0 + i * 3.0), _dusk(Color(1.0, 0.86, 0.74, 0.55).lerp(Color(0.50, 0.33, 0.36, 0.55), dread), 0.50), i, 0.04)
	var p := _dust(Vector3(3, 3, -3), Vector3(14, 4, 8), [46, 46, 130, 40, 70, 90][g], 8.0, Color(["fff0b0", "e6923c", "ffffff", "d8ffb0", "ff8a4a", "ffc0dc"][g]), [0.045, 0.10, 0.07, 0.05, 0.05, 0.10][g])
	p.direction = Vector3(1, [0.2, -0.6, -1.0, 0.2, 1.0, -0.5][g], 0)
	p.initial_velocity_min = 0.2
	p.initial_velocity_max = 0.8
	p.gravity = Vector3(0.08, -0.04, 0)
	_flock(7, Vector3(4, 13, -58))
	return true


func _castle(at: Vector3, g: int) -> void:
	var k := MeshKit.new()
	var lit := MeshKit.new()
	var stone := Color("cfc6c4")
	var s := 1.7
	var spots := [Vector3(-9, 0, 5), Vector3(-3, 0, 8), Vector3(3, 0, 8), Vector3(9, 0, 5), Vector3(10, 0, -5), Vector3(-10, 0, -5)]
	for i in 6:
		_wall(k, at + spots[i] * s - Vector3(0, 2, 0), at + spots[(i + 1) % 6] * s - Vector3(0, 2, 0), 5.4 * s, 1.0 * s, stone)
		_tower(k, lit, at + spots[i] * s - Vector3(0, 2, 0), (1.5 if i in [1, 2] else 1.8) * s, (7.0 if i in [1, 2] else 8.4) * s, ROOF, 8, stone)
	_slab(k, at + Vector3(0, -2, 0), Vector3(8, 13, 6) * s, 0.0, stone.lightened(0.08))
	var roof := PrismMesh.new()
	roof.size = Vector3(6.6, 4.2, 8.6) * s
	k.add(roof, Transform3D(Basis(Vector3.UP, PI / 2.0), at + Vector3(0, 13.0 * s - 2 + 2.0 * s, 0) - Vector3(0, 0.1, 0)), ROOF)
	_tower(k, lit, at + Vector3(-3.5, 0, -1.0) * s, 1.7 * s, 17.0 * s, ROOF, 8, stone.lightened(0.05))
	_tower(k, lit, at + Vector3(4.0, 0, -1.5) * s, 1.4 * s, 13.5 * s, ROOF, 8, stone.lightened(0.05))
	_slab(k, at + Vector3(0, -2, 8.3 * s), Vector3(2.6, 3.4, 0.5) * s, 0.0, Color("5a3a26"))
	_add(k, _built)
	_add(lit, _bright)
	_flag(at + Vector3(-3.5, 22.0, -1.0) * s, 4.0, Vector2(5.0, 2.6), ROOF)


func _army(g: int, run: int) -> bool:
	# Der Hauptmann und sein Bannertraeger
	_troop("hero", [[ROCK_AT.x, ROCK_AT.y, 168, 1.6]], 0.0, 1.0)
	_flag(Vector3(8.0, _h(8.0, -1.9) - 0.1, -1.9), 5.6, Vector2(2.75, 1.6), Color("2456b8"))
	_troop("guard", [[8.9, -1.5, 176, 1.05], [3.1, -2.4, 172, 1.05]])
	_troop("hare", [[2.0, -1.3, 165, 1.0]])
	if g >= 1:
		_troop("healer", [[10.3, -2.3, 185, 1.05]])
	# Das Heer auf dem Hang: mit jedem Sieg mehr Bloecke
	var step_at := func(d: float, off: float) -> Vector2:
		return Vector2(_way(-d) + off, -d)
	var yaw := func(d: float) -> float:
		return rad_to_deg(atan2(_way(-d - 3.0) - _way(-d), -3.0))
	var blocks: Array = [["guard", 14.0, 0.0, 3, 5], ["guard", 24.5, 0.0, 4, 5], ["archer", 34.5, 0.0, 4, 4], ["rider", 45.0, 0.0, 3, 4], ["dwarf", 20.0, 9.5, 4, 3]]
	if g >= 1:
		blocks.append_array([["hare", 28.0, -9.0, 4, 3], ["guard", 30.0, 11.0, 5, 3]])
	if g >= 2:
		blocks.append_array([["wolf", 38.0, 11.0, 4, 3], ["dwarf", 40.0, -9.5, 5, 3]])
	if g >= 3:
		blocks.append_array([["archer", 50.0, 10.0, 6, 3], ["rider", 52.0, -10.0, 5, 2]])
	if g >= 4:
		blocks.append_array([["guard", 57.0, 0.0, 6, 4], ["frost", 19.0, -8.5, 3, 2]])
	for b: Array in blocks:
		if level < 2:
			b[4] = maxi(2, b[4] - (2 if level == 0 else 1))
		var at: Vector2 = step_at.call(b[1], b[2])
		_block(b[0] + "-", at, yaw.call(b[1]), b[3], b[4], 2.0 if b[0] == "rider" else 1.35)
		var f := at + Vector2(0.9, 0.4)
		_flag(Vector3(f.x, _h(f.x, f.y), f.y), 4.4, Vector2(2.0, 1.15), [Color("2456b8"), Color("c23a3a"), Color("2f9a52")][int(b[1]) % 3])
		if not await _pause(run):
			return false
	for i in mini(g, 4):
		var x := 11.6 + i * 1.75 # weit genug weg, dass sie auch aufgeklappt ganz im Bild sind
		_flag(Vector3(x, _h(x, -11.0 - 0.4 * i), -11.0 - 0.4 * i), 4.7, Vector2(1.35, 2.3), TROPHIES[i], true, true, -12.0)
	return true


## Erst steht das Titelbild still, dann fliegt die Kamera die Ziele des Feldzugs ab und kehrt zurueck, immer im Kreis
func _drive(t: float) -> void:
	var home: Array = [Vector3(0.9, 5.0, 10.4), Vector3(-1.3, 0.2, -20.0), 46.0] if wide else [Vector3(1.3, 6.0, 12.6), Vector3(3.2, 1.0, -20.0), 62.0]
	var at := fposmod(t, REST + FLIGHT[-1][0])
	var away := at - REST
	if away <= 0.0:
		_look(home[0], home[1], home[2], t, Vector3(0.5, 0.25, 0.6) if wide else Vector3(0.6, 0.25, 0.8), smoothstep(0.0, 5.0, at) * smoothstep(REST, REST - 5.0, at))
		return
	var n := 1
	while FLIGHT[n][0] < away:
		n += 1
	var key := func(i: int, what: int) -> Vector3: # Anfang und Ende sind das stehende Bild
		return home[what] if i <= 0 or i >= FLIGHT.size() - 1 else FLIGHT[i][what + 1]
	var when := func(i: int) -> float:
		return FLIGHT[clampi(i, 0, FLIGHT.size() - 1)][0] + minf(i, 0.0) * 4.0 + maxf(i - FLIGHT.size() + 1, 0.0) * 4.0
	var out: Array[Vector3] = []
	for what in 2:
		var t0: float = when.call(n - 1)
		out.append(key.call(n - 1, what).cubic_interpolate_in_time(key.call(n, what), key.call(n - 2, what), key.call(n + 1, what), (away - t0) / (when.call(n) - t0), when.call(n) - t0, when.call(n - 2) - t0, when.call(n + 1) - t0))
	var far := smoothstep(0.0, 5.0, away) * smoothstep(FLIGHT[-1][0], FLIGHT[-1][0] - 5.0, away)
	_look(out[0], out[1], lerpf(home[2], 48.0 if wide else 60.0, far), t, Vector3.ZERO)
	if wide:
		eye.rotate_object_local(Vector3.UP, 0.34 * far) # das Menue liegt links, die Ziele ziehen rechts daneben vorbei


## Kamera mit sanfter Fahrt
func _look(from: Vector3, to: Vector3, fov: float, t: float, sway := Vector3(1.2, 0.25, 1.4), slow := 1.0) -> void:
	var off := Vector3(sin(t * 0.14) * sway.x, sin(t * 0.17) * sway.y, (0.5 - 0.5 * cos(t * 0.10)) * -sway.z) * slow
	eye.position = from + off
	eye.look_at(to + off * Vector3(0.35, 0.3, 0.0))
	eye.fov = fov


## Schatten an oder aus, sofort
func shade(on: bool) -> void:
	if is_instance_valid(_lamp):
		_lamp.shadow_enabled = on and level > 0


## Schreibt Leuchten und Lichtstrahlen in den Bildschirm-Shader. Je Grafikstufe kommt etwas dazu.
func dress_show(mat: ShaderMaterial) -> void:
	var at := Vector2(-3, -3)
	var far := eye.global_position + sun_to * 400.0
	if not eye.is_position_behind(far):
		at = eye.unproject_position(far) / Vector2(size)
	mat.set_shader_parameter("sun_at", at)
	for key: String in show:
		mat.set_shader_parameter(key, show[key] * ([0.0, 0.0, 0.6, 2.2][level] if key == "rays" else [0.0, 0.7, 0.9, 1.35][level]) if key in ["rays", "bloom"] else show[key])


func _air(sky: Dictionary, sun: Array, ambient: Array, fog: Array, light_dir := Vector3.ZERO) -> void:
	sun_to = (sky["at"] as Vector3).normalized()
	for key: String in ["c0", "c1", "c2", "c3", "lift", "hi", "lo", "orb", "at", "disc", "glare", "stars", "moon", "cover", "bank", "omen_at", "omen"]:
		_sky.set_shader_parameter(key, _vec(sky.get(key)))
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.radiance_size = Sky.RADIANCE_SIZE_32
	env.sky.sky_material = _sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = _dusk(ambient[0], 1.0)
	env.ambient_light_energy = ambient[1]
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.fog_enabled = true
	env.fog_light_color = _dusk(fog[0], 0.50)
	env.fog_density = fog[1]
	env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = env
	_root.add_child(we)
	var light := DirectionalLight3D.new()
	var dir := light_dir.normalized() if light_dir != Vector3.ZERO else sun_to
	light.look_at_from_position(Vector3.ZERO, -dir)
	light.light_color = _dusk(sun[0], 1.05)
	light.light_energy = sun[1]
	light.shadow_enabled = level > 0
	_lamp = light
	light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if level < 2 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	light.directional_shadow_max_distance = 70.0 if level > 1 else 45.0
	light.directional_shadow_split_1 = 0.3
	light.shadow_opacity = sun[2] if sun.size() > 2 else 1.0
	_root.add_child(light)
	for m: ShaderMaterial in [_body, _leaf]:
		m.set_shader_parameter("sun", dir)


## Alter Wald: weniger Halme, sonst flirrt es zwischen den groben Bildpunkten
static func _sparse() -> float:
	return 0.4 if Looks.now == Looks.WILDS else 1.0


## Farben von Licht und Dunst, im Alten Wald grauer und tiefer
static func _dusk(c: Color, deep := 0.72) -> Color:
	if Looks.now != Looks.WILDS:
		return c
	var grey := c.r * 0.3 + c.g * 0.59 + c.b * 0.11
	var out := Color(grey, grey, grey).lerp(c, 0.6)
	return Color(out.r * deep, out.g * deep * 0.97, out.b * deep * 0.94, c.a)


static func _vec(value: Variant) -> Variant:
	if value is Color:
		return Vector3(value.r, value.g, value.b)
	return value


## Netz, das zur Ferne hin groeber wird: von near bis far Meter vor der Kamera (Standort x0, z0).
func _land(run: int, mat: ShaderMaterial, x0: float, z0: float, near := 2.0, far := 420.0, rows := 110, cols := 130, open := 1.35) -> bool:
	_ground = mat
	mat.set_shader_parameter("crisp", float(crisp))
	var v := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	for r in rows + 1:
		var d := near * pow(far / near, float(r) / rows)
		for k in cols + 1:
			var x := x0 + (float(k) / cols * 2.0 - 1.0) * (d * open + 5.0)
			v.append(Vector3(x, _h(x, z0 - d), z0 - d))
		if not await _pause(run):
			return false
	var n := PackedVector3Array()
	n.resize(v.size())
	var w := cols + 1
	for r in rows + 1:
		for k in cols + 1:
			var a := v[r * w + mini(k + 1, cols)] - v[r * w + maxi(k - 1, 0)]
			var b := v[mini(r + 1, rows) * w + k] - v[maxi(r - 1, 0) * w + k]
			var up := a.cross(b).normalized()
			n[r * w + k] = up
			var soil := _soil(v[r * w + k], up.y)
			c.append(soil[0])
			uv.append(Vector2(soil[1], soil[2]))
		if not await _pause(run):
			return false
	# In Kacheln: Was die Kamera nicht sieht, wird gar nicht erst gezeichnet
	var tall := ceili(rows / 6.0)
	var broad := ceili(cols / 5.0)
	for r0 in range(0, rows, tall):
		for k0 in range(0, cols, broad):
			var r1 := mini(r0 + tall, rows)
			var k1 := mini(k0 + broad, cols)
			var own := k1 - k0 + 1
			var part := [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedVector2Array(), PackedInt32Array()]
			for r in range(r0, r1 + 1):
				var from := r * w + k0
				part[0].append_array(v.slice(from, from + own))
				part[1].append_array(n.slice(from, from + own))
				part[2].append_array(c.slice(from, from + own))
				part[3].append_array(uv.slice(from, from + own))
			for r in r1 - r0:
				for k in own - 1:
					var i := r * own + k
					part[4].append_array([i, i + own, i + 1, i + 1, i + own, i + own + 1])
			var node := _mesh(part[0], part[1], part[2], part[3], part[4], mat)
			if level < 2: # der Boden wirft kaum sichtbare Schatten
				node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if not await _pause(run):
			return false
	return true


func _mesh(v: PackedVector3Array, n: PackedVector3Array, c: PackedColorArray, uv: PackedVector2Array, idx: PackedInt32Array, mat: Material) -> MeshInstance3D:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	if not c.is_empty():
		arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	mesh.surface_set_material(0, mat)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	_root.add_child(node)
	return node


## Wasserflaeche als Band entlang einer Linie: Punkte (x, y, z), Breite je Punkt.
func _stream(line: PackedVector3Array, half: PackedFloat32Array, mat: Material) -> void:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	for i in line.size():
		var way := line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]
		var side := Vector3(way.z, 0, -way.x).normalized()
		for k in 5:
			var f := k / 2.0 - 1.0
			v.append(line[i] + side * half[i] * f)
			n.append(Vector3.UP)
			uv.append(Vector2(half[i] * (1.0 - absf(f)), 1.0))
			if i < line.size() - 1 and k < 4:
				var q := i * 5 + k
				idx.append_array([q, q + 1, q + 5, q + 1, q + 6, q + 5])
	(_mesh(v, n, PackedColorArray(), uv, idx, mat).mesh as ArrayMesh).surface_set_material(0, mat)


func _tree_mesh(kind: String) -> Mesh:
	if kind in _shapes:
		return _shapes[kind]
	var lod := 2 if level > 1 else 1
	var mesh: Mesh
	if Looks.now == Looks.WILDS: # dieselben gemalten Baeume wie im Spiel, sonst bleibt die Ferne leer
		mesh = Crowns.painted(_leaf, 3) if kind == "bush" else Crowns.make(Vector3i(Looks.WILDS, 1, 0 if "fir" in kind else (1 if kind in ["oak1", "far_oak"] else 2)), _leaf, false)
		_shapes[kind] = mesh
		return mesh
	match kind:
		"oak":
			mesh = Foliage.oak(_leaf, lod)
		"lone":
			mesh = Foliage.oak(_leaf, lod, true)
		"fir":
			mesh = Foliage.fir(_leaf, lod, false)
		"oak1":
			mesh = Foliage.oak(_leaf, 1)
		"fir1":
			mesh = Foliage.fir(_leaf, 1, false)
		"bush":
			mesh = Foliage.bush(_leaf)
		"grand":
			mesh = _grand()
		"crown":
			mesh = _grand(false)
		"far_fir":
			var k := Foliage.Leafy.new()
			for t in 4:
				var y := 0.5 + t * 0.95
				var r := 1.45 - t * 0.33
				var tone := Color("2c6a5d").lerp(Color("52a48c"), t / 3.0)
				for i in 7:
					var p := Vector3(cos(i * TAU / 7.0 + t), 0, sin(i * TAU / 7.0 + t))
					var q := Vector3(cos((i + 1) * TAU / 7.0 + t), 0, sin((i + 1) * TAU / 7.0 + t))
					k.tri([p * r * (1.0 + 0.14 * (i % 2)) + Vector3(0, y, 0), q * r * (1.0 + 0.14 * ((i + 1) % 2)) + Vector3(0, y, 0), Vector3(0, y + 1.7 - t * 0.12, 0)], [p + Vector3.UP * 0.4, q + Vector3.UP * 0.4, Vector3.UP], tone)
			mesh = k.build(_leaf)
		"far_oak":
			var k := Foliage.Leafy.new()
			for blob: Array in [[Vector3(0, 2.7, 0), 1.25], [Vector3(0.95, 2.0, 0.35), 0.95], [Vector3(-0.85, 1.9, 0.5), 1.0], [Vector3(-0.1, 1.8, -0.95), 0.95]]:
				var spot := func(ring: int, i: int) -> Array:
					var t: float = [0.0, 0.8, 1.6, 2.5][ring]
					var a := (i % 6) * TAU / 6.0 + ring * 0.5
					var out := Vector3(sin(t) * cos(a), cos(t) * 0.82, sin(t) * sin(a))
					return [out * blob[1] * (1.0 + 0.12 * sin(i * 2.4 + ring + blob[0].x)), (out + (blob[0] - Vector3(0, 1.8, 0)) * 0.3).normalized(), [0.0, 0.05, 0.22, 0.45][ring] + (0.10 if blob[0].y < 2.5 else 0.0)]
				for i in 6:
					k.face([spot.call(0, 0), spot.call(1, i), spot.call(1, i + 1)], blob[0])
					for ring: int in [1, 2]:
						k.face([spot.call(ring, i), spot.call(ring + 1, i), spot.call(ring, i + 1)], blob[0])
						k.face([spot.call(ring, i + 1), spot.call(ring + 1, i), spot.call(ring + 1, i + 1)], blob[0])
			Foliage._trunk(k, 0.22, 1.7)
			mesh = k.build(_leaf)
	_shapes[kind] = mesh
	return mesh


## Grosser Baum fuer den Vordergrund: Aeste, viele Laubpolster und dichte Blattkarten. Etwa doppelt so fein wie im Spiel.
func _grand(trunk := true) -> Mesh:
	var k := Foliage.Leafy.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var limb := func(a: Vector3, b: Vector3, r0: float, r1: float) -> void:
		var way := (b - a).normalized()
		var x := way.cross(Vector3(0.3, 0.1, 1.0)).normalized()
		var z := way.cross(x)
		for i in 7:
			var p := x * cos(i * TAU / 7.0) + z * sin(i * TAU / 7.0)
			var q := x * cos((i + 1) * TAU / 7.0) + z * sin((i + 1) * TAU / 7.0)
			k.tri([a + p * r0, a + q * r0, b + p * r1], [p, q, p], Foliage.BARK, Vector2(1, 0))
			k.tri([a + q * r0, b + q * r1, b + p * r1], [q, q, p], Foliage.BARK, Vector2(1, 0))
	if trunk:
		limb.call(Vector3(0, -0.1, 0), Vector3(0.02, 0.35, 0), 0.42, 0.25)
		limb.call(Vector3(0.02, 0.35, 0), Vector3(-0.06, 1.5, 0.03), 0.25, 0.18)
	limb.call(Vector3(-0.06, 1.5, 0.03), Vector3(0.05, 2.9, 0), 0.18, 0.09)
	var tips: Array[Vector3] = [Vector3(1.15, 2.35, 0.2), Vector3(-1.2, 2.2, 0.35), Vector3(0.2, 2.45, -1.15), Vector3(-0.35, 2.35, 1.2), Vector3(0.75, 3.15, 0.75), Vector3(-0.8, 3.2, -0.5), Vector3(0.1, 3.75, 0.1), Vector3(0.8, 3.0, -0.75), Vector3(-0.7, 3.1, 0.75)]
	for i in tips.size():
		limb.call(Vector3(0, 1.35 + 0.12 * i, 0), tips[i] * Vector3(0.8, 0.93, 0.8), 0.10, 0.035)
		for j in (4 if level > 1 else 2):
			var heart := tips[i] + Vector3(rng.randf_range(-0.5, 0.5), rng.randf_range(-0.12, 0.34), rng.randf_range(-0.5, 0.5))
			var r := rng.randf_range(0.36, 0.56) * (1.0 if level > 1 else 1.3)
			var shade := lerpf(0.66, 1.0, smoothstep(1.9, 4.0, heart.y))
			for ring in 3:
				for q in 7:
					var at := func(rr: int, s: int) -> Array:
						var t: float = [0.0, 0.75, 1.4, 2.1][rr]
						var b := TAU * (s % 7) / 7.0 + rr * 0.45
						var out := Vector3(sin(t) * cos(b), cos(t), sin(t) * sin(b))
						return [out * r * (1.0 + 0.12 * sin(b * 3.0 + i + j)) * Vector3(1.15, 0.8, 1.15), (out + (heart - Vector3(0, 2.4, 0)) * 0.35).normalized(), 1.0 - shade * [1.0, 0.95, 0.74, 0.5][rr]]
					if ring > 0:
						k.face([at.call(ring, q), at.call(ring + 1, q), at.call(ring, q + 1)], heart)
						k.face([at.call(ring, q + 1), at.call(ring + 1, q), at.call(ring + 1, q + 1)], heart)
					else:
						k.face([at.call(0, 0), at.call(1, q), at.call(1, q + 1)], heart)
			var many := 13 if level > 1 else 9
			for c in many:
				var y := 0.95 - 1.55 * (c + 0.5) / many
				var a := c * 2.39996 + i + j * 0.7
				var dir := Vector3(sqrt(1.0 - y * y) * cos(a), y, sqrt(1.0 - y * y) * sin(a))
				var side := dir.cross(Vector3(0.1, 1.0, 0.2)).normalized()
				var lean := (dir + side * rng.randf_range(-0.6, 0.6) + Vector3(0, -0.25, 0)).normalized()
				side = lean.cross(Vector3(0.1, 1.0, 0.2)).normalized()
				var w := rng.randf_range(0.15, 0.22)
				k.card(heart + dir * r * Vector3(1.12, 0.82, 1.12), side * w, lean.cross(side).lerp(lean, 0.5).normalized() * w, dir, shade * rng.randf_range(0.88, 1.08), Vector2((c + i) % 7, (c + j) % 5) * 3.0)
	return k.build(_leaf)


func _tree(kind: String, at: Vector3, s: float, color: Color, shine := 0.0) -> void:
	if kind.begins_with("far") or kind == "bush" and at.z < -26.0:
		var up := Vector3(_h(at.x - 1.0, at.z) - _h(at.x + 1.0, at.z), 2.0, _h(at.x, at.z - 1.0) - _h(at.x, at.z + 1.0)).normalized()
		var side := up.cross(Vector3.BACK).normalized()
		_spots.append([Transform3D(Basis(side, up, side.cross(up)).scaled_local(Vector3.ONE * s * (4.6 if kind != "bush" else 3.0)), at + up * 0.3 + Vector3(-0.5, 0, 0.5) * s), Color.WHITE])
	var tilt := Basis(Vector3(cos(at.x), 0, sin(at.x)), 0.05)
	_woods.get_or_add(kind, []).append([Transform3D((tilt * Basis(Vector3.UP, _rng.randf() * TAU)).scaled(Vector3(s, s * _rng.randf_range(0.92, 1.12), s)), at - Vector3(0, 0.06 * s, 0)), Color(color, shine)])


func _plant(kind: int, at: Vector3, s: float, color := Color.WHITE) -> void:
	_plants.get_or_add(kind, []).append([Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(s, s * _rng.randf_range(0.85, 1.2), s)), at - Vector3(0, 0.03, 0)), color])


## Stellt alles Gesammelte auf: je Art ein Netz mit vielen Kopien.
func _grow(run: int) -> bool:
	if not _spots.is_empty():
		var flat := PlaneMesh.new()
		flat.size = Vector2.ONE
		flat.material = _shader("title_spot")
		if not await _tiles(run, flat, _spots, true, 44.0, false):
			return false
	for kind: String in _woods:
		if not await _tiles(run, _tree_mesh(kind), _woods[kind], false, 44.0, not kind.begins_with("far")):
			return false
	for kind: int in _plants:
		if kind not in _shapes:
			match kind:
				Clutter.GRASS: _shapes[kind] = Clutter._grass(_blade)
				Clutter.TALL: _shapes[kind] = Clutter._tall(_blade)
				Clutter.FERN: _shapes[kind] = Clutter._fern(_blade)
				Clutter.DAISY: _shapes[kind] = Clutter._daisies(_blade)
				Clutter.HEATHER: _shapes[kind] = Clutter._heather(_blade)
				Clutter.REED: _shapes[kind] = Clutter._reed(_blade)
				Clutter.PEBBLES: _shapes[kind] = Clutter._pebbles(_raw)
				Clutter.ROCK: _shapes[kind] = Clutter._rock(_raw)
				Clutter.TOADS: _shapes[kind] = Clutter._toads(_built)
				Clutter.LOG: _shapes[kind] = Clutter._log(_built)
				Clutter.STUMP: _shapes[kind] = Clutter._stump(_built)
		var solid := kind in [Clutter.ROCK, Clutter.LOG, Clutter.STUMP]
		if not await _tiles(run, _shapes[kind], _plants[kind], true, 33.0, solid, 0.0 if solid or kind in [Clutter.PEBBLES, Clutter.TOADS] else HALM):
			return false
	return true


## Verteilt die Kopien auf Kacheln. Nur Kacheln im Blickfeld und knapp daneben werden gezeichnet.
## reach: dahinter sind Halme auf null geschrumpft (title_blade.gdshader), die Kachel kann weg.
func _tiles(run: int, mesh: Mesh, list: Array, colors: bool, cell: float, shadow: bool, reach := 0.0) -> bool:
	var plots := {}
	for one: Array in list:
		var at: Vector3 = one[0].origin
		plots.get_or_add(Vector2i(floori(at.x / cell), floori(at.z / cell)), []).append(one)
	for plot: Vector2i in plots:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = not colors
		mm.use_colors = true # sonst rechnet der Kompatibilitaetsmodus mit Schwarz
		mm.mesh = mesh
		var node := _fill(mm, plots[plot], colors)
		node.extra_cull_margin = 1.5 # Wind
		if reach > 0.0:
			node.visibility_range_end = reach + cell
		if not shadow:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if not await _pause(run):
			return false
	return true


func _fill(mm: MultiMesh, list: Array, colors: bool) -> MultiMeshInstance3D:
	mm.instance_count = list.size()
	for i in list.size():
		mm.set_instance_transform(i, list[i][0])
		if colors:
			mm.set_instance_color(i, list[i][1])
		else:
			mm.set_instance_color(i, Color.WHITE)
			mm.set_instance_custom_data(i, list[i][1])
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	_root.add_child(node)
	return node


## Dichter Teppich vor der Kamera, nach hinten duenner. free(x, z) sagt, ob dort etwas wachsen darf.
func _carpet(run: int, many: int, x0: float, z0: float, near: float, far: float, tones: Array, free: Callable, flowers: Array = [], open := 1.15) -> bool:
	for i in int(many * LUSH[level] * _sparse()):
		var d := near + (far - near) * pow(_rng.randf(), 1.7)
		var x := x0 + _rng.randf_range(-1.0, 1.0) * (d * open + 1.0)
		var z := z0 - d
		if not free.call(x, z):
			continue
		var p := Vector3(x, _h(x, z), z)
		var tone: Color = (tones[0] as Color).lerp(tones[1], _rng.randf())
		var patch := _noise.get_noise_2d(x * 5.0 + 300.0, z * 5.0)
		if not flowers.is_empty() and patch > 0.16 and _rng.randf() < 0.55:
			var bed := posmod(floori(_noise.get_noise_2d(x * 1.2 - 700.0, z * 1.2) * 9.0), flowers.size())
			_plant(Clutter.DAISY if bed % 3 != 2 else Clutter.HEATHER, p, _rng.randf_range(0.9, 1.5), flowers[bed] if _rng.randf() < 0.85 else flowers[(bed + 1) % flowers.size()])
		elif patch < -0.24 and _rng.randf() < 0.5:
			_plant(Clutter.TALL, p, _rng.randf_range(0.7, 1.05), tone.lerp(Color("d8c765"), 0.25))
		elif _noise.get_noise_2d(x * 9.0 - 90.0, z * 9.0) + _rng.randf_range(-0.12, 0.12) > -0.02:
			_plant(Clutter.GRASS, p, _rng.randf_range(0.65, 1.1), tone)
		if i % 64 == 0 and not await _pause(run):
			return false
	return true


## "guard-" heisst: schlichte Fassung, fuer Bloecke in der Ferne. Der Hauptmann ist derselbe wie im Spiel.
func _figure(kind: String) -> Mesh:
	if kind not in _shapes:
		var base: ArrayMesh
		Looks.raw = kind != "hero"
		if kind == "hero":
			base = Squad.figure("hero")
		else:
			base = KGame.build(kind.trim_suffix("-"), _body, level > 1 and not kind.ends_with("-"))
			if level > 1 and not kind.ends_with("-"):
				base = Trim.dress(base, kind, _body)
		# Die neuen Figuren sind schon fein genug gebaut. Runden wuerde ihre kleinen Dreiecke auseinanderreissen
		_shapes[kind] = _round(base, 3 if level > 2 else 2) if level > 1 and KGame.classic and not kind.ends_with("-") else base
		Looks.raw = false
		Looks.enroll(_shapes[kind], [], true)
	return _shapes[kind]


## Feinere Figuren aus denselben Modellen: Jedes Dreieck wird in cuts x cuts Teile gebogen (PN-Dreiecke),
## weiche Kanten werden rund, harte Kanten ueber etwa 50 Grad bleiben scharf.
func _round(mesh: ArrayMesh, cuts: int) -> ArrayMesh:
	var arr := Looks.plain(mesh)
	var pts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var col: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var order: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] else PackedInt32Array(range(pts.size()))
	var faces := {} # Ort -> Normalen (nach Flaeche gewichtet) der Dreiecke dort
	var flat := PackedVector3Array()
	for i in range(0, order.size(), 3):
		var n := (pts[order[i + 2]] - pts[order[i]]).cross(pts[order[i + 1]] - pts[order[i]])
		flat.append(n)
		for k in 3:
			faces.get_or_add(Vector3i((pts[order[i + k]] * 2000.0).round()), []).append(n)
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	var v2 := PackedVector3Array()
	var n2 := PackedVector3Array()
	var c2 := PackedColorArray()
	var u2 := PackedVector2Array()
	# Erst die Normalen aller Ecken. Je Kante gilt fuer beide Nachbarn dieselbe Biegung, sonst klaffen Risse.
	var corner := PackedVector3Array()
	corner.resize(order.size())
	var edges := {} # [Ort, Ort] -> Normalen am ersten Ort
	for i in range(0, order.size(), 3):
		if flat[i / 3].length_squared() < 0.0000000001:
			continue
		var own := flat[i / 3].normalized()
		var tiny := _small(pts[order[i]], pts[order[i + 1]], pts[order[i + 2]])
		for k in 3:
			var sum := Vector3.ZERO
			if not tiny:
				for f: Vector3 in faces[Vector3i((pts[order[i + k]] * 2000.0).round())]:
					if f.length_squared() > 0.0000000001 and f.normalized().dot(own) > 0.70:
						sum += f
			corner[i + k] = sum.normalized() if sum.length_squared() > 0.0000000001 else own
		for a in 3:
			for e in 3:
				if a != e and not tiny:
					edges.get_or_add([Vector3i((pts[order[i + a]] * 2000.0).round()), Vector3i((pts[order[i + e]] * 2000.0).round())], []).append(corner[i + a])
	for i in range(0, order.size(), 3):
		if flat[i / 3].length_squared() < 0.0000000001:
			continue
		var p: Array[Vector3] = [pts[order[i]], pts[order[i + 1]], pts[order[i + 2]]]
		var n: Array[Vector3] = [corner[i], corner[i + 1], corner[i + 2]]
		var tiny := _small(p[0], p[1], p[2])
		if tiny: # Augen und Nieten: ein Stueck vor die gewoelbte Flaeche
			for k in 3:
				p[k] += n[k] * 0.022
		# Stuetzpunkte der gebogenen Flaeche
		var b := {}
		for a in 3:
			for e in 3:
				if a == e:
					continue
				var bow := Vector3.ZERO
				if not tiny:
					var all: Array = edges[[Vector3i((p[a] * 2000.0).round()), Vector3i((p[e] * 2000.0).round())]]
					for one: Vector3 in all:
						if one.dot(all[0]) < 0.70: # harte Kante bleibt gerade
							bow = Vector3.ZERO
							break
						bow += one
					bow = bow.normalized()
				b[a * 3 + e] = (p[a] * 2.0 + p[e] - bow * (p[e] - p[a]).dot(bow)) / 3.0
		var mid := Vector3.ZERO
		for key in b:
			mid += b[key] / 6.0
		mid += (mid - (p[0] + p[1] + p[2]) / 3.0) * 0.5
		var spot := func(x: int, y: int) -> void:
			var u := 1.0 - float(x + y) / cuts
			var v := float(x) / cuts
			var w := float(y) / cuts
			v2.append(p[0] * u * u * u + p[1] * v * v * v + p[2] * w * w * w + (b[1] * u * u * v + b[3] * u * v * v + b[2] * u * u * w + b[6] * u * w * w + b[5] * v * v * w + b[7] * v * w * w) * 3.0 + mid * 6.0 * u * v * w)
			n2.append((n[0] * u + n[1] * v + n[2] * w).normalized())
			c2.append(col[order[i]] * u + col[order[i + 1]] * v + col[order[i + 2]] * w)
			u2.append(uv[order[i]])
		for x in cuts:
			for y in cuts - x:
				spot.call(x, y)
				spot.call(x + 1, y)
				spot.call(x, y + 1)
				if x + y < cuts - 1:
					spot.call(x + 1, y)
					spot.call(x + 1, y + 1)
					spot.call(x, y + 1)
	out[Mesh.ARRAY_VERTEX] = v2
	out[Mesh.ARRAY_NORMAL] = n2
	out[Mesh.ARRAY_COLOR] = c2
	out[Mesh.ARRAY_TEX_UV] = u2
	var fine := ArrayMesh.new()
	fine.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)
	fine.surface_set_material(0, _body)
	return fine


static func _small(a: Vector3, b: Vector3, c: Vector3) -> bool:
	return maxf(a.distance_to(b), maxf(b.distance_to(c), c.distance_to(a))) < 0.16


## Trupp aus gleichen Figuren. list: [x, z, Blickrichtung in Grad (0 = zur Kamera), Groesse, y-Versatz]
func _troop(kind: String, list: Array, fight := 0.0, cape := 0.6) -> void:
	if list.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.use_colors = true
	mm.mesh = _figure(kind)
	var out := []
	for i in list.size():
		var f: Array = list[i]
		var s: float = f[3] if f.size() > 3 else 1.0
		var up: float = f[4] if f.size() > 4 else 0.0
		out.append([Transform3D(Basis(Vector3.UP, deg_to_rad(f[2])).scaled(Vector3.ONE * s), Vector3(f[0], _h(f[0], f[1]) + up - 0.05, f[1])), Color(_rng.randf() * 6.0, 0.0, fight, cape)])
	var node := _fill(mm, out, false)
	node.material_override = _body # auch der Hauptmann aus dem Spiel bekommt das Licht des Titelbilds
	if kind == "hero":
		var hot := MultiMesh.new()
		hot.transform_format = MultiMesh.TRANSFORM_3D
		hot.use_custom_data = true
		hot.use_colors = true
		hot.mesh = Flame.blade()
		var fire := _fill(hot, out, false)
		fire.material_override = _burning("oath", 2)
		fire.extra_cull_margin = 3.0
		fire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if level < 2 and kind.ends_with("-"):
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Aufgestellter Block: Mitte, Blick, Reihen und Glieder. Er steht, denn Schritte ohne Weg sehen albern aus.
func _block(kind: String, mid: Vector2, yaw: float, wide_n: int, deep_n: int, gap := 1.5, s := 1.0) -> void:
	var list := []
	var way := Vector2(sin(deg_to_rad(yaw)), cos(deg_to_rad(yaw)))
	for r in deep_n:
		for c in wide_n:
			var p := mid - way * (r - (deep_n - 1) / 2.0) * gap * 1.15 + way.orthogonal() * (c - (wide_n - 1) / 2.0) * gap
			p += Vector2(_rng.randf_range(-0.12, 0.12), _rng.randf_range(-0.12, 0.12))
			list.append([p.x, p.y, yaw + _rng.randf_range(-5, 5), s])
	_troop(kind, list)


func _fire(at: Vector3, big: float, kind := "camp", halo := 5.0, glow := 0.42, sparks := 12) -> void:
	var c: Array = FIRES[kind]
	var n := Flame.fire(Vector3.ZERO, big * 1.05, big * 1.6, "camp", halo > 0.0)
	n.material_override = _burning(kind)
	n.position = at
	_root.add_child(n)
	if halo > 0.0:
		_halo(at + Vector3(0, big * 0.6, 0), big * halo, Color(c[3], glow), true)
	if sparks > 0:
		var p := _dust(at + Vector3(0, big * 0.7, 0), Vector3.ONE * 0.22 * big, sparks, 2.2, c[1], 0.028 + 0.024 * big)
		p.direction = Vector3.UP
		p.spread = 24.0
		p.gravity = Vector3(0.35, 0.5, 0.0) * big
		p.initial_velocity_min = 0.6 * big
		p.initial_velocity_max = 1.6 * big


## Material fuer Feuer: Farbe je Art, Aufwand nach der Grafikstufe des Titelbilds
func _burning(kind: String, bearer := 0) -> ShaderMaterial:
	var key := "%s%d" % [kind, bearer]
	if key not in _burns:
		var m: ShaderMaterial = Flame.look("oath", bearer).duplicate()
		for i in 3:
			m.set_shader_parameter(["core", "mid", "rim"][i], _vec(FIRES[kind][i]))
		m.set_shader_parameter("clock", -1.0)
		m.set_shader_parameter("lean", 0.0)
		m.set_shader_parameter("rank", maxf(level - 1.0, 0.0))
		_burns[key] = m
	return _burns[key]


func _halo(p: Vector3, size_m: float, color: Color, flicker := false, beam := Vector2.ZERO) -> void:
	var m := _shader("title_halo")
	m.set_shader_parameter("tint", color)
	var q := QuadMesh.new()
	q.size = Vector2(size_m, size_m) if beam == Vector2.ZERO else beam
	if beam != Vector2.ZERO:
		m.set_shader_parameter("beam", 1.0)
		q.center_offset = Vector3(0, beam.y / 2.0, 0)
	q.material = m
	var n := MeshInstance3D.new()
	n.mesh = q
	n.position = p
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root.add_child(n)
	if flicker:
		_halos.append(n)


func _mist(at: Vector3, room: Vector2, color: Color, seed_n: float, drift := 0.05) -> void:
	var m := _shader("title_mist")
	m.set_shader_parameter("tint", color)
	m.set_shader_parameter("seed", seed_n)
	m.set_shader_parameter("drift", drift)
	var q := QuadMesh.new()
	q.size = room
	q.material = m
	var n := MeshInstance3D.new()
	n.mesh = q
	n.position = at
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root.add_child(n)


func _dust(at: Vector3, room: Vector3, amount: int, life: float, color: Color, size_m: float) -> CPUParticles3D:
	var p := dust(at, room, amount, life, color, size_m * 0.7)
	_root.add_child(p)
	return p


func _flock(many: int, at: Vector3, speed := 5.5, s := 1.0) -> void:
	for i in many:
		var one := bird(_bright)
		one.scale = Vector3.ONE * s
		one.set_meta("speed", speed)
		one.set_meta("at", at + Vector3(-i * 3.4 - 2.0 * (i % 2), 1.6 * sin(i * 2.1), -3.0 * (i % 3)) * s)
		_root.add_child(one)
		_birds.append(one)


## Fahne an der Stange oder, mit hang, am Querholz haengend.
func _flag(at: Vector3, tall: float, room: Vector2, tint: Color, hang := false, horde := false, yaw := 0.0, glow := 0.0, pole := true) -> void:
	var m := _shader("title_cloth")
	m.set_shader_parameter("tint", _vec(tint))
	m.set_shader_parameter("horde", float(horde))
	m.set_shader_parameter("hang", float(hang))
	m.set_shader_parameter("seed", fposmod(at.x * 2.3 + at.z, 6.0))
	m.set_shader_parameter("aspect", room.x / room.y)
	m.set_shader_parameter("own_light", Vector3.ONE * glow)
	if horde:
		m.set_shader_parameter("trim", Vector3(0.20, 0.14, 0.24))
	var q := PlaneMesh.new()
	q.orientation = PlaneMesh.FACE_Z
	q.size = room
	q.subdivide_width = 2 if hang else 14
	q.subdivide_depth = 14 if hang else 2
	q.material = m
	var n := MeshInstance3D.new()
	n.mesh = q
	var turn := Basis(Vector3.UP, deg_to_rad(yaw))
	n.basis = turn
	n.position = at + (Vector3(0, tall - room.y / 2.0 - 0.1, 0) + turn * Vector3(0, 0, 0.1) if hang else Vector3(0, tall - room.y / 2.0 - 0.1, 0) + turn * Vector3(room.x / 2.0, 0, 0))
	_root.add_child(n)
	if not pole:
		return
	var k := MeshKit.new()
	k.cone(at + Vector3(0, tall / 2.0, 0), 0.07, 0.055, tall, 6, Color("6a4a30"))
	if horde:
		k.cone(at + Vector3(0, tall + 0.22, 0), 0.1, 0.0, 0.5, 4, Color("ede3c8"))
	else:
		k.cone(at + Vector3(0, tall + 0.1, 0), 0.05, 0.14, 0.18, 6, GOLD)
		k.cone(at + Vector3(0, tall + 0.36, 0), 0.14, 0.0, 0.36, 6, GOLD.lightened(0.3))
	if hang:
		var bar := BoxMesh.new()
		bar.size = Vector3(room.x + 0.3, 0.09, 0.09)
		k.add(bar, Transform3D(turn, at + Vector3(0, tall - 0.1, 0) + turn * Vector3(0, 0, 0.06)), Color("6a4a30"))
	_add(k, _built)


func _add(kit: MeshKit, mat: Material) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = kit.build(mat)
	_root.add_child(n)
	return n


static func _slab(kit: MeshKit, at: Vector3, room: Vector3, yaw: float, color: Color) -> void:
	var m := BoxMesh.new()
	m.size = room
	kit.add(m, Transform3D(Basis(Vector3.UP, yaw), at + Vector3(0, room.y / 2.0, 0)), color)


## Runder Turm mit Zinnen oder spitzem Dach, s = Massstab der Einzelheiten
static func _tower(kit: MeshKit, lamps: MeshKit, at: Vector3, r: float, tall: float, roof: Color, sides := 10, stone := STONE, windows := true) -> void:
	kit.cone(at + Vector3(0, tall * 0.06, 0), r * 1.25, r * 1.08, tall * 0.12, sides, stone.darkened(0.22))
	kit.cone(at + Vector3(0, tall / 2.0, 0), r * 1.04, r * 0.92, tall, sides, stone)
	kit.cone(at + Vector3(0, tall * 0.62, 0), r * 1.04, r * 1.04, tall * 0.03, sides, stone.lightened(0.18))
	kit.cone(at + Vector3(0, tall + r * 0.08, 0), r * 0.92, r * 1.22, r * 0.5, sides, stone.lightened(0.14))
	for i in sides:
		var a := (i + 0.5) * TAU / sides
		_slab(kit, at + Vector3(sin(a) * r * 1.1, tall + r * 0.32, cos(a) * r * 1.1), Vector3(r * 0.36, r * 0.42, r * 0.22), a, stone.lightened(0.10 if i % 2 else 0.0))
	if roof.a > 0.5:
		kit.cone(at + Vector3(0, tall + r * 1.75, 0), r * 1.12, 0.0, r * 2.9, sides, roof)
		kit.cone(at + Vector3(0, tall + r * 3.3, 0), r * 0.13, 0.0, r * 0.6, 5, GOLD)
	if windows and lamps:
		for i in 3:
			var a := -0.5 + i * 0.5
			for y: float in [0.45, 0.78]:
				_slab(lamps, at + Vector3(sin(a), 0, cos(a)) * r * (1.04 - 0.12 * y) * 0.965 + Vector3(0, tall * y - r * 0.2 + (i % 2) * r * 0.3, 0), Vector3(r * 0.13, r * 0.36, r * 0.05), a, Color("ffd98a"))


## Mauer mit Zinnen von a nach b (Fusspunkte)
static func _wall(kit: MeshKit, a: Vector3, b: Vector3, high: float, thick: float, stone := STONE) -> void:
	var way := Vector2(b.x - a.x, b.z - a.z)
	var yaw := atan2(-way.y, way.x)
	var long := way.length()
	var mid := (a + b) / 2.0
	var side := Vector3(sin(yaw), 0, cos(yaw))
	_slab(kit, mid, Vector3(long, high, thick), yaw, stone)
	_slab(kit, mid, Vector3(long, high * 0.18, thick * 1.25), yaw, stone.darkened(0.2))
	_slab(kit, mid + Vector3(0, high - 0.02, 0), Vector3(long, high * 0.05, thick * 1.15), yaw, stone.lightened(0.15))
	var n := maxi(2, int(long / (high * 0.24)))
	for i in n:
		var p := a.lerp(b, (i + 0.5) / n)
		p.y = mid.y + high * 1.03
		_slab(kit, p + side * thick * 0.42, Vector3(long / n * 0.58, high * 0.14, thick * 0.3), yaw, stone.lightened(0.10 if i % 2 else 0.0))


## Dunkle Feste des Feindes. In der Mitte steht noch immer Vharoths alter Feuerturm, um ihn ist sie gewachsen.
## Waechst mit dem Feldzug, nach dem Sieg ist sie befreit und hell.
func _doom(at: Vector3, big: float, g: int) -> void:
	var free := g == 5
	var kit := MeshKit.new()
	var bright := MeshKit.new()
	var dusk := Color("3a2a58") if not free else Color("d8d0d8")
	var top := Color("241640") if not free else ROOF
	var heart := at + Vector3(0, 2.0 * big, 6.0 * big)
	OathTower.build(kit, bright, heart, 2.75 * big, dusk.lightened(0.10), GOLD if free else Color("8a5ac0"), Color("e27bff") if not free else Color("ffd98a"))
	_fire(heart + Vector3(0, OathTower.FIRE * 2.75 * big, 0), 9.0 * big, "oath" if free else "horde", 6.0, 0.35, 0)
	for t: Array in [[0, 33, 6.5], [-12, 27, 4.6], [13, 30, 4.4], [-22, 17, 3.8], [22, 19, 3.8], [6, 22, 4.0], [-6, 34, 3.2]]:
		var p := at + Vector3(t[0] * big, -6.0, -absf(t[0]) * 0.1)
		var tall: float = (t[1] + 6.0) * big
		var r: float = t[2] * big
		kit.cone(p + Vector3(0, tall / 2.0, 0), r, r * 0.55, tall, 7, dusk)
		kit.cone(p + Vector3(0, tall, 0), r * 0.62, r * 0.95, r * 0.7, 7, dusk.lightened(0.08))
		kit.cone(p + Vector3(0, tall + r * 1.5, 0), r * 0.80, 0.0, r * 2.9, 7, top)
		if not free:
			for i in 3: # Dornen
				var spike := CylinderMesh.new()
				spike.bottom_radius = r * 0.16
				spike.top_radius = 0.0
				spike.height = r * 1.5
				spike.radial_segments = 4
				spike.rings = 0
				var side := -1.0 if i % 2 else 1.0
				kit.add(spike, Transform3D(Basis(Vector3.BACK, -side * 0.9), p + Vector3(side * r * 0.95, tall * (0.55 + i * 0.15), 0)), top)
		for y: float in [0.55, 0.78]:
			bright.box(p + Vector3(0, tall * y, r * 0.86), Vector3(0.22, 0.55, 0.1) * r, Color("e27bff") if not free else Color("ffd98a"))
	kit.box(at + Vector3(0, 3.0 * big, 0), Vector3(50, 13, 6) * big, dusk)
	for i in 9: # Felssockel
		kit.cone(at + Vector3((i - 4) * 7.5, -14.0 + 3.0 * sin(i * 2.3), 2.0) * big, 12.0 * big, 3.2 * big, 28.0 * big, 6, dusk.darkened(0.15 + 0.1 * (i % 2)))
	var skin := _shader("title_built")
	if not free: # der Dunst wuerde sie verschlucken
		skin.shader = Shader.new()
		skin.shader.code = load("res://scripts/title_built.gdshader").code.replace("specular_disabled;", "specular_disabled, fog_disabled;")
	skin.set_shader_parameter("scale", 3.0)
	_add(kit, skin).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_add(bright, _bright).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not free:
		_mist(at + Vector3(0, -14.0 * big, 26.0), Vector2(150.0, 42.0) * big, Color(0.62, 0.48, 0.80, 0.85), 3.0, 0.03)
	_halo(at + Vector3(0, 26.0 * big, 8), 95.0 * big, Color(0.62, 0.20, 0.95, 0.34) if g < 4 else (Color(1.0, 0.12, 0.25, 0.42) if g == 4 else Color(1.0, 0.8, 0.4, 0.30)))


## Feuerturm der Kette, brennt sobald er zurueckerobert ist
func _beacon(at: Vector3, s: float, burns: bool, halo := 9.0) -> void:
	var kit := MeshKit.new()
	var lit := MeshKit.new()
	OathTower.build(kit, lit, at, s, STONE)
	_add(kit, _built)
	if burns:
		_add(lit, _bright).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_fire(at + Vector3(0, OathTower.FIRE, 0) * s, 2.9 * s, "oath", halo, 0.40, 0)


## Die seit "from" dazugekommenen Punkte bewegen sich im Wind.
static func bend(kit: MeshKit, from: int, foot: float) -> void:
	for i in range(from, kit._v.size()):
		kit._uv[i].y = maxf(kit._v[i].y - foot, 0.0)


## thin: ohne dunklen Rand, sonst wird Gras zu schwarzen Strichen
static func leaves(power: float, thin := false) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/wind.gdshader")
	if thin:
		m.shader = Shader.new()
		m.shader.code = load("res://scripts/wind.gdshader").code.replace("	ROUGHNESS = 1.0;", "	ROUGHNESS = 1.0;\n	ALPHA = 1.0;")
	m.set_shader_parameter("power", power)
	return m


static func _dot(color: Color, size: float) -> Mesh:
	var m := BoxMesh.new()
	m.size = Vector3.ONE * size
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mat.disable_fog = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA # bekommt so keinen dunklen Rand
	m.material = mat
	return m


## Schwebende Teilchen in einem Kasten
static func dust(at: Vector3, room: Vector3, amount: int, life: float, color: Color, size: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.position = at
	p.mesh = _dot(color, size)
	p.amount = amount
	p.lifetime = life
	p.preprocess = life
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = room
	p.gravity = Vector3.ZERO
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var fade := Curve.new()
	fade.add_point(Vector2(0.0, 0.0))
	fade.add_point(Vector2(0.15, 1.0))
	fade.add_point(Vector2(0.75, 1.0))
	fade.add_point(Vector2(1.0, 0.0))
	p.scale_amount_curve = fade
	return p


static func bird(mat: Material) -> Node3D:
	var out := Node3D.new()
	for s: float in [-1.0, 1.0]:
		var k := MeshKit.new()
		k.tri(Vector3(0, 0, -0.35), Vector3(0, 0, 0.35), Vector3(s * 1.5, 0.1, 0.1), Color("3a3350"))
		var wing := MeshInstance3D.new()
		wing.mesh = k.build(mat)
		wing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		out.add_child(wing)
	return out


static func flap(one: Node3D, beat: float) -> void:
	for w in 2:
		one.get_child(w).rotation.z = (1.0 if w else -1.0) * (0.15 + 0.55 * sin(beat))


## Der Krieg im Tal: brennende Doerfer, Rauch, Horden auf dem Marsch und Spuren des letzten Gefechts vorn
func _war(g: int) -> void:
	var kit := MeshKit.new()
	var n := 0
	for v: Array in HAMLETS:
		n += 1
		var burns: bool = g >= v[1] and g < 5
		var mid: Vector2 = v[0]
		for i in 7:
			var a := i * TAU / 7.0 + n
			var p := mid + Vector2(cos(a), sin(a) * 0.8) * (0.0 if i == 0 else 5.6 + (i % 3) * 0.9)
			var at := Vector3(p.x, _h(p.x, p.y) - 0.3, p.y)
			var big := 1.0 + 0.22 * ((i * 5 + n) % 3)
			_house(kit, at, big, a * 1.7, burns and i % 3 != 2, burns and i % 3 == 1)
			if burns and i % 3 != 2:
				# viele kleine Flammen auf dem Dach statt einer grossen
				for j in (4 if level > 0 else 2):
					var lick := Vector3(-1.5 + j, 1.2 + 0.9 * fposmod(j * 0.618 + i * 0.3, 1.0), 1.0 - 0.7 * (j % 2)) * big
					_fire(at + lick, (1.5 + 1.1 * fposmod(j * 0.37 + i * 0.41, 1.0)) * big, "camp", 6.5 if j == 1 and i % 2 else 0.0, 0.30, 8 if j == 1 and i % 2 and level > 0 else 0)
		if burns:
			var high := 46.0 + 9.0 * (n % 3)
			_smoke(Vector3(mid.x - 2.0, _h(mid.x, mid.y) + 1.0, mid.y - 2.0), Vector2(high * 0.95, high), n * 3.7, 0.9 if mid.x < 50.0 else 0.5) # rechts duenner, die Feste bleibt sichtbar
			_halo(Vector3(mid.x, _h(mid.x, mid.y) + 3.0, mid.y + 3.0), 34.0, Color(1.0, 0.40, 0.10, 0.36), true)
			# Pluenderer am Dorf
			_block("goblin-" if n % 2 else "orc-", mid + Vector2(7.0 if mid.x < 0.0 else -8.5, 8.0), 0.0, 4, 2, 1.6, 1.15)
			var f := mid + Vector2(5.0 if mid.x < 0.0 else -6.0, 7.0)
			_flag(Vector3(f.x, _h(f.x, f.y), f.y), 6.0, Vector2(1.7, 2.8), TROPHIES[n % 4], true, true, 0.0, 0.1)
	if g < 5:
		# Lager der Horde vor der dunklen Feste
		for c: Array in [[Vector2(108, -186), "orc-", 5, 3], [Vector2(126, -180), "goblin-", 6, 3], [Vector2(95, -202), "goblin-", 5, 3], [Vector2(118, -199), "orc-", 5, 3]]:
			var at: Vector2 = c[0]
			_block(c[1], at, 30.0, c[2], c[3] if level > 1 else 2, 1.8, 1.4)
			_flag(Vector3(at.x - 5.0, _h(at.x - 5.0, at.y), at.y), 7.0, Vector2(2.0, 3.2), TROPHIES[int(at.x) % 4], true, true, 0.0, 0.1)
			_fire(Vector3(at.x + 6.5, _h(at.x + 6.5, at.y), at.y), 2.4, "horde", 6.0, 0.4, 8 if level > 0 else 0)
		# Spuren vorn: Pfeile im Gras, ein zerbrochener Schild, ein gefallenes Banner
		for i in 11:
			var x := -4.6 + 13.4 * fposmod(i * 0.618, 1.0)
			var z := 1.4 - 5.0 * fposmod(i * 0.381 + 0.2, 1.0)
			if absf(x - ROCK_AT.x) < 1.6:
				continue
			_arrow(kit, Vector3(x, _h(x, z), z), 0.35 - 0.09 * (i % 5), 0.3 * ((i % 3) - 1))
		var s := Vector3(1.2, _h(1.2, 0.6) + 0.22, 0.6)
		var disc := CylinderMesh.new()
		disc.top_radius = 0.62
		disc.bottom_radius = 0.62
		disc.height = 0.12
		disc.radial_segments = 12
		disc.rings = 0
		var lie := Basis.from_euler(Vector3(1.05, 0.5, 0.2))
		kit.add(disc, Transform3D(lie, s), Color("4a2a5c"))
		disc.top_radius = 0.24
		disc.height = 0.24
		kit.add(disc, Transform3D(lie, s), Color("b8a27c"))
	_add(kit, _built)


## Bauernhaus, burnt: verkohlt, open: ohne Dach
func _house(kit: MeshKit, at: Vector3, big: float, yaw: float, burnt: bool, open: bool) -> void:
	var wall := Color("e2cfa8") if not burnt else Color("4c3a34")
	_slab(kit, at, Vector3(3.4, 2.1, 2.6) * big, yaw, wall)
	if open:
		for i in 3: # nur noch Sparren
			var beam := BoxMesh.new()
			beam.size = Vector3(0.22, 2.6, 0.22) * big
			kit.add(beam, Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, 0.5 - 0.5 * i), at + Vector3((i - 1) * 1.2, 2.8, 0) * big), Color("241a1c"))
		return
	var roof := PrismMesh.new()
	roof.size = Vector3(3.2, 1.9, 3.9) * big
	kit.add(roof, Transform3D(Basis(Vector3.UP, yaw + PI / 2.0), at + Vector3(0, 3.0, 0) * big), Color("b4532f") if not burnt else Color("38262a"))


func _arrow(kit: MeshKit, at: Vector3, tip_x: float, tip_z: float) -> void:
	var turn := Basis.from_euler(Vector3(tip_z, 0, tip_x))
	var rod := BoxMesh.new()
	rod.size = Vector3(0.035, 0.95, 0.035)
	kit.add(rod, Transform3D(turn, at + turn * Vector3(0, 0.38, 0)), Color("8a6238"))
	for q in 2:
		rod.size = Vector3(0.17, 0.24, 0.02) if q == 0 else Vector3(0.02, 0.24, 0.17)
		kit.add(rod, Transform3D(turn, at + turn * Vector3(0, 0.78, 0)), Color("7a3aa0"))


func _smoke(at: Vector3, room: Vector2, seed_n: float, thick := 0.9) -> void:
	var m := _shader("title_smoke")
	m.set_shader_parameter("tint", Color(0.16, 0.13, 0.17, thick))
	m.set_shader_parameter("seed", seed_n)
	var q := QuadMesh.new()
	q.size = room
	q.center_offset = Vector3(room.x * 0.22, room.y / 2.0, 0)
	q.material = m
	var one := MeshInstance3D.new()
	one.mesh = q
	one.position = at
	one.extra_cull_margin = 40.0
	one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root.add_child(one)

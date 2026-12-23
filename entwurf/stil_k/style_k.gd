extends "res://style/style_d.gd"
## K: Mischung. Figuren, Material und Feinheiten aus D, helles freundliches Tageslicht zwischen A und B.

## Witterung je Mission: vor dem Aufbau set_weather("winter"), danach apply_weather(welt).
## snow Schneedecke, ice Eis auf dem Fluss (0.6 = Rinne offen), wet Naesse und Pfuetzen, litter Laub am Boden,
## grass Anteil der Grasbueschel, lamp Lichtkreise und Leuchtstaerke, tree Farbfaktor je Baumart, tuft Farbfaktor Gras,
## fall [Art, Anzahl, Fallgeschwindigkeit, Drift], G/P Palette, L Licht.
const WEATHER := {
	clear = {},
	winter = {snow = 0.94, ice = 0.78, grass = 0.4, lamp = 0.25, tree = [Color(1.25, 1.35, 1.3), Color(1.35, 1.3, 1.5), Color(1.35, 1.6, 1.6)], tuft = Color(1.5, 1.45, 1.6), fall = ["snow", 520, 1.3, 0.5],
		G = {grass = Color("8fa08a"), grass2 = Color("a9ad92"), wood = Color("8a9c90"), dirt = Color("a08c72"), road = Color("b49f80"), cliff = Color("8d909c"), cliff2 = Color("b4b8c2"), shore = Color("b8b4a8"), bed = Color("4a6a7c")},
		P = {leaf_a = Color("c8a8d8"), leaf_b = Color("a8a8e4")},
		L = {bg = Color("d4e6f4"), amb = Color("b4caf4"), amb_e = 0.4, rot = Vector3(-36, -56, 0), sun = Color("ffe8c4"), sun_e = 0.5, fog_col = Color("dceaf6"), fog = 0.0008}},
	rain = {wet = 1.0, lamp = 0.45, tree = [Color(1.2, 1.4, 1.05), Color(1.5, 1.32, 1.5), Color(1.3, 1.6, 1.5)], tuft = Color(1.0, 1.35, 0.95), fall = ["rain", 1300, 17.0, 0.12],
		G = {grass = Color("5f8a4c"), grass2 = Color("7fa05c"), road = Color("b0946c"), dirt = Color("a08560")},
		L = {bg = Color("bccdd8"), amb = Color("cfdeee"), amb_e = 0.62, rot = Vector3(-52, -54, 0), sun = Color("eef2f6"), sun_e = 0.46, fog_col = Color("c6d5de"), fog = 0.0014, blur = 2.6}},
	autumn = {litter = 0.85, lamp = 0.2, tree = [Color(2.95, 1.62, 0.55), Color(1.95, 1.05, 0.38), Color(1.6, 1.5, 1.15)], tuft = Color(1.55, 1.2, 0.7), fall = ["leaf", 130, 0.9, 1.2],
		G = {grass = Color("9a9a4a"), grass2 = Color("bca658"), wood = Color("a8803c"), high = Color("c0a858"), road = Color("cfa878")},
		P = {leaf_a = Color("f0a834"), leaf_b = Color("e07a30")},
		L = {bg = Color("f2dcbc"), amb = Color("d8d2ea"), amb_e = 0.42, rot = Vector3(-27, -60, 0), sun = Color("ffd596"), sun_e = 0.72, fog_col = Color("f4ddb8"), fog = 0.0011}},
	night = {lamp = 1.0, tree = [Color(1.2, 1.4, 1.2), Color(1.6, 1.4, 1.7), Color(1.4, 1.6, 1.6)], tuft = Color(1.0, 1.3, 1.1), fall = ["spark", 70, -0.25, 0.7],
		L = {bg = Color("20304f"), amb = Color("7f9ae0"), amb_e = 0.36, rot = Vector3(-46, -40, 0), sun = Color("a8c4ff"), sun_e = 0.34, fog_col = Color("30456e"), fog = 0.0014, blur = 1.4}},
}

var weather := "clear"
var lamps: Array = [] # [Ort, Radius, Farbe], hoechstens 16


func _init() -> void:
	super()
	G.merge({grass = Color("75904e"), grass2 = Color("9ba662"), wood = Color("668a4c"), high = Color("a6b066"), dirt = Color("b59468"), road = Color("cbb084"), cliff = Color("948a7c"), cliff2 = Color("b8ad9b"), shore = Color("c4b088"), bed = Color("5c7a72")}, true)
	P.merge({skin = Color("dba47c"), red = Color("a81c34"), steel = Color("c3ccd4", 0), steel2 = Color("a2adb8", 0), brass = Color("dcab4a", 0), wood = Color("86623f", 0.5), leather = Color("6b4a30"), linen = Color("e2d6b6"), hair = Color("c27a34"), green = Color("4f9a62"), blue = Color("2c62c4"), white = Color("f4eedc"),
		goblin = Color("7f9f38"), ogre = Color("8c7688"), delf = Color("8f7fb4"), dark = Color("2a2434", 0), purple = Color("5a2f78"), bone = Color("e4d8b8"), leaf_a = Color("d08cbc"), leaf_b = Color("9a90d0"), bark = Color("7c6660", 0.5), cap = Color("c04a60"), roof = Color("4a70b4", 0.5), crystal = Color("66d8e8"), hair_e = Color("f0dc9c"), hair_w = Color("ece8f0")}, true)
	H.merge({roof = [Color("c49c58", 0.5)], wall = Color("ded0ac"), wall2 = Color("c0a87c"), beam = Color("6e5138", 0.5), stone = Color("b8b4a8")}, true)
	L.merge({bg = Color("c4dcea"), amb = Color("cfdcf2"), amb_e = 0.46, rot = Vector3(-43, -54, 0), sun = Color("fff0d0"), sun_e = 0.6, fog = 0.0007, fog_col = Color("d4e4ee"), blur = 1.8}, true)


func paint() -> String:
	return """
	float g = texture(tex, p2 * mix(0.9, 2.4, soldier)).r;
	float s = texture(tex, p2 * vec2(1.1, 0.16)).g;
	float metal = 1.0 - step(0.1, tag);
	col *= mix(mix(0.84 + 0.32 * g, 0.93 + 0.14 * g, soldier), 0.62 + 0.76 * s, step(0.25, tag) * step(tag, 0.75) * (1.0 - soldier));
	col *= mix(1.0, mix(0.82, 1.06, smoothstep(0.0, 1.2, op.y)), soldier);
	col *= mix(1.0, 0.8 + 0.12 * wn.y, metal * soldier);
	float spec = pow(max(dot(reflect(-wv, wn), normalize(vec3(-0.6, 0.65, 0.45))), 0.0), 16.0);
	col += vec3(1.0, 0.95, 0.85) * spec * metal * 0.38;
	// heller Saum loest die Figuren vom Boden
	col += vec3(0.16, 0.17, 0.18) * pow(1.0 - max(dot(wn, wv), 0.0), 3.0) * soldier;
"""


func paint_ground() -> String:
	return """
	vec3 t = texture(tex, wp.xz * 0.55).rgb;
	float m = texture(tex, wp.xz * 0.047).r;
	if (wn.y < 0.8) t.r = texture(tex, vec2(wp.x + wp.z, wp.y * 2.6) * 0.16).r;
	col *= (0.82 + 0.36 * t.r) * (0.84 + 0.32 * m);
"""


func paint_water() -> String:
	return """
	float a = texture(tex, UV * vec2(0.07, 0.19) + vec2(TIME * 0.02, 0.0)).r;
	col = mix(vec3(0.46, 0.70, 0.66), vec3(0.20, 0.40, 0.52), smoothstep(0.0, 0.75, deep));
	col = mix(col, vec3(0.80, 0.92, 0.95), smoothstep(0.52, 0.8, a) * 0.4);
	col = mix(col, vec3(0.90, 0.95, 0.92), smoothstep(0.09, 0.02, deep));
"""


## Vor dem Aufbau der Karte waehlen
func set_weather(id: String) -> void:
	weather = id
	var w: Dictionary = WEATHER[id]
	G.merge(w.get("G", {}), true)
	P.merge(w.get("P", {}), true)
	L.merge(w.get("L", {}), true)


func add_lamp(at: Vector3, radius: float, col: Color) -> void:
	if lamps.size() < 16:
		lamps.append([at, radius, col])


## Nach dem Aufbau: Werte an alle Materialien unter root geben, Niederschlag anlegen
func apply_weather(root: Node3D) -> void:
	var w: Dictionary = WEATHER[weather]
	var at := PackedVector4Array()
	var tint := PackedVector3Array()
	for i in 16:
		var on := i < lamps.size()
		at.append(Vector4(lamps[i][0].x, lamps[i][0].y, lamps[i][0].z, lamps[i][1]) if on else Vector4(0, -99, 0, 0.01))
		tint.append(Vector3(lamps[i][2].r, lamps[i][2].g, lamps[i][2].b) if on else Vector3.ZERO)
	for n in root.find_children("*", "GeometryInstance3D", true, false):
		var mesh: Mesh = n.multimesh.mesh if n is MultiMeshInstance3D else (n.mesh if n is MeshInstance3D else null)
		if mesh == null:
			continue
		for i in mesh.get_surface_count():
			var m := mesh.surface_get_material(i) as ShaderMaterial
			if m:
				for q: String in ["snow", "ice", "wet", "litter", "lamp"]:
					m.set_shader_parameter(q, w.get(q, 0.0))
				m.set_shader_parameter("sky", Vector3(L.bg.r, L.bg.g, L.bg.b))
				m.set_shader_parameter("lamp_at", at)
				m.set_shader_parameter("lamp_col", tint)
	if w.has("fall"):
		root.add_child(_fall(w.fall))


## Schnee, Regen, Laub oder Funken: ein MultiMesh, Bewegung nur im Shader
func _fall(f: Array) -> MultiMeshInstance3D:
	var k := StyleKit.new()
	var s: Vector2 = {"snow": Vector2(0.06, 0.06), "rain": Vector2(0.012, 0.5), "leaf": Vector2(0.11, 0.15), "spark": Vector2(0.06, 0.06)}[f[0]]
	for a: float in [0.0, PI / 2]:
		var x := Vector3(cos(a), 0, sin(a)) * s.x
		var n := x.cross(Vector3.UP).normalized()
		for q: float in [1.0, -1.0]:
			k.face([-x, Vector3(0, s.y, 0), x], [n * q, n * q, n * q], [n, n, n], [Color.WHITE, Color.WHITE, Color.WHITE])
			k.face([-x, Vector3(0, -s.y, 0), x], [n * q, n * q, n * q], [n, n, n], [Color.WHITE, Color.WHITE, Color.WHITE])
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode unshaded, shadows_disabled, blend_mix;
uniform float speed;
uniform float drift;
uniform float turn;
uniform float see;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	float t = TIME * speed;
	float y = mod(o.y - t, 15.0);
	float a = turn * (TIME * 1.7 + o.x * 3.0);
	VERTEX.yz = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * VERTEX.yz;
	VERTEX += vec3(sin(TIME * 0.8 + o.z) * drift, y - o.y, cos(TIME * 0.6 + o.x) * drift);
	VERTEX.x += VERTEX.y * 0.1 * step(5.0, speed) - 0.05 * y * step(5.0, speed);
}
void fragment() {
	ALBEDO = OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb, vec3(2.2));
	ALPHA = see;
}"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("speed", f[2])
	m.set_shader_parameter("drift", f[3])
	m.set_shader_parameter("turn", 1.0 if f[0] == "leaf" else 0.0)
	m.set_shader_parameter("see", 0.5 if f[0] == "rain" else 0.92)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = k.build(m)
	mm.instance_count = f[1]
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	for i: int in f[1]:
		mm.set_instance_transform(i, Transform3D(Basis(), Vector3(rng.randf_range(-32, 32), rng.randf_range(0, 15), rng.randf_range(-26, 26))))
		var c: Color = {"snow": Color("ffffff"), "rain": Color("eaf4ff"), "leaf": [Color("f0a834"), Color("d8602c"), Color("e8c84a")][i % 3], "spark": [Color("ffe89a"), Color("9af0ff")][i % 2]}[f[0]]
		mm.set_instance_color(i, c)
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-40, -5, -40), Vector3(80, 30, 80))
	return node


## Eigener Zufall, damit Kristalle und Pilze bei jeder Witterung am selben Ort stehen
func scatter(_rng: RandomNumberGenerator) -> void:
	var own := RandomNumberGenerator.new()
	own.seed = 33
	super(own)


## Weg und Dorfplatz im Alphawert merken: dort liegt weniger Schnee und stehen mehr Pfuetzen
func ground(p: Vector2, y: float, up: float) -> Color:
	var c := super(p, y, up)
	var trod := maxf(smoothstep(2.3, 1.0, world.road(p)), 0.75 * smoothstep(10.0, 8.6, p.distance_to(StylePreview.VILLAGE)))
	return Color(c, 1.0 - 0.7 * trod)


const WEATHER_VARS := """
uniform float snow = 0.0;
uniform float ice = 0.0;
uniform float wet = 0.0;
uniform float litter = 0.0;
uniform float lamp = 0.0;
uniform vec3 sky = vec3(0.77, 0.86, 0.92);
uniform vec4 lamp_at[16];
uniform vec3 lamp_col[16];
"""

const WEATHER_GROUND := """
	float trod = clamp((1.0 - tag) / 0.7, 0.0, 1.0);
	float soft = texture(tex, wp.xz * 0.021).r;
	// Laub
	vec3 lf = texture(tex, wp.xz * 1.3).rgb;
	float lay = smoothstep(0.55, 0.62, lf.r + (soft - 0.5) * 0.25) * litter * step(0.86, wn.y) * step(-0.5, wp.y);
	col = mix(col, mix(vec3(0.93, 0.62, 0.18), vec3(0.80, 0.34, 0.14), step(0.5, texture(tex, wp.zx * 0.9).r)), lay * (1.0 - 0.6 * trod));
	// Schnee, auf Wegen festgetreten
	float cover = smoothstep(0.60, 0.80, wn.y + (t.r - 0.5) * 0.30) * smoothstep(-0.85, -0.55, wp.y + (t.r - 0.5) * 0.3);
	cover *= mix(1.0, smoothstep(0.62, 0.40, t.r * 0.6 + m * 0.4) * 0.75, trod);
	vec3 flake = mix(vec3(0.74, 0.82, 0.94), vec3(0.93, 0.95, 0.98), 0.35 + 0.65 * smoothstep(0.35, 0.62, m * 0.6 + t.r * 0.4));
	col = mix(col, flake, cover * snow);
	// Naesse und Pfuetzen
	col *= mix(1.0, 0.80, wet);
	float pool = smoothstep(0.60, 0.625, texture(tex, wp.xz * 0.017 + 0.3).r + 0.07 * trod + (t.r - 0.5) * 0.03 - 0.02) * smoothstep(0.978, 0.992, wn.y) * step(-0.4, wp.y) * wet;
	float ring = texture(tex, wp.xz * 0.9 + vec2(TIME * 0.31, TIME * 0.23)).r;
	vec3 mirror = mix(col * 0.55, sky * 0.92, 0.5 + 0.25 * smoothstep(0.55, 0.7, ring));
	col = mix(col, mirror, pool);
"""

const WEATHER_WATER := """
	float n1 = texture(tex, wp.xz * 0.022).r;
	float n2 = texture(tex, wp.xz * 0.19).r;
	float solid = smoothstep(0.03, -0.01, deep - ice * 1.15 + (n1 - 0.5) * 1.5 + (n2 - 0.5) * 0.10) * step(0.01, ice);
	vec3 floe = mix(vec3(0.66, 0.82, 0.92), vec3(0.93, 0.97, 1.0), smoothstep(0.42, 0.60, n2 * 0.5 + n1 * 0.5));
	floe = mix(floe, vec3(0.50, 0.72, 0.86), smoothstep(0.035, 0.0, abs(texture(tex, wp.xz * 0.075 + 0.4).r - 0.5)) * 0.6);
	col = mix(col, floe, solid);
	float drops = smoothstep(0.66, 0.72, texture(tex, wp.xz * 0.8 + vec2(fract(TIME * 1.7) * 7.0, 0.0)).r);
	col = mix(mix(col, sky, 0.25 * wet), vec3(0.95), drops * wet * 0.7);
"""

const WEATHER_THING := """
	float dry = step(0.12, tag) * step(tag, 0.28);
	float blade = step(0.85, tag) * step(tag, 0.95);
	float cap = smoothstep(0.44, 0.58, wn.y + (g - 0.5) * 0.14) * (1.0 - dry) * mix(1.0, 0.3, blade) * (1.0 - soldier);
	col = mix(col, mix(vec3(0.80, 0.87, 0.96), vec3(0.94, 0.96, 0.99), g), cap * snow);
	col *= mix(1.0, 0.86, wet * (1.0 - dry));
	col += sky * wet * 0.22 * pow(max(dot(reflect(-wv, wn), normalize(vec3(-0.3, 0.9, 0.3))), 0.0), 8.0) * (1.0 - dry);
"""


## Lichtkreise statt echter Lampen: ein Durchlauf ueber hoechstens 16 Orte
func _weather_code(kind: String, src: String) -> String:
	var add: String = {"ground": WEATHER_GROUND, "water": WEATHER_WATER}.get(kind, WEATHER_THING)
	src = src.replace("varying vec3 op;", WEATHER_VARS + "varying vec3 op;")
	src = src.replace("	float lit = step(0.12, tag)", add + "	float lit = step(0.12, tag)")
	return src.replace("	ALBEDO = OUTPUT_IS_SRGB", """	shine *= 1.0 + 0.45 * lamp;
	if (lamp > 0.01) {
		vec3 near = vec3(0.0);
		for (int i = 0; i < 16; i++) {
			vec3 to = lamp_at[i].xyz - wp;
			float f = clamp(1.0 - length(to) / lamp_at[i].w, 0.0, 1.0);
			near += lamp_col[i] * f * f * (0.45 + 0.55 * clamp(dot(normalize(to), wn) + 0.25, 0.0, 1.0));
		}
		shine += near * (col * 1.9 + 0.07) * lamp * (1.0 - lit);
	}
	EMISSION = OUTPUT_IS_SRGB ? shine : pow(shine, vec3(2.2));
	ALBEDO = OUTPUT_IS_SRGB""")


## Farben der Netze aus D auffrischen, ohne D selbst zu aendern
func _fresh(mesh: ArrayMesh, tint: Color, wood := Color(0, 0, 0, 0), tag := -1.0) -> ArrayMesh:
	var arr := mesh.surface_get_arrays(0)
	var cols: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	for i in cols.size():
		var c := cols[i]
		var t := wood if wood.a > 0.0 and c.a < 0.6 else tint
		cols[i] = Color(minf(c.r * t.r, 1), minf(c.g * t.g, 1), minf(c.b * t.b, 1), tag if tag >= 0.0 else c.a)
	arr[Mesh.ARRAY_COLOR] = cols
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	out.surface_set_material(0, mesh.surface_get_material(0))
	return out


func trees() -> Array[Mesh]:
	var old := super()
	var out: Array[Mesh] = []
	var tint: Array = WEATHER[weather].get("tree", [Color(1.35, 1.4, 1.0), Color(1.65, 1.42, 1.45), Color(1.5, 1.6, 1.45)])
	for i in old.size():
		out.append(_fresh(old[i], tint[i], Color(1.4, 1.4, 1.3)))
	return out


func tuft() -> Array:
	var t := super()
	return [_fresh(t[0], WEATHER[weather].get("tuft", Color(1.1, 1.3, 0.95)), Color(0, 0, 0, 0), 0.9), int(t[1] * WEATHER[weather].get("grass", 1.0)), t[2]]


# ---------- Truppen (k_figures.gd) ----------
# Neue Namen: guard archer dwarf captain hare wolf wolf_beast cat goblin goblin_hood goblin_pot darkelf orc undead imp ogre.
# Die alten Namen human, elf und commander gelten weiter.

## 1 = Nahansicht (Portraits), 0.6 = Feldfassung fuer viele Soldaten
var figure_detail := 0.6


func size_of(kind: String) -> float:
	return KFigures.size_of(kind)


func soldier(k: StyleKit, kind: String) -> void:
	KFigures.new(k, P, glow, figure_detail).build(kind)


## Arme koennen weich in den Rumpf uebergehen: UV.x = 3 + Anteil
func code(kind: String) -> String:
	return _weather_code(kind, super(kind)).replace("INSTANCE_CUSTOM.z * (1.0 + 0.55 * hit);", "INSTANCE_CUSTOM.z * (1.0 + 0.55 * hit) * (UV.x > 2.5 ? UV.x - 3.0 : 1.0);")


## Aufstellung fuer die Vorschau: Art, Ort, Blick, Spalten, Reihen, Abstand, Unordnung
func plan() -> Array:
	var good := Vector2(0.62, 0.65)
	var evil := Vector2(-0.62, 0.68)
	return [
		["guard", Vector2(-3.2, 5.4), good, 5, 3, 1.2, 0.05],
		["dwarf", Vector2(-8.9, 4.4), good, 4, 2, 1.25, 0.07],
		["archer", Vector2(-9.6, -1.0), good, 7, 2, 1.2, 0.1],
		["hare", Vector2(-1.6, -0.6), good, 4, 1, 1.25, 0.1],
		["cat", Vector2(-3.0, -2.2), good, 3, 1, 1.25, 0.1],
		["wolf", Vector2(-5.2, 9.8), good, 4, 1, 1.4, 0.08],
		["captain", Vector2(-0.4, 9.2), Vector2(0.3, 0.9), 1, 1, 1.0, 0.0],
		["goblin", Vector2(4.4, 9.0), evil, 6, 1, 0.98, 0.2],
		["goblin_hood", Vector2(5.0, 8.0), evil, 6, 1, 0.98, 0.2],
		["goblin_pot", Vector2(5.7, 7.2), evil, 6, 1, 0.98, 0.2],
		["darkelf", Vector2(9.0, 4.2), evil, 4, 2, 1.35, 0.08],
		["orc", Vector2(11.4, 8.6), evil, 3, 2, 1.6, 0.1],
		["ogre", Vector2(6.0, 1.6), evil, 1, 1, 1.0, 0.0],
	]


## Ruine wie in der Basis, Zeichen aber als Raute mit Winkeln
func ruin(k: StyleKit) -> void:
	var stone: Color = H.stone
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(s * 1.9, 0.2, 0), Vector3(1.3, 0.8, 1.3), stone.darkened(0.12))
		for i in 4:
			k.box(Vector3(s * 1.9 + 0.03 * sin(i * 3.0), 0.9 + i * 0.72, 0), Vector3(0.86, 0.68, 0.86), stone.lightened(0.05 * (i % 2)), Basis(Vector3.UP, 0.06 * sin(i * 5.0 + s)))
		k.box(Vector3(s * 1.9, 2.3, 0.46), Vector3(0.34, 0.34, 0.05), glow(P.crystal), Basis(Vector3.BACK, PI / 4))
		for y: float in [1.75, 1.45]:
			for q: float in [-1.0, 1.0]:
				k.box(Vector3(s * 1.9 + q * 0.13, y, 0.46), Vector3(0.36, 0.1, 0.05), glow(P.crystal), Basis(Vector3.BACK, -q * 0.65))
	for i in 8:
		var a := PI * (i + 0.5) / 9.0
		if i == 6:
			continue
		k.box(Vector3(cos(a) * 1.95, 3.45 + sin(a) * 1.85, 0), Vector3(0.8, 0.74, 0.8), stone.darkened(0.06 * (i % 2)), Basis(Vector3.BACK, a))
	k.box(Vector3(3.6, 0.2, 1.0), Vector3(0.9, 0.7, 0.8), stone, Basis(Vector3(1, 1, 0).normalized(), 0.7))
	k.lathe([Vector2(0.55, -0.2), Vector2(0.45, 0.2), Vector2(0.42, 1.7), Vector2(0.3, 1.9), Vector2(0, 1.75)], 9, stone, Transform3D(Basis(), Vector3(-4.0, 0, 0.8)))

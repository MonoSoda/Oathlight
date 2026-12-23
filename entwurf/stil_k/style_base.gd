class_name StyleBase
extends RefCounted
## Gemeinsame Grundlage aller Stilproben. Jeder Stil aendert Masse, Farben, Formen, Shader und Licht.
## Farb-Alpha dient als Materialkennung: 1 = matt, 0.5 = gemasert (Holz, Stroh), 0 = Metall.

const S := Vector3.ONE

var world: StylePreview
# Gelaende
var cell := 0.75
var jitter := 0.0
var faceted_ground := false
var post_gap := 0.62
var tree_gap := 2.3
var tree_spin := true
var G := {
	grass = Color("7f9a45"), grass2 = Color("a3ad55"), high = Color("b9b56a"), dirt = Color("b39a68"), road = Color("c2a873"),
	cliff = Color("8d8468"), cliff2 = Color("a39878"), shore = Color("bda878"), bed = Color("6d7a5c"), wood = Color("6f8a42")}
# Figuren
var man_size := 1.08
var M := {hip = 0.9, sho = 1.45, hc = 1.72, hr = 0.165, sw = 0.29, lw = 0.13, lr = 0.095, ar = 0.075, waist = 0.2, chest = 0.27, depth = 0.72, sides = 6, lift = 0.0, stride = 1.0, eyes = false, soft = false}
var P := {
	skin = Color("d3a077"), red = Color("b0283c"), steel = Color("a9afb0", 0), steel2 = Color("8b9294", 0), brass = Color("d6ae55", 0), wood = Color("7a5a38", 0.5),
	leather = Color("5a3d27"), linen = Color("d9cca5"), hair = Color("c98f3c"), hair2 = Color("8c4f2a"), green = Color("4f9a6a"), blue = Color("2f62c0"), plaid = Color("8a6a44"), white = Color("f3ecd6"),
	goblin = Color("7fb03c"), ogre = Color("8f7f9c"), delf = Color("8d7fb5"), dark = Color("34303f", 0), purple = Color("6b3f8f"), bone = Color("e6dcc0"), eye = Color("ff4a3a"), hair_e = Color("f1dc9a"), hair_w = Color("e9e6f2"),
	crystal = Color("5fe0ee"), lamp = Color("ffd878"), leaf_a = Color("d77fc4"), leaf_b = Color("8f7fdc"), bark = Color("6d5568", 0.5), cap = Color("c8447a"), roof = Color("4766b0")}
# Haeuser
var H := {layers = 3, bulge = 0.0, lip = 0.2, roof = [Color("b98f43", 0.5), Color("a57a3a", 0.5), Color("c49c50", 0.5)], wall = Color("d8c69a"), wall2 = Color("c7ab7c"), beam = Color("6b4d31", 0.5), stone = Color("a8a498"), sides = 10, wh = 1.8, rh = 3.0, sag = 0.0}
var L := {bg = Color("a9bfc4"), amb = Color("b8c8dc"), amb_e = 0.45, rot = Vector3(-42, -50, 0), sun = Color("fff0d2"), sun_e = 0.85, fog = 0.0, fog_col = Color.WHITE, blur = 1.0}

var _mats := {}


# ---------- von den Stilen ueberschreibbar ----------

func shape(h: float, _p: Vector2) -> float:
	return h


func kit() -> StyleKit:
	return StyleKit.new()


func outline(_anim: bool) -> Material:
	return null


## GLSL-Teil: aendert "vec3 col", kennt op/on (Objektraum), wp/wn (Weltraum), tag, p2, tex
func paint() -> String:
	return ""


func paint_ground() -> String:
	return ""


func paint_water() -> String:
	return "col = mix(vec3(0.36,0.82,0.80), vec3(0.20,0.34,0.66), smoothstep(0.0, 0.8, deep)); col = mix(col, vec3(0.85,0.92,0.88), step(deep, 0.1 + 0.05 * sin(UV.x * 3.0 + TIME)));"


func shade() -> String:
	return ""


func texture() -> Texture2D:
	return null


func plinth(_k: StyleKit) -> void:
	pass


func trees() -> Array[Mesh]:
	return []


func tuft() -> Array:
	return [] # [Mesh, Anzahl, Schatten]


func rock(k: StyleKit) -> void:
	k.ball(Vector3(0, 0.15, 0), Vector3(0.6, 0.42, 0.5), G.cliff2, 6, 4)


# ---------- Material und Licht ----------

func code(kind: String) -> String:
	var anim := """
	float beat = TIME * 9.0 + INSTANCE_CUSTOM.x;
	float hit = sin(TIME * 7.0 + INSTANCE_CUSTOM.x * 9.0);
	float a = abs(UV.x) < 1.5 ? sin(beat) * INSTANCE_CUSTOM.y * UV.x * 0.65 : INSTANCE_CUSTOM.z * (1.0 + 0.55 * hit);
	float y = VERTEX.y - UV.y;
	float z = VERTEX.z;
	VERTEX.y = UV.y + y * cos(a) - z * sin(a);
	VERTEX.z = y * sin(a) + z * cos(a) + INSTANCE_CUSTOM.z * max(hit, 0.0) * 0.3;
	VERTEX.y += abs(cos(beat)) * 0.06 * INSTANCE_CUSTOM.y;
"""
	var body := {"ground": paint_ground(), "water": paint_water()}.get(kind, paint()) as String
	return "shader_type spatial;\nrender_mode diffuse_lambert, specular_disabled%s;\n" % (", shadows_disabled" if false else "") + """
uniform sampler2D tex : repeat_enable, filter_linear_mipmap;
varying vec3 op;
varying vec3 on;
varying vec3 wp;
varying vec3 wn;
void vertex() {
	op = VERTEX;
	on = NORMAL;
%s
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec3 col = COLOR.rgb;
	float tag = COLOR.a;
	float deep = COLOR.r;
	vec3 an = abs(on);
	vec2 p2 = an.y > 0.75 ? op.xz : (an.x > an.z ? op.zy : op.xy);
	vec3 wv = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	float soldier = %s;
%s
	float lit = step(0.12, tag) * step(tag, 0.28) * %s;
	col = mix(col, COLOR.rgb * 0.45, lit);
	vec3 shine = COLOR.rgb * lit * 0.85;
	EMISSION = OUTPUT_IS_SRGB ? shine : pow(shine, vec3(2.2));
	ALBEDO = OUTPUT_IS_SRGB ? col : pow(max(col, vec3(0.0)), vec3(2.2));
	ROUGHNESS = 1.0;
}
%s
""" % [anim if kind == "man" else "", "1.0" if kind == "man" else "0.0", body, "1.0" if kind in ["man", "thing"] else "0.0", shade()]


func _mat(kind: String) -> ShaderMaterial:
	if not _mats.has(kind):
		var sh := Shader.new()
		sh.code = code(kind)
		var m := ShaderMaterial.new()
		m.shader = sh
		if not _mats.has("tex"):
			_mats["tex"] = texture()
		if _mats["tex"]:
			m.set_shader_parameter("tex", _mats["tex"])
		_mats[kind] = m
	return _mats[kind]


func material(anim: bool) -> Material:
	return _mat("man" if anim else "thing")


func ground_material() -> Material:
	return _mat("ground")


func water_material() -> Material:
	return _mat("water")


## Umrisslinie als umgestuelpte Huelle
func hull(width: float, col: Color, anim: bool) -> Material:
	var key := "hull%s" % anim
	if not _mats.has(key):
		var sh := Shader.new()
		sh.code = code("man" if anim else "thing").replace("specular_disabled", "specular_disabled, unshaded, cull_front, shadows_disabled").replace("op = VERTEX;", "op = VERTEX; VERTEX += normalize(NORMAL) * %.4f;" % width).replace("ALBEDO = ", "col = vec3(%.3f, %.3f, %.3f); ALBEDO = " % [col.r, col.g, col.b])
		var m := ShaderMaterial.new()
		m.shader = sh
		_mats[key] = m
	return _mats[key]


func light(w: Node3D) -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = L.bg
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = L.amb
	env.ambient_light_energy = L.amb_e
	if L.fog > 0.0:
		env.fog_enabled = true
		env.fog_light_color = L.fog_col
		env.fog_density = L.fog
		env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = env
	w.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = L.rot
	sun.light_color = L.sun
	sun.light_energy = L.sun_e
	sun.shadow_enabled = true
	sun.shadow_blur = L.blur
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 95.0
	w.add_child(sun)


## R = feines Rauschen, G = Laengsmaserung, B = grobe Flecken
func grain() -> Texture2D:
	var f := FastNoiseLite.new()
	f.frequency = 0.09
	var a := f.get_seamless_image(256, 256)
	f.seed = 3
	f.frequency = 0.16
	var b := f.get_seamless_image(256, 16)
	b.resize(256, 256, Image.INTERPOLATE_CUBIC)
	f.seed = 8
	f.frequency = 0.02
	var d := f.get_seamless_image(256, 256)
	var img := Image.create(256, 256, false, Image.FORMAT_RGB8)
	for y in 256:
		for x in 256:
			img.set_pixel(x, y, Color(a.get_pixel(x, y).r, b.get_pixel(x, y).r, d.get_pixel(x, y).r))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## Bodenfarbe je Eckpunkt
func ground(p: Vector2, y: float, up: float) -> Color:
	var nz := world.noise.get_noise_2d(p.x * 1.7, p.y * 1.7)
	var fine := world.noise.get_noise_2d(p.x * 6.0, p.y * 6.0)
	var col: Color = G.grass.lerp(G.grass2, clampf(nz * 1.5 + 0.5 + fine * 0.3, 0, 1))
	var wood := maxf(smoothstep(-23.0, -27.0, p.y), maxf(smoothstep(25.0, 28.0, p.x), smoothstep(6.5, 4.5, p.distance_to(Vector2(29, 8)))))
	col = col.lerp(G.wood, wood * 0.8)
	col = col.lerp(G.high, clampf((y - 2.5) / 4.0, 0, 0.6))
	col = col.lerp(G.dirt, smoothstep(10.6, 9.0, p.distance_to(StylePreview.VILLAGE) + fine * 2.0) * 0.9)
	col = col.lerp(G.road, smoothstep(2.0, 1.4, world.road(p)))
	var layer := fposmod(y * 0.85 + nz * 0.6, 1.0)
	col = col.lerp(G.cliff.lerp(G.cliff2, smoothstep(0.35, 0.55, layer)), smoothstep(0.86, 0.74, up))
	col = col.lerp(G.shore, smoothstep(-0.2, -0.45, y))
	col = col.lerp(G.bed, smoothstep(-0.9, -1.6, y))
	return col


## Verstreut Bueschel und Steine
func scatter(rng: RandomNumberGenerator) -> void:
	var t := tuft()
	if not t.is_empty():
		var at := []
		var tint := []
		var tries := 0
		while at.size() < t[1] and tries < t[1] * 6:
			tries += 1
			var p := Vector2(rng.randf_range(-42, 42), rng.randf_range(-40, 21))
			if world.road(p) < 2.2 or absf(world.river(p)) < 5.8 or p.distance_to(StylePreview.VILLAGE) < 10.4 and rng.randf() < 0.9 or world.normal(p).y < 0.88:
				continue
			if world.noise.get_noise_2d(p.x * 3, p.y * 3 + 40) < rng.randf_range(-0.5, 0.35):
				continue
			var s := rng.randf_range(0.6, 1.25)
			at.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(S * s), world.on(p, -0.03)))
			var g := rng.randf_range(0.8, 1.12)
			tint.append(Color(g * rng.randf_range(0.95, 1.12), g, g))
		world.many(t[0], at, [], tint, t[2])
	var k := kit()
	rock(k)
	var rocks := []
	for i in 400:
		var p := Vector2(rng.randf_range(-34, 30), rng.randf_range(-24, 19))
		var r := absf(world.river(p))
		var foot := world.normal(p, 1.5).y < 0.86 and world.normal(p).y > 0.8
		if (r > 4.4 and r < 5.6 and rng.randf() < 0.35) or (foot and world.road(p) > 3.0 and p.distance_to(StylePreview.VILLAGE) > 12.0):
			var s := rng.randf_range(0.45, 1.3)
			rocks.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(S * s), world.on(p)))
	world.many(k.build(material(false), outline(false)), rocks)


# ---------- Figuren ----------

## Volk: Groesse, Beinlaenge, Rumpf, Breite, Kopf
const RACE := {
	human = [1.0, 1.0, 1.0, 1.0, 1.0], commander = [1.28, 1.0, 1.0, 1.05, 1.0], elf = [1.1, 1.06, 1.0, 0.86, 0.92], dwarf = [0.86, 0.66, 1.0, 1.42, 1.22],
	goblin = [0.68, 0.82, 0.85, 0.86, 1.42], ogre = [2.35, 0.72, 1.0, 1.7, 0.95], darkelf = [1.12, 1.08, 1.0, 0.88, 0.92]}


func size_of(kind: String) -> float:
	return RACE[kind][0]


func glow(c: Color) -> Color:
	return Color(c, 0.2)


func soldier(k: StyleKit, kind: String) -> void:
	var keep := M.duplicate()
	var r: Array = RACE[kind]
	M.hip = keep.hip * r[1]
	M.sho = M.hip + (keep.sho - keep.hip) * r[2]
	M.hr = keep.hr * r[4]
	M.hc = M.sho + (keep.hc - keep.sho) * lerpf(1.0, r[4], 0.8)
	for w: String in ["sw", "lw", "lr", "ar", "waist", "chest"]:
		M[w] = keep[w] * r[3]
	plinth(k)
	k.xf = Transform3D(Basis(), Vector3(0, M.lift, 0))
	match kind:
		"human":
			legs(k, P.steel2, P.steel2, P.leather)
			skirt(k, P.blue, 0.02)
			torso(k, [P.blue, P.blue], P.leather, 1)
			tabard(k, P.white)
			arms(k, P.steel, P.steel2, 0.0)
			pads(k, P.steel, 1.7)
			head(k, P.skin)
			helmet(k, P.steel, P.brass)
			spear(k, P.steel, P.wood)
			kite(k)
		"commander":
			legs(k, P.steel, P.steel, P.brass)
			skirt(k, P.white, 0.05)
			torso(k, [P.steel, P.brass], P.blue, 3)
			cloak(k, P.blue, 0.28)
			arms(k, P.steel, P.steel, 0.0)
			pads(k, P.brass, 2.1)
			head(k, P.skin)
			helmet(k, P.steel, P.brass)
			plume(k, P.white)
			sword(k, 1.0, P.white, P.brass)
		"elf":
			legs(k, P.linen, P.leather, P.leather)
			skirt(k, P.green, 0.08)
			torso(k, [P.green, P.green], P.brass, 1)
			cloak(k, P.blue, 0.55)
			arms(k, P.linen, P.skin, 0.0)
			head(k, P.skin)
			hair(k, P.hair_e, 1.6)
			ears(k, P.skin, 1.35, 0.75)
			diadem(k)
			quiver(k)
			bow(k)
		"dwarf":
			legs(k, P.leather, P.steel2, P.leather)
			skirt(k, P.blue, 0.0)
			torso(k, [P.steel, P.steel2], P.brass, 3)
			arms(k, P.blue, P.skin, 0.0)
			pads(k, P.steel, 1.8)
			head(k, P.skin)
			beard(k)
			dwarf_helm(k)
			axe(k)
			round_shield(k, P.blue, P.brass)
		"goblin":
			legs(k, P.goblin, P.goblin, P.goblin.darkened(0.25))
			skirt(k, P.red, 0.0)
			torso(k, [P.leather, P.leather], P.purple, 1)
			arms(k, P.goblin, P.goblin, 0.0)
			head(k, P.goblin)
			ears(k, P.goblin, 2.1, 0.12)
			eyes(k)
			k.rod(Vector3(0, M.hc - M.hr * 0.1, M.hr * 0.8), Vector3(0, M.hc - M.hr * 0.4, M.hr * 1.65), M.hr * 0.24, M.hr * 0.06, P.goblin.darkened(0.12), 5)
			k.lathe([Vector2(M.hr * 1.12, 0), Vector2(M.hr * 0.9, M.hr * 0.6), Vector2(M.hr * 0.12, M.hr * 1.2), Vector2(0, M.hr * 1.5)], M.sides, P.red, Transform3D(Basis(Vector3.RIGHT, -0.25), Vector3(0, M.hc + M.hr * 0.35, -M.hr * 0.1)))
			jag(k)
		"ogre":
			legs(k, P.ogre, P.ogre, P.ogre.darkened(0.3))
			skirt(k, P.leather, 0.05)
			torso(k, [P.ogre, P.ogre], P.red, 1)
			k.ball(Vector3(0, lerpf(M.hip, M.sho, 0.36), M.waist * 0.45), Vector3(M.chest * 0.98, (M.sho - M.hip) * 0.52, M.chest * 0.8), P.ogre.lightened(0.1), M.sides + 3, 7)
			arms(k, P.ogre, P.ogre, 0.0)
			pads(k, P.dark, 1.45)
			spikes(k, 0.24)
			head(k, P.ogre)
			eyes(k)
			ears(k, P.ogre, 0.55, 0.0)
			k.ball(Vector3(0, M.hc - M.hr * 0.5, M.hr * 0.55), Vector3(M.hr * 0.8, M.hr * 0.42, M.hr * 0.6), P.ogre.lightened(0.06), M.sides, 5)
			for s: float in [-1.0, 1.0]:
				k.rod(Vector3(s * M.hr * 0.45, M.hc - M.hr * 0.45, M.hr * 1.05), Vector3(s * M.hr * 0.6, M.hc + M.hr * 0.2, M.hr * 1.15), M.hr * 0.14, 0.005, P.bone, 5)
			club(k)
		"darkelf":
			legs(k, P.dark, P.dark, P.dark)
			skirt(k, P.purple, 0.12)
			torso(k, [P.dark, P.purple], P.red, 3)
			cloak(k, P.red, 0.32)
			arms(k, P.dark, P.delf, 0.0)
			pads(k, P.dark, 1.7)
			spikes(k, 0.3)
			head(k, P.delf)
			hair(k, P.hair_w, 1.9)
			ears(k, P.delf, 1.45, 0.75)
			eyes(k)
			for a: float in [-0.75, 0.0, 0.75]:
				var b := Basis(Vector3.BACK, -a)
				k.lathe([Vector2(M.hr * 0.24, 0), Vector2(0, M.hr * (1.15 if a == 0.0 else 0.85))], 4, P.dark, Transform3D(b, Vector3(0, M.hc + M.hr * 0.1, M.hr * 0.35) + b * Vector3(0, M.hr * 0.85, 0)))
			glaive(k)
	k.xf = Transform3D()
	M = keep


func legs(k: StyleKit, thigh: Color, shin: Color, shoe: Color) -> void:
	for s: float in [-1.0, 1.0]:
		k.limb = Vector2(s, M.hip)
		var z: float = -0.09 * s * M.stride
		var knee := Vector3(s * M.lw * 1.15, M.hip * 0.52, 0.05 + z * 0.6)
		var ank := Vector3(s * M.lw * 1.25, 0.1, z)
		k.rod(Vector3(s * M.lw, M.hip + 0.05, 0), knee, M.lr * 1.2, M.lr * 0.9, thigh, M.sides)
		k.rod(knee, ank, M.lr * 0.95, M.lr * 0.62, shin, M.sides)
		k.ball(ank + Vector3(s * 0.015, -0.035, 0.055), Vector3(M.lr * 0.78, 0.075, M.lr * 1.75), shoe, M.sides, 4)
	k.limb = Vector2.ZERO


func skirt(k: StyleKit, col: Color, longer: float) -> void:
	var y: float = M.hip * 0.66 - longer
	var wide := maxf(M.waist * 1.42, M.lw * 1.2 + M.lr * 1.25)
	var t := Transform3D(Basis.from_scale(Vector3(1, 1, M.depth * 1.08)), Vector3.ZERO)
	k.lathe([Vector2(0, y + 0.03), Vector2(wide, y), Vector2(wide * 0.88, M.hip), Vector2(M.waist * 1.0, M.hip + 0.12)], M.sides + 2, [col.darkened(0.35), col.darkened(0.12), col, col], t)


func torso(k: StyleKit, cols: Array, belt: Color, bands: int) -> void:
	var t := Transform3D(Basis.from_scale(Vector3(1, 1, M.depth)), Vector3.ZERO)
	var y0: float = M.hip + 0.06
	var y1: float = M.sho - 0.12
	var prof := []
	var cs := []
	for i in bands:
		var a := float(i) / bands
		var b := float(i + 1) / bands
		var lip := 0.012 if bands > 2 else 0.0
		prof.append(Vector2(lerpf(M.waist * 1.06, M.chest, a) + lip, lerpf(y0, y1, a)))
		prof.append(Vector2(lerpf(M.waist * 1.06, M.chest, b) - lip * 0.5, lerpf(y0, y1, b) - 0.001))
		cs.append_array([cols[i % 2], cols[i % 2]])
	prof.append_array([Vector2(M.chest * 0.9, M.sho), Vector2(M.chest * 0.42, M.sho + 0.07), Vector2(0.0, M.sho + 0.08)])
	cs.append_array([cols[0], cols[0], cols[0]])
	k.lathe(prof, M.sides + 2, cs, t)
	k.lathe([Vector2(M.waist * 1.0, y0 - 0.06), Vector2(M.waist * 1.14, y0 - 0.05), Vector2(M.waist * 1.14, y0 + 0.04), Vector2(M.waist, y0 + 0.05)], M.sides + 2, belt, t)


func hand_r() -> Vector3:
	return Vector3(-M.sw - 0.1, M.hip + 0.16, 0.24)


func hand_l() -> Vector3:
	return Vector3(M.sw + 0.02, M.hip + 0.2, 0.26)


func arms(k: StyleKit, sleeve: Color, skin: Color, _open: float) -> void:
	for s: float in [-1.0, 1.0]:
		k.limb = Vector2(2, M.sho) if s < 0 else Vector2.ZERO
		var top := Vector3(s * M.sw, M.sho - 0.06, 0)
		var elbow := Vector3(s * (M.sw + 0.07), (M.sho + M.hip) / 2.0 - 0.03, -0.04)
		var hand := hand_r() if s < 0 else hand_l()
		k.ball(top, S * M.ar * 1.3, sleeve, M.sides, 4)
		k.rod(top, elbow, M.ar * 1.25, M.ar * 1.0, sleeve, M.sides)
		k.rod(elbow, hand, M.ar * 0.95, M.ar * 0.7, skin, M.sides)
		k.ball(hand, S * M.ar * 1.05, skin, M.sides, 4)
	k.limb = Vector2.ZERO


func head(k: StyleKit, skin: Color) -> void:
	var at := Vector3(0, M.hc, 0.01)
	k.rod(Vector3(0, M.sho, 0), Vector3(0, M.hc - M.hr * 0.5, 0), M.hr * 0.5, M.hr * 0.46, skin, M.sides)
	k.ball(at, Vector3(M.hr * 0.9, M.hr * 1.1, M.hr * 0.96), skin, M.sides + 2, 6)
	k.ball(at + Vector3(0, -M.hr * 0.05, M.hr * 0.92), Vector3(M.hr * 0.14, M.hr * 0.24, M.hr * 0.22), skin.darkened(0.08), 4, 3)
	if M.eyes:
		for s: float in [-1.0, 1.0]:
			k.ball(at + Vector3(s * M.hr * 0.36, M.hr * 0.12, M.hr * 0.84), Vector3(M.hr * 0.13, M.hr * 0.17, M.hr * 0.1), Color("2c211c"), 6, 4)


## Leuchtende Augen, nur auf der boesen Seite
func eyes(k: StyleKit) -> void:
	for s: float in [-1.0, 1.0]:
		k.ball(Vector3(s * M.hr * 0.36, M.hc + M.hr * 0.12, M.hr * 0.88), Vector3(M.hr * 0.18, M.hr * 0.13, M.hr * 0.12), glow(P.eye), 6, 4)


func hair(k: StyleKit, h: Color, length: float) -> void:
	var at := Vector3(0, M.hc, 0)
	k.ball(at + Vector3(0, M.hr * 0.36, -M.hr * 0.2), Vector3(M.hr * 1.06, M.hr * 0.92, M.hr * 1.02), h, M.sides + 2, 5)
	k.ball(at + Vector3(0, -M.hr * (length - 0.9) * 0.55, -M.hr * 0.72), Vector3(M.hr * 0.95, M.hr * length, M.hr * 0.5), h.darkened(0.06), M.sides, 5)


func ears(k: StyleKit, skin: Color, length: float, up: float) -> void:
	for s: float in [-1.0, 1.0]:
		var d := Vector3(s, up, -0.35).normalized()
		k.lathe([Vector2(M.hr * 0.3, 0), Vector2(M.hr * 0.26, M.hr * length * 0.4), Vector2(0, M.hr * length)], 4, skin, Transform3D(Basis(Quaternion(Vector3.UP, d)), Vector3(s * M.hr * 0.75, M.hc + M.hr * 0.02, 0)))


func diadem(k: StyleKit) -> void:
	k.lathe([Vector2(M.hr * 1.0, 0), Vector2(M.hr * 1.12, 0.0), Vector2(M.hr * 1.1, M.hr * 0.16), Vector2(M.hr * 0.98, M.hr * 0.17)], M.sides + 2, P.brass, Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(0, M.hc + M.hr * 0.4, -0.01)))


func beard(k: StyleKit) -> void:
	var r: float = M.hr
	var t := Transform3D(Basis.from_scale(Vector3(1, 1, 0.55)), Vector3(0, M.hc, r * 0.66))
	k.lathe([Vector2(0, -r * 2.7), Vector2(r * 0.4, -r * 2.2), Vector2(r * 0.95, -r * 1.0), Vector2(r * 0.95, -r * 0.4), Vector2(r * 0.4, -r * 0.05), Vector2(0, 0)], M.sides, [P.hair.darkened(0.15), P.hair, P.hair, P.hair, P.hair, P.hair], t)
	k.lathe([Vector2(r * 0.5, 0), Vector2(r * 0.6, r * 0.05), Vector2(r * 0.6, r * 0.25), Vector2(r * 0.5, r * 0.3)], M.sides, P.brass, t.translated(Vector3(0, -r * 2.1, 0)))


func dwarf_helm(k: StyleKit) -> void:
	var r: float = M.hr
	k.lathe([Vector2(r * 1.2, 0), Vector2(r * 1.24, r * 0.05), Vector2(r * 1.22, r * 0.3), Vector2(r * 1.08, r * 0.32), Vector2(r * 0.9, r * 0.75), Vector2(r * 0.3, r * 1.05), Vector2(0, r * 1.1)], M.sides + 2, [P.brass, P.brass, P.brass, P.steel, P.steel, P.steel, P.brass], Transform3D(Basis(), Vector3(0, M.hc + r * 0.18, 0)))
	k.box(Vector3(0, M.hc + r * 0.9, 0), Vector3(r * 0.2, r * 0.85, r * 2.1), P.brass, Basis(), Vector2(1, 0.5))


func pads(k: StyleKit, col: Color, w: float) -> void:
	for s: float in [-1.0, 1.0]:
		k.ball(Vector3(s * M.sw * 1.02, M.sho - 0.04, 0), Vector3(M.ar * w, M.ar * w * 0.75, M.ar * w * 1.1), col, M.sides, 4)


func spikes(k: StyleKit, length: float) -> void:
	for s: float in [-1.0, 1.0]:
		for i in 2:
			var d := Vector3(s * (0.75 - i * 0.6), 1.0, -0.1).normalized()
			k.lathe([Vector2(M.ar * 0.55, 0), Vector2(0, length * (1.0 - i * 0.25))], 5, P.dark if i else P.bone, Transform3D(Basis(Quaternion(Vector3.UP, d)), Vector3(s * (M.sw * 1.12 - i * 0.08), M.sho + M.ar * 0.5, 0)))


func tabard(k: StyleKit, col: Color) -> void:
	var z: float = M.chest * M.depth
	k.box(Vector3(0, lerpf(M.hip, M.sho, 0.45), z * 0.96), Vector3(M.chest * 0.62, (M.sho - M.hip) * 0.66, 0.04), col)
	k.box(Vector3(0, M.hip * 0.82, M.waist * M.depth * 1.42), Vector3(M.waist * 0.8, M.hip * 0.42, 0.035), col, Basis(Vector3.RIGHT, -0.1))


func helmet(k: StyleKit, metal: Color, trim: Color) -> void:
	var at := Vector3(0, M.hc + M.hr * 0.22, 0)
	var r: float = M.hr
	k.lathe([Vector2(r * 1.16, 0), Vector2(r * 1.14, r * 0.3), Vector2(r * 0.95, r * 0.72), Vector2(r * 0.55, r * 1.0), Vector2(0, r * 1.1)], M.sides + 2, metal, Transform3D(Basis(), at))
	k.ball(at + Vector3(0, r * 1.12, 0), S * r * 0.2, trim, 6, 4)
	k.lathe([Vector2(0, -0.01), Vector2(r * 1.2, -0.02), Vector2(r * 1.24, r * 0.12), Vector2(r * 1.14, r * 0.22)], M.sides + 2, trim, Transform3D(Basis(), at)) if not M.eyes else null
	# Nackenschirm und Wangenklappen
	k.box(at + Vector3(0, -r * 0.72, -r * 1.12), Vector3(r * 1.9, r * 0.14, r * 0.85), metal, Basis(Vector3.RIGHT, -0.35))
	k.box(at + Vector3(0, -r * 0.35, -r * 0.92), Vector3(r * 1.5, r * 0.9, r * 0.2), metal)
	for s: float in [-1.0, 1.0]:
		k.box(at + Vector3(s * r * 0.86, -r * 0.62, r * 0.2), Vector3(r * 0.16, r * 1.0, r * 0.7), metal, Basis(Vector3.BACK, s * 0.12), Vector2(1, 1.1))


## Helmbusch von vorn nach hinten
func plume(k: StyleKit, col: Color) -> void:
	var r: float = M.hr
	var at := Vector3(0, M.hc + r * 0.35, 0)
	for i in 9:
		var a := lerpf(-0.55, 2.0, i / 8.0)
		var b := Basis(Vector3.RIGHT, -a)
		k.box(at + b * Vector3(0, r * 1.5, 0), Vector3(r * 0.32, r * (0.75 + 0.35 * sin(i * 0.5)), r * 0.52), col if i % 2 else P.blue.lightened(0.15), b, Vector2(1.0, 1.25))


func spear(k: StyleKit, tip: Color, shaft: Color) -> void:
	k.limb = Vector2(2, M.sho)
	var h := hand_r()
	k.rod(Vector3(h.x, 0.04, h.z), Vector3(h.x, M.hc + 0.42, h.z), 0.028, 0.024, shaft, 5)
	k.lathe([Vector2(0.02, 0), Vector2(0.08, 0.1), Vector2(0, 0.38)], 4, tip, Transform3D(Basis.from_scale(Vector3(1, 1, 0.35)), Vector3(h.x, M.hc + 0.4, h.z)), PI / 2)
	k.limb = Vector2.ZERO


func glaive(k: StyleKit) -> void:
	k.limb = Vector2(2, M.sho)
	var h := hand_r()
	var y: float = M.hc + 0.2
	k.rod(Vector3(h.x, 0.04, h.z), Vector3(h.x, y, h.z), 0.028, 0.026, P.dark, 5)
	k.ball(Vector3(h.x, y, h.z), S * 0.05, glow(P.eye), 6, 4)
	var last := Vector2(0, 0)
	for i in 5:
		var a := (i + 1) / 5.0
		var q := Vector2(0.24 * sin(a * 2.6), a * 0.72)
		var w := 0.15 * (1.0 - a * 0.75)
		k.box(Vector3(h.x, y + (last.y + q.y) / 2, h.z + (last.x + q.x) / 2), Vector3(0.025, last.distance_to(q) * 1.15, w), P.steel, Basis(Vector3.RIGHT, (q - last).angle_to(Vector2(0, 1))), Vector2(1, 0.75 if i < 4 else 0.1))
		last = q
	k.limb = Vector2.ZERO


func axe(k: StyleKit) -> void:
	k.limb = Vector2(2, M.sho)
	var h := hand_r()
	k.rod(h - Vector3(0, 0.35, 0), h + Vector3(0, 0.85, 0), 0.034, 0.034, P.wood, 6)
	for s: float in [-1.0, 1.0]:
		var poly := [Vector2(0, -0.08), Vector2(s * 0.3, -0.24), Vector2(s * 0.36, 0.0), Vector2(s * 0.3, 0.24), Vector2(0, 0.08)]
		k.extrude(poly, 0.05, P.steel, Transform3D(Basis(Vector3.UP, PI / 2 - 0.5), h + Vector3(0, 0.68, 0)))
	k.ball(h + Vector3(0, 0.88, 0), S * 0.06, P.brass, 6, 4)
	k.limb = Vector2.ZERO


func jag(k: StyleKit) -> void:
	k.limb = Vector2(2, M.sho)
	var h := hand_r()
	var b := Basis(Vector3.RIGHT, 0.5)
	k.rod(h - b * Vector3(0, 0.1, 0), h + b * Vector3(0, 0.12, 0), 0.035, 0.035, P.wood, 5)
	for i in 4:
		k.box(h + b * Vector3(0, 0.22 + i * 0.17, 0.02 * (i % 2)), Vector3(0.035, 0.2, 0.19 - i * 0.035), P.steel2, b * Basis(Vector3.RIGHT, 0.25 if i % 2 else -0.15), Vector2(1, 0.6))
	k.limb = Vector2.ZERO


func club(k: StyleKit) -> void:
	k.limb = Vector2(2, M.sho)
	var h := hand_r()
	var b := Basis(Vector3.RIGHT, 0.35) * Basis(Vector3.BACK, 0.25)
	k.lathe([Vector2(0, -0.2), Vector2(0.05, -0.18), Vector2(0.055, 0.2), Vector2(0.14, 0.75), Vector2(0.12, 0.98), Vector2(0, 1.04)], 7, P.wood, Transform3D(b, h))
	for i in 8:
		var d := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4)
		k.lathe([Vector2(0.035, 0.1), Vector2(0, 0.24)], 4, P.bone, Transform3D(b * Basis(Quaternion(Vector3.UP, d)), h + b * Vector3(0, 0.58 + i * 0.05, 0)))
	k.limb = Vector2.ZERO


func sword(k: StyleKit, length: float, blade: Color, hilt: Color) -> void:
	k.limb = Vector2(2, M.sho)
	var h := hand_r()
	var b := Basis(Vector3.RIGHT, 0.55)
	k.box(h + b * Vector3(0, 0.0, 0), Vector3(0.045, 0.2, 0.045), P.leather, b)
	k.ball(h + b * Vector3(0, -0.12, 0), S * 0.045, hilt, 6, 4)
	k.box(h + b * Vector3(0, 0.1, 0), Vector3(0.07, 0.04, 0.17), hilt, b)
	k.box(h + b * Vector3(0, 0.12 + length * 0.44, 0), Vector3(0.022, length * 0.88, 0.09), blade, b, Vector2(1, 0.8))
	k.box(h + b * Vector3(0, 0.12 + length * 0.94, 0), Vector3(0.022, length * 0.12, 0.072), blade, b, Vector2(1, 0.05))
	k.limb = Vector2.ZERO


func shield_at() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, 0.28), Vector3(M.sw + 0.05, M.hip + 0.13, 0.36))


func outline_poly(scale: float) -> Array:
	return [Vector2(-0.31, 0.44), Vector2(0, 0.52), Vector2(0.31, 0.44), Vector2(0.33, 0.08), Vector2(0.21, -0.32), Vector2(0, -0.6), Vector2(-0.21, -0.32), Vector2(-0.33, 0.08)].map(func(p: Vector2) -> Vector2: return p * scale)


func kite(k: StyleKit) -> void:
	var t := shield_at()
	k.extrude(outline_poly(1.0), 0.06, P.brass, t)
	k.extrude(outline_poly(0.86), 0.1, P.blue, t)
	emblem(k, t)


## Eigenes Zeichen: Stern ueber zwei Winkeln
func emblem(k: StyleKit, t: Transform3D) -> void:
	k.box(t * Vector3(0, 0.17, 0.055), Vector3(0.17, 0.17, 0.03), P.white, t.basis * Basis(Vector3.BACK, PI / 4))
	for y: float in [-0.08, -0.24]:
		for s: float in [-1.0, 1.0]:
			k.box(t * Vector3(s * 0.085, y, 0.055), Vector3(0.21, 0.065, 0.03), P.white, t.basis * Basis(Vector3.BACK, -s * 0.6))


func round_shield(k: StyleKit, col: Color, sign_col: Color) -> void:
	var t := shield_at()
	var b := Basis(Vector3.RIGHT, PI / 2)
	k.lathe([Vector2(0, -0.02), Vector2(0.4, -0.03), Vector2(0.42, 0.0), Vector2(0.41, 0.05), Vector2(0.34, 0.05), Vector2(0.3, 0.06), Vector2(0, 0.09)], 12, [P.wood, P.wood, sign_col, sign_col, sign_col, col, col], t * Transform3D(b, Vector3.ZERO))
	k.ball(t * Vector3(0, 0, 0.08), Vector3(0.12, 0.12, 0.08), sign_col, 8, 4, t.basis)
	for i in 4:
		var d := Vector2.from_angle(i * PI / 2 + PI / 4) * 0.21
		k.box(t * Vector3(d.x, d.y, 0.075), Vector3(0.07, 0.12, 0.03), sign_col, t.basis * Basis(Vector3.BACK, i * PI / 2 - PI / 4))


func cloak(k: StyleKit, col: Color, low: float) -> void:
	# Halber Mantel hinter Schultern und Ruecken
	var y0: float = M.hip * low
	var prof := [Vector2(M.waist * 1.95, y0), Vector2(M.waist * 1.75, M.hip), Vector2(M.chest * 1.32, M.sho - 0.12), Vector2(M.chest * 1.05, M.sho + 0.04), Vector2(M.chest * 0.45, M.sho + 0.1)]
	var steps := 8
	for i in prof.size() - 1:
		for s in steps:
			var p := []
			for q: Array in [[s, i], [s + 1, i], [s + 1, i + 1], [s, i + 1]]:
				var a := PI + PI * lerpf(-0.06, 1.06, float(q[0]) / steps)
				var fold := 1.0 + (0.07 if int(q[0]) % 2 else -0.04) * (1.0 - float(q[1]) / prof.size())
				var r: Vector2 = prof[q[1]]
				p.append(Vector3(cos(a) * r.x * fold, r.y, sin(a) * r.x * fold * (M.depth + 0.1)))
			for side: float in [1.0, -1.0]:
				var d := func(e: Vector3) -> Vector3: return (Vector3(e.x, 0.05, e.z) * side).normalized()
				var push := side * 0.006
				var cc := col if side > 0 else col.darkened(0.3)
				for t: Array in [[0, 1, 2], [0, 2, 3]]:
					var ns := t.map(func(e: int) -> Vector3: return d.call(p[e]))
					k.face(t.map(func(e: int) -> Vector3: return p[e] + d.call(p[e]) * push), ns, ns, [cc, cc, cc])
	k.ball(Vector3(-M.chest * 0.5, M.sho - 0.02, M.chest * M.depth * 0.9), S * 0.045, P.brass, 6, 4)


func quiver(k: StyleKit) -> void:
	var b := Basis(Vector3.BACK, -0.4)
	var at := Vector3(0.1, M.sho - 0.22, -M.chest * M.depth - 0.08)
	k.lathe([Vector2(0, -0.3), Vector2(0.06, -0.3), Vector2(0.085, 0.26), Vector2(0, 0.26)], 6, P.leather, Transform3D(b, at))
	for i in 3:
		k.box(at + b * Vector3((i - 1) * 0.045, 0.34, 0), Vector3(0.035, 0.18, 0.05), P.white, b)


func bow(k: StyleKit) -> void:
	var h := hand_l() + Vector3(0.02, 0, 0.05)
	var last := Vector3.ZERO
	var out := Vector3(0.72, 0, 0.69)
	for i in 9:
		var a := lerpf(-1.0, 1.0, i / 8.0)
		var q := h + Vector3(0, a * 0.9, 0) + out * (0.18 - 0.42 * a * a + (0.08 if absf(a) > 0.9 else 0.0))
		if i > 0:
			k.rod(last, q, 0.036 * (1.15 - absf(a) * 0.4), 0.036 * (1.15 - absf(a) * 0.4), P.brass, 5)
		last = q
	k.rod(h + Vector3(0, -0.9, 0) - out * 0.16, h + Vector3(0, 0.9, 0) - out * 0.16, 0.008, 0.008, P.white, 3)


# ---------- Bauten ----------

## Halbes Dachprofil von der Traufe zum First als [Breite, Hoehe]
func roof_prof(w: float, h: float, y: float) -> Array:
	var pts := []
	var n: int = H.layers
	if n > 1:
		for i in n:
			var a := float(i) / n
			var b := float(i + 1) / n
			pts.append(Vector2(lerpf(w, 0.12, a) + H.lip * (0.4 if i == 0 else 1.0), y + h * a - H.lip * 0.9))
			pts.append(Vector2(lerpf(w, 0.12, b) + H.bulge * w * 0.4 * sin(PI * b), y + h * b))
	else:
		pts.append(Vector2(w - 0.05, y - H.lip))
		var m := 6 if H.bulge != 0.0 else 1
		for i in m + 1:
			var a := float(i) / m
			pts.append(Vector2(lerpf(w, 0.14, a) + H.bulge * w * 0.4 * sin(PI * a), y + h * a))
	return pts


func roof_cols(n: int) -> Array:
	var cols := []
	for i in n:
		cols.append(H.roof[(i / 2 if H.layers > 1 else i) % H.roof.size()])
	return cols


func longhouse(k: StyleKit) -> void:
	var turn := Basis(Vector3.UP, PI / 2)
	var len_x := 7.4
	var w := 3.9
	var wh: float = H.wh
	k.box(Vector3(0, 0.1, 0), Vector3(len_x + 0.25, 0.6, w + 0.25), H.stone)
	walls(k, len_x, w, wh)
	var half := roof_prof(w / 2 + 0.65, H.rh, wh - 0.25)
	var poly := half.duplicate()
	var cols := roof_cols(half.size() - 1)
	var back := cols.duplicate()
	back.reverse()
	cols.append(H.roof[0])
	cols.append_array(back)
	cols.append(H.beam.darkened(0.4))
	for i in half.size():
		var q: Vector2 = half[half.size() - 1 - i]
		poly.append(Vector2(-q.x, q.y))
	k.extrude(poly, len_x + 1.1, cols, Transform3D(turn, Vector3.ZERO), H.wall2, H.sag, 6 if H.sag > 0 else 1)
	ridge(k, len_x + 1.1, wh - 0.25 + H.rh, w)
	door(k, Vector3(0.6, 0, w / 2), 1.0, wh * 0.86)
	for x: float in [-1.85, 2.45]:
		k.box(Vector3(x, wh * 0.5, w / 2 + 0.05), Vector3(0.62, 0.62, 0.12), glow(P.lamp))


func walls(k: StyleKit, len_x: float, w: float, wh: float) -> void:
	k.box(Vector3(0, wh / 2, 0), Vector3(len_x, wh, w), H.wall)
	for i in 7:
		var x := lerpf(-len_x / 2, len_x / 2, i / 6.0)
		for z: float in [-1.0, 1.0]:
			k.box(Vector3(x, wh / 2, z * w / 2), Vector3(0.2, wh, 0.2), H.beam)
	for z: float in [-1.0, 1.0]:
		k.box(Vector3(0, wh * 0.55, z * w / 2), Vector3(len_x, 0.14, 0.14), H.beam)


## Firstbalken mit gekreuzten Giebelhoelzern
func ridge(k: StyleKit, length: float, y: float, _w: float) -> void:
	k.beam(Vector3(-length / 2 - 0.1, y - H.sag * 0.0, 0), Vector3(length / 2 + 0.1, y, 0), 0.24, 0.24, H.beam) if H.sag == 0.0 else null
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			k.beam(Vector3(x * length / 2, y - 0.75, z * 0.62), Vector3(x * length / 2, y + 0.6, -z * 0.42), 0.13, 0.16, H.beam)
	for i in 5:
		var x := lerpf(-length / 2 + 0.9, length / 2 - 0.9, i / 4.0)
		for z: float in [-1.0, 1.0]:
			k.beam(Vector3(x, y + 0.12 - H.sag, 0), Vector3(x, y - 0.62 - H.sag, z * 0.72), 0.09, 0.12, H.beam)


func door(k: StyleKit, at: Vector3, w: float, h: float) -> void:
	k.box(at + Vector3(0, h / 2, 0.03), Vector3(w, h, 0.12), H.beam.darkened(0.35))
	for x: float in [-1.0, 1.0]:
		k.box(at + Vector3(x * w / 2, h / 2, 0.08), Vector3(0.14, h + 0.1, 0.2), H.beam)
	k.box(at + Vector3(0, h, 0.08), Vector3(w + 0.4, 0.16, 0.24), H.beam)


func hut(k: StyleKit, s: float) -> void:
	var wh: float = H.wh * 0.85
	var r := 1.95 * s
	k.lathe([Vector2(r + 0.12, -0.2), Vector2(r + 0.1, 0.28), Vector2(r, 0.3)], H.sides, H.stone)
	k.lathe([Vector2(r, 0), Vector2(r * 0.97, wh)], H.sides, H.wall)
	for i in 9:
		var d := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 9 + 0.35)
		k.box(d * r + Vector3(0, wh / 2, 0), Vector3(0.15, wh, 0.15), H.beam)
	var prof := [Vector2(0, wh - 0.1)]
	prof.append_array(roof_prof(r + 0.75, H.rh * s, wh - 0.3))
	var cols := [H.beam.darkened(0.4)]
	cols.append_array(roof_cols(prof.size()))
	prof.append(Vector2(0, prof[-1].y + 0.02))
	k.lathe(prof, H.sides, cols.slice(0, prof.size()))
	finial(k, prof[-1].y)
	k.box(Vector3(r * 0.62, wh * 0.6, r * 0.8), Vector3(0.5, 0.5, 0.2), glow(P.lamp), Basis(Vector3.UP, 0.66))
	door(k, Vector3(0, 0, r - 0.05), 0.85 * s, wh * 0.95)


func finial(k: StyleKit, y: float) -> void:
	k.lathe([Vector2(0.3, y - 0.22), Vector2(0.32, y - 0.05), Vector2(0.12, y + 0.05), Vector2(0.1, y + 0.4), Vector2(0, y + 0.5)], 6, H.beam)


func well(k: StyleKit) -> void:
	k.lathe([Vector2(0.95, -0.1), Vector2(0.9, 0.75), Vector2(0.62, 0.76), Vector2(0.6, 0.5), Vector2(0, 0.5)], H.sides, [H.stone, H.stone, H.stone, H.stone.darkened(0.4), Color("35606c")])
	for x: float in [-0.8, 0.8]:
		k.box(Vector3(x, 1.0, 0), Vector3(0.14, 2.0, 0.14), H.beam)
	k.extrude([Vector2(-0.8, 1.85), Vector2(0.8, 1.85), Vector2(0, 2.55)], 2.1, H.roof[0], Transform3D(Basis(Vector3.UP, PI / 2), Vector3.ZERO))


func hay(k: StyleKit) -> void:
	k.lathe([Vector2(0.7, -0.1), Vector2(0.85, 0.35), Vector2(0.6, 0.9), Vector2(0.2, 1.3), Vector2(0, 1.35)], 8, H.roof[H.roof.size() - 1])
	k.rod(Vector3(0, 1.2, 0), Vector3(0, 1.7, 0), 0.04, 0.03, H.beam, 5)


## Banner: gut = gerades Tuch mit Stern, boese = zerrissen an krummer Stange
func pole(k: StyleKit, good: bool) -> void:
	if good:
		k.rod(Vector3(0, 0, 0), Vector3(0, 3.7, 0), 0.05, 0.045, P.wood, 6)
		k.box(Vector3(0, 3.35, 0.06), Vector3(1.0, 0.07, 0.07), P.brass)
		k.extrude([Vector2(-0.44, 3.32), Vector2(0.44, 3.32), Vector2(0.44, 2.2), Vector2(0, 1.85), Vector2(-0.44, 2.2)], 0.04, P.blue, Transform3D(Basis(), Vector3(0, 0, 0.08)))
		k.box(Vector3(0, 2.85, 0.1), Vector3(0.3, 0.3, 0.03), P.white, Basis(Vector3.BACK, PI / 4))
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(s * 0.13, 2.4, 0.1), Vector3(0.32, 0.09, 0.03), P.white, Basis(Vector3.BACK, -s * 0.6))
		k.lathe([Vector2(0.05, 0), Vector2(0.14, 0.14), Vector2(0, 0.42)], 4, P.brass, Transform3D(Basis(), Vector3(0, 3.68, 0)))
	else:
		k.rod(Vector3(0, 0, 0), Vector3(0.12, 2.0, 0), 0.07, 0.06, P.wood, 5)
		k.rod(Vector3(0.12, 2.0, 0), Vector3(0, 3.7, 0), 0.06, 0.05, P.wood, 5)
		for i in 5:
			var h: float = [1.5, 1.1, 1.35, 0.8, 0.5][i]
			k.box(Vector3(0.2 + i * 0.22, 3.4 - h / 2, 0.05 * sin(i * 1.3)), Vector3(0.23, h, 0.04), P.red if i % 2 == 0 else P.purple, Basis(Vector3.UP, 0.25 * cos(i * 1.3)), Vector2(1, 1))
		k.beam(Vector3(-0.1, 3.42, 0), Vector3(1.3, 3.42, 0), 0.07, 0.07, P.wood)
		for s: float in [-1.0, 1.0]:
			k.rod(Vector3(0, 3.6, 0), Vector3(s * 0.4, 4.15, 0), 0.08, 0.01, P.bone, 5)


## Schlanker Zauberturm mit Leuchtkristall
func tower(k: StyleKit) -> void:
	var n: int = H.sides
	var st: Color = H.stone
	k.lathe([Vector2(1.75, -0.2), Vector2(1.65, 0.5), Vector2(1.3, 0.7), Vector2(1.12, 4.3), Vector2(1.6, 4.9), Vector2(1.6, 5.9), Vector2(0, 5.9)], n, [st.darkened(0.2), st.darkened(0.1), st, st, H.wall, H.wall, H.wall])
	for i in 6:
		var d := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 6 + 0.26)
		k.box(d * 1.6 + Vector3(0, 5.4, 0), Vector3(0.16, 1.05, 0.16), H.beam)
		k.box(d.rotated(Vector3.UP, TAU / 12) * 1.5 + Vector3(0, 5.42, 0), Vector3(0.34, 0.6, 0.34), glow(P.lamp), Basis(Vector3.UP, i * TAU / 6 + 0.26 + TAU / 12))
	var from := k.v.size()
	k.lathe([Vector2(0, 5.75), Vector2(2.05, 5.72), Vector2(1.9, 5.95), Vector2(1.15, 7.0), Vector2(0.55, 8.3), Vector2(0.2, 9.4)], n, P.roof)
	k.lathe([Vector2(0.0, 9.3), Vector2(0.28, 9.75), Vector2(0, 10.5)], 5, glow(P.crystal))
	door(k, Vector3(0, 0, 1.35), 0.9, 1.5)
	if from == 0:
		return


func totem(k: StyleKit) -> void:
	k.rod(Vector3(0, -0.2, 0), Vector3(0.1, 2.6, 0), 0.42, 0.34, P.wood, 7)
	k.rod(Vector3(0.1, 2.4, 0), Vector3(-0.05, 5.0, 0), 0.34, 0.24, P.wood, 7)
	for q: Array in [[1.5, 0.85], [3.6, 1.1]]:
		var y: float = q[0]
		var z: float = q[1]
		k.extrude([Vector2(-0.55, 0.55), Vector2(0.55, 0.55), Vector2(0.65, 0.0), Vector2(0.25, -0.7), Vector2(-0.25, -0.7), Vector2(-0.65, 0.0)].map(func(p: Vector2) -> Vector2: return p * z), 0.4, P.bone, Transform3D(Basis(), Vector3(0.05, y, 0.32)))
		for s: float in [-1.0, 1.0]:
			k.box(Vector3(0.05 + s * 0.27 * z, y + 0.1, 0.53), Vector3(0.3, 0.17, 0.06) * z, glow(P.eye), Basis(Vector3.BACK, s * 0.4))
			k.rod(Vector3(s * 0.5 * z, y + 0.4 * z, 0.3), Vector3(s * 1.15 * z, y + 0.75 * z, 0.3), 0.16 * z, 0.1 * z, P.dark, 6)
			k.rod(Vector3(s * 1.15 * z, y + 0.75 * z, 0.3), Vector3(s * 1.2 * z, y + 1.5 * z, 0.35), 0.1 * z, 0.01, P.dark, 6)
		for i in 4:
			k.box(Vector3(0.05 + (i - 1.5) * 0.13 * z, y - 0.5 * z, 0.54), Vector3(0.05, 0.22, 0.05) * z, P.dark)
	for i in 9:
		var d := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 9)
		k.rod(d * 1.5 - Vector3(0, 0.2, 0), d * 2.0 + Vector3(0, 1.25, 0), 0.13, 0.01, P.bone, 5)


func tent(k: StyleKit) -> void:
	var n := 8
	k.lathe([Vector2(2.5, -0.1), Vector2(1.55, 1.5), Vector2(0.8, 2.6), Vector2(0.28, 3.5), Vector2(0, 3.5)], n, [P.red.darkened(0.35), P.purple, P.red.darkened(0.15), P.purple.darkened(0.2), P.dark])
	for i in n:
		var d := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / n)
		k.rod(d * 2.62 - Vector3(0, 0.1, 0), Vector3(0, 3.45, 0) - d * 0.55 + Vector3(0, 0.95, 0), 0.09, 0.02, P.wood, 5)
		k.lathe([Vector2(0.12, 0), Vector2(0, 0.7)], 5, P.bone, Transform3D(Basis(Quaternion(Vector3.UP, (d + Vector3(0, 0.6, 0)).normalized())), d * 1.72 + Vector3(0, 1.45, 0)))
	k.box(Vector3(0, 0.75, 2.05), Vector3(1.0, 1.7, 0.2), P.dark, Basis(Vector3.RIGHT, -0.5), Vector2(0.4, 1))


func brazier(k: StyleKit) -> void:
	for i in 3:
		var d := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 3)
		k.rod(d * 0.6, d * 0.25 + Vector3(0, 0.9, 0), 0.06, 0.05, P.dark, 5)
	k.lathe([Vector2(0.15, 0.7), Vector2(0.55, 1.05), Vector2(0.6, 1.15), Vector2(0, 1.1)], 8, P.dark)
	for i in 5:
		var d := Vector3.RIGHT.rotated(Vector3.UP, i * 1.3) * 0.2
		k.lathe([Vector2(0.2, 0), Vector2(0.13, 0.35), Vector2(0, 0.95 - 0.1 * i)], 5, glow(P.eye), Transform3D(Basis(), d + Vector3(0, 1.05, 0)))


# ---------- Fantasylandschaft ----------

## Laubmasse, je Stil anders geformt
func blob(k: StyleKit, at: Vector3, r: float, col: Color) -> void:
	k.ball(at, Vector3(1, 0.72, 1) * r, [col.darkened(0.4), col.darkened(0.3), col.darkened(0.08), col, col.lightened(0.12), col.lightened(0.2), col.lightened(0.22)], M.sides + 3, 6)


## Uralter Leuchtbaum auf der Anhoehe
func great_tree(k: StyleKit) -> void:
	var bark: Color = P.bark
	for i in 7:
		var d := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 7 + 0.2)
		k.rod(d * 2.3 - Vector3(0, 0.25, 0), d * 0.55 + Vector3(0, 1.3, 0), 0.16, 0.42, bark, M.sides)
	k.lathe([Vector2(1.15, -0.2), Vector2(0.85, 1.0), Vector2(0.62, 2.6), Vector2(0.75, 4.2), Vector2(0, 4.6)], M.sides + 2, bark)
	for i in 5:
		var d := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 5 + 0.5)
		k.rod(Vector3(0, 3.4, 0), d * 2.0 + Vector3(0, 5.0, 0), 0.4, 0.2, bark, M.sides)
	for i in 6:
		var d := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 6 + 0.5)
		blob(k, d * 2.3 + Vector3(0, 5.2 + 0.35 * sin(i * 2.0), 0), 1.65, P.leaf_a if i % 2 else P.leaf_b)
	blob(k, Vector3(0, 6.3, 0), 2.1, P.leaf_a)
	for i in 34:
		var a := i * 2.4
		var y := i / 33.0
		var r := lerpf(3.9, 1.5, y * y)
		k.ball(Vector3(cos(a) * r, 4.6 + y * 2.9, sin(a) * r), S * (0.13 + 0.06 * (i % 3)), glow(P.lamp if i % 3 else P.crystal), 6, 4)


func isle(k: StyleKit) -> void:
	var stone: Color = G.cliff
	k.lathe([Vector2(0, -3.0), Vector2(0.45, -2.1), Vector2(0.95, -1.5), Vector2(1.5, -0.6), Vector2(1.9, -0.3), Vector2(2.0, 0.0)], M.sides, [stone.darkened(0.3), stone, G.cliff2, stone, G.cliff2, G.cliff2])
	k.lathe([Vector2(2.0, -0.02), Vector2(1.95, 0.2), Vector2(1.2, 0.36), Vector2(0, 0.42)], M.sides, G.grass)
	shard(k, Vector3(0.5, -1.9, 0.6), Vector3(0.35, -1, 0.3), 1.0)
	shard(k, Vector3(-0.7, -1.4, 0.7), Vector3(-0.45, -1, 0.3), 0.8)
	k.rod(Vector3(-0.3, 0.2, -0.2), Vector3(-0.1, 1.5, -0.2), 0.16, 0.1, P.bark, M.sides)
	blob(k, Vector3(-0.1, 2.0, -0.2), 1.0, P.leaf_b)


func shard(k: StyleKit, at: Vector3, d: Vector3, s: float) -> void:
	var c: Color = P.crystal
	k.lathe([Vector2(0.14 * s, -0.2 * s), Vector2(0.24 * s, 0.75 * s), Vector2(0, 1.25 * s)], 5, [glow(c.darkened(0.45)), glow(c), glow(c.lightened(0.45))], Transform3D(Basis(Quaternion(Vector3.UP, d.normalized())), at))


func crystals(k: StyleKit) -> void:
	for q: Array in [[Vector3(0, 0, 0), Vector3(0.1, 1, 0.05), 1.5], [Vector3(0.35, 0, 0.1), Vector3(0.6, 1, 0.1), 1.0], [Vector3(-0.3, 0, 0.15), Vector3(-0.5, 1, 0.3), 0.9], [Vector3(0.05, 0, 0.35), Vector3(0.1, 1, 0.8), 0.75], [Vector3(-0.1, 0, -0.3), Vector3(-0.2, 1, -0.6), 0.8]]:
		shard(k, q[0], q[1], q[2])


## Verfallener Torbogen mit leuchtenden Zeichen
func ruin(k: StyleKit) -> void:
	var stone: Color = H.stone
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(s * 1.9, 0.2, 0), Vector3(1.3, 0.8, 1.3), stone.darkened(0.12))
		for i in 4:
			k.box(Vector3(s * 1.9 + 0.03 * sin(i * 3.0), 0.9 + i * 0.72, 0), Vector3(0.86, 0.68, 0.86), stone.lightened(0.05 * (i % 2)), Basis(Vector3.UP, 0.06 * sin(i * 5.0 + s)))
		k.box(Vector3(s * 1.9, 1.95, 0.44), Vector3(0.16, 1.5, 0.05), glow(P.crystal))
		k.box(Vector3(s * 1.9, 2.2, 0.44), Vector3(0.46, 0.13, 0.05), glow(P.crystal), Basis(Vector3.BACK, s * 0.6))
	for i in 8:
		var a := PI * (i + 0.5) / 9.0
		if i == 6:
			continue
		k.box(Vector3(cos(a) * 1.95, 3.45 + sin(a) * 1.85, 0), Vector3(0.8, 0.74, 0.8), stone.darkened(0.06 * (i % 2)), Basis(Vector3.BACK, a))
	k.box(Vector3(3.6, 0.2, 1.0), Vector3(0.9, 0.7, 0.8), stone, Basis(Vector3(1, 1, 0).normalized(), 0.7))
	k.lathe([Vector2(0.55, -0.2), Vector2(0.45, 0.2), Vector2(0.42, 1.7), Vector2(0.3, 1.9), Vector2(0, 1.75)], 9, stone, Transform3D(Basis(), Vector3(-4.0, 0, 0.8)))


func mushrooms(k: StyleKit) -> void:
	for q: Array in [[Vector3(0, 0, 0), 1.0], [Vector3(0.75, 0, 0.3), 0.6], [Vector3(-0.45, 0, 0.55), 0.45]]:
		var s: float = q[1]
		var t := Transform3D(Basis(Vector3.BACK, 0.12).scaled(S * s), q[0])
		k.lathe([Vector2(0.2, -0.1), Vector2(0.13, 0.5), Vector2(0.15, 1.2)], M.sides, P.linen, t)
		k.lathe([Vector2(0.12, 1.05), Vector2(0.72, 1.02), Vector2(0.75, 1.14), Vector2(0.5, 1.5), Vector2(0, 1.68)], M.sides + 2, [glow(P.lamp), glow(P.lamp), P.cap, P.cap, P.cap.lightened(0.15)], t)
		for i in 5:
			var d := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 5 + 0.4)
			k.ball(d * 0.5 + Vector3(0, 1.45, 0), S * 0.09, glow(P.lamp), 5, 3, Basis()) if s > 0.5 else null


func fern(k: StyleKit) -> void:
	for i in 5:
		var d := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 5)
		var last := d * 0.05
		for j in 6:
			var a := j * 0.62
			var q := d * (0.15 + 0.55 * sin(a * 0.62)) + Vector3(0, 0.95 * sin(a * 0.75) + 0.1, 0) - d * (0.12 * maxf(j - 3, 0))
			k.rod(last, q, 0.075 - j * 0.01, 0.065 - j * 0.01, P.leaf_b.lerp(P.crystal, j / 6.0), 4)
			last = q
		k.ball(last, S * 0.09, glow(P.crystal), 5, 3)


## Zaun entlang der Punkte
func fence(k: StyleKit, ring: Array) -> void:
	for i in ring.size():
		var g: Vector3 = ring[i]
		var tall := 1.65 + 0.16 * sin(i * 2.3)
		k.lathe([Vector2(0.17, -0.3), Vector2(0.15, tall - 0.3), Vector2(0, tall)], M.sides, [H.beam, H.beam, H.beam.lightened(0.35)], Transform3D(Basis(), g))
		if i > 0:
			var q: Vector3 = ring[i - 1]
			for y: float in [0.5, 1.1]:
				k.beam(q + Vector3(0, y, 0), g + Vector3(0, y, 0), 0.1, 0.14, H.beam.lightened(0.1))


func gatepost(k: StyleKit) -> void:
	k.box(Vector3(0, 1.4, 0), Vector3(0.42, 3.2, 0.42), H.beam)
	k.box(Vector3(0, 3.1, 0), Vector3(0.62, 0.2, 0.62), H.beam.lightened(0.15))
	k.lathe([Vector2(0.4, 0), Vector2(0, 0.55)], 4, P.brass, Transform3D(Basis(), Vector3(0, 3.2, 0)), PI / 4)
	k.box(Vector3(0, 2.2, 0.24), Vector3(0.5, 1.1, 0.05), P.blue)
	k.box(Vector3(0, 2.3, 0.28), Vector3(0.2, 0.2, 0.04), P.white, Basis(Vector3.BACK, PI / 4))
	k.ball(Vector3(0, 1.3, 0.34), S * 0.15, glow(P.lamp), 7, 5)

class_name Looks
extends RefCounted
## Aussehen des ganzen Spiels: Original und drei Pakete. Sie aendern Muster, Formen, Licht und Bedienfelder, nie die Regeln.
## Jedes Paket hat eigene Zweige in den Shadern (#if LOOK). Beim Wechsel werden nur diese Zweige neu uebersetzt,
## im Original steht davon nichts im fertigen Shader und es kostet dort nichts.

enum { PLAIN, BLOCKS, BOOK, SAGA, WILDS }
const NAMES: Array[String] = ["Original", "Klötzchenwelt", "Bilderbuch", "Düstere Sage", "Alter Wald"]
const OFFER: Array[int] = [PLAIN, WILDS] # in den Optionen waehlbar, die uebrigen sind noch nicht fertig
const SHADERS: Array[String] = ["ground", "paint", "soldier", "tree", "grass", "water", "cloth", "fog", "flame", "halo", "aura", "glow", "lava",
	"pixel_edge", "pixel_show", "mapveil", "outland", "title_button", "title_glow", "world_show"]
## Licht je Paket: Sonnenhoehe und Richtung, Farbe und Staerke der Sonne, Farbe und Staerke des Umgebungslichts, Rand der Welt
const LIGHT: Array[Dictionary] = [
	{},
	{"sun": Vector3(-58, -32, 0), "tint": Color("fff3e0"), "mix": 0.7, "power": 0.76, "sky": Color("a9c4ec"), "air": 1.05, "edge": Color("24465c")},
	{"sun": Vector3(-44, -48, 0), "tint": Color("fff6e6"), "mix": 0.8, "power": 0.74, "sky": Color("cfc8f0"), "air": 1.12, "edge": Color("b9b4b6")},
	{"sun": Vector3(-33, -58, 0), "tint": Color("c3d2dc"), "mix": 0.75, "power": 1.25, "sky": Color("8a9db0"), "air": 1.1, "edge": Color("12171c")},
	{"sun": Vector3(-46, -52, 0), "tint": Color("ffe2b8"), "mix": 0.8, "power": 1.0, "sky": Color("8d8a96"), "air": 1.05, "edge": Color("0c0b0d")},
]

static var now := PLAIN
static var raw := false # Netze entstehen als Zutat fuer ein anderes und bleiben, wie sie sind
static var _codes := {} # Name -> [Shader, Urtext]
static var _made: Array[WeakRef] = [] # Netze, die in der Kloetzchenwelt eine andere Form haben


static func stored() -> int:
	var a := OS.get_cmdline_user_args()
	if "--test" in a and "--mit" in a: # jede Pruefung laesst sich mit --mit 1 bis 3 in einem Paket starten
		return int(a[a.find("--mit") + 1])
	var kept: int = Lang.read("aussehen", PLAIN)
	return kept if kept in OFFER else PLAIN


## Vor dem Aufbau der Karte: Shader und Formen stehen dann gleich richtig da.
static func begin(what: int) -> void:
	var before := now
	now = clampi(what, 0, NAMES.size() - 1)
	for file in SHADERS:
		if not _codes.has(file):
			if now == PLAIN:
				continue
			var shader: Shader = load("res://scripts/%s.gdshader" % file)
			_codes[file] = [shader, shader.code]
		var code: String = _codes[file][1]
		if now != PLAIN:
			code = "#define LOOK %d\n" % now + code
		if _codes[file][0].code != code:
			_codes[file][0].code = code
	if (before == BLOCKS) != (now == BLOCKS):
		_made.assign(_made.filter(func(r: WeakRef) -> bool: return r.get_ref() != null))
		for r in _made:
			_shape(r.get_ref())


## Wechsel im laufenden Spiel
static func wear(what: int, terrain: Terrain) -> void:
	begin(what)
	terrain.wear()
	var day: Variant = terrain.get_parent().get("daylight")
	if day:
		day.aim()
		day._paint()
	var tree := terrain.get_tree()
	for s: Squad in tree.get_nodes_in_group("squads"):
		s._settled = false
	_refresh(tree.root)


## Knoepfe und Tafeln neu zeichnen
static func _refresh(n: Node) -> void:
	if n is Control:
		n.queue_redraw()
	for c in n.get_children():
		_refresh(c)


## Meldet ein Netz an. parts: gemerkte Bauteile (Blocks.note), leer bei Figuren.
static func enroll(mesh: ArrayMesh, parts: Array, figure := false) -> void:
	if raw or (parts.is_empty() and not figure) or mesh.has_meta("parts"):
		return
	mesh.set_meta("parts", parts)
	_made.append(weakref(mesh))
	if _made.size() % 512 == 0:
		_made.assign(_made.filter(func(r: WeakRef) -> bool: return r.get_ref() != null))
	if now == BLOCKS:
		_shape(mesh)


## Urspruengliche Form eines Netzes, auch wenn es gerade aus Kloetzen besteht
static func plain(mesh: ArrayMesh) -> Array:
	return mesh.get_meta("plain") if mesh.has_meta("plain") else mesh.surface_get_arrays(0)


static func _shape(mesh: ArrayMesh) -> void:
	var mat := mesh.surface_get_material(0)
	if now != BLOCKS:
		if mesh.has_meta("plain"):
			_fill(mesh, mesh.get_meta("plain"), mat)
			mesh.remove_meta("plain")
		return
	if mesh.has_meta("plain"):
		return
	var plain := mesh.surface_get_arrays(0)
	mesh.set_meta("plain", plain)
	var parts: Array = mesh.get_meta("parts")
	if parts.is_empty():
		_fill(mesh, _joined(Blocks.figure(plain, Blocks.SLAB * maxf(1.0, mesh.get_aabb().size.y / 2.9))), mat)
	else:
		var wood: bool = mat is ShaderMaterial and mat.shader and mat.shader.resource_path.get_file().begins_with("tree")
		_fill(mesh, _joined(Blocks.cut(plain, parts, 0.8 if wood else 0.5)), mat)


static func _fill(mesh: ArrayMesh, arrays: Array, mat: Material) -> void:
	mesh.clear_surfaces()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, mat)


## Faerbt das Licht des Tages um. Nacht, Gewitter und Aschewolke bleiben erkennbar.
static func light(d: Daylight) -> void:
	var l := LIGHT[now]
	var much: float = l["mix"] * (1.0 - 0.6 * d.night) * (0.4 if d.ash or d.storm else 1.0)
	d.sun.light_color = d.sun.light_color.lerp(l["tint"], much)
	d.sun.light_energy *= l["power"]
	d.env.ambient_light_color = d.env.ambient_light_color.lerp(l["sky"], much)
	d.env.ambient_light_energy *= l["air"]
	d.env.background_color = l["edge"]


## Gleiche Ecken nur einmal, das spart Rechenzeit
static func _joined(arrays: Array) -> Array:
	var st := SurfaceTool.new()
	st.create_from_arrays(arrays)
	st.index()
	return st.commit_to_arrays()

class_name Gfx
extends RefCounted
## Grafikstufen des Reglers in den Optionen. Sie aendern nur das Aussehen, nie die Regeln.

const NAMES: Array[String] = ["Sparsam", "Mittel", "Hoch", "Ultra"]
const USUAL := 1
## points = hoechstens so viele Millionen Bildpunkte, low und high = Bildrate, siehe Pace
const LIST: Array[Dictionary] = [
	{"rich": 0.0, "fancy": 0.0, "grass": 0.0, "taps": 0, "shadow": 1024, "soft": RenderingServer.SHADOW_QUALITY_HARD, "msaa": Viewport.MSAA_DISABLED, "points": 1.6, "low": 57.5, "high": 59.0},
	{"rich": 1.0, "fancy": 0.0, "grass": 0.4, "taps": 3, "shadow": 2048, "soft": RenderingServer.SHADOW_QUALITY_SOFT_LOW, "msaa": Viewport.MSAA_4X, "points": 2.0, "low": 57.5, "high": 59.0},
	{"rich": 1.0, "fancy": 1.0, "grass": 0.6, "taps": 3, "shadow": 2048, "soft": RenderingServer.SHADOW_QUALITY_SOFT_LOW, "msaa": Viewport.MSAA_4X, "points": 1.8, "low": 57.5, "high": 59.0},
	{"rich": 1.0, "fancy": 2.0, "grass": 1.0, "taps": 6, "shadow": 4096, "soft": RenderingServer.SHADOW_QUALITY_SOFT_HIGH, "msaa": Viewport.MSAA_4X, "points": 2.4, "low": 36.0, "high": 48.0},
]


static var _grain: ImageTexture


## Rauschkarte fuer alle Shader, einmal beim Start
static func prepare() -> void:
	if _grain == null:
		var luck := RandomNumberGenerator.new()
		luck.seed = 11
		var dots := PackedByteArray()
		dots.resize(256 * 256)
		for i in dots.size():
			dots[i] = luck.randi() % 256
		_grain = ImageTexture.create_from_image(Image.create_from_data(256, 256, false, Image.FORMAT_R8, dots))
	RenderingServer.global_shader_parameter_set("grain_map", _grain)


static func stored() -> int:
	# Vor 0.20 gab es fuenf Stufen: nur "Sparsam" bleibt, der Rest beginnt bei "Mittel"
	var old: int = 0 if Lang.read("guete", USUAL) == 0 else USUAL
	return clampi(Lang.read("grafik", old), 0, LIST.size() - 1)


static func apply(level: int, terrain: Terrain, pixels: PixelView) -> void:
	var g := LIST[clampi(level, 0, LIST.size() - 1)]
	RenderingServer.global_shader_parameter_set("rich", g["rich"])
	RenderingServer.global_shader_parameter_set("fancy", g["fancy"])
	if terrain.get_parent().get("daylight"):
		terrain.get_parent().daylight.fancy = g["fancy"]
	terrain.show_trees(int(g["fancy"]))
	Squad.adorn(g["fancy"] > 0.5, terrain.get_tree())
	RenderingServer.directional_shadow_atlas_set_size(g["shadow"], true)
	RenderingServer.directional_soft_shadow_filter_set_quality(g["soft"])
	pixels.msaa = g["msaa"]
	pixels.points = g["points"]
	pixels.pace.aim(g["low"], g["high"])
	if terrain.get_parent().get("weather"):
		terrain.get_parent().weather.set_motes(g["fancy"] > 1.5)
	pixels.taps = g["taps"]
	for mm: MultiMesh in terrain.greens:
		mm.visible_instance_count = int(mm.instance_count * g["grass"])

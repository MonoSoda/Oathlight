class_name Gfx
extends RefCounted
## Grafikstufen des Reglers in den Optionen. Sie aendern nur das Aussehen, nie die Regeln.

const NAMES: Array[String] = ["Sparsam", "Mittel", "Hoch", "Ultra"]
const USUAL := 1
const LIST: Array[Dictionary] = [
	{"rich": 0.0, "fancy": 0.0, "grass": 0.0, "taps": 0, "shadow": 1024, "soft": RenderingServer.SHADOW_QUALITY_HARD, "msaa": Viewport.MSAA_DISABLED},
	{"rich": 1.0, "fancy": 0.0, "grass": 0.4, "taps": 4, "shadow": 4096, "soft": RenderingServer.SHADOW_QUALITY_SOFT_LOW, "msaa": Viewport.MSAA_4X},
	{"rich": 1.0, "fancy": 1.0, "grass": 0.6, "taps": 4, "shadow": 4096, "soft": RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM, "msaa": Viewport.MSAA_4X},
	{"rich": 1.0, "fancy": 2.0, "grass": 1.0, "taps": 6, "shadow": 4096, "soft": RenderingServer.SHADOW_QUALITY_SOFT_HIGH, "msaa": Viewport.MSAA_4X},
]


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
	terrain.get_viewport().msaa_3d = g["msaa"]
	pixels.taps = g["taps"]
	for mm: MultiMesh in terrain.greens:
		mm.visible_instance_count = int(mm.instance_count * g["grass"])

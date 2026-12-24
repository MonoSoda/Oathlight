class_name Gfx
extends RefCounted
## Grafikstufen des Reglers in den Optionen. Sie aendern nur das Aussehen, nie die Regeln.

const NAMES: Array[String] = ["Sparsam", "Mittel", "Hoch", "Sehr hoch", "Ultra"]
const USUAL := 3
const LIST: Array[Dictionary] = [
	{"rich": 0.0, "grass": 0.0, "taps": 0, "shadow": 1024, "soft": RenderingServer.SHADOW_QUALITY_HARD, "msaa": Viewport.MSAA_DISABLED},
	{"rich": 0.5, "grass": 0.25, "taps": 0, "shadow": 2048, "soft": RenderingServer.SHADOW_QUALITY_HARD, "msaa": Viewport.MSAA_2X},
	{"rich": 1.0, "grass": 0.5, "taps": 3, "shadow": 2048, "soft": RenderingServer.SHADOW_QUALITY_SOFT_LOW, "msaa": Viewport.MSAA_2X},
	{"rich": 1.0, "grass": 0.75, "taps": 4, "shadow": 4096, "soft": RenderingServer.SHADOW_QUALITY_SOFT_LOW, "msaa": Viewport.MSAA_4X},
	{"rich": 1.0, "grass": 1.0, "taps": 6, "shadow": 4096, "soft": RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM, "msaa": Viewport.MSAA_4X},
]


static func stored() -> int:
	return clampi(Lang.read("guete", USUAL), 0, LIST.size() - 1)


static func apply(level: int, terrain: Terrain, pixels: PixelView) -> void:
	var g := LIST[clampi(level, 0, LIST.size() - 1)]
	RenderingServer.global_shader_parameter_set("rich", g["rich"])
	RenderingServer.directional_shadow_atlas_set_size(g["shadow"], true)
	RenderingServer.directional_soft_shadow_filter_set_quality(g["soft"])
	terrain.get_viewport().msaa_3d = g["msaa"]
	pixels.taps = g["taps"]
	for mm: MultiMesh in terrain.greens:
		mm.visible_instance_count = int(mm.instance_count * g["grass"])

class_name Gfx
extends RefCounted
## Grafikstufen des Reglers in den Optionen. Sie aendern nur das Aussehen, nie die Regeln.

const NAMES: Array[String] = ["Sparsam", "Mittel", "Hoch", "Ultra"]
const USUAL := 1
## points = hoechstens so viele Millionen Bildpunkte, low und high = Bildrate, top = hoechste Bildrate auf dem Handy, siehe Pace
const LIST: Array[Dictionary] = [
	{"rich": 0.0, "fancy": 0.0, "grass": 0.0, "taps": 0, "shadow": 1024, "soft": RenderingServer.SHADOW_QUALITY_HARD, "msaa": Viewport.MSAA_DISABLED, "points": 1.6, "low": 57.5, "high": 59.0, "top": 120},
	{"rich": 1.0, "fancy": 0.0, "grass": 0.4, "taps": 3, "shadow": 2048, "soft": RenderingServer.SHADOW_QUALITY_SOFT_LOW, "msaa": Viewport.MSAA_4X, "points": 2.0, "low": 57.5, "high": 59.0, "top": 120},
	{"rich": 1.0, "fancy": 1.0, "grass": 0.6, "taps": 3, "shadow": 2048, "soft": RenderingServer.SHADOW_QUALITY_SOFT_LOW, "msaa": Viewport.MSAA_4X, "points": 1.8, "low": 57.5, "high": 59.0, "top": 60},
	{"rich": 1.0, "fancy": 2.0, "grass": 1.0, "taps": 4, "shadow": 3072, "soft": RenderingServer.SHADOW_QUALITY_SOFT_LOW, "msaa": Viewport.MSAA_4X, "points": 2.4, "low": 57.5, "high": 59.0, "top": 60},
]


const PLANTS := preload("res://art/wald/pflanzen.png") # gemalte Pflanzen fuer den Alten Wald
static var _grain: ImageTexture
static var now := USUAL # eingestellte Stufe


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
	RenderingServer.global_shader_parameter_set("plants", PLANTS)


## Gewuenschte hoechste Bildrate, 60 oder 120
static func rate() -> int:
	return 60 if int(Lang.read("bildrate", 120)) < 120 else 120


## Bittet Android um die schnelle Anzeige. Ohne das bleiben manche Geraete bei 60 Hertz.
static func ask_screen() -> void:
	if not Engine.has_singleton("AndroidRuntime"):
		return
	var android := Engine.get_singleton("AndroidRuntime")
	var activity: Variant = android.getActivity()
	if activity == null:
		return
	var hz := float(rate())
	activity.runOnUiThread(android.createRunnableFromGodotCallable(func() -> void:
		var window: Variant = activity.getWindow()
		var wish: Variant = window.getAttributes()
		wish.preferredRefreshRate = hz
		window.setAttributes(wish)))


static func stored() -> int:
	# Vor 0.20 gab es fuenf Stufen: nur "Sparsam" bleibt, der Rest beginnt bei "Mittel"
	var old: int = 0 if Lang.read("guete", USUAL) == 0 else USUAL
	return clampi(Lang.read("grafik", old), 0, LIST.size() - 1)


static func apply(level: int, terrain: Terrain, pixels: PixelView) -> void:
	var g := LIST[clampi(level, 0, LIST.size() - 1)]
	now = clampi(level, 0, LIST.size() - 1)
	terrain.lean = false
	Squad.lean = false
	terrain.thrift = now == 0
	Squad.scrimp(now == 0, terrain.get_tree())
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
	pixels.pace.least = 0.35 if now == 0 else Pace.LEAST # schwache Tablets duerfen weiter herunter
	pixels.pace.aim(g["low"], g["high"], mini(g["top"], rate()))
	pixels.far = -1
	if terrain.get_parent().get("weather"):
		terrain.get_parent().weather.set_motes(g["fancy"] > 1.5)
	pixels.taps = g["taps"]
	terrain.show_grass(g["grass"])


## Sparstufen in der Schlacht, wenn weniger Bildpunkte allein nicht reichen, etwa bei warmem Handy (siehe Pace):
## 1 groebere Schatten, 2 dazu leichtere Baeume, Halme und Figuren, 3 dazu einfachere Kanten und Ultra malt wie Hoch.
static func ease(step: int, terrain: Terrain, pixels: PixelView) -> void:
	var g := LIST[now]
	RenderingServer.directional_shadow_atlas_set_size(g["shadow"] if step < 1 else maxi(1024, g["shadow"] / 2), true)
	RenderingServer.directional_soft_shadow_filter_set_quality(g["soft"] if step < 2 else RenderingServer.SHADOW_QUALITY_HARD)
	pixels.taps = g["taps"] if step < 1 else mini(g["taps"], 2)
	pixels.far = -1
	terrain.lean = step > 1
	Squad.lean = step > 1
	pixels.msaa = g["msaa"] if step < 3 else mini(g["msaa"], Viewport.MSAA_2X) as Viewport.MSAA
	RenderingServer.global_shader_parameter_set("fancy", g["fancy"] if step < 3 else minf(g["fancy"], 1.0))

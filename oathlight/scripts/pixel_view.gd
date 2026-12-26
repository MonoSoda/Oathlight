class_name PixelView
extends CanvasLayer
## Pixel-Stil: Die Welt wird klein gerendert und mit harten Pixeln gross gezeigt.
## Bedienung und Schrift bleiben scharf, weil sie ueber dem Bild liegen.

## Stufen des Reglers in den Optionen: so viel feiner als der groebste Pixel-Stil.
const FINE: Array[float] = [1.0, 1.4, 1.9, 2.6, 3.6, 5.0]
## Kameraabstand und Pixelzeilen: Je weiter weg, desto feiner, sonst erkennt man die Truppen nicht.
const STEPS: Array[Vector2] = [Vector2(0, 340), Vector2(40, 560), Vector2(60, 800), Vector2(84, 1000)]

## Alter Wald: Pixelzeilen je Abstand auf Stufe 3, daneben der Faktor je Stufe des Reglers
const WILD: Array[float] = [360.0, 420.0, 480.0, 560.0]
const WILD_FINE: Array[float] = [0.6, 0.8, 1.0, 1.4, 2.0, 3.0]

var cam: Camera3D # Kamera des Spiels, gibt den Blick vor
var on := false: set = _set_on
var asleep := false: set = _set_asleep # ein Menue verdeckt die Welt
var view := SubViewport.new()
var _eye := Camera3D.new()
var _show := ColorRect.new()
var _step := 0
var fine := 2: set = _set_fine
var taps := 0: set = _set_taps # weiche Schatten in Ecken
var _edge := ShaderMaterial.new()
var points := 2.0 # Millionen Bildpunkte, mehr rechnet die Grafikstufe nicht
var msaa := Viewport.MSAA_DISABLED: set = _set_msaa
var pace := Pace.new()
signal eased(step: int) # andere Sparstufe
var far := -1 # 1 = Kamera weit weg, dann reichen weniger Schatten in Ecken
var still := false # Pause: Hinter dem Menue steht alles, 30 Bilder reichen
var busy := false # die Schlacht laeuft, nur dann zaehlt die Bildrate
var _small := SubViewport.new() # verkleinertes Leuchten
var _soft := ColorRect.new()


func _ready() -> void:
	layer = -1
	process_priority = 1000 # erst nach der Spielkamera
	view.world_3d = get_viewport().find_world_3d()
	view.msaa_3d = Viewport.MSAA_DISABLED
	view.positional_shadow_atlas_size = 0
	add_child(view)
	view.add_child(_eye)
	_eye.make_current()
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	var edge := _edge
	edge.shader = load("res://scripts/pixel_edge.gdshader")
	edge.render_priority = -100 # vor Ringen, Nebel und Wasserglanz
	quad.material = edge
	var node := MeshInstance3D.new()
	node.mesh = quad
	node.position.z = -2.0
	node.extra_cull_margin = 1000.0
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.layers = 1 << 19
	_eye.add_child(node)
	var glow := ShaderMaterial.new()
	glow.shader = load("res://scripts/glow_small.gdshader")
	glow.set_shader_parameter("view", view.get_texture())
	_soft.material = glow
	_soft.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_small.disable_3d = true
	_small.add_child(_soft)
	add_child(_small)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://scripts/pixel_show.gdshader")
	mat.set_shader_parameter("view", view.get_texture())
	mat.set_shader_parameter("small", _small.get_texture())
	_show.material = mat
	_show.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_show.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_show)
	cam.cull_mask &= ~(1 << 19)
	_set_fine(fine)
	_set_on(on)


func _set_on(value: bool) -> void:
	on = value
	if not is_inside_tree():
		return
	visible = on
	RenderingServer.global_shader_parameter_set("pixel_style", 1.0 if on else 0.0)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on and not asleep else SubViewport.UPDATE_DISABLED
	_small.render_target_update_mode = view.render_target_update_mode
	get_viewport().disable_3d = on or asleep
	_set_msaa(msaa)
	pace.rest()
	_process(0.0)


func _set_fine(value: int) -> void:
	fine = clampi(value, 0, FINE.size() - 1)
	# Auch die Tupfen am Boden werden feiner
	RenderingServer.global_shader_parameter_set("pixel_dot", 0.2 / minf(FINE[fine], 3.6))


## Kantenglaettung braucht nur der glatte Stil. Im Pixel-Stil waere sie verschenkte Arbeit.
func _set_msaa(value: Viewport.MSAA) -> void:
	msaa = value
	if is_inside_tree():
		get_viewport().msaa_3d = Viewport.MSAA_DISABLED if on else msaa


func _set_taps(value: int) -> void:
	taps = value
	far = -1
	_edge.set_shader_parameter("taps", taps)


func _set_asleep(value: bool) -> void:
	if asleep != value:
		asleep = value
		_set_on(on)


func _exit_tree() -> void:
	get_viewport().disable_3d = false


## Kantenlaenge eines Pixels in echten Bildschirmpunkten
func grain() -> float:
	var s := get_window().size
	return maxf(_plain(), sqrt(s.x * s.y / (points * pace.scale * 1000000.0)))


func _plain() -> float:
	var s := get_window().size
	if Looks.now == Looks.WILDS: # grobe Bildpunkte gehoeren zum Aussehen, weit weg etwas feiner
		var ultra := Gfx.now > 2 # malt feiner, die Bildpunkte bleiben aber zu sehen
		var wide := mini(s.x, s.y) / (WILD[_step] * (1.5 if ultra else 1.0) * WILD_FINE[fine])
		if fine > 2: # feiner als vorgesehen, bis hin zu jedem Punkt des Bildschirms
			return maxf(1.0, wide)
		return maxf(2.0 if ultra and mini(s.x, s.y) > 800 else 1.0, roundf(wide))
	return maxf(1.0, mini(s.x, s.y) / (STEPS[_step].y * FINE[fine]))


func _process(delta: float) -> void:
	var full := get_window().size
	if busy and not asleep and delta > 0.0:
		var native := full.x * full.y / (_plain() * _plain() if on else 1.0)
		var had := pace.ease
		pace.feed(delta, minf(1.0, native / (points * 1000000.0)))
		if pace.ease != had:
			eased.emit(pace.ease)
	if OS.has_feature("mobile"): # Menues brauchen keine 120 Bilder, das schont den Akku
		var most := pace.cap if busy and not asleep else (30 if still else 60)
		if Engine.max_fps != most:
			Engine.max_fps = most
	var away := int(cam.dist > (84.0 if far == 1 else 90.0))
	if away != far:
		far = away
		_edge.set_shader_parameter("taps", taps if far == 0 else mini(taps, 3))
	if not on:
		get_viewport().scaling_3d_scale = minf(1.0, sqrt(points * pace.scale * 1000000.0 / maxf(1.0, full.x * full.y)))
		return
	var d: float = cam.dist
	# Etwas Spielraum, damit das Bild an der Grenze nicht hin und her springt
	while _step < STEPS.size() - 1 and d > STEPS[_step + 1].x + 2.0:
		_step += 1
	while _step > 0 and d < STEPS[_step].x - 2.0:
		_step -= 1
	var want := Vector2i((Vector2(get_window().size) / grain()).ceil())
	if view.size != want:
		view.size = want
		_small.size = Vector2i(maxi(2, want.x / 6), maxi(2, want.y / 6))
		# Sehr feine Bilder brauchen einen breiteren Rand, sonst verschwindet er
		_edge.set_shader_parameter("thick", float(maxi(1, roundi(mini(want.x, want.y) / 900.0))))
	_eye.global_transform = cam.global_transform
	_eye.fov = cam.fov
	_eye.keep_aspect = cam.keep_aspect
	_eye.near = cam.near
	_eye.far = cam.far

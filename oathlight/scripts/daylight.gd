class_name Daylight
extends Node3D
## Ruhiger Wechsel von Tag und Nacht. Die Nacht ist violett und tuerkis statt schwarz:
## Kristalle und Pilze leuchten, Gluehwuermchen ziehen umher. Auf die Regeln hat das keinen Einfluss,
## ausser in Missionen mit "night": Dort bleibt es Nacht, siehe Battle.gloom.

const DAY := 330.0 # Sekunden fuer einen ganzen Tag

var clock := 0.0
var night := 0.0
var sun: DirectionalLight3D
var env: Environment
var fixed := false # es bleibt Nacht
var snow := false
var rain := false
var storm := false # Gewitter: es bleibt duester
var flash := 0.0 # Blitzlicht, 0 bis 1
var ash := false # unter der Aschewolke bleibt es ein roter Abend
var fancy := 0.0 # Hoch und Ultra: kraeftigere Sonne, kuehlere Schatten, schwebende Pollen
var _flies := CPUParticles3D.new()
var _motes := CPUParticles3D.new()


func setup(light: DirectionalLight3D, world: Environment, cold: bool) -> void:
	sun = light
	# Die Sonne steht fest. Wandert sie, springen die Schattenkanten staendig und flackern.
	aim()
	env = world
	snow = cold
	storm = Levels.now().get("salt", false)
	fixed = Levels.now().get("night", false) or Levels.now().get("dusk", false) or Levels.now().get("ash", false) or storm
	ash = Levels.now().get("ash", false)
	rain = Levels.now().get("rain", false)
	var dot := QuadMesh.new()
	dot.size = Vector2(0.24, 0.24)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.albedo_color = Color("a8ffe0")
	dot.material = mat
	_flies.mesh = dot
	_flies.amount = 46
	_flies.lifetime = 6.0
	_flies.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_flies.emission_box_extents = Vector3(30, 1.6, 24)
	_flies.gravity = Vector3.ZERO
	_flies.spread = 180.0
	_flies.initial_velocity_min = 0.4
	_flies.initial_velocity_max = 1.2
	var fade := Curve.new()
	for p: Vector2 in [Vector2(0, 0), Vector2(0.3, 1), Vector2(0.5, 0.35), Vector2(0.7, 1), Vector2(1, 0)]:
		fade.add_point(p)
	_flies.scale_amount_curve = fade
	_flies.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flies.emitting = false
	add_child(_flies)
	var speck := QuadMesh.new()
	speck.size = Vector2(0.13, 0.13)
	var pale := mat.duplicate() as StandardMaterial3D
	pale.albedo_color = Color("fff8d8")
	speck.material = pale
	_motes.mesh = speck
	_motes.amount = 60
	_motes.lifetime = 9.0
	_motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_motes.emission_box_extents = Vector3(34, 2.6, 26)
	_motes.gravity = Vector3.ZERO
	_motes.direction = Vector3(1, 0.1, 0.4)
	_motes.spread = 35.0
	_motes.initial_velocity_min = 0.3
	_motes.initial_velocity_max = 0.9
	_motes.scale_amount_curve = fade
	_motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_motes.emitting = false
	add_child(_motes)


## Sonnenstand, je Aussehen ein anderer
func aim() -> void:
	sun.rotation_degrees = Looks.LIGHT[Looks.now].get("sun", Vector3(-50, -38, 0))


func reset() -> void:
	clock = 20.0 if ash or storm or not fixed else DAY * 0.8
	_paint()


## Im Film steht die Kamera nah, dort waeren Gluehwuermchen und Staub nur Quadrate
func follow(at: Vector3, running: bool, seen: bool) -> void:
	_flies.visible = seen
	_motes.visible = seen
	_flies.position = at + Vector3(0, 2.4, 0)
	_flies.speed_scale = 1.0 if running else 0.0
	_motes.position = _flies.position
	_motes.speed_scale = _flies.speed_scale


func step(delta: float) -> void:
	if not fixed:
		clock += delta
	_paint()


func _paint() -> void:
	var t := fposmod(clock / DAY, 1.0)
	night = smoothstep(0.60, 0.70, t) * (1.0 - smoothstep(0.92, 1.0, t))
	# Abendrot und Morgenrot liegen um die Daemmerung herum
	var glow := maxf(1.0 - absf(t - 0.61) / 0.07, 0.0) + maxf(1.0 - absf(t - 0.975) / 0.04, 0.0)
	var day := Color("fff6ea") if snow else (Color("c9d8e6") if rain else Color("fff0d2"))
	sun.light_color = day.lerp(Color("ffab70"), minf(glow, 1.0) * 0.7).lerp(Color("a9c0ff"), night)
	sun.light_energy = lerpf(0.66 if rain else 0.86, 0.5, night)
	env.ambient_light_color = (Color("bfd2f0") if snow else Color("b8c8dc")).lerp(Color("8a7fd8"), night)
	env.ambient_light_energy = lerpf(0.38, 0.52, night)
	if fancy > 0.5:
		sun.light_energy *= lerpf(1.13, 1.05, night)
		env.ambient_light_color = env.ambient_light_color.lerp(Color("8fb0f0"), 0.45 * (1.0 - night))
		env.ambient_light_energy *= 0.94
	if storm:
		sun.light_color = Color("b9c6e6").lerp(Color("ffffff"), flash)
		sun.light_energy = 0.60 + 0.42 * flash
		env.ambient_light_color = Color("8f98c4").lerp(Color("e4ecff"), flash)
		env.ambient_light_energy = 0.52 + 0.30 * flash
	if ash:
		sun.light_color = Color("ffb98c")
		sun.light_energy = 0.95
		env.ambient_light_color = Color("c08a90")
		env.ambient_light_energy = 0.62
	_motes.emitting = not ash and fancy > 1.5 and night < 0.3 and not snow and not rain
	env.background_color = Color("2b3640").lerp(Color("191636"), night) # Rand der Welt, so dunkel wie Unerkundetes
	if Looks.now != Looks.PLAIN:
		Looks.light(self)
	_flies.emitting = night > 0.45 and not snow
	RenderingServer.global_shader_parameter_set("night", night)

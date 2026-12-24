class_name Daylight
extends Node3D
## Ruhiger Wechsel von Tag und Nacht. Die Nacht ist violett und tuerkis statt schwarz:
## Kristalle und Pilze leuchten, Gluehwuermchen ziehen umher. Auf die Regeln hat das keinen Einfluss.

const DAY := 330.0 # Sekunden fuer einen ganzen Tag

var clock := 0.0
var night := 0.0
var sun: DirectionalLight3D
var env: Environment
var snow := false
var rain := false
var _flies := CPUParticles3D.new()


func setup(light: DirectionalLight3D, world: Environment, cold: bool) -> void:
	sun = light
	# Die Sonne steht fest. Wandert sie, springen die Schattenkanten staendig und flackern.
	sun.rotation_degrees = Vector3(-50, -38, 0)
	env = world
	snow = cold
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


func reset() -> void:
	clock = 20.0
	_paint()


func follow(at: Vector3, running: bool) -> void:
	_flies.position = at + Vector3(0, 2.4, 0)
	_flies.speed_scale = 1.0 if running else 0.0


func step(delta: float) -> void:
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
	env.background_color = Color("2b3640").lerp(Color("191636"), night) # Rand der Welt, so dunkel wie Unerkundetes
	_flies.emitting = night > 0.45 and not snow
	RenderingServer.global_shader_parameter_set("night", night)

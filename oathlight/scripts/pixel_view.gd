class_name PixelView
extends CanvasLayer
## Pixel-Stil: Die Welt wird klein gerendert und mit harten Pixeln gross gezeigt.
## Bedienung und Schrift bleiben scharf, weil sie ueber dem Bild liegen.

const ROWS_NEAR := 340.0 # Pixelzeilen in der Naehe
const ROWS_FAR := 500.0 # weit weg feiner, sonst erkennt man die Truppen nicht

var cam: Camera3D # Kamera des Spiels, gibt den Blick vor
var on := false: set = _set_on
var asleep := false: set = _set_asleep # ein Menue verdeckt die Welt
var view := SubViewport.new()
var _eye := Camera3D.new()
var _show := ColorRect.new()
var _is_far := false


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
	var edge := ShaderMaterial.new()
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
	var mat := ShaderMaterial.new()
	mat.shader = load("res://scripts/pixel_show.gdshader")
	mat.set_shader_parameter("view", view.get_texture())
	_show.material = mat
	_show.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_show.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_show)
	cam.cull_mask &= ~(1 << 19)
	_set_on(on)


func _set_on(value: bool) -> void:
	on = value
	if not is_inside_tree():
		return
	visible = on
	RenderingServer.global_shader_parameter_set("pixel_style", 1.0 if on else 0.0)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on and not asleep else SubViewport.UPDATE_DISABLED
	get_viewport().disable_3d = on or asleep
	_process(0.0)


func _set_asleep(value: bool) -> void:
	if asleep != value:
		asleep = value
		_set_on(on)


func _exit_tree() -> void:
	get_viewport().disable_3d = false


## Kantenlaenge eines Pixels in echten Bildschirmpunkten
func grain() -> int:
	var s := get_window().size
	return maxi(1, roundi(mini(s.x, s.y) / (ROWS_FAR if _is_far else ROWS_NEAR)))


func _process(_delta: float) -> void:
	if not on:
		return
	var d: float = cam.dist
	_is_far = d > (52.0 if _is_far else 58.0)
	var want := Vector2i((Vector2(get_window().size) / grain()).ceil())
	if view.size != want:
		view.size = want
	_eye.global_transform = cam.global_transform
	_eye.fov = cam.fov
	_eye.keep_aspect = cam.keep_aspect
	_eye.near = cam.near
	_eye.far = cam.far

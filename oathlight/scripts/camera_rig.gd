class_name CameraRig
extends Camera3D
## Kamera schraeg von oben. Ein Finger schiebt, zwei Finger zoomen.

signal tapped(screen_pos: Vector2)
signal aimed(from: Vector2, to: Vector2, done: bool) # gehalten und gezogen

const NEAR_DIST := 14.0
const FAR_DIST := 140.0
const FLAT := 41.0 # Neigung ganz nah: schraeg von vorn, man sieht die Figuren stehen
const STEEP := 56.0 # weit weg etwas steiler, damit die Uebersicht bleibt
const TAP_SLOP := 14.0
const HOLD := 0.32 # so lange halten, dann bestimmt der Finger die Blickrichtung

var terrain: Terrain
var swing := 0.0 # Schwenk um das Ziel, nur in Kamerafahrten
var lean := 0.0 # Grad flacher als im Spiel, nur in Kamerafahrten
var target := Vector3(-14, 0, 4)
var dist := 34.0

var _touch := {}
var _start := Vector2.ZERO
var _dragging := false
var _multi := false
var may_aim := func() -> bool: return false
var aiming := false
var _held := 0.0
var _glide := Vector3.ZERO


func _ready() -> void:
	near = 1.0
	far = 440.0
	get_viewport().size_changed.connect(_fit)
	_fit()
	apply()


## Das Sichtfeld gilt fuer die kurze Bildschirmseite, hochkant wie quer.
func _fit() -> void:
	var s := get_viewport().get_visible_rect().size
	fov = 38.0
	keep_aspect = Camera3D.KEEP_WIDTH if s.x < s.y else Camera3D.KEEP_HEIGHT


func apply() -> void:
	dist = clampf(dist, NEAR_DIST, FAR_DIST)
	var lim := Terrain.HALF - 6.0
	target.x = clampf(target.x, -lim, lim)
	target.z = clampf(target.z, -lim, lim)
	var pitch := deg_to_rad(lerpf(FLAT, STEEP, minf(inverse_lerp(NEAR_DIST, 100.0, dist), 1.0)))
	pitch -= deg_to_rad(lean)
	position = target + Vector3(0, sin(pitch), cos(pitch)).rotated(Vector3.UP, swing) * dist
	rotation = Vector3(-pitch, swing, 0)


func look_to(p: Vector2) -> void:
	target = Vector3(p.x, maxf(terrain.height(p.x, p.y), 0.0), p.y)
	_glide = Vector3.ZERO
	apply()


func _process(delta: float) -> void:
	if _touch.size() == 1 and not _dragging and not _multi and not aiming:
		_held += delta
		if _held > HOLD and may_aim.call():
			aiming = true
			aimed.emit(_start, _start, false)
	if _touch.is_empty() and _glide.length() > 0.2:
		target += _glide * delta
		_glide = _glide.lerp(Vector3.ZERO, 1.0 - exp(-7.0 * delta))
	if terrain:
		var h := maxf(terrain.height(target.x, target.z), 0.0)
		target.y = lerpf(target.y, h, 1.0 - exp(-4.0 * delta)) if _touch.is_empty() else target.y
	apply()


func _on_plane(p: Vector2) -> Vector3:
	var o := project_ray_origin(p)
	var d := project_ray_normal(p)
	return o + d * ((target.y - o.y) / minf(d.y, -0.05))


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed:
			_touch[e.index] = e.position
			_glide = Vector3.ZERO
			if _touch.size() == 1:
				_start = e.position
				_dragging = false
				_multi = false
				_held = 0.0
				aiming = false
			else:
				_multi = true
		elif _touch.erase(e.index):
			if aiming:
				aiming = false
				aimed.emit(_start, e.position if not e.canceled else _start, true)
				return
			if _touch.is_empty() and not _dragging and not _multi and not e.canceled:
				tapped.emit(e.position)
	elif e is InputEventScreenDrag and _touch.has(e.index):
		var old: Vector2 = _touch[e.index]
		if aiming:
			_touch[e.index] = e.position
			aimed.emit(_start, e.position, false)
			return
		if _touch.size() == 1:
			if not _dragging and e.position.distance_to(_start) < TAP_SLOP:
				return
			_dragging = true
			var shift := _on_plane(old) - _on_plane(e.position)
			target += shift
			_glide = _glide.lerp(shift / maxf(get_process_delta_time(), 0.004), 0.35).limit_length(60.0)
			_touch[e.index] = e.position
		else:
			var keys := _touch.keys().slice(0, 2)
			var a0: Vector2 = _touch[keys[0]]
			var b0: Vector2 = _touch[keys[1]]
			_touch[e.index] = e.position
			var a1: Vector2 = _touch[keys[0]]
			var b1: Vector2 = _touch[keys[1]]
			var hold := _on_plane((a0 + b0) / 2.0)
			dist *= clampf(a0.distance_to(b0) / maxf(a1.distance_to(b1), 20.0), 0.7, 1.4)
			apply()
			target += hold - _on_plane((a1 + b1) / 2.0)
		apply()
	elif e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		dist *= 0.9 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1.11
		apply()
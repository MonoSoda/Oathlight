class_name Desk
extends Node
## Tastatur am PC: Esc = Pause oder eine Ebene zurueck, WASD und Pfeile schieben die Karte, F11 = Vollbild.

var main: Node3D


func _process(delta: float) -> void:
	if main.paused or main.hud.title.visible or main.hud.choice.visible or main.intro.visible or main.prologue.visible or get_window().gui_get_focus_owner() is LineEdit:
		return
	var way := Vector2(_axis(KEY_A, KEY_LEFT, KEY_D, KEY_RIGHT), _axis(KEY_W, KEY_UP, KEY_S, KEY_DOWN))
	if way != Vector2.ZERO:
		way = way.normalized() * main.cam.dist * delta
		main.cam.target += Vector3(way.x, 0, way.y)


func _axis(a: Key, b: Key, c: Key, d: Key) -> float:
	return float(Input.is_physical_key_pressed(c) or Input.is_physical_key_pressed(d)) - float(Input.is_physical_key_pressed(a) or Input.is_physical_key_pressed(b))


func _unhandled_key_input(e: InputEvent) -> void:
	if not e.pressed or e.is_echo():
		return
	if e.physical_keycode == KEY_ESCAPE:
		var quiet: bool = not (main.intro.visible or main.prologue.visible or main.hud.saves.visible or main.hud.forge.visible or main.hud.title.visible or main.hud.choice.visible or main.hud.story.visible)
		if main.paused and quiet:
			main.paused = false
		else:
			main._back()
	elif e.physical_keycode == KEY_F11:
		var w := get_window()
		w.mode = Window.MODE_MAXIMIZED if w.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN

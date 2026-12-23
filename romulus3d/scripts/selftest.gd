extends Node
## Selbsttest am PC: Godot mit "-- --test <Ordner>" starten.

var _dir := ""


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	_dir = a[a.find("--test") + 1]
	await _wait(0.6)
	await _run()
	get_tree().quit()


func _wait(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _touch(p: Vector2, down: bool, i := 0) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = p
	e.pressed = down
	Input.parse_input_event(e)
	await get_tree().process_frame
	await get_tree().process_frame


func _drag(p: Vector2, i := 0) -> void:
	var e := InputEventScreenDrag.new()
	e.index = i
	e.position = p
	Input.parse_input_event(e)
	await get_tree().process_frame
	await get_tree().process_frame


func _tap(p: Vector2) -> void:
	await _touch(p, true)
	await _touch(p, false)


func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_dir.path_join(n + ".png"))


func _check(n: String, ok: bool, info := "") -> void:
	print("TEST ", "OK     " if ok else "FEHLER ", n, " ", info)


func _run() -> void:
	var m := get_parent()
	var cam: CameraRig = m.cam
	var t: Terrain = m.terrain
	await _battle(m)
	m.manual = false
	m.start(false)
	await _wait(0.3)
	var s: Squad = m.squads[0]
	var at := func(p: Vector2) -> Vector2: return cam.unproject_position(Vector3(p.x, t.height(p.x, p.y) + 0.5, p.y))
	await _tap(at.call(s.pos))
	_check("Antippen waehlt aus", m.chosen == [s])
	var goal := s.pos + Vector2(6, 5)
	await _tap(at.call(goal))
	_check("Bodentipp gibt Befehl", not s.path.is_empty() and s.path[-1].distance_to(goal) < 1.5, str(s.path))
	await _wait(1.2)
	await _shot("marsch")
	await _wait(3.5)
	_check("Trupp kommt an", s.pos.distance_to(goal) < 1.5 and s._settled, str(s.pos))
	var x0 := cam.target.x
	await _touch(Vector2(500, 300), true)
	await _drag(Vector2(460, 300))
	await _drag(Vector2(380, 300))
	await _touch(Vector2(380, 300), false)
	_check("Ein Finger schiebt", cam.target.x > x0 + 1.0 and s.path.is_empty())
	var d0 := cam.dist
	await _touch(Vector2(400, 300), true, 0)
	await _touch(Vector2(500, 300), true, 1)
	await _drag(Vector2(600, 300), 1)
	await _touch(Vector2(600, 300), false, 1)
	await _touch(Vector2(400, 300), false, 0)
	_check("Zwei Finger zoomen", cam.dist < d0, "%.1f -> %.1f" % [d0, cam.dist])
	var far_side := Vector2(40, Terrain.path_z(40))
	var ok := s.order(far_side)
	var wet := false
	var prev := s.pos
	for p in s.path:
		for k in 20:
			var q := prev.lerp(p, k / 20.0)
			wet = wet or t.height(q.x, q.y) < Terrain.DEEP - 0.3
		prev = p
	_check("Weg ueber die Furt", ok and s.path[-1].distance_to(far_side) < 2.0 and not wet, str(s.path.size()) + " Punkte")
	Engine.time_scale = 4.0
	await _wait(9.0)
	cam.target = Vector3(s.pos.x, 0, s.pos.y)
	cam.dist = 26.0
	await get_tree().process_frame
	await get_tree().process_frame
	await _shot("furt")
	await _wait(16.0)
	Engine.time_scale = 1.0
	_check("Trupp hat den Fluss ueberquert", s.pos.distance_to(far_side) < 2.0, str(s.pos))
	cam.target = Vector3(0, 0, 0)
	cam.dist = 75.0
	await _wait(0.4)
	await _shot("uebersicht")
	for size: Vector2i in [Vector2i(378, 930), Vector2i(930, 378), Vector2i(707, 823)]:
		get_window().size = size
		cam.target = Vector3(s.pos.x, 0, s.pos.y)
		cam.dist = 34.0
		await _wait(0.5)
		await _shot("%dx%d" % [size.x, size.y])
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	for n in 8:
		m._more()
	cam.target = Vector3.ZERO
	cam.dist = 75.0
	await _wait(3.0)
	var cpu := 0.0
	for i in 60:
		await get_tree().process_frame
		cpu += Performance.get_monitor(Performance.TIME_PROCESS) / 60.0
	print("TEST LAST   ", m.squads.size(), " Trupps, FPS ", Engine.get_frames_per_second(), ", Skriptzeit ms ", snappedf(cpu * 1000.0, 0.01), ", Zeichenaufrufe ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	await _shot("last")

func _run_battle(m: Node, plan: String) -> Array:
	m.start(true)
	var b: Battle = m.battle
	var a := m.squads[0] as Squad
	var c := m.squads[1] as Squad
	var d := m.squads[2] as Squad
	var spots := [Vector2(-14, 9), Vector2(-16, -11), Vector2(-9, 13)]
	if plan == "wald":
		for i in 3:
			var q: Squad = [a, c, d][i]
			q.hold = true
			q.order(spots[i])
	var t := 0.0
	var spotted := false
	var sprung := false
	var shot := false
	while not b.over and t < 240.0:
		m.advance(1.0 / 30.0)
		t += 1.0 / 30.0
		if plan == "wald" and not sprung:
			var mine := b.squads.filter(func(s: Squad) -> bool: return s.side == Squad.ROME)
			if t > 15.0:
				spotted = spotted or mine.any(func(s: Squad) -> bool: return s.seen)
			var close := b.squads.filter(func(s: Squad) -> bool: return s.side == Squad.GAUL and s.pos.x > -19.0)
			if t > 16.0 and not shot:
				shot = true
				await _shot("versteck")
			if not close.is_empty():
				sprung = true
				for s: Squad in mine:
					s.hold = false
					s.attack(close[0])
		elif sprung and shot and b.count(Squad.GAUL) < 75:
			shot = false
			await get_tree().process_frame
			await _shot("kampf")
	return [b.over, b.count(Squad.ROME), b.count(Squad.GAUL), snappedf(t, 0.1), b.ambushes, spotted]


func _battle(m: Node) -> void:
	m.manual = true
	var t: Terrain = m.terrain
	_check("Wald ist begehbar", t.in_forest(Vector2(-14, 9)) and t.walkable(Vector2(-14, 9)))
	for plan: String in ["wald", "wald", "wald", "warten", "warten"]:
		var r := await _run_battle(m, plan)
		_check("Kampf " + plan, r[0], "Roemer %d, Gallier %d, %s s, Hinterhalte %d, vorher entdeckt %s" % r.slice(1))
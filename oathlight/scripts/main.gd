extends Node3D
## Verbindet Gelaende, Kamera, Mission und Bedienung.

const MAX_SQUADS := 81

var terrain := Terrain.new()
var cam := CameraRig.new()
var hud := Hud.new()
var battle := Battle.new()
var mission := Mission.new()
var camp: Village # angetipptes Dorf
var sun := DirectionalLight3D.new()
var squads: Array[Squad] = [] # alle Trupps, auch die des Belastungstests
var chosen: Array[Squad] = []
var manual := false # im Selbsttest wird von Hand weitergerechnet
var _marker := MeshInstance3D.new()
var _marker_t := 0.0
var _result := ""
var _result_t := 0.0


func _ready() -> void:
	Lang.setup()
	var args := OS.get_cmdline_user_args()
	if "--level" in args:
		Levels.current = int(args[args.find("--level") + 1])
	_light()
	add_child(terrain)
	cam.terrain = terrain
	add_child(cam)
	cam.make_current()
	add_child(battle)
	battle.setup(terrain)
	add_child(mission)
	mission.setup(terrain, battle, func(kind: String, at: Vector2, facing: float) -> Squad:
		var s := _spawn(kind, at, facing)
		battle.add(s)
		return s)
	add_child(hud)
	hud.bars.cam = cam
	hud.bars.villages = mission.villages
	hud.map.cam = cam
	hud.map.villages = mission.villages
	hud.map.tex = ImageTexture.create_from_image(terrain.map_image)
	hud.map.jump.connect(func(to: Vector2) -> void: cam.look_to(to))
	_make_marker()
	cam.tapped.connect(_on_tap)
	hud.find_captain.connect(_find_captain)
	hud.recruit.connect(_recruit)
	hud.choice.language.connect(func() -> void:
		Lang.toggle()
		hud.hint.text = ""
		_open_menu())
	hud.choice.chosen.connect(_play)
	hud.missions.connect(_open_menu)
	hud.use_skill.connect(_use_skill)
	hud.next_wave.connect(mission.call_wave)
	hud.boons.picked.connect(mission.pick)
	hud.boons.finished.connect(mission.finish)
	mission.reward.connect(func(ids: Array[String]) -> void:
		if not manual:
			var done: bool = mission.wave >= mission.level["waves"]
			var head := tr("Welle %d überstanden. Wähle eine Belohnung.") % mission.wave
			if mission.wave == mission.level["waves"]:
				head = tr("Sieg nach zehn Wellen! Du kannst aufhören oder endlos weiterspielen.")
			hud.boons.open(head, ids, battle.boons, done))
	hud.reset.connect(start)
	hud.choice.shadows.connect(func(on: bool) -> void: sun.shadow_enabled = on)
	hud.all_squads.connect(func() -> void: _choose(battle.squads.filter(func(s: Squad) -> bool: return s.side == Squad.GOOD and s.kind != "wagon")))
	hud.hold_toggled.connect(_toggle_hold)
	mission.news.connect(func(text: String) -> void: hud.hint.text = text)
	mission.ended.connect(func(win: bool, text: String) -> void:
		hud.hint.text = text
		if win and mission.level["kind"] != "waves":
			Lang.mark_won(Levels.current)
		_result = text
		_result_t = 3.0)
	start()
	if "--test" not in args and Levels.ask:
		_open_menu()
	Levels.ask = false
	if "--test" in args:
		add_child(load("res://scripts/selftest.gd").new())


func _light() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("a9bfc4")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("b8c8dc")
	env.ambient_light_energy = 0.38
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun.rotation_degrees = Vector3(-48, -38, 0)
	sun.light_color = Color("fff0d2")
	sun.light_energy = 0.82
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 130.0
	add_child(sun)


func _make_marker() -> void:
	var ring := TorusMesh.new()
	ring.inner_radius = 1.0
	ring.outer_radius = 1.3
	ring.rings = 20
	ring.ring_segments = 3
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("ffd45c")
	mat.no_depth_test = true
	ring.material = mat
	_marker.mesh = ring
	_marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_marker.visible = false
	add_child(_marker)


func _spawn(kind: String, at: Vector2, facing: float) -> Squad:
	var s := Squad.new()
	add_child(s)
	s.setup(terrain, kind, at, facing)
	squads.append(s)
	return s


func _open_menu() -> void:
	hud.choice.open(_result, not mission.over)


func _play(index: int) -> void:
	hud.choice.hide()
	if index == Levels.current:
		start()
		return
	Levels.current = index
	get_tree().reload_current_scene()


func start() -> void:
	_result = ""
	_result_t = 0.0
	hud.boons.hide()
	for s in squads:
		s.queue_free()
	squads.clear()
	chosen.clear()
	battle.clear()
	camp = null
	mission.start()
	cam.look_to(terrain.start)
	cam.dist = 46.0
	hud.hint.text = tr(mission.level["hint"])
	hud.hold_button.set_pressed_no_signal(false)


## Belastungstest: Trupps, die ohne Pause umhermarschieren und nicht mitkaempfen.
func _more() -> void:
	for i in 10:
		if squads.size() >= MAX_SQUADS:
			return
		var p := Vector2(randf_range(-90, 90), randf_range(-90, 90))
		while not terrain.walkable(p):
			p = Vector2(randf_range(-90, 90), randf_range(-90, 90))
		_spawn("guard", p, randf() * TAU).roaming = true


func _find_captain() -> void:
	var c := mission.captain()
	if c == null:
		hud.hint.text = tr("Dein Hauptmann ist gefallen. Tippe eines deiner Dörfer an, um einen neuen auszuheben.")
		return
	cam.look_to(c.pos)
	_choose([c])


func _recruit(kind: String) -> void:
	if camp == null:
		return
	var s := mission.recruit(camp, kind)
	if s:
		hud.hint.text = tr("%s: ausgehoben und bereit.") % tr(s.stats["name"])


func _choose(list: Array) -> void:
	for s in chosen:
		s.selected = false
	chosen.assign(list)
	for s in chosen:
		s.selected = true
		s.wake()
	hud.hold_button.set_pressed_no_signal(not chosen.is_empty() and chosen.all(func(s: Squad) -> bool: return s.hold))


func _use_skill() -> void:
	var told := ""
	for s in chosen:
		if s.use_skill():
			told = tr(Squad.SKILLS[s.kind]["text"])
	if told != "":
		hud.hint.text = told


func _toggle_hold() -> void:
	if chosen.is_empty():
		hud.hold_button.set_pressed_no_signal(false)
		hud.hint.text = tr("Wähle zuerst einen Trupp aus.")
		return
	for s in chosen:
		s.hold = hud.hold_button.button_pressed
	hud.hint.text = tr("Der Trupp greift erst an, wenn der Feind ganz nah ist oder du es befiehlst.") if hud.hold_button.button_pressed else ""


func _on_tap(at: Vector2) -> void:
	# Trupps in Bildschirmnaehe des Fingers haben Vorrang vor dem Boden
	var best: Squad = null
	var reach := 42.0
	for s in battle.squads:
		if not s.visible or s.kind == "wagon" or (s.side == Squad.EVIL and chosen.is_empty()):
			continue
		for m in s._men:
			var d := cam.unproject_position(Vector3(m.x, terrain.height(m.x, m.y) + 0.9, m.y)).distance_to(at)
			if d < reach:
				reach = d
				best = s
	if best and best.side == Squad.EVIL:
		for s in chosen:
			s.attack(best)
		_mark(best.pos, Color("ff6a4a"))
		hud.hint.text = tr("Angriff!")
		return
	if best:
		_choose([] if chosen.size() == 1 and chosen[0] == best else [best])
		hud.hint.text = tr("%s: Tippe auf den Boden zum Marschieren oder auf Feinde zum Angreifen.") % tr(best.stats["name"]) if best.selected else ""
		return
	var p := terrain.hit(cam.project_ray_origin(at), cam.project_ray_normal(at))
	if p == Vector3.INF:
		return
	var q := Vector2(p.x, p.z)
	if not chosen.is_empty():
		_send(q)
		return
	camp = null
	for v in mission.villages:
		if q.distance_to(v.at) < 14.0:
			if v.side == Squad.GOOD:
				camp = v
				hud.hint.text = ""
			else:
				hud.hint.text = tr("%s: Schicke deinen Hauptmann auf den Dorfplatz. Vorher müssen alle Feinde dort weg sein.") % tr(v.title)


## Mehrere Trupps stellen sich am Ziel nebeneinander auf.
func _send(target: Vector2) -> void:
	var mid := Vector2.ZERO
	for s in chosen:
		mid += s.pos / chosen.size()
	# Der Hauptmann geht genau ans Ziel, damit er das Dorf einnehmen kann
	var c := mission.captain()
	if c in chosen:
		chosen.erase(c)
		chosen.insert(chosen.size() / 2, c)
	var across := (target - mid).normalized().orthogonal()
	var any := false
	for i in chosen.size():
		var spot := target + across * (i - (chosen.size() - 1) / 2.0) * 9.0
		if chosen[i] == c:
			spot = target
		any = chosen[i].order(spot if terrain.walkable(spot) else target) or any
	if not any:
		return
	_mark(target, Color("ffd45c"))
	if terrain.in_forest(target):
		hud.hint.text = tr("Im Wald ist der Trupp langsamer, aber versteckt. Rot heißt: Der Feind sieht ihn nicht.")
	elif terrain.height(target.x, target.y) > 4.5:
		hud.hint.text = tr("Von der Anhöhe schießen Elfenschützen weiter, und alle treffen härter.")
	elif chosen.size() == 1 and chosen[0].home.distance_to(target) > 2.0:
		hud.hint.text = tr("Dort kommt der Trupp nicht hin. Er geht so nah wie möglich heran.")
	else:
		hud.hint.text = ""


func _mark(p: Vector2, color: Color) -> void:
	_marker.position = Vector3(p.x, terrain.height(p.x, p.y) + 0.2, p.y)
	(_marker.mesh.surface_get_material(0) as StandardMaterial3D).albedo_color = color
	_marker_t = 0.8


func advance(delta: float) -> void:
	battle.step(delta)
	mission.step(delta)
	for s in squads:
		if not s.dead:
			s.step(delta)
	if squads.any(func(s: Squad) -> bool: return s.dead):
		for s in squads:
			if s.dead:
				chosen.erase(s)
				s.queue_free()
		squads = squads.filter(func(s: Squad) -> bool: return not s.dead)


func _process(delta: float) -> void:
	if not manual and not hud.choice.visible and not hud.boons.visible:
		advance(delta)
		# Nach dem Ende kurz das Schlachtfeld zeigen, dann die Auswahl
		if _result_t > 0.0:
			_result_t -= delta
			if _result_t <= 0.0:
				_open_menu()
	var men := 0
	for s in squads:
		men += s.men if s.side == Squad.GOOD and s.kind != "wagon" else 0
	hud.tick(delta, mission.squads_of(Squad.GOOD), men)
	hud.bars.squads = battle.squads
	hud.map.squads = battle.squads
	hud.goal.text = tr(mission.level["title"]) + "\n" + tr(mission.level["goal"])
	if mission.status() != "":
		hud.goal.text += "\n" + mission.status()
	# Steht der ausgewaehlte Hauptmann in einem eigenen Dorf, geht dessen Leiste von selbst auf
	if chosen.any(func(s: Squad) -> bool: return s.kind == "captain"):
		camp = null
		for v in mission.villages:
			if mission.has_captain(v):
				camp = v
	if camp and camp.side != Squad.GOOD:
		camp = null
	hud.show_camp(camp, mission)
	hud.show_skill(chosen)
	hud.horn.visible = mission.phase == "build"
	hud.map.alarms = mission.gates if mission.phase == "build" else ([] as Array[Dictionary])
	_marker_t -= delta
	_marker.visible = _marker_t > 0.0
	_marker.scale = Vector3.ONE * (0.6 + maxf(_marker_t, 0.0))
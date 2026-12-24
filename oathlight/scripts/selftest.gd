extends Node
## Selbsttest am PC: Godot mit "-- --test <Ordner>" starten.

var _dir := ""


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	_dir = a[a.find("--test") + 1]
	await _wait(0.6)
	if "--switch" in a and Levels.current == 0:
		# Laedt die Szene neu, danach laeuft dieser Test in Mission 3 weiter
		get_parent()._open_menu()
		get_parent()._play(2)
		return
	if "--switch" in a:
		await _wait(1.0)
		_check("Missionswechsel", get_parent().mission.wagons.size() == 3 and not get_parent().hud.choice.visible)
	else:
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
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_dir.path_join(n + ".png"))


func _check(n: String, ok: bool, info := "") -> void:
	print("TEST ", "OK     " if ok else "FEHLER ", n, " ", info)


func _run() -> void:
	var m := get_parent()
	TranslationServer.set_locale("de")
	m.start()
	if "--bot" in OS.get_cmdline_user_args():
		await _bot(m)
	elif "--flacker" in OS.get_cmdline_user_args():
		await _flicker(m)
	elif "--weather" in OS.get_cmdline_user_args():
		await _weather(m)
	elif "--neu" in OS.get_cmdline_user_args():
		await _news(m)
	elif "--waves" in OS.get_cmdline_user_args():
		await _wave_ui(m)
	else:
		# Zum Zeitsparen einzeln aufrufbar
		if "--dark" in OS.get_cmdline_user_args():
			m.manual = true
			await _dark(m)
			return
		if "--touch" not in OS.get_cmdline_user_args():
			await _rules(m)
		if "--rules" not in OS.get_cmdline_user_args():
			await _touching(m)


func _look(m: Node, p: Vector2, dist: float, name: String) -> void:
	m.cam.look_to(p)
	m.cam.dist = dist
	await get_tree().process_frame
	await get_tree().process_frame
	await _shot(name)


func _sim(m: Node, secs: float) -> void:
	for i in int(secs * 20.0):
		m.advance(0.05)


## Wege, Verstecke, Anhoehen und Doerfer, ohne Bedienung.
func _rules(m: Node) -> void:
	m.manual = true
	var t: Terrain = m.terrain
	var ms: Mission = m.mission
	for v in ms.villages:
		var way := t.find_path(m.terrain.start, v.at)
		_check("Weg nach " + v.title, not way.is_empty() and way[-1].distance_to(v.at) < 2.0, "%d Punkte" % way.size())
	for plateau: Array in m.terrain.level["plateaus"]:
		var top := Vector2(plateau[0].x, plateau[0].y)
		var way := t.find_path(m.terrain.start, top)
		_check("Rampe begehbar", way[-1].distance_to(top) < 2.0)
		var side: Vector2 = (plateau[1][0] as Vector2).rotated(PI * 0.8)
		var cliff := false
		for k in 24:
			cliff = cliff or not t.walkable(top + side * (plateau[0].z - 6.0 + k * 0.5))
		_check("Steilhang gesperrt", cliff)
	var s: Squad = m.squads[1]
	_check("Wald ist begehbar", t.in_forest(Vector2(-34, 54)) and t.walkable(Vector2(-34, 54)))
	s.pos = Vector2(-34, 54)
	s.home = s.pos
	for i in s.men:
		s._men[i] = s._slot(i)
	_sim(m, 2.0)
	_check("Trupp im Wald versteckt", s.hidden and s._body.material_overlay == Squad._covers["hidden"])
	await _look(m, s.pos, 34.0, "versteckt")
	s.combat_t = 3.0
	_sim(m, 0.4)
	_check("Im Kampf nicht versteckt", not s.hidden)
	await _look(m, s.pos, 34.0, "entdeckt")
	m.start()
	var c := ms.captain()
	var v := ms.villages[0]
	c.order(v.at)
	_sim(m, 25.0)
	_check("Hauptmann nimmt Dorf ein", v.side == Squad.GOOD)
	var before := v.folk
	var had := ms.squads_of(Squad.GOOD)
	_check("Ausheben kostet je Soldat einen Bewohner", ms.recruit(v, "guard") and is_equal_approx(v.folk, before - 24.0) and ms.squads_of(Squad.GOOD) == had)
	_sim(m, 9.0)
	_check("Ausbildung dauert", ms.squads_of(Squad.GOOD) == had and v.queue.size() == 1)
	_sim(m, 3.0)
	_check("Trupp ist ausgebildet", ms.squads_of(Squad.GOOD) == had + 1 and v.queue.is_empty())
	v.folk = 70.0
	_check("Jedes Dorf stellt alle Truppen", ms.recruit(v, "dwarf") and ms.recruit(v, "rider") and ms.recruit(v, "hare"))
	_check("Hoechstens drei in Ausbildung", not ms.recruit(v, "hare") and v.queue.size() == 3)
	v.folk = 10.0
	v.queue.clear()
	_check("Zu wenige Bewohner", not ms.recruit(v, "archer"))
	v.folk = 60.0
	await _cliffs(m)
	c.order(m.terrain.start)
	_sim(m, 6.0)
	_check("Ohne Hauptmann kein Ausheben", not ms.recruit(v, "archer"))
	c.hurt(9999.0)
	_sim(m, 0.2)
	_check("Neuer Hauptmann moeglich", ms.captain() == null and ms.recruit(v, "captain") and not ms.recruit(v, "captain"))
	await _look(m, v.at, 50.0, "dorf")
	await _look(m, Vector2(62, 52), 60.0, "hordenlager")
	await _look(m, Vector2(74, -60), 75.0, "wallburg")
	await _look(m, Vector2(12, 24), 95.0, "furt")
	m.start()
	_sim(m, 300.0)
	_check("Ohne Zutun kein Absturz", true, "Eigene %d, vorbei %s" % [ms.squads_of(Squad.GOOD), ms.over])


## Kein Weg den Steilhang hinauf, und niemand steht im Fels.
func _cliffs(m: Node) -> void:
	var t: Terrain = m.terrain
	for pl: Array in t.level["plateaus"]:
		var c := Vector2(pl[0].x, pl[0].y)
		var seen := {t.cell_of(c): true}
		var open: Array[Vector2i] = [t.cell_of(c)]
		var leak := Vector2.INF
		while not open.is_empty() and leak == Vector2.INF:
			var a: Vector2i = open.pop_back()
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var b := a + d
				if seen.has(b) or not t.grid.is_in_boundsv(b) or t.grid.is_point_solid(b):
					continue
				var p := t.cell_pos(b)
				if (pl[1] as Array).any(func(dir: Vector2) -> bool: return (p - c).dot(dir) > pl[0].z - 3.0 and absf((p - c).cross(dir)) < 8.5):
					continue
				seen[b] = true
				open.append(b)
				if p.distance_to(c) > pl[0].z + 5.0:
					leak = p
		_check("Steilhang ist dicht", leak == Vector2.INF, "%s %s" % [c, leak])
	# Ein Trupp marschiert dicht um den Huegel herum
	var hill: Vector4 = t.level["plateaus"][-1][0]
	var mid := Vector2(hill.x, hill.y)
	var s: Squad = m.squads.filter(func(q: Squad) -> bool: return q.side == Squad.GOOD and q.kind == "guard")[0]
	var worst := 0
	var ring := PackedVector2Array()
	for i in 24:
		var p := mid + Vector2.from_angle(i * TAU / 24.0) * (hill.z + 5.5)
		if t.walkable(p):
			ring.append(p)
	s.pos = ring[0]
	s.home = ring[0]
	for i in s.men:
		s._men[i] = s.pos
	for p in ring:
		s.path = t.find_path(s.pos, p)
		for k in 160:
			s.step(0.05)
			var off := 0
			for q in s._men:
				off += int(t.is_cliff(q))
			worst = maxi(worst, off)
			if s.path.is_empty():
				break
		if p == ring[ring.size() / 2]:
			await _look(m, mid, 42.0, "hang")
	_check("Niemand laeuft im Hang", worst <= 4, "hoechstens %d von %d" % [worst, s.men])


## Dunkelheit, Sichtweiten, Anfangsleuchten der Doerfer und die Nacht.
func _dark(m: Node) -> void:
	var sight: Sight = m.sight
	var ms: Mission = m.mission
	m.start()
	var last: Village = ms.fort()
	_check("Doerfer leuchten zu Beginn", last.visible and last._ring.visible and sight.at(last.at) > 0.5)
	await _look(m, last.at, 80.0, "leuchtring")
	for s in m.squads.duplicate():
		if s.side == Squad.EVIL:
			s.hurt(99999.0)
	_sim(m, Sight.INTRO + 1.0)
	_check("Danach wird es dunkel", not last.visible and sight.at(last.at) < 0.05)
	_check("Um eigene Trupps ist es hell", sight.at(m.squads[1].pos) > 0.9)
	await _look(m, m.terrain.start + Vector2(14, -14), 90.0, "dunkel")
	var hare: Squad = ms.spawn.call("hare", m.squads[1].pos, 0.0)
	_check("Spaeher sehen weiter", m.battle.view(hare) > m.battle.view(m.squads[1]) + 10.0)
	m.daylight.clock = Daylight.DAY * 0.8
	_sim(m, 0.3)
	_check("Es wird Nacht", m.daylight.night > 0.95)
	await _look(m, m.terrain.start + Vector2(14, -14), 60.0, "nacht")
	await _look(m, m.terrain.start + Vector2(20, -20), 95.0, "nacht_fern")
	m.daylight.clock = Daylight.DAY * 0.61
	_sim(m, 0.1)
	await _look(m, m.terrain.start + Vector2(14, -14), 60.0, "abend")
	m.start()
	ms.villages[0].side = Squad.GOOD
	ms.captain().pos = ms.villages[0].at


func _touching(m: Node) -> void:
	m.start()
	m.manual = false
	var cam: CameraRig = m.cam
	var t: Terrain = m.terrain
	await _wait(0.4)
	var at := func(p: Vector2) -> Vector2: return cam.unproject_position(Vector3(p.x, t.height(p.x, p.y) + 0.5, p.y))
	var s: Squad = m.squads[1]
	await _tap(at.call(s.pos))
	_check("Antippen waehlt aus", m.chosen == [s])
	var goal := s.pos + Vector2(6, -5)
	await _tap(at.call(goal))
	_check("Bodentipp gibt Befehl", not s.path.is_empty() and s.path[-1].distance_to(goal) < 1.5)
	var p0 := s.pos
	var pause: Button = m.hud.pause_button
	await _tap(pause.global_position + pause.size / 2.0)
	p0 = s.pos
	var t0: float = m.mission.clock
	await _wait(0.6)
	_check("Pause haelt alles an", m.paused and s.pos == p0 and m.mission.clock == t0)
	goal = s.pos + Vector2(5, 5)
	await _tap(at.call(goal))
	_check("Befehl in der Pause", s.path[-1].distance_to(goal) < 1.5 and s.pos == p0)
	await _wait(0.2)
	await _shot("pause")
	await _tap(pause.global_position + pause.size / 2.0)
	_check("Weiter nach der Pause", not m.paused)
	await _wait(5.0)
	_check("Trupp kommt an", s.pos.distance_to(goal) < 1.5, str(s.pos))
	# Halten und ziehen legt die Blickrichtung fest
	m._choose([s])
	var spot := s.pos + Vector2(7, 0)
	cam.look_to(s.pos)
	await _wait(0.2)
	var from: Vector2 = at.call(spot)
	await _touch(from, true)
	await _wait(0.5)
	_check("Halten startet das Ausrichten", cam.aiming)
	await _drag(from + Vector2(40, 0))
	await _drag(from + Vector2(110, 0))
	_check("Pfeil zeigt die Richtung", m._arrow.visible)
	await _shot("drehen")
	await _touch(from + Vector2(110, 0), false)
	await _wait(4.5)
	_check("Trupp steht am Ziel und schaut nach rechts", s.pos.distance_to(spot) < 2.0 and absf(angle_difference(s.yaw, PI / 2.0)) < 0.15 and not m._arrow.visible, "%.2f" % s.yaw)
	cam.look_to(s.pos)
	await _wait(0.2)
	from = at.call(s.pos)
	await _touch(from, true)
	await _wait(0.5)
	await _drag(from + Vector2(0, 60))
	await _drag(from + Vector2(0, 120))
	await _touch(from + Vector2(0, 120), false)
	var stood := s.pos
	await _wait(1.6)
	_check("Drehen auf der Stelle", s.pos.distance_to(stood) < 0.5 and absf(angle_difference(s.yaw, 0.0)) < 0.15, "%.2f" % s.yaw)
	# Mehrfachauswahl und Gruppen
	m.start()
	await _wait(0.3)
	var own: Array = m.squads.filter(func(q: Squad) -> bool: return q.side == Squad.GOOD)
	var press := func(b: Control) -> Vector2: return b.global_position + b.size / 2.0
	await _tap(press.call(m.hud.multi_button))
	await _tap(at.call(own[0].pos))
	await _tap(at.call(own[1].pos))
	_check("Mehrere Trupps auswaehlen", m.multi and m.chosen.size() == 2 and own[0] in m.chosen and own[1] in m.chosen, str(m.chosen.size()))
	await _tap(at.call(own[2].pos))
	await _tap(at.call(own[1].pos))
	_check("Einen wieder herausnehmen", m.chosen.size() == 2 and own[1] not in m.chosen)
	await _wait(0.1)
	_check("Faehigkeiten der Auswahl", m.hud.skills["captain"].is_visible_in_tree() and m.hud.skills["archer"].is_visible_in_tree() and not m.hud.skills["guard"].visible)
	await _tap(press.call(m.hud.groups[0]))
	_check("Gruppe gemerkt", m.groups[0].size() == 2 and not m.multi)
	await _shot("auswahl")
	await _tap(press.call(m.hud.skill_button))
	await _wait(0.1)
	_check("Faehigkeiten eingeklappt", not m.hud.skills["captain"].visible)
	await _tap(press.call(m.hud.skill_button))
	m._choose([own[1]])
	await _tap(press.call(m.hud.groups[0]))
	_check("Gruppe abgerufen", m.chosen.size() == 2 and own[1] not in m.chosen)
	m._choose([own[1]])
	await _touch(press.call(m.hud.groups[0]), true)
	await _wait(1.0)
	await _touch(press.call(m.hud.groups[0]), false)
	_check("Lange druecken belegt neu", m.groups[0] == [own[1]])
	own[1].hurt(9999.0)
	await _wait(0.4)
	_check("Gefallene verlassen die Gruppe", m.groups[0].is_empty())
	m.start()
	await _wait(0.2)
	m._choose([m.squads[1]])
	var x0 := cam.target.x
	await _touch(Vector2(500, 300), true)
	await _drag(Vector2(460, 300))
	await _drag(Vector2(380, 300))
	await _touch(Vector2(380, 300), false)
	_check("Ein Finger schiebt", cam.target.x > x0 + 1.0)
	var d0 := cam.dist
	await _touch(Vector2(400, 300), true, 0)
	await _touch(Vector2(500, 300), true, 1)
	await _drag(Vector2(600, 300), 1)
	await _touch(Vector2(600, 300), false, 1)
	await _touch(Vector2(400, 300), false, 0)
	_check("Zwei Finger zoomen", cam.dist < d0)
	var had: Array = m.chosen.duplicate()
	await _tap(m.hud.map.global_position + m.hud.map.size * Vector2(0.8, 0.25))
	_check("Karte verschiebt Kamera", cam.target.x > 60.0 and cam.target.z < -50.0 and m.chosen == had, str(cam.target))
	m.start()
	var c: Squad = m.mission.captain()
	c.pos = m.mission.villages[0].at
	c.home = c.pos
	m.mission.villages[0].side = Squad.GOOD
	m._find_captain()
	await _wait(0.5)
	var n: int = m.squads.size()
	var b: Button = m.hud.camp_buttons["archer"]
	_check("Dorfleiste offen", b.is_visible_in_tree() and not b.disabled)
	await _tap(b.global_position + b.size / 2.0)
	_check("Knopf startet Ausbildung", m.squads.size() == n and m.mission.villages[0].queue.size() == 1)
	await _shot("ausbildung")
	for size: Vector2i in [Vector2i(930, 378), Vector2i(823, 707)]:
		get_window().size = size
		await _wait(0.5)
		await _shot("%dx%d" % [size.x, size.y])
		var fold: Button = m.hud.menu_button
		var mid := fold.global_position + fold.size / 2.0
		await _tap(mid)
		await _wait(0.2)
		_check("Alles im Bild", m.hud._box.size.y <= m.get_viewport().get_visible_rect().size.y + 0.5 and fold.get_global_rect().end.y <= m.get_viewport().get_visible_rect().size.y, "%s %s" % [m.hud._box.size, fold.get_global_rect().end])
		_check("Menue eingeklappt", not m.hud.hold_button.is_visible_in_tree() and fold.get_global_rect().has_point(mid))
		await _shot("%dx%d_zu" % [size.x, size.y])
		await _tap(mid)
		_check("Menue wieder offen", m.hud.hold_button.is_visible_in_tree())
		m.hud.title.language.emit()
		await _wait(0.6)
		_check("Englisch", m.hud.goal.text.begins_with("The Valley"))
		await _shot("%dx%d_en" % [size.x, size.y])
		m.hud.title.language.emit()
		await _wait(0.2)
		m._open_menu()
		await _wait(0.2)
		await _shot("%dx%d_menue" % [size.x, size.y])
		await _tap(m.hud.choice.spot(0))
		await _wait(0.1)
		var play: Plank = m.hud.choice.play
		_check("Karte passt ins Bild", play.get_global_rect().end.y <= m.get_viewport().get_visible_rect().size.y and m.hud.choice.home_button.get_global_rect().end.y <= m.get_viewport().get_visible_rect().size.y)
		await _tap(play.global_position + play.size / 2.0)
		_check("Mission startet aus der Auswahl", not m.hud.choice.visible and m.mission.clock < 1.0)
		c = m.mission.captain()
		m._find_captain()
		_check("Wieder Deutsch", m.hud.goal.text.begins_with("Das Tal"))


## Ein einfacher Spieler, der Dorf fuer Dorf vorrueckt und so die Balance prueft.
func _bot(m: Node) -> void:
	m.manual = true
	var ms: Mission = m.mission
	var b: Battle = m.battle
	m.start()
	var needs := [0, 4, 7, 9]
	var args := OS.get_cmdline_user_args()
	var answer := "vertrieben" if "--vertrieben" in args else "verschont"
	if "--neutral" not in args:
		Story._now["pikk"] = answer
	else:
		Story._now["pikk"] = ""
	m.start()
	var t0 := Time.get_ticks_msec()
	var worst := 0
	var shot := false
	var lost := 0
	var kind: String = ms.level["kind"]
	await _look(m, Vector2.ZERO, 95.0, "karte%d" % Levels.current)
	if kind == "waves":
		await _castle_bot(m)
		return
	while not ms.over and ms.clock < 1500.0 and ms.wave < 16:
		if ms.phase == "parley":
			ms.decide(answer)
		if ms.phase == "boon":
			ms.pick(ms.offered.pick_random())
		for i in 40:
			var u := Time.get_ticks_usec()
			m.advance(0.05)
			worst = maxi(worst, Time.get_ticks_usec() - u)
		var c := ms.captain()
		var own := ms.villages.filter(func(v: Village) -> bool: return v.side == Squad.GOOD)
		for v: Village in own:
			if c == null:
				lost += int(ms.recruit(v, "captain"))
			elif ms.has_captain(v):
				for w: Squad in b.squads:
					if w.kind == "wolf" and w.fighting:
						w.use_skill()
				ms.recruit(v, ["archer", "guard", "dwarf", "archer", "healer", "wolf", "engineer"][(ms.squads_of(Squad.GOOD) + ms.in_training()) % 7])
		if c == null:
			continue
		if kind != "capture" and (kind != "parley" or ms.phase == "defend"):
			_guard(m, c)
			if not shot and ms.clock > 60.0 and b.squads.any(func(s: Squad) -> bool: return s.fighting):
				shot = true
				await _look(m, b.squads.filter(func(s: Squad) -> bool: return s.fighting)[0].pos, 48.0, "kampf%d" % Levels.current)
			continue
		var open := ms.villages.filter(func(v: Village) -> bool: return v.side != Squad.GOOD)
		if open.is_empty():
			continue
		var next: Village = open[0]
		var army := b.squads.filter(func(s: Squad) -> bool: return s.side == Squad.GOOD and s != c)
		var ready: bool = army.size() >= needs[ms.villages.find(next)] or own.is_empty()
		var target: Vector2 = next.at if ready else own[-1].at
		for v: Village in own:
			if b.nearby(v.at, 40.0, Squad.EVIL) > 0:
				target = v.at
				ready = false
		for i in army.size():
			var s: Squad = army[i]
			var spot := target + Vector2.from_angle(i * 2.4) * (3.0 + i)
			if s.foe == null and s.combat_t <= 0.0 and s.home.distance_to(target) > 14.0 and m.terrain.walkable(spot):
				s.order(spot)
		var safe := b.nearby(next.at, 26.0, Squad.EVIL) == 0
		var go: Vector2 = target if not ready or safe else (target if not ready else (own[-1].at if not own.is_empty() else m.terrain.start))
		if c.home.distance_to(go) > 1.0:
			c.order(go)
		if not shot and army.any(func(s: Squad) -> bool: return s.fighting) and army.size() > 5:
			shot = true
			await _look(m, army.filter(func(s: Squad) -> bool: return s.fighting)[0].pos, 40.0, "kampf0")
	_check("Mission %d mit einfachem Spieler" % (Levels.current + 1), ms.won, "%.0f s, Wagen %d, Eigene %d, Feinde %d, Hauptmann verloren %d" % [ms.clock, ms.wagons.size(), ms.squads_of(Squad.GOOD), ms.squads_of(Squad.EVIL), lost])
	if m.squads.size() > 0:
		await _look(m, ms.wagons[0].pos if not ms.wagons.is_empty() and is_instance_valid(ms.wagons[0]) else ms.fort().at, 60.0, "ende%d" % Levels.current)
	if kind == "waves":
		print("  WELLEN ", ms.wave, " ", b.boons)
	for v in ms.villages:
		print("  ", v.title, " ", v.side, " ", int(v.folk))
	print("  Rechenzeit %d ms, laengster Schritt %.1f ms" % [Time.get_ticks_msec() - t0, worst / 1000.0])


## Spielstand der Burg: Tore, Bauten, Fallen und Geraet stehen nach dem Laden wie vorher.
func _stored(m: Node) -> void:
	var ms: Mission = m.mission
	var b: Battle = m.battle
	var castle: Castle = m.terrain.castle
	m.start()
	ms.fort().folk = 70.0
	ms.raise(castle.works.sites[1], "catapult")
	ms.raise(castle.works.sites[2], "moat")
	castle.works.sites[2].left = 0.0
	castle.works._dress(castle.works.sites[2])
	castle.gates[1].hit(500.0)
	castle.gates[2].hit(9999.0)
	var crew: Squad = b.squads.filter(func(s: Squad) -> bool: return s.kind == "engineer")[0]
	b.crafts._muster(crew, {"what": "catapult"})
	b.crafts._lay(crew, {"what": "pit", "at": Vector2(-5, 111)})
	b.crafts._lay(crew, {"what": "barricade", "at": Vector2(0, 96)})
	b.crafts.start(crew, "spikes", Vector2(0, 78))
	ms.wave = 4
	ms._prepare(3.0)
	ms.call_wave()
	_sim(m, 20.0)
	SaveGame.write("test", m)
	var was: Dictionary = SaveGame.read("test")["body"]
	_sim(m, 20.0)
	castle.works.clear(castle.works.sites[1])
	m._load("test")
	_check("Gleicher Stand nach dem Laden", _differ(was, SaveGame._collect(m), "") == 0)
	_check("Burg geladen", castle.gates[2].broken and castle.works.sites[2].field != null and b.crafts.traps.size() >= 2 and b.squads.any(func(s: Squad) -> bool: return s.kind == "catapult"))
	m.paused = false
	_sim(m, 30.0)
	_check("Laeuft nach dem Laden weiter", ms.over or ms.clock > was["mission"]["clock"] + 25.0)
	DirAccess.remove_absolute(SaveGame._file("test"))


func _differ(a: Variant, b: Variant, at: String) -> int:
	var n := 0
	if a is Dictionary and b is Dictionary and a.size() == b.size():
		for key: Variant in a:
			n += _differ(a[key], b.get(key), at + "." + str(key))
	elif a is Array and b is Array and a.size() == b.size():
		for i in a.size():
			n += _differ(a[i], b[i], at + "[%d]" % i)
	elif typeof(a) != typeof(b) or (a != b and not (a is float and (is_nan(a) and is_nan(b) or absf(a - b) < 0.001))):
		print("   ANDERS ", at, " ", str(a).left(90), " | ", str(b).left(90))
		n = 1
	return n


## Eidschmiede: Funken, Kauf, Speichern in einer eigenen Datei und jede Wirkung.
func _forge(m: Node) -> void:
	var ms: Mission = m.mission
	var b: Battle = m.battle
	m.start()
	var plain: Array = b.squads.filter(func(s: Squad) -> bool: return s.kind == "guard").map(func(s: Squad) -> Array: return [s.hp, s.stats["atk"], ms.fort().folk])[0]
	Forge.file = _dir.path_join("schmiede.cfg")
	DirAccess.remove_absolute(Forge.file)
	var other := ConfigFile.new()
	other.set_value("spiel", "sprache", "de")
	other.save(Forge.file)
	Forge.forget()
	_check("Schmiede beginnt leer", Forge.sparks() == 0 and not Forge.buy("troops"))
	Forge.earn(1, 7)
	Forge.earn(2, 7)
	_check("Zwei Wellen reichen fuer den ersten Kauf", Forge.sparks() == 8 and Forge.buy("troops") and Forge.sparks() == 3)
	Forge.forget()
	other.load(Forge.file)
	_check("Kauf ist gespeichert", Forge.level("troops") == 1 and Forge.sparks() == 3 and other.get_value("spiel", "sprache", "") == "de")
	# Laden setzt nichts zurueck und schreibt keine Welle doppelt gut
	ms.run = 7
	SaveGame.write("test", m)
	Forge.earn(3, 7)
	Forge.buy("folk")
	m._load("test")
	_check("Laden laesst die Schmiede in Ruhe", ms.run == 7 and Forge.level("folk") == 1 and Forge.earn(3, ms.run) == 0 and Forge.sparks() == 2, str(Forge.sparks()))
	DirAccess.remove_absolute(SaveGame._file("test"))
	m.paused = false
	for i in 12:
		Forge.earn(9, i)
	for size: Vector2i in [Vector2i(930, 378), Vector2i(823, 707)]:
		get_window().size = size
		await _wait(0.4)
		m.hud.title.open()
		m.hud.title.wave_button.pressed.emit()
		m.hud.forge.medals["light" if size.x > 900 else "armor"].pressed.emit()
		await _wait(0.2)
		var all: Rect2 = m.get_viewport().get_visible_rect()
		_check("Eidschmiede passt %d" % size.x, m.hud.forge.visible and [m.hud.forge.go, m.hud.forge.head, m.hud.forge.medals["light"], m.hud.forge.medals["troops"]].all(func(c: Control) -> bool: return all.encloses(c.get_global_rect())), str(m.hud.forge.go.get_global_rect()))
		await _shot("schmiede_%d" % size.x)
	var had := Forge.sparks()
	await _tap(m.hud.forge.buy.global_position + m.hud.forge.buy.size / 2.0)
	_check("Kaufen im Menue", Forge.level("armor") == 1 and Forge.sparks() == had - 8, str(Forge.sparks()))
	for i in 40:
		Forge.earn(9, 100 + i)
	for id: String in Forge.LIST:
		while Forge.price(id) > 0:
			Forge.buy(id)
	await _tap(m.hud.forge.go.global_position + m.hud.forge.go.size / 2.0)
	_check("Runde beginnt", not m.hud.forge.visible and not m.hud.title.visible)
	await _wait(0.1)
	_check("Vorzeichen: Wahl vor Welle 1", ms.phase == "boon" and ms.offered.size() == 3)
	m.hud.boons.hide()
	ms.pick("fire" if "fire" in ms.offered else ms.offered[0])
	ms.timer = 1e9
	_check("Danach Vorbereitung", ms.phase == "build" and ms.wave == 0 and ms.gates.size() == 1)
	_check("Gefolge dabei", b.squads.size() + int(ms.fort().leader != null) >= 7, str(b.squads.size()))
	var guard: Squad = b.squads.filter(func(s: Squad) -> bool: return s.kind == "guard")[0]
	_check("Ruestung und Klingen", is_equal_approx(guard.hp, plain[0] * 1.3) and is_equal_approx(guard.stats["atk"], plain[1] * 1.3))
	_check("Mehr Bewohner, staerkere Tore", ms.fort().folk > plain[2] + 40.0 and is_equal_approx(m.terrain.castle.gates[0].full, Gate.FULL * 1.75))
	_check("Grossarmbrust steht", m.terrain.castle.works.sites.any(func(s: Works.Site) -> bool: return s.kind == "ballista" and s.ready()))
	var seen := {}
	for i in 60:
		for id in Boons.offer({}, false):
			seen[id] = true
	_check("Neue Gaben im Topf", seen.has("crew") and seen.has("militia"))
	ms.phase = "fight"
	ms.lit = true
	var foe: Squad = ms.spawn.call("orc", Vector2(0, 74), PI)
	var full := foe.hp
	m._process(0.0)
	_check("Knopf fuer Eidlicht", m.hud.light.visible and not m.hud.light.disabled)
	m.hud.light.pressed.emit()
	for i in 10:
		m.advance(0.05)
	await _look(m, Vector2(0, 66), 60.0, "eidlicht")
	_check("Eidlicht verletzt und blendet, einmal je Welle", foe.hp < full - 80.0 and foe.shaken_t > 3.0 and not ms.shine(), "%.0f von %.0f" % [foe.hp, full])
	foe.hurt(99999.0)
	Forge.file = ""
	Forge.forget()
	m.start()
	guard = b.squads.filter(func(s: Squad) -> bool: return s.kind == "guard")[0]
	_check("Ohne Schmiede wie zuvor", is_equal_approx(guard.hp, plain[0]) and ms.phase == "build")


## Feste Bauplaetze: bezahlen, bauen, jede Wirkung, Zerstoerung und Abriss.
func _works(m: Node) -> void:
	var ms: Mission = m.mission
	var b: Battle = m.battle
	var w: Works = m.terrain.castle.works
	m.start()
	ms.timer = 1e9
	for s: Works.Site in w.sites:
		var ring := 0
		for i in 8:
			ring += int(m.terrain.walkable(s.at + Vector2.from_angle(i * TAU / 8.0) * 5.5))
		_check("Bauplatz erreichbar", ring >= 6 and not m.terrain.walkable(s.at) and m.terrain.height(s.at.x, s.at.y) < Castle.GROUND + 0.5, "%s %d" % [s.at, ring])
	var v := ms.fort()
	v.folk = 10.0
	_check("Ohne Bewohner kein Bau", not ms.raise(w.sites[0], "catapult"))
	v.folk = 80.0
	m.cam.look_to(w.sites[1].at)
	await get_tree().process_frame
	await get_tree().process_frame
	await _tap(m.cam.unproject_position(Vector3(w.sites[1].at.x, Castle.GROUND, w.sites[1].at.y)))
	m._process(0.0)
	_check("Tippen oeffnet den Bauplatz", m.builder.site == w.sites[1] and m.builder.menu.visible)
	await _look(m, w.sites[1].at + Vector2(-4, 0), 34.0, "bauplatz")
	m.builder.menu.medals["catapult"].pressed.emit()
	m._process(0.0)
	m.builder.menu.go.pressed.emit()
	_check("Bau kostet 18 Bewohner", absf(v.folk - 62.0) < 0.5 and w.sites[1].kind == "catapult", "%.1f" % v.folk)
	_sim(m, 45.0)
	_check("Pioniere kommen und bauen", w.sites[1].ready(), "%.1f s fehlen" % w.sites[1].left)
	for q: Array in [[0, "ballista"], [2, "moat"], [3, "tent"], [4, "catapult"], [5, "ballista"]]:
		v.folk = 80.0
		_check("Baut " + q[1], ms.raise(w.sites[q[0]], q[1]))
		w.sites[q[0]].left = 0.01
	_check("Nur ein Graben je Tor", w.refusal(w.sites[3], "moat", 80.0) != "")
	var crew: Squad = b.squads.filter(func(s: Squad) -> bool: return s.kind == "engineer")[0]
	for s: Works.Site in w.sites:
		crew.pos = s.at.move_toward(Vector2.ZERO, 5.5)
		crew.home = crew.pos
		_sim(m, 0.1)
	_check("Alles steht", w.sites.all(func(s: Works.Site) -> bool: return s.ready()))
	await _look(m, Vector2(0, 46), 44.0, "bauten_sued")
	await _look(m, Vector2(-54, -8), 44.0, "bauten_west")
	var guard: Squad = b.squads.filter(func(s: Squad) -> bool: return s.kind == "guard")[0]
	guard.pos = w.sites[3].at + Vector2(9, 0)
	guard.home = guard.pos
	guard.hurt(60.0)
	var low := guard.hp
	_sim(m, 6.0)
	_check("Lazarett heilt", guard.hp > low + 5.0, "%.0f auf %.0f" % [low, guard.hp])
	for s: Squad in b.squads:
		s.pos = Vector2(28, -30)
		s.home = s.pos
	var orc: Squad = ms.spawn.call("orc", Vector2(-79, -8), PI / 2.0)
	low = orc.hp
	_sim(m, 1.0)
	_check("Pfahlgraben bremst und verletzt", orc.hp < low - 1.0 and b.crafts.drag(orc) < 1.0)
	orc.hurt(99999.0)
	for q: Array in [["hordram", Vector2(4, 92)], ["ogre", Vector2(0, 82)]]:
		var foe: Squad = ms.spawn.call(q[0], q[1], PI)
		low = foe.hp
		m.terrain.castle.gates[0].hp = 9999.0
		for i in 240:
			foe.seen = true
			m.advance(0.05)
			if i == 38 and q[0] == "ogre":
				await _look(m, Vector2(0, 66), 60.0, "geschuetze")
		_check("Geschuetze treffen " + q[0], foe.dead or foe.hp < low - 90.0, "%.0f von %.0f" % [foe.hp, low])
		foe.hurt(99999.0)
	b.crafts.smash(w.sites[0].at, Squad.EVIL)
	_check("Felsen beschaedigen Bauten", w.sites[0].life < 0.8)
	var thug: Squad = ms.spawn.call("goblin", w.sites[4].at + Vector2(-5, 0), 0.0)
	thug.path.clear()
	thug.home = thug.pos
	_sim(m, 18.0)
	_check("Ungestoerte Feinde reissen Bauten ab", w.sites[4].kind == "", "%.2f" % w.sites[4].life)
	thug.hurt(99999.0)
	v.folk = 20.0
	m.builder.visit(w.sites[1])
	m._process(0.0)
	await _look(m, w.sites[1].at, 34.0, "bauplatz_fertig")
	m.builder.menu.raze.pressed.emit()
	_check("Abriss gibt die Haelfte zurueck", w.sites[1].kind == "" and absf(v.folk - 29.0) < 0.5, "%.1f" % v.folk)
	m.builder.close()


## Freies Bauen beider Seiten: Leute abziehen, neue Trupps, Abbruch, Fallen und die Wahl der Horde.
func _sappers(m: Node) -> void:
	var ms: Mission = m.mission
	var b: Battle = m.battle
	var c: Crafts = b.crafts
	m.start()
	ms.timer = 1e9
	var crew: Squad = b.squads.filter(func(s: Squad) -> bool: return s.kind == "engineer")[0]
	var had := ms.squads_of(Squad.GOOD)
	var men := crew.men
	_check("Katapult beginnen", c.start(crew, "catapult"), c.refusal(crew, "catapult"))
	_sim(m, 8.0)
	await _look(m, crew.pos, 24.0, "pioniere_bauen")
	_sim(m, 9.0)
	var engines := b.squads.filter(func(s: Squad) -> bool: return s.kind == "catapult")
	_check("Katapult kostet 6 Leute", crew.men == men - 6 and engines.size() == 1, "%d von %d" % [crew.men, men])
	_check("Geraet zaehlt nicht zur Obergrenze", ms.squads_of(Squad.GOOD) == had)
	if engines.is_empty():
		return
	var cat: Squad = engines[0]
	cat.order(Vector2(-4, 34))
	_sim(m, 14.0)
	_check("Katapult ist ein eigener Trupp", cat.pos.distance_to(Vector2(-4, 34)) < 2.0, str(cat.pos))
	_check("Rammbock beginnen", c.start(crew, "ram"))
	_sim(m, 14.0)
	crew.order(Vector2(20, 20))
	_check("Rest bleibt Pioniertrupp", crew.men == men - 11 and not crew.dead, str(crew.men))
	_check("Falle kostet Leute", c.start(crew, "spikes", Vector2(0, 78)) and c.traps.is_empty(), c.refusal(crew, "spikes", Vector2(0, 78)))
	_sim(m, 45.0)
	_check("Stachelfeld liegt draussen", c.traps.size() == 1 and crew.men == men - 12, str(crew.pos))
	_check("Zu wenige Leute", c.refusal(crew, "catapult") != "")
	crew.order(Vector2(20, 30))
	_sim(m, 20.0)
	crew.hurt(9999.0)
	_sim(m, 0.2)
	_check("Aufgeteilter Trupp belegt einen Platz", ms.squads_of(Squad.GOOD) == had, "%d statt %d" % [ms.squads_of(Squad.GOOD), had])
	await _look(m, Vector2(-8, 38), 34.0, "geraet")
	# Bauauswahl
	var idle: Squad = ms.spawn.call("engineer", Vector2(26, 34), 0.0)
	m._choose([idle])
	m.hud.skills["engineer"].pressed.emit()
	for size: Vector2i in [Vector2i(930, 378), Vector2i(823, 707)]:
		get_window().size = size
		await _wait(0.4)
		m._process(0.0)
		await get_tree().process_frame
		var panel: BuildMenu = m.builder.menu
		_check("Bauauswahl passt %d" % size.x, panel.visible and m.get_viewport().get_visible_rect().grow(1.0).encloses(panel.get_global_rect()) and not panel.get_global_rect().intersects(m.hud.menu.get_global_rect()), str(panel.get_global_rect()))
		await _look(m, idle.pos, 30.0, "bauauswahl_%d" % size.x)
	m.builder.menu.medals["barricade"].pressed.emit()
	m._process(0.0)
	m.builder.menu.go.pressed.emit()
	var place := Vector2(14, 26)
	m.cam.look_to(place)
	await get_tree().process_frame
	await get_tree().process_frame
	await _tap(m.cam.unproject_position(Vector3(place.x, m.terrain.height(place.x, place.y), place.y)))
	_check("Falle per Tippen", idle.craft.get("what", "") == "barricade", str(idle.craft))
	idle.hurt(9999.0)
	# Fallen wirken nur auf Feinde
	var field: Trap = c.traps[0]
	var guard: Squad = b.squads.filter(func(s: Squad) -> bool: return s.kind == "guard")[0]
	guard.pos = field.at
	guard.home = guard.pos
	var full := guard.hp
	_sim(m, 2.0)
	_check("Stacheln schonen eigene Trupps", guard.hp >= full - 0.1 and c.drag(guard) == 1.0)
	guard.pos = Vector2(0, 30)
	guard.home = guard.pos
	cat.pos = Vector2(-30, 0)
	cat.home = cat.pos
	var orc: Squad = ms.spawn.call("orc", field.at, 0.0)
	full = orc.hp
	_sim(m, 2.0)
	_check("Stacheln verletzen und bremsen Feinde", orc.hp < full - 5.0 and c.drag(orc) < 1.0, "%.0f von %.0f" % [orc.hp, full])
	orc.hurt(99999.0)
	for what: Array in [["barricade", Vector2(0, 96)], ["pit", Vector2(-5, 111)]]:
		c._lay(guard, {"what": what[0], "at": what[1]})
	_check("Barrikade und Grube stehen", c.traps.size() == 3)
	await _look(m, Vector2(0, 92), 46.0, "fallen")
	await _look(m, Vector2(1, 104), 26.0, "fallen_nah")
	var goblin: Squad = ms.spawn.call("goblin", Vector2(-7, 126), PI)
	goblin.go(Vector2(0, 70))
	full = goblin.hp
	_sim(m, 9.0)
	_check("Grube schnappt zu", goblin.hp < full - 60.0 and c.traps.any(func(t: Trap) -> bool: return t.sprung), "%.0f" % goblin.hp)
	_sim(m, 9.0)
	_check("Barrikade haelt auf", goblin.pos.y > 98.0 and c.traps.any(func(t: Trap) -> bool: return t.kind == "barricade" and t.life < 1.0), str(goblin.pos))
	goblin.hurt(99999.0)
	for i in 12:
		if c._room(Vector2(-110 + i * 14, 130)):
			c._lay(guard, {"what": "spikes", "at": Vector2(-110 + i * 14, 130)})
	var many := c.traps.size()
	var crew2: Squad = ms.spawn.call("engineer", Vector2(0, 30), 0.0)
	_check("Obergrenze fuer Fallen", many < Trap.MOST or c.refusal(crew2, "pit") != "", str(many))
	c.start(crew2, "ram")
	var raider: Squad = ms.spawn.call("goblin", crew2.pos + Vector2(3, 0), 0.0)
	_sim(m, 1.5)
	_check("Angriff bricht den Bau ab", crew2.craft.is_empty() and crew2.men >= 10)
	raider.hurt(99999.0)
	# Die Horde waehlt nach Lage
	var g: Gate = m.terrain.castle.gates[1]
	_check("Horde: geschlossenes Tor, Rammbock", Crafts.choose(c.survey(g)) == "ram", str(c.survey(g)))
	for spot: Vector2 in [Vector2(-54, -26), Vector2(-54, 12), Vector2(-54, 14)]:
		var bow: Squad = ms.spawn.call("archer", spot, 0.0)
		bow.pos = m.terrain.castle.dais(g, spot)
		bow.home = bow.pos
	_check("Horde: Schuetzen oben, Katapult", Crafts.choose(c.survey(g)) == "catapult", str(c.survey(g)))
	g.hit(99999.0)
	_check("Horde: Tor offen, nichts bauen", Crafts.choose(c.survey(g)) == "")
	# Von der Ankunft bis zum Einschlag
	m.start()
	ms.timer = 1e9
	g = m.terrain.castle.gates[0]
	for s: Squad in b.squads:
		s.pos = Vector2(-30, -30)
		s.home = s.pos
	var pack: Squad = ms.spawn.call("sapper", Vector2(0, 140), PI)
	pack.wave = true
	pack.pace = 1.0
	var took := 0.0
	while took < 90.0 and pack.craft.is_empty():
		_sim(m, 1.0)
		took += 1.0
	_check("Schanzer bauen ausser Reichweite", not pack.craft.is_empty() and pack.pos.distance_to(g.at) > 36.0, "%.0f s, %.0f weit" % [took, pack.pos.distance_to(g.at)])
	await _look(m, pack.pos, 30.0, "schanzer")
	_sim(m, 15.0)
	var rams := b.squads.filter(func(s: Squad) -> bool: return s.kind == "hordram")
	_check("Daraus wird ein Rammbock", rams.size() == 1 and pack.men == 13, str(pack.men))
	if rams.is_empty():
		return
	var ram: Squad = rams[0]
	_sim(m, 24.0)
	_check("Rammbock trifft das Tor", g.hp < g.full - 40.0 and g.depth(ram.pos) < 6.5, "%.0f, %.1f weit" % [g.hp, g.depth(ram.pos)])
	await _look(m, Vector2(0, 60), 34.0, "rammbock")
	var rider: Squad = ms.spawn.call("rider", Vector2(0, 40), 0.0)
	pack.hurt(99999.0)
	m._choose([rider])
	rider.attack(ram)
	for i in 90:
		m.advance(0.05)
		if i == 55:
			await _look(m, Vector2(0, 58), 34.0, "ausfall")
	_sim(m, 9.0)
	_check("Reiter zerlegen den Rammbock schnell", ram.dead, "%.0f" % ram.hp)
	m._choose([])


## Tore: halten Feinde auf, gehen fuer Ausfaelle auf und wieder zu, zerbrechen und werden repariert.
func _gates(m: Node) -> void:
	var ms: Mission = m.mission
	var b: Battle = m.battle
	m.start()
	ms.timer = 1e9
	var g: Gate = m.terrain.castle.gates[0]
	for s: Squad in b.squads:
		s.pos = Vector2(30, -35)
		s.home = s.pos
	var foe: Squad = ms.spawn.call("goblin", Vector2(0, 90), PI)
	foe.wave = true
	_sim(m, 25.0)
	_check("Tor haelt Feinde auf", g.shut() and g.depth(foe.pos) > 4.5 and g.depth(foe.pos) < 9.5 and foe.fighting, "%.1f" % g.depth(foe.pos))
	_check("Horde beschaedigt das Tor", g.hp < g.full - 5.0 and g.hp > g.full * 0.8, "%.0f" % g.hp)
	await _look(m, Vector2(0, 58), 38.0, "tor_zu")
	var guard: Squad = b.squads.filter(func(s: Squad) -> bool: return s.kind == "guard")[0]
	guard.pos = Vector2(0, 48)
	guard.home = guard.pos
	_sim(m, 6.0)
	_check("Hofwache laeuft nicht hinaus", g.open == 0.0 and guard.pos.distance_to(Vector2(0, 48)) < 3.0, str(guard.pos))
	guard.attack(foe)
	var most := 0.0
	for i in 160:
		m.advance(0.05)
		most = maxf(most, g.open)
		if i == 45:
			await _look(m, Vector2(0, 58), 38.0, "tor_auf")
	_check("Angriffsbefehl oeffnet das Tor", most > 0.9)
	foe.hurt(99999.0)
	guard.order(Vector2(0, 85))
	_sim(m, 14.0)
	_check("Ausfall kommt hinaus, Tor geht zu", guard.pos.distance_to(Vector2(0, 85)) < 2.0 and g.open == 0.0, str(guard.pos))
	guard.order(Vector2(0, 35))
	_sim(m, 16.0)
	_check("Und wieder herein, Tor geht zu", guard.pos.distance_to(Vector2(0, 35)) < 2.0 and g.open == 0.0, str(guard.pos))
	# Alle zwoelf Trupps durch jedes Tor hinaus und zurueck
	for kind: String in ["guard", "archer", "rider", "dwarf", "wolf", "healer", "cat", "hare"]:
		ms.spawn.call(kind, ms._free_spot(ms.fort()), 0.0)
	var own: Array = b.squads.filter(func(s: Squad) -> bool: return s.side == Squad.GOOD)
	for door: Gate in m.terrain.castle.gates:
		for way: float in [30.0, -24.0]:
			m._choose(own)
			m._send(door.at + door.out * way)
			_sim(m, 55.0)
			var late := own.filter(func(s: Squad) -> bool: return not s.path.is_empty() or (door.depth(s.pos) > 0.0) != (way > 0.0))
			_check("Keiner haengt am %s" % door.title, late.is_empty() and door.open == 0.0, str(late.map(func(s: Squad) -> String: return s.kind + str(s.pos.round()))))
	m._choose([])
	g.hit(99999.0)
	_check("Tor zerbricht", g.broken and not g.shut())
	await _look(m, Vector2(0, 58), 38.0, "tor_kaputt")
	m._tap_gate(g)
	_sim(m, 40.0)
	_check("Pioniere richten es wieder auf", not g.broken and g.hp > g.full * 0.3, "%.0f" % g.hp)


## Einfacher Burgherr: bildet reihum aus und verteilt seine Trupps auf die angegriffenen Tore.
func _castle_bot(m: Node) -> void:
	var ms: Mission = m.mission
	var b: Battle = m.battle
	var v := ms.fort()
	var gates: Array = ms.level["gates"]
	var shots := {}
	var stuck := 0
	var idle := {}
	var t0 := Time.get_ticks_msec()
	var long := 0.0
	while not ms.over and ms.clock < 3000.0 and ms.wave < 14:
		if ms.phase == "fight" and ms.clock - ms._begun > 260.0 and ms.clock - long > 60.0:
			long = ms.clock
			for s: Squad in b.squads:
				if s.side == Squad.EVIL:
					print("  zaeh: %s bei %s, Weg %d, Ziel %s, Bau %s, Wuerfe %d, Kampf %.1f, gesehen %s" % [s.kind, s.pos.round(), s.path.size(), s.foe.kind if s.foe else "", s.craft, s.shots, s.combat_t, s.seen])
		if ms.phase == "boon":
			print("  Welle %d nach %.0f s, eigene %d" % [ms.wave, ms.clock, ms.squads_of(Squad.GOOD)])
			ms.pick(ms.offered.pick_random())
		_sim(m, 2.0)
		var hands := b.squads.filter(func(s: Squad) -> bool: return s.kind == "engineer" and not s.dead)
		ms.recruit(v, "engineer" if hands.size() < 2 and ms.squads_of(Squad.GOOD) > 6 and v.queue.is_empty() else ["archer", "guard", "dwarf", "archer", "healer", "rider"][(ms.squads_of(Squad.GOOD) + ms.in_training()) % 6])
		_crews(m, hands)
		if b.squads.filter(func(s: Squad) -> bool: return s.side == Squad.EVIL and s.fighting and m.terrain.castle.near(s.pos).at.distance_to(s.pos) < 20.0).size() > 3:
			ms.shine()
		# Den kuemmerlichen Rest vor dem Tor holt sich die ganze Wache
		if ms.phase == "fight" and ms.squads_of(Squad.EVIL) <= 2 and ms.clock - ms._begun > 60.0:
			var rest := b.squads.filter(func(s: Squad) -> bool: return s.side == Squad.EVIL and not s.dead and s.seen)
			for s: Squad in b.squads:
				if not rest.is_empty() and s.side == Squad.GOOD and s.kind in ["guard", "dwarf", "rider"] and s.foe == null:
					s.attack(rest[0])
		# Zwei schnelle Trupps gegen Belagerungsgeraet und bauende Schanzer
		var prey := b.squads.filter(func(s: Squad) -> bool: return s.side == Squad.EVIL and not s.dead and s.seen and (s.stats.has("machine") or not s.craft.is_empty()))
		if not prey.is_empty():
			var out: Squad = prey[0]
			for s: Squad in b.squads.filter(func(s: Squad) -> bool: return s.kind in ["rider", "guard"] and s.hp > 40.0 and (s.foe == null or not s.foe.stats.has("machine"))).slice(0, 2):
				if b.nearby(out.pos, 14.0, Squad.EVIL) <= 3:
					s.attack(out)
		var i := 0
		for s: Squad in b.squads:
			if s.side == Squad.EVIL:
				if s.path.is_empty() and not s.fighting and s.foe == null and s.craft.is_empty() and s.kind != "hurler" and s.combat_t <= 0.0 and s.pos.distance_to(v.at) > 30.0:
					idle[s] = idle.get(s, 0) + 1
					stuck = maxi(stuck, idle[s])
					if idle[s] == 8:
						print("  steht: ", s.kind, s.pos, s.home, s.standing())
				else:
					idle.erase(s)
				continue
			if s.leads() or s.kind == "engineer":
				continue
			if s.kind == "wolf" and s.fighting:
				s.use_skill()
			var n := gates.find(ms.gates[i % ms.gates.size()])
			var g: Array = Castle.GATES[n]
			var side: Vector2 = g[1].orthogonal()
			var spot: Vector2 = g[0] - g[1] * (17.0 + 6.0 * (i / 6)) + side * (float(i / 3 % 3) - 1.0) * 8.0
			if s.kind == "archer":
				spot = [Vector2(-25, 53), Vector2(-57.6, 15), Vector2(57.6, -9)][n] + g[1].orthogonal() * (4.0 if i % 2 else -4.0)
			i += 1
			if s.foe == null and s.combat_t <= 0.0 and s.home.distance_to(spot) > 9.0:
				s.order(spot)
		if ms.wave in [0, 4, 7] and ms.wave not in shots:
			var busy := b.squads.filter(func(s: Squad) -> bool: return s.fighting and s.side == Squad.EVIL)
			if not busy.is_empty():
				shots[ms.wave] = true
				await _look(m, busy[0].pos, 60.0, "burgkampf%d" % (ms.wave + 1))
	_check("Burg mit einfachem Spieler", ms.wave >= 5, "Wellen %d, %.0f s, eigene %d, Feinde %d, Schaden %.2f, Stillstand %d" % [ms.wave, ms.clock, ms.squads_of(Squad.GOOD), ms.squads_of(Squad.EVIL), v.damage, stuck])
	print("  WELLEN ", ms.wave, " ", b.boons, " Hauptmann lebt: ", ms.captain() != null, ", Rechenzeit ", Time.get_ticks_msec() - t0, " ms")


## Pioniere des Testspielers: erst Tore reparieren, dann bauen.
func _crews(m: Node, hands: Array) -> void:
	var worst: Gate = null
	for g: Gate in m.terrain.castle.gates:
		if g.hp < g.full * 0.85 and (worst == null or g.hp < worst.hp):
			worst = g
	for s: Squad in hands:
		if s.combat_t > 0.0 or not s.craft.is_empty() or s.work != "":
			continue
		if worst:
			if s.home.distance_to(worst.bench()) > 6.0:
				s.order(m._free_place(worst.bench(), worst.bench(), [] as Array[Vector2]))
			continue
		var works: Works = m.terrain.castle.works
		var rough: Array = works.sites.filter(func(w: Works.Site) -> bool: return w.kind != "" and (w.left > 0.0 or w.life < 0.7))
		if not rough.is_empty():
			var at: Vector2 = rough[0].at.move_toward(Vector2.ZERO, 5.5)
			if s.home.distance_to(at) > 2.5:
				s.order(m._free_place(at, at, [] as Array[Vector2]))
			continue
		var ms: Mission = m.mission
		var free: Array = works.sites.filter(func(w: Works.Site) -> bool: return w.kind == "" and ms.gates.any(func(g: Dictionary) -> bool: return g["name"] == ["Süden", "Westen", "Osten"][m.terrain.castle.gates.find(w.gate)]))
		if not free.is_empty() and ms.squads_of(Squad.GOOD) >= 9 and ms.fort().folk > 34.0:
			ms.raise(free[0], "catapult" if works.sites.find(free[0]) % 2 else "ballista")


## Haelt den Trupp am Lager oder am vordersten Wagen zusammen.
func _guard(m: Node, c: Squad) -> void:
	var ms: Mission = m.mission
	var to: Vector2 = ms.fort().at
	var chief := to
	if not ms.wagons.is_empty() and is_instance_valid(ms.wagons[0]):
		var w := ms.wagons[0]
		var road: Array = ms.level["roads"][0]
		to = w.pos + (road[mini(w.get_meta("next"), road.size() - 1)] - w.pos).limit_length(14.0)
		chief = w.pos
		for v in ms.villages:
			if v.side == Village.NONE and v.at.distance_to(w.pos) < 45.0 and m.battle.nearby(v.at, 20.0, Squad.EVIL) == 0:
				chief = v.at
	if c.home.distance_to(chief) > 4.0:
		c.order(chief)
	var i := 0
	for s: Squad in m.battle.squads:
		if s.side != Squad.GOOD or s == c or s.kind == "wagon":
			continue
		i += 1
		var spot := to + Vector2.from_angle(i * 2.4) * (3.0 + i)
		if s.foe == null and s.combat_t <= 0.0 and s.home.distance_to(to) > 16.0 and m.terrain.walkable(spot):
			s.order(spot)


## Alle neuen Voelker nebeneinander, darunter zum Vergleich die alten Trupps.
func _peoples(m: Node) -> void:
	var ms: Mission = m.mission
	var mix := {}
	for i in 8:
		mix[Mission.horde_kind(i, 6)] = true
	_check("Spaete Welle ist gemischt", mix.size() == 5 and Mission.horde_kind(2, 9) == "darkelf" and Mission.horde_kind(1, 0) == "goblin", str(mix.keys()))
	for kind: String in Squad.KINDS:
		_check("Text fuer " + kind, Lang.EN.has(Squad.KINDS[kind]["name"]))
	var spot := Vector2(-30, -28)
	var rows := [["hare", "wolf", "cat", "archer"], ["orc", "undead", "imp", "goblin"]]
	for r in 2:
		for i in 4:
			ms.spawn.call(rows[r][i], spot + Vector2(i * 11.5 - 17.25, r * 9.0), 0.0)
	await _skills(m)
	m.hud.hide()
	# Ohne Baeume, damit nichts die Figuren verdeckt
	var woods: Array[Node] = m.terrain.get_children().filter(func(n: Node) -> bool: return n is MultiMeshInstance3D)
	for n in woods:
		n.hide()
	await _look(m, spot + Vector2(0, 5), 44.0, "voelker")
	await _look(m, spot + Vector2(0, 5), 62.0, "voelker_fern")
	for i in 4:
		await _look(m, spot + Vector2(i * 11.5 - 17.25, 0), 14.0, "volk_" + rows[0][i])
	m.hud.show()
	for n in woods:
		n.show()


## Faehigkeiten des Tiervolks: Wirkung, Abklingzeit und Knopf.
func _skills(m: Node) -> void:
	var ms: Mission = m.mission
	var b: Battle = m.battle
	var wolf: Squad = b.squads.filter(func(s: Squad) -> bool: return s.kind == "wolf")[-1]
	var cat: Squad = b.squads.filter(func(s: Squad) -> bool: return s.kind == "cat")[-1]
	var hare: Squad = b.squads.filter(func(s: Squad) -> bool: return s.kind == "hare")[-1]
	for s in b.squads:
		if s.side == Squad.EVIL:
			s.pos = Vector2(110, 110) # aus dem Weg
	m._choose([wolf])
	m.hud.show_skills(m.chosen)
	await _wait(0.2)
	_check("Knopf zeigt Raserei", m.hud.skills["wolf"].is_visible_in_tree() and not m.hud.skills["cat"].visible)
	await _tap(m.hud.skills["wolf"].global_position + m.hud.skills["wolf"].size / 2.0)
	_check("Wolfsvolk verwandelt sich", wolf.raging() and wolf._mm.mesh == Squad._meshes["wolf_beast"] and not wolf.order(Vector2.ZERO))
	_check("Raserei schlaegt haerter zu", is_equal_approx(b._spirit(wolf), 1.6), str(b._spirit(wolf)))
	await _look(m, wolf.pos, 16.0, "raserei")
	_check("Abklingzeit sperrt den Knopf", not wolf.use_skill() and m.hud.skills["wolf"].disabled)
	wolf.tick_skill(10.0)
	_check("Danach erschoepft und wieder normal", not wolf.raging() and wolf._mm.mesh == Squad._meshes["wolf"] and b._spirit(wolf) < 0.8)
	cat.combat_t = 0.0
	cat.use_skill()
	b._look()
	_check("Schattenpfote versteckt ohne Wald", cat.hidden)
	cat.combat_t = 2.0
	b._look()
	_check("Angriff verraet das Katzenvolk", not cat.hidden)
	await _scouts(m, hare)
	var guard: Squad = ms.spawn.call("guard", wolf.pos + Vector2(12, 0), 0.0)
	var dwarf: Squad = ms.spawn.call("dwarf", wolf.pos + Vector2(12, 8), 0.0)
	var loss := func(s: Squad, arrow: bool) -> float:
		var had := s.hp
		b._wound(s, 10.0, arrow)
		return had - s.hp
	var plain: float = loss.call(guard, false)
	guard.shaken_t = 5.0
	b.use_skill(guard)
	_check("Schildwall schuetzt im Nahkampf", is_equal_approx(loss.call(guard, false), plain * 0.65) and is_equal_approx(loss.call(guard, true), plain * 0.3) and guard.shaken_t <= 0.0)
	b.use_skill(dwarf)
	dwarf.order(dwarf.pos + Vector2(0, 6))
	var at := dwarf.pos
	b._think(dwarf, 0.05)
	dwarf.step(0.05)
	_check("Ambossstand halbiert und steht", is_equal_approx(loss.call(dwarf, true), 5.0) and dwarf.pos == at)
	var rider: Squad = ms.spawn.call("rider", Vector2(-20, 90), 0.0)
	var victim: Squad = ms.spawn.call("goblin", rider.pos + Vector2(0, 3), PI)
	b._look()
	b.use_skill(rider)
	b._think(rider, 0.05)
	_check("Sturmangriff trifft doppelt", rider.charge_t > 2.0 and victim.shaken_t > 1.0 and b._factor(rider, victim) >= 2.0)
	victim.yaw = 0.0
	guard.pos = victim.pos + Vector2(0, -3)
	_check("Kein Bonus von hinten", is_equal_approx(b._factor(guard, victim), 1.0), str(b._factor(guard, victim)))
	victim.hurt(99999.0)
	rider.pos = Vector2(-60, -30)
	rider.home = rider.pos
	for i in rider.men:
		rider._men[i] = rider.pos
	rider.path = PackedVector2Array([rider.pos + Vector2(6, 6)])
	_sim(m, 1.5)
	await _look(m, rider.pos, 20.0, "reiter")
	_check("Reiter bleiben beim Trupp", rider.men == 14 and Array(rider._men).all(func(p: Vector2) -> bool: return p.distance_to(rider.pos) < 9.0))
	var chief := ms.captain()
	guard.pos = chief.pos + Vector2(6, 0)
	guard.shaken_t = 5.0
	b.use_skill(chief)
	b._think(guard, 0.0)
	_check("Banner macht Mut und schneller", guard.shaken_t <= 0.0 and is_equal_approx(guard.drag, 1.2), str(guard.drag))
	var bow: Squad = ms.spawn.call("archer", Vector2(-20, 100), 0.0)
	b.use_skill(bow)
	_check("Schnelle Sehne", bow.volley_t <= 0.0 and bow.skill_t > 3.0)
	bow.tick_skill(3.3)
	_check("Danach Schusspause", bow.volley_t > 4.0)
	m._choose([])


## Schnee in Mission 2, Nebelbaenke in Mission 3.
func _weather(m: Node) -> void:
	m.manual = true
	var t: Terrain = m.terrain
	var b: Battle = m.battle
	var w: Weather = m.weather
	for s in b.squads:
		s.pos = Vector2(-110, 110) if s.side == Squad.EVIL else Vector2(110, 110)
		s.home = s.pos
	if t.snow:
		var spots := [Vector2.INF, Vector2.INF] # freie Strecke im Schnee und auf dem Weg
		for z in range(-90, 90, 2):
			for x in range(-90, 90, 2):
				var p := Vector2(x, z)
				var line := range(0, 13, 2).map(func(i: int) -> Vector2: return p + Vector2(i, 0))
				if line.all(func(q: Vector2) -> bool: return t.walkable(q) and not t.in_forest(q) and not t.on_road(q) and absf(t.height(q.x, q.y) - t.height(p.x, p.y)) < 0.8):
					spots[0] = p
		var s: Squad = m._spawn("guard", spots[0], PI / 2.0)
		s.path = PackedVector2Array([spots[0] + Vector2(12, 0)])
		_sim(m, 2.0)
		var slow := s.pos.distance_to(spots[0])
		_check("Schnee bremst", absf(slow - 4.2 * 0.85 * 2.0) < 0.5, "%.1f m" % slow)
		_check("Spuren im Schnee", w.prints > 0, str(w.prints))
		_check("Weg ist frei von Schnee", t.on_road(Vector2(0, -30)) and not t.on_road(spots[0]))
		var foe: Squad = m._spawn("goblin", spots[0] + Vector2(0, 5), PI / 2.0)
		foe.path = PackedVector2Array([spots[0] + Vector2(12, 5)])
		_sim(m, 2.5)
		await _look(m, spots[0] + Vector2(6, 2), 30.0, "schnee_spuren")
		await _look(m, Vector2(0, 10), 80.0, "schnee_wacht")
		await _look(m, Vector2(62, 76), 60.0, "schnee_dorf")
		await _look(m, Vector2(-60, -20), 95.0, "schnee_fern")
		m.start()
		_check("Neustart loescht Spuren", w.prints == 0)
		return
	var ford := Vector2(35, 14)
	_check("Nebel nur stellenweise", t.in_fog(ford) and not t.in_fog(t.start) and t.level["fog"].size() == 4)
	var part := 0
	for z in 64:
		for x in 64:
			part += 1 if t.in_fog(Vector2(x, z) * 4.0 - Vector2(126, 126)) else 0
	_check("Kleiner Teil der Karte", part < 64 * 64 * 0.06, "%.1f Prozent" % (part / 40.96))
	var own: Squad = m.mission.spawn.call("archer", ford + Vector2(-20, 0), 0.0)
	var foe: Squad = m.mission.spawn.call("goblin", ford, 0.0)
	b._look()
	_check("Im Nebel erst spaet zu sehen", not foe.seen and not own.seen)
	own.pos = ford + Vector2(-12, 0)
	b._look()
	_check("Aus der Naehe zu sehen", foe.seen and own.seen)
	foe.pos = Vector2(62, 14)
	own.pos = Vector2(62, 38)
	foe.hidden = false
	b._look()
	_check("Ohne Nebel volle Sicht", t.in_forest(foe.pos) or foe.seen)
	await _look(m, ford, 55.0, "nebel_furt")
	await _look(m, Vector2(28, -30), 95.0, "nebel_fern")
	own.pos = ford + Vector2(-6, 0)
	own.home = own.pos
	_sim(m, 0.2)
	await _look(m, own.pos, 28.0, "nebel_nah")


## Fuchs und Kauz: Witterung, Flucht, Beschuss, Ausdauer und Bedienung.
func _scouts(m: Node, hare: Squad) -> void:
	var b: Battle = m.battle
	var t: Terrain = m.terrain
	var wood := Vector2.INF # Waldstueck mit offenem Boden fuer die Hasen in der Naehe
	var from := Vector2.INF
	for z in range(-80, 80, 4):
		for x in range(-80, 80, 4):
			var p := Vector2(x, z)
			var q := p + Vector2(-34, 0)
			if wood == Vector2.INF and t.in_forest(p) and t.walkable(p) and t.walkable(q) and not t.in_forest(q) and t.find_path(q, p).size() in [1, 2, 3]:
				wood = p
				from = q
	var old := hare.pos
	hare.pos = from
	hare.home = from
	for s in b.squads:
		if s != hare and s.side == Squad.GOOD:
			s.pos += Vector2(0, 0)
	var foe: Squad = b.squads.filter(func(s: Squad) -> bool: return s.kind == "goblin")[-1]
	foe.pos = wood
	foe.home = wood
	foe.path.clear()
	foe.hold = true
	m._choose([hare])
	m.cam.look_to(hare.pos)
	m.cam.dist = 40.0
	await _wait(0.3)
	var fox_button: Medal = m.hud.scouts["fox"]
	_check("Hasenvolk zeigt Fuchs und Kauz", fox_button.is_visible_in_tree() and m.hud.scouts["owl"].is_visible_in_tree() and not m.hud.skills["wolf"].visible)
	await _tap(fox_button.global_position + fox_button.size / 2.0)
	_check("Fuchs wartet auf Ziel", m.aiming == "fox")
	await _tap(Vector2(550, 330))
	var fox := b.critter(hare, "fox")
	_check("Bodentipp schickt den Fuchs", fox.state == Critter.OUT and m.aiming == "" and hare.path.is_empty())
	fox.state = Critter.HOME
	fox.energy = 130.0
	b._look()
	var before := foe.seen
	fox.send(wood)
	var found := false
	var pic := false
	for i in 400:
		m.advance(0.05)
		if foe.hidden and foe.seen and fox.pos.distance_to(foe.pos) > Critter.SCARE:
			found = true
			if not pic:
				pic = true
				await _look(m, fox.pos, 26.0, "fuchs")
		if fox.state == Critter.HOME:
			break
	_check("Fuchs findet Versteckte", found and not before)
	_check("Fuchs wird verscheucht und muss ruhen", fox.scared and not fox.ready_to_go() and fox.wait_left() > 10.0, "%.0f s" % fox.wait_left())
	foe.pos = Vector2(110, 110)
	fox.scared = false
	fox.energy = 130.0
	fox.send(Vector2(-100, -100) if from.x > 0 else Vector2(100, -100))
	var far := 0.0
	for i in 1200:
		m.advance(0.05)
		far = maxf(far, fox.pos.distance_to(hare.pos))
		if fox.state == Critter.HOME:
			break
	_check("Ausdauer begrenzt den Fuchs", fox.state == Critter.HOME and far < 85.0, "%.0f m" % far)
	var elf: Squad = m.mission.spawn.call("darkelf", from + Vector2(0, 60), 0.0)
	if not t.walkable(elf.pos):
		elf.pos = from + Vector2(0, -60)
	elf.home = elf.pos
	elf.hold = true
	var owl := b.critter(hare, "owl")
	owl.send(elf.pos)
	pic = false
	for i in 900:
		m.advance(0.05)
		if not pic and owl.pos.distance_to(hare.pos) > 14.0:
			pic = true
			await _look(m, owl.pos, 34.0, "kauz")
		if owl.state == Critter.BACK:
			break
	_check("Dunkelelfen vertreiben den Kauz", owl.scared and owl.pos.distance_to(elf.pos) < 24.0)
	_check("Kauz sieht nicht unter Baeume", not owl.sees(foe))
	elf.hurt(9999.0)
	hare.pos = old
	hare.home = old


## Die Burg: dichte Mauern, drei offene Tore, erreichbare Wehrgaenge und die Folge der Tore.
func _castle(m: Node) -> void:
	var ms: Mission = m.mission
	var t: Terrain = m.terrain
	for i in 3:
		var g: Array = Castle.GATES[i]
		var from: Vector2 = ms.level["gates"][i]["at"]
		var path := t.find_path(from, Vector2(0, 6))
		_check("Tor %d fuehrt in den Hof" % i, not path.is_empty() and path[-1].distance_to(Vector2(0, 6)) < 1.0)
		var side: Vector2 = g[1].orthogonal()
		var free := 0
		for k in range(-14, 15):
			free += int(t.walkable(g[0] + side * k))
		_check("Tor %d ist breit genug" % i, free >= 11, str(free))
		var shut := true
		for w in t.castle._walls:
			for k in 21:
				shut = shut and not t.walkable(w[0].lerp(w[1], k / 20.0))
		_check("Mauer dicht", shut)
	for w: Array in Castle.WALKS:
		var top: Vector2 = (w[0] as Rect2).get_center()
		var way := t.find_path(Vector2(0, 30), top)
		_check("Wehrgang erreichbar", not way.is_empty() and way[-1].distance_to(top) < 0.5 and t.height(top.x, top.y) > Battle.HIGH)
	var first: String = ms.gates[0]["name"]
	var counts := []
	for w in 9:
		ms.wave = w
		ms._prepare(30.0)
		counts.append(ms.gates.size())
		if w < 3:
			_check("Welle %d kommt durch dasselbe Tor" % (w + 1), ms.gates[0]["name"] == first)
	_check("Erst ein Tor, dann zwei, dann drei", counts == [1, 1, 1, 2, 2, 2, 3, 3, 3], str(counts))
	m.manual = true
	m.start()
	m.advance(0.05)
	var lit: Array = t.castle._fires.map(func(f: MeshInstance3D) -> bool: return f.visible)
	_check("Warnfeuer nur ueber dem bedrohten Tor", lit.count(true) == 1 and ms.level["gates"][lit.find(true)]["name"] == ms.gates[0]["name"])
	ms.call_wave()
	m.advance(0.05)
	var foe: Squad = m.battle.squads.filter(func(s: Squad) -> bool: return s.side == Squad.EVIL)[0]
	foe.pos = Castle.GATES[0][0]
	m.battle.boons["pitch"] = 1
	var had := foe.hp
	_sim(m, 1.0)
	_check("Pech trifft am Tor", foe.hp < had - 3.0, "%.0f -> %.0f" % [had, foe.hp])
	await _gates(m)
	await _sappers(m)
	await _works(m)
	_stored(m)
	await _forge(m)
	m.start()
	for shot: Array in [["burg_weit", Vector2(0, 6), 140.0], ["burg_mittel", Vector2(0, 20), 80.0], ["burg_nah", Vector2(0, 46), 40.0], ["burg_west", Vector2(-54, 0), 50.0], ["burg_ost", Vector2(54, 0), 50.0], ["burg_nord", Vector2(0, -36), 55.0], ["burg_boden", Vector2(-22, 48), 20.0]]:
		await _look(m, shot[1], shot[2], shot[0])
	m.manual = false
	m.start()
	await _wait(0.2)


## Bedienung des Wellenmodus und Wirkung der Boons.
func _wave_ui(m: Node) -> void:
	var ms: Mission = m.mission
	var b: Battle = m.battle
	await _wait(0.4)
	await _castle(m)
	_check("Vorbereitung mit Horn", ms.phase == "build" and m.hud.horn.is_visible_in_tree() and ms.gates.size() == 1)
	await _shot("wellen_aufbau")
	get_window().size = Vector2i(930, 378)
	await _wait(0.3)
	await _shot("wellen_aufbau_klein")
	get_window().size = Vector2i(1100, 700)
	await _wait(0.3)
	await _tap(m.hud.horn.global_position + m.hud.horn.size / 2.0)
	await _wait(0.3)
	_check("Horn ruft Welle", ms.phase == "fight" and ms.squads_of(Squad.EVIL) == 2)
	for w in [1, 10]:
		ms.wave = w - 1
		for s: Squad in b.squads:
			if s.side == Squad.EVIL:
				s.hurt(99999.0)
		await _wait(0.5)
		_check("Auswahl nach Welle %d" % w, m.hud.boons.visible and m.hud.boons.picks.size() == 3 and ms.phase == "boon")
		await _shot("wellen_auswahl%d" % w)
		get_window().size = Vector2i(930, 378)
		await _wait(0.3)
		await _shot("wellen_auswahl%d_klein" % w)
		var take: Medal = m.hud.boons.picks[0]
		await _tap(take.global_position + take.size / 2.0)
		await _wait(0.2)
		_check("Belohnung genommen", not m.hud.boons.visible and ms.phase == "build")
		ms.call_wave()
		await _wait(0.4)
	_check("Sieg nach zehn Wellen gemerkt", ms.won)
	m._open_menu()
	await _wait(0.2)
	_check("Nach dem Wellenmodus in die Eidschmiede", m.hud.forge.visible or not m.mission.over)
	m.hud.forge.hide()
	await _shot("menue_vier")
	get_window().size = Vector2i(823, 707)
	await _wait(0.3)
	await _shot("menue_vier_offen")
	m.hud.choice.hide()
	m.hud.title.hide()
	get_window().size = Vector2i(1100, 700)
	m.manual = true
	m.start()
	var s: Squad = m.squads[1]
	s.hurt(120.0)
	var men := s.men
	b.boons["medic"] = 2
	s.pos = Vector2(0, 6)
	s.home = s.pos
	ms.phase = "fight"
	var foe: Squad = ms.spawn.call("goblin", Vector2(100, 28), 0.0)
	_sim(m, 8.0)
	_check("Feldscher bringt Verwundete zurueck", s.men > men, "%d -> %d" % [men, s.men])
	foe.pos = Vector2(26, 0)
	b._think(foe, 0.0)
	_check("Ohne Dornen volles Tempo", is_equal_approx(foe.drag, 1.0))
	b.boons["thorns"] = 2
	b._think(foe, 0.0)
	_check("Dornen bremsen", is_equal_approx(foe.drag, 0.6))
	for id: String in Boons.LIST:
		b.boons[id] = 2
	s.ambush_t = 5.0
	_check("Schaden bleibt gedeckelt", b._factor(s, foe) <= Battle.TOP_FACTOR, str(b._factor(s, foe)))
	m.start()
	_check("Neustart leert Belohnungen", b.boons.is_empty() and ms.wave == 0)
	var chief: Squad = ms.spawn.call("ogre", Vector2(0, 40), PI)
	_sim(m, 0.5)
	await _look(m, chief.pos, 26.0, "oger")
	await _peoples(m)
	ms.wave = 3
	ms.finish()
	_check("Niederlage nennt Wellen", ms.over and not ms.won)


## Armeeformation, Heiler, Pioniere, Feldzug und Menues.
func _news(m: Node) -> void:
	var ms: Mission = m.mission
	var b: Battle = m.battle
	Story._now["pikk"] = ""
	for size: Vector2i in [Vector2i(2376, 968), Vector2i(2160, 1856)]:
		get_window().size = size
		m.cam.look_to(b.squads[0].pos)
		m.cam.dist = 30.0
		await _wait(0.6)
		var rows: int = m.pixels.view.size.y
		_check("Pixelgroesse auf dem Fold", rows > 300 and rows < 390, "%s, Pixel %d" % [m.pixels.view.size, m.pixels.grain()])
		await _shot("fold_%d" % size.x)
	for size: Vector2i in [Vector2i(930, 378), Vector2i(823, 707)]:
		get_window().size = size
		var tall: float = size.y
		m.hud.title.open()
		await _wait(0.3)
		_check("Startmenue passt", m.hud.title.exit_button.get_global_rect().end.y <= tall and m.hud.title.start_button.get_global_rect().position.y > 40.0, str(m.hud.title.exit_button.get_global_rect().end))
		await _shot("titel_%d" % size.x)
		Story._now["stage"] = 3
		m.hud.title.open()
		await _shot("titel_%d_drei" % size.x)
		Story._now.erase("stage")
		m.hud.title.open()
		_check("Titelbild folgt dem Feldzug", m.hud.title._art.texture.resource_path.ends_with("0.png"))
		await _tap(m.hud.title.options_button.get_global_rect().get_center())
		await _wait(0.1)
		_check("Optionen", m.hud.title.options.visible and m.hud.title.back_button.get_global_rect().end.y <= tall)
		await _shot("optionen_%d" % size.x)
		await _tap(m.hud.title.look.get_global_rect().get_center())
		_check("Grafik glatt", not m.pixels.on and not m.pixels.visible)
		await _shot("glatt_%d" % size.x)
		await _tap(m.hud.title.look.get_global_rect().get_center())
		_check("Grafik Pixel", m.pixels.on and get_viewport().disable_3d and m.pixels.visible)
		m._back()
		_check("Zurueck-Taste schliesst Optionen", m.hud.title.visible and not m.hud.title.options.visible)
		await _tap(m.hud.title.start_button.get_global_rect().get_center())
		await _wait(0.2)
		if size.x == 930:
			var probe := WorldMap.new()
			var t0 := Time.get_ticks_msec()
			probe.build()
			print("Weltbau %d ms" % (Time.get_ticks_msec() - t0))
			probe.free()
		_check("Kampagne oeffnet die Karte", m.hud.choice.visible and not m.hud.title.visible)
		await _shot("feldzug_%d" % size.x)
		_check("Gesperrte Mission", not Story.open(2) and Story.open(0))
		var map: MissionMenu = m.hud.choice
		_check("Welt fuellt den Bildschirm", map._picture.size == Vector2(size) and map._card.get_global_rect().end.y <= tall, str(map._card.get_global_rect()))
		await _tap(map.next.get_global_rect().get_center())
		await _wait(1.0)
		_check("Pfeil dreht die Welt", map.step == 1)
		await _tap(map.spot(0))
		await _wait(1.0)
		_check("Turm antippen", map.step == 0, str(map.spot(0)))
		await _tap(map.next.get_global_rect().get_center())
		await _wait(1.2)
		_check("Welt folgt der Auswahl", map.step == 1 and absf(map.world.turn - WorldMap.STEP) < 0.05 and map.play.disabled, "%d %.2f" % [map.step, map.world.turn])
		for i in 2:
			var from := Vector2(size.x * 0.75, tall * 0.3)
			await _touch(from, true)
			await _drag(from - Vector2(tall * 0.5, 0))
			await _drag(from - Vector2(tall * 1.07, 0))
			await _touch(from - Vector2(tall * 1.07, 0), false)
			await _wait(0.8)
		_check("Wischen dreht weiter", map.step == 3, str(map.step))
		await _shot("feldzug_%d_d" % size.x)
		map.pick(7)
		await _wait(1.6)
		await _shot("feldzug_%d_e" % size.x)
		map.world.show_state([true, false, false, false, false, false, false, false, false] as Array[bool], [true, true, false, false, false, false, false, false, false] as Array[bool])
		map.celebrate(0)
		await _wait(2.6)
		await _shot("feldzug_%d_zug" % size.x)
		await _wait(2.6)
		_check("Hauptmann zieht weiter", map.step == 1 and map._tour < 0.0)
		m._back()
		_check("Zurueck ins Hauptmenue", m.hud.title.visible)
		m.hud.title.hide()
		m.hud.card.open("res://art/pikk.jpg", "Pikk, Häuptling vom Krummbach", "„Krieger? Hier? Schau dich um, Mensch. Alte, Kinder und drei Ziegen. Die Horde hat unsere Leute mitgenommen und uns nur den Hunger gelassen. Dein Feuer haben wir nicht gelöscht. Es ging von selbst aus.“", {"a": "Verschonen: „Dann steht ihr ab heute unter unserem Schutz.“", "b": "Vertreiben: „Packt eure Sachen. Die Vorräte bleiben hier.“"})
		await _wait(0.2)
		_check("Gespraech passt", m.hud.card.answers[1].get_global_rect().end.y <= tall)
		await _shot("gespraech_%d" % size.x)
		m.hud.card.hide()
	get_window().size = Vector2i(1100, 700)
	m.manual = true
	m.start()
	for s: Squad in b.squads:
		if s.side == Squad.EVIL:
			s.hurt(99999.0)
	_sim(m, 0.3)
	var at: Vector2 = m.terrain.start
	var army: Array[Squad] = []
	for kind: String in ["archer", "guard", "healer", "rider", "guard", "archer", "dwarf", "engineer", "wolf", "rider"]:
		army.append(ms.spawn.call(kind, at + Vector2(randf_range(-4, 12), randf_range(-14, 8)), 0.0))
	army.append(ms.captain())
	m._choose(army)
	var goal := Vector2(-68, 80)
	if not m.terrain.walkable(goal):
		goal = Vector2(-76, 70)
	m._send(goal)
	var ahead := Vector2(sin(army[0].stand_yaw), cos(army[0].stand_yaw))
	_sim(m, 30.0)
	var depth := func(kind: String) -> float:
		var d := 0.0
		var n := 0
		for s in army:
			if s.kind == kind:
				d += (s.pos - goal).dot(ahead)
				n += 1
		return d / n
	_check("Schilde vorn, Schuetzen hinten", depth.call("guard") > depth.call("archer") + 7.0 and depth.call("dwarf") > depth.call("healer") + 7.0, "%.1f %.1f" % [depth.call("guard"), depth.call("archer")])
	_check("Alle schauen nach vorn", army.all(func(s: Squad) -> bool: return s == ms.captain() or absf(angle_difference(s.yaw, atan2(ahead.x, ahead.y))) < 0.2))
	_check("Hauptmann am Ziel", ms.captain().pos.distance_to(goal) < 2.0, "%.1f Weg %d Nachbarn %s" % [ms.captain().pos.distance_to(goal), ms.captain().path.size(), army.map(func(q: Squad) -> String: return "%s %.1f" % [q.kind, q.pos.distance_to(ms.captain().pos)])])
	await _look(m, goal, 62.0, "armee")
	# Heiler
	var hurt: Squad = army[1]
	var healer: Squad = army[2]
	hurt.hurt(100.0)
	hurt.combat_t = 0.0
	healer.pos = hurt.pos + Vector2(0, 6)
	var had := hurt.hp
	_sim(m, 5.0)
	_check("Heiler heilen", hurt.hp > had + 10.0 and hurt.mend_t > 0.0, "%.0f" % (hurt.hp - had))
	# Aussenposten
	m.start()
	for s: Squad in b.squads:
		if s.side == Squad.EVIL:
			s.hurt(99999.0)
	var crew: Squad = ms.spawn.call("engineer", Vector2(-84, 92), 0.0)
	_sim(m, 0.5)
	_check("Pioniere bauen", b.use_skill(crew), b.refusal(crew))
	_sim(m, 6.0)
	_check("Bau dauert", b.outposts.is_empty())
	_sim(m, 7.0)
	_check("Aussenposten steht", b.outposts.size() == 1)
	if not b.outposts.is_empty():
		await _look(m, b.outposts[0].at, 40.0, "aussenposten")
		var foe: Squad = ms.spawn.call("goblin", b.outposts[0].at + Vector2(2, 2), 0.0)
		for q: Squad in b.squads:
			if q.side == Squad.GOOD:
				q.pos = Vector2(-40, 90)
				q.home = q.pos
				q.path.clear()
		foe.home = foe.pos
		_sim(m, 9.0)
		_check("Feinde reissen ihn ab", b.outposts.is_empty())
		foe.hurt(99999.0)
	# Freies Bauen gilt auch im Feldzug
	var smiths: Squad = ms.spawn.call("engineer", Vector2(-84, 92), 0.0)
	_sim(m, 0.5)
	_check("Rammbock im Feldzug", b.crafts.start(smiths, "ram"), b.crafts.refusal(smiths, "ram"))
	_sim(m, 14.0)
	var rams := b.squads.filter(func(s: Squad) -> bool: return s.kind == "ram")
	_check("Pioniere geben 5 Leute ab", rams.size() == 1 and smiths.men == 11)
	_check("Falle im Feldzug", b.crafts.start(smiths, "barricade", smiths.pos + Vector2(6, 0)), b.crafts.refusal(smiths, "barricade", smiths.pos + Vector2(6, 0)))
	_sim(m, 14.0)
	_check("Barrikade steht", b.crafts.traps.size() == 1)
	var nest: Array = ms.villages.filter(func(o: Village) -> bool: return o.side == Squad.EVIL)
	if not nest.is_empty() and not rams.is_empty():
		rams[0].pos = nest[0].at + Vector2(8, 0)
		m._choose(rams)
		m._tap_village(nest[0])
		_sim(m, 8.0)
		_check("Rammbock zertruemmert das Hordendorf", nest[0].damage > 0.3, "%.2f" % nest[0].damage)
		m._choose([])
		rams[0].hurt(9999.0)
	smiths.hurt(9999.0)
	# Brennendes Dorf
	var v: Village = ms.villages[0]
	v.side = Squad.GOOD
	ms.captain().pos = m.terrain.start
	var raider: Squad = ms.spawn.call("goblin", v.at, 0.0)
	_sim(m, 7.0)
	_check("Dorf brennt", v.damage > 0.4, "%.2f" % v.damage)
	await _look(m, v.at, 60.0, "brand")
	raider.hurt(99999.0)
	crew.pos = v.at + Vector2(4, 4)
	crew.home = crew.pos
	crew.path.clear()
	var burnt := v.damage
	_sim(m, 9.0)
	_check("Pioniere reparieren", v.damage < burnt - 0.4, "%.2f auf %.2f" % [burnt, v.damage])
	# Schildkroete
	var g: Squad = ms.spawn.call("guard", Vector2(-84, 92), 0.0)
	_sim(m, 1.0)
	var wide := (g._men[0] as Vector2).distance_to(g._men[7])
	b.use_skill(g)
	_sim(m, 3.0)
	_check("Schildwall rueckt zusammen", (g._men[0] as Vector2).distance_to(g._men[7]) < wide * 0.75)
	await _look(m, g.pos, 26.0, "schildwall")
	# Zwei Trupps hintereinander duerfen sich nicht gegenseitig festhalten
	m.start()
	for q: Squad in b.squads:
		if q.side == Squad.EVIL:
			q.hurt(99999.0)
	var one: Squad = ms.spawn.call("goblin", Vector2(4, 35.5), 0.0)
	var two: Squad = ms.spawn.call("goblin", Vector2(4, 38.5), 0.0)
	one.path = [Vector2(4, 36.6), Vector2(4, 33), Vector2(4, 20)]
	two.path = [Vector2(4, 37.4), Vector2(4, 33), Vector2(4, 20)]
	for i in 60:
		one.step(0.05)
		two.step(0.05)
		b._separate(0.05)
	_check("Trupps blockieren sich nicht", one.pos.y < 30.0 and two.pos.y < 34.0, "%s %s" % [one.pos, two.pos])


## Bildfolge ohne Bewegung: Nur die Tageszeit laeuft weiter. So sieht man, ob Schatten flackern.
func _flicker(m: Node) -> void:
	m.manual = true
	get_window().size = Vector2i(1080, 928)
	m.start()
	for far: float in [46.0, CameraRig.FAR_DIST]:
		m.cam.look_to(m.terrain.start * 0.6)
		m.cam.dist = far
		m.daylight.clock = 60.0
		await _wait(0.4)
		for i in 6:
			m.daylight.step(0.1)
			await get_tree().process_frame
			await get_tree().process_frame
			await _shot("flacker_%d_%d" % [int(far), i])

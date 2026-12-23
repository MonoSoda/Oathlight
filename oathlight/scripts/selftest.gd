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
	elif "--weather" in OS.get_cmdline_user_args():
		await _weather(m)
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
		m.hud.choice.language.emit()
		m.hud.choice.hide()
		await _wait(0.6)
		_check("Englisch", m.hud.goal.text.begins_with("The Valley"))
		await _shot("%dx%d_en" % [size.x, size.y])
		m.hud.choice.language.emit()
		m.hud.choice.hide()
		await _wait(0.2)
		m._open_menu()
		await _wait(0.2)
		await _shot("%dx%d_menue" % [size.x, size.y])
		var play: Medal = m.hud.choice.plays[0]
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
	var t0 := Time.get_ticks_msec()
	var worst := 0
	var shot := false
	var lost := 0
	var kind: String = ms.level["kind"]
	await _look(m, Vector2.ZERO, 95.0, "karte%d" % Levels.current)
	while not ms.over and ms.clock < 1500.0 and ms.wave < 16:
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
				ms.recruit(v, ["archer", "guard", "dwarf", "archer", "wolf", "rider"][(ms.squads_of(Squad.GOOD) + ms.in_training()) % 6])
		if c == null:
			continue
		if kind != "capture":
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


## Bedienung des Wellenmodus und Wirkung der Boons.
func _wave_ui(m: Node) -> void:
	var ms: Mission = m.mission
	var b: Battle = m.battle
	await _wait(0.4)
	_check("Vorbereitung mit Horn", ms.phase == "build" and m.hud.horn.is_visible_in_tree() and ms.gates.size() == 1)
	await _shot("wellen_aufbau")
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
	await _shot("menue_vier")
	get_window().size = Vector2i(823, 707)
	await _wait(0.3)
	await _shot("menue_vier_offen")
	m.hud.choice.hide()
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

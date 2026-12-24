extends Node
## Selbsttest am PC: Godot mit "-- --test <Ordner>" starten.

const GROW := Levels.GROW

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
	elif "--speichern" in a:
		if not await _saving(get_parent()):
			return # die Karte wird gewechselt, danach geht es hier weiter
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
	if "--karte" in OS.get_cmdline_user_args():
		_map(m)
	elif "--bot" in OS.get_cmdline_user_args():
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
	_map(m)
	for plateau: Array in m.terrain.level["plateaus"]:
		var top := Vector2(plateau[0].x, plateau[0].y)
		var side: Vector2 = (plateau[1][0] as Vector2).rotated(PI * 0.8)
		var cliff := false
		for k in 24:
			cliff = cliff or not t.walkable(top + side * (plateau[0].z - 6.0 + k * 0.5))
		_check("Steilhang gesperrt", cliff)
	var s: Squad = m.squads[1]
	var wood := Vector2(-34, 54) * GROW
	_check("Wald ist begehbar", t.in_forest(wood) and t.walkable(wood))
	s.pos = wood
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
	_check("Hauptmann geht hinein", v.leader == c and c.inside == v and not c.visible and c not in m.battle.squads and ms.captain() == c and not ms.over)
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
	_leaders(m, v)
	_stances(m)
	await _tower(m)
	m.start()
	c = ms.captain()
	c.hurt(9999.0)
	_sim(m, 0.2)
	_check("Tod des Hauptmanns beendet die Mission", ms.over and not ms.won and not Mission.COST.has("captain"))
	m.start()
	await _look(m, v.at, 50.0, "dorf")
	await _look(m, Vector2(62, 52) * GROW, 60.0, "hordenlager")
	await _look(m, Vector2(74, -60) * GROW, 75.0, "wallburg")
	await _look(m, Vector2(12, 24) * GROW, 95.0, "furt")
	m.start()
	_sim(m, 300.0)
	_check("Ohne Zutun kein Absturz", true, "Eigene %d, vorbei %s" % [ms.squads_of(Squad.GOOD), ms.over])


## Jeder Ort der Karte ist erreichbar, und niemand beginnt im Hindernis.
func _map(m: Node) -> void:
	var ms: Mission = m.mission
	var t: Terrain = m.terrain
	var from: Vector2 = t.start
	_check("Start ist frei", t.walkable(from))
	for v in ms.villages:
		var way := t.find_path(from, v.at)
		_check("Weg nach " + v.title, not way.is_empty() and way[-1].distance_to(v.at) < 2.0, "%d Punkte" % way.size())
		_check("Tor von " + v.title, t.walkable(ms._gate(v)) and ms._gate(v).distance_to(v.at) > Village.FENCE)
	for plateau: Array in t.level["plateaus"]:
		var top := Vector2(plateau[0].x, plateau[0].y)
		var way := t.find_path(from, top)
		_check("Rampe begehbar", not way.is_empty() and way[-1].distance_to(top) < 2.0, str(top))
	for v in ms.villages:
		var way := t.find_path(from, v.at, false)
		_check("Aussen herum nach " + v.title, not way.is_empty() and t.yard(way[-1]) == Vector3.ZERO and way[-1].distance_to(v.at) < v.yard + 3.0, "%.1f" % (way[-1].distance_to(v.at) if not way.is_empty() else -1.0))
		var ring := 0
		for i in 72:
			ring += int(t.open(v.at + Vector2.from_angle(i * TAU / 72.0) * (v.yard + 1.6)))
		_check("Platz rund um " + v.title, ring > 50, "%d von 72" % ring)
	for s: Squad in m.squads:
		_check("Beginnt ausserhalb: " + s.kind, s.leads() or (t.open(s.pos) and (s.pos == from or t.find_path(from, s.pos, false)[-1].distance_to(s.pos) < 2.0)), str(s.pos / GROW))
	var near := 99.0
	for i in m.squads.size():
		for j in i:
			near = minf(near, m.squads[i].pos.distance_to(m.squads[j].pos))
	_check("Niemand beginnt ineinander", near > 3.0, "%.1f" % near)
	for g: Array in t.level["troops"]:
		var way := t.find_path(from, g[1])
		_check("Trupp steht frei: " + g[0], t.walkable(g[1]) and (g[1] == from or way[-1].distance_to(g[1]) < 2.0), str(g[1] / GROW))
	for road: Array in t.level["roads"]:
		var bad := PackedVector2Array()
		for i in road.size() - 1:
			for k in 41:
				var p: Vector2 = road[i].lerp(road[i + 1], k / 40.0)
				if not t.walkable(p):
					bad.append(p / GROW)
		_check("Weg ohne Hindernis", bad.is_empty(), str(bad))
	# Alles Begehbare haengt zusammen
	var seen := {t.cell_of(from): true}
	var open: Array[Vector2i] = [t.cell_of(from)]
	while not open.is_empty():
		var a: Vector2i = open.pop_back()
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var b := a + d
			if not seen.has(b) and t.grid.is_in_boundsv(b) and not t.outer.is_point_solid(b):
				seen[b] = true
				open.append(b)
	var free := 0
	for z in t.grid.region.size.y:
		for x in t.grid.region.size.x:
			free += int(not t.outer.is_point_solid(Vector2i(x, z)))
	_check("Karte haengt zusammen", seen.size() > free * 0.97, "%d von %d Feldern" % [seen.size(), free])


## Freie, waldlose Flaeche in der Naehe eines Ortes.
func _clearing(m: Node, near: Vector2, r: float) -> Vector2:
	var t: Terrain = m.terrain
	for i in 900:
		var p := near + Vector2.from_angle(i * 2.4) * sqrt(i) * 3.0
		var free := maxf(absf(p.x), absf(p.y)) < Terrain.HALF - 20.0
		for k in 33:
			var q := p + Vector2.from_angle(k * TAU / 16.0) * r * ceilf(k / 16.0) * 0.5
			free = free and t.walkable(q) and not t.in_forest(q) and not t.near_cliff(q) and t.height(q.x, q.y) > 0.0 and not t.in_fog(q)
		if free and not m.mission.villages.any(func(v: Village) -> bool: return v.at.distance_to(p) < 30.0 + r):
			return p
	return near


func _put(s: Squad, p: Vector2) -> void:
	s.pos = p
	s.home = p
	s.path.clear()
	s.foe = null
	s.marching = false
	for i in s.men:
		s._men[i] = s._slot(i)


## Hauptmann und Unterhauptleute: hinein, heraus, ausbilden, einnehmen, zerstoeren.
func _leaders(m: Node, v: Village) -> void:
	var ms: Mission = m.mission
	var b: Battle = m.battle
	var c := ms.captain()
	_check("Hauptmann bleibt im Dorf", c.inside == v)
	_check("Hauptmann kommt heraus", ms.leave(v) == c and v.leader == null and c.inside == null and c.visible and c in b.squads and m.terrain.walkable(c.pos) and c.pos.distance_to(v.at) > Village.FENCE)
	_sim(m, 2.0)
	_check("Er bleibt draussen", v.leader == null)
	v.folk = 70.0
	_check("Ohne Anfuehrer kein Ausheben", not ms.recruit(v, "archer") and v.queue.is_empty())
	c.order(v.at)
	_sim(m, 10.0)
	_check("Hauptmann geht wieder hinein", v.leader == c)
	_check("Unterhauptmann ausheben", ms.recruit(v, "officer") and ms.recruit(v, "officer") and ms.recruit(v, "officer"))
	v.queue.pop_back()
	v.queue.pop_back()
	_sim(m, 15.0)
	var o: Squad = null
	for s in ms.leaders():
		if s.kind == "officer":
			o = s
	_check("Unterhauptmann ist bereit", o != null and o.inside == null and v.leader == c)
	# Zweites Dorf mit dem Unterhauptmann
	for s: Squad in b.squads:
		if s.side == Squad.EVIL:
			s.hurt(99999.0)
	_sim(m, 0.2)
	var w: Village = ms.villages[1]
	ms._raid_t = INF
	_put(o, ms._gate(w))
	o.order(w.at)
	_sim(m, 16.0)
	_check("Unterhauptmann nimmt zweites Dorf ein", w.side == Squad.GOOD and w.leader == o and v.leader == c)
	_check("Banner am Haupthaus", w._seat != null)
	_check("Er bildet dort aus", ms.recruit(w, "guard") and w.queue.size() == 1 and v.queue.is_empty())
	w.queue.clear()
	v.folk = 70.0
	v.queue.clear()
	ms.recruit(v, "officer")
	ms.recruit(v, "officer")
	_check("Hoechstens drei Unterhauptleute", v.queue.size() == 2 and not ms.recruit(v, "officer") and ms.refusal(v, "guard") == "")
	v.queue.clear()
	# Hordendorf zerstoeren
	var lair: Village = ms.villages[2]
	var g: Squad = ms.spawn.call("dwarf", lair.at + Vector2(0, 3), 0.0)
	_sim(m, 10.0)
	_check("Ohne Befehl keine Zerstoerung", lair.side == Squad.EVIL and lair.damage == 0.0)
	g.raze = lair
	_sim(m, 10.0)
	_check("Hordendorf nimmt Schaden", lair.damage > 0.2 and lair.damage < 0.3, "%.2f" % lair.damage)
	_sim(m, 32.0)
	_check("Hordendorf zerstoert", lair.ruined() and lair.side == Village.NONE and g.raze == null and not ms.over and not lair._whole.visible)
	ms.leave(w)
	_put(o, ms._gate(lair))
	o.order(lair.at)
	_sim(m, 24.0)
	_check("Ruine wieder aufgebaut", lair.side == Squad.GOOD and lair.damage < 0.75 and lair.leader == o, "%.2f" % lair.damage)
	# Die Horde zerstoert ein eigenes Dorf, der Anfuehrer entkommt verletzt
	for s: Squad in b.squads:
		if not s.leads():
			s.hurt(99999.0)
	_sim(m, 0.2)
	var had := c.hp
	var foe: Squad = ms.spawn.call("goblin", v.at + Vector2(0, 3), 0.0)
	v.damage = 0.99
	_sim(m, 2.0)
	_check("Eigenes Dorf zerstoert, Hauptmann entkommt", v.ruined() and v.side == Village.NONE and c.inside == null and c in b.squads and c.hp < had and not ms.over, "%.2f, Seite %d, %.0f von %.0f, drin %s, kaempft %s" % [v.damage, v.side, c.hp, had, c.inside != null, foe.fighting])
	foe.hurt(9999.0)
	# Faellt die Hauptburg in Truemmer, ist das Tal frei
	var fort := ms.fort()
	fort.damage = 0.99
	g = ms.spawn.call("dwarf", fort.at + Vector2(0, 3), 0.0)
	g.raze = fort
	_sim(m, 4.0)
	_check("Zerstoerte Schartenburg gewinnt", ms.over and ms.won)


## Haltungen bleiben an, bis ein Marschbefehl kommt.
func _stances(m: Node) -> void:
	m.start()
	var ms: Mission = m.mission
	var b: Battle = m.battle
	for s: Squad in b.squads:
		if s.side == Squad.EVIL:
			s.hurt(99999.0)
	ms._raid_t = INF
	var at := _clearing(m, m.terrain.start * 0.4, 14.0)
	for kind: String in ["guard", "dwarf", "archer", "healer"]:
		var s: Squad = ms.spawn.call(kind, at, 0.0)
		s.order(at + Vector2(9, 0))
		b.use_skill(s)
		var p := s.pos
		_sim(m, 40.0)
		_check("Haltung bleibt: " + kind, s.skill_t > 0.0 and s.standing() and s.pos.distance_to(p) < 0.1)
		_check("Marschbefehl beendet sie: " + kind, s.order(at + Vector2(9, 0)) and s.skill_t <= 0.0)
		_sim(m, 5.0)
		_check("Und der Trupp marschiert: " + kind, s.pos.distance_to(at + Vector2(9, 0)) < 1.5, str(s.pos.distance_to(at + Vector2(9, 0))))
		b.use_skill(s)
		_check("Nochmal druecken loest sie: " + kind, s.skill_t > 0.0 and s.use_skill() and s.skill_t <= 0.0)
		s.hurt(9999.0)
	var cat: Squad = ms.spawn.call("cat", at, 0.0)
	b.use_skill(cat)
	cat.order(at + Vector2(9, 0))
	_sim(m, 4.0)
	_check("Schattenpfote schleicht weiter", cat.skill_t > 0.0 and cat.hidden and cat.pos.distance_to(at) > 5.0)


## Schuetzenturm der Pioniere und die Regeln der Anhoehen.
func _tower(m: Node) -> void:
	m.start()
	var ms: Mission = m.mission
	var b: Battle = m.battle
	var t: Terrain = m.terrain
	ms._raid_t = INF
	for s: Squad in b.squads:
		if s.side == Squad.EVIL:
			s.hurt(99999.0)
	_sim(m, 0.3)
	var field := _clearing(m, t.start * 0.4, 16.0)
	var a: Squad = ms.spawn.call("archer", field, 0.0)
	var e: Squad = ms.spawn.call("engineer", field + Vector2(9, 0), 0.0)
	_sim(m, 0.3)
	_check("Turmbau beginnt", b.use_skill(e), b.refusal(e))
	_sim(m, 13.0)
	_check("Schuetzenturm steht", b.outposts.size() == 1)
	if b.outposts.is_empty():
		return
	var o: Outpost = b.outposts[0]
	var plain := b.view(a)
	m._choose([e])
	m._man_tower(o)
	_sim(m, 6.0)
	_check("Nur Schuetzen passen hinauf", o.crew == null and e.post == null)
	m._choose([a])
	m._man_tower(o)
	_sim(m, 12.0)
	_check("Schuetzen steigen hinauf", o.crew == a and a.post == o)
	_check("Vom Turm sieht man weiter", b.view(a) > plain + 5.0, "%.0f statt %.0f" % [b.view(a), plain])
	await _look(m, o.at, 26.0, "turm")
	a.order(o.at + Vector2(0, 9))
	_sim(m, 4.0)
	_check("Marschbefehl holt sie herunter", a.post == null and o.crew == null and a.pos.distance_to(o.at) > 5.0)
	m._man_tower(o)
	_sim(m, 6.0)
	_put(e, t.start)
	var g: Squad = ms.spawn.call("goblin", o.at + Vector2(16, 0), 0.0)
	ms.spawn.call("orc", o.at + Vector2(18, 6), 0.0)
	var had := g.hp
	_sim(m, 3.0)
	_check("Schuetzen treffen vom Turm", g.hp < had, "%.0f von %.0f" % [g.hp, had])
	for i in 600:
		m.advance(0.05)
		if o.strength < 0.45:
			break
	_check("Feinde brennen den Turm an", o.strength < 0.5 and a.post == o and a.men == 16, "%.2f, %d Schuetzen" % [o.strength, a.men])
	for i in 3:
		ms.spawn.call("orc", o.at + Vector2(12, i * 7 - 7), 0.0)
	for i in 800:
		m.advance(0.05)
		if a.post == null:
			break
	_check("Turm brennt nieder, Schuetzen fliehen", a.post == null and a.shaken_t > 0.0 and a.marching and b.outposts.is_empty())
	for s: Squad in b.squads:
		if s.side == Squad.EVIL:
			s.hurt(99999.0)
	_sim(m, 0.3)
	# Anhoehe an der Steinkuppe
	var hill: Vector4 = t.level["plateaus"][0][0]
	var mid := Vector2(hill.x, hill.y)
	var dir := Vector2.ZERO
	for i in 24:
		var q := Vector2.from_angle(i * TAU / 24.0)
		var foot := mid + q * (hill.z + 12.0)
		if t.walkable(foot) and t.is_cliff(mid + q * (hill.z + 0.5)) and t.height(foot.x, foot.y) < 3.0:
			dir = q
			break
	var up: Squad = ms.spawn.call("orc", mid + dir * (hill.z - 10.0), 0.0)
	a = ms.spawn.call("archer", mid + dir * (hill.z + 10.0), 0.0)
	b._look()
	_check("Oben ist von unten nicht zu sehen und zu treffen", not up.seen and not b.reaches(a, up) and b.reaches(up, a), "%.1f gegen %.1f" % [b.ground(up), b.ground(a)])
	_put(up, mid + dir * (hill.z - 3.0))
	b._look()
	_check("An der Kante schon", up.seen and b.reaches(a, up))
	_check("Kein Schadensbonus von oben", is_equal_approx(b._factor(up, a), 1.0), str(b._factor(up, a)))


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
	_check("Fremde Doerfer zeigen zu Beginn nur ihren Rand", last.visible and last._ring.visible and sight.at(last.at) < 0.05, "%.2f" % sight.at(last.at))
	var mine: Village = ms.villages[1]
	mine.side = Squad.GOOD
	_sim(m, 0.6)
	await _wait(1.6) # der Kreis blendet mit der Bildzeit ein
	_check("Eigenes Dorf ist hell und hat einen Lichtkreis", sight.at(mine.at) > 0.9 and mine.get("_aura") != null and mine.get("_aura").visible)
	mine.side = Village.NONE
	_sim(m, 0.6)
	await _wait(1.6)
	_check("Ohne Besitzer erlischt es", sight.at(mine.at) < 0.05 and mine.get("_aura") != null and not mine.get("_aura").visible, "%.2f" % sight.at(mine.at))
	await _look(m, last.at, 80.0, "leuchtring")
	for s in m.squads.duplicate():
		if s.side == Squad.EVIL:
			s.hurt(99999.0)
	_sim(m, Sight.INTRO + 1.0)
	_check("Danach verschwindet der Rand, es bleibt dunkel", not last._ring.visible and not last.near and sight.at(last.at) < 0.05)
	_check("Doerfer bleiben im Dunkeln stehen", ms.villages.all(func(v: Village) -> bool: return v.visible and v._whole.visible) and last.known == Squad.EVIL)
	var lair: Village = ms.villages[2]
	lair.side = Village.NONE
	_sim(m, 0.6)
	_check("Besitzer im Dunkeln bleibt unbekannt", lair.known == Squad.EVIL)
	_put(m.squads[1], lair.at + Vector2(24, 0))
	_sim(m, 0.6)
	_check("Aus der Naehe zeigt sich der Besitzer", lair.near and lair.known == Village.NONE)
	_put(m.squads[1], m.terrain.start)
	_sim(m, 0.6)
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
	var v: Village = m.mission.villages[0]
	v.side = Squad.GOOD
	_put(c, v.at)
	await _wait(0.5)
	var b: Button = m.hud.camp_buttons["archer"]
	_check("Dorfleiste oeffnet nicht von selbst", v.leader == c and not b.is_visible_in_tree())
	m._choose([])
	cam.look_to(v.at)
	cam.dist = 50.0
	await _wait(0.2)
	await _tap(at.call(v.at))
	await _wait(0.1)
	_check("Dorf antippen oeffnet das Menue", m.camp == v and b.is_visible_in_tree() and not b.disabled and m.hud.leave_button.is_visible_in_tree() and m.hud.rally_button.visible)
	var n: int = m.squads.size()
	await _tap(b.global_position + b.size / 2.0)
	_check("Knopf startet Ausbildung", m.squads.size() == n and v.queue.size() == 1)
	await _tap(press.call(m.hud.close_button))
	await _wait(0.1)
	v.queue.clear() # sonst steht gleich ein Trupp auf dem Dorfplatz und faengt den Tipp ab
	_check("Schliessen-Knopf", m.camp == null and not m.hud.camp.visible and v.leader == c)
	m._choose([])
	m._find_captain()
	await _wait(0.2)
	_check("Hauptmann-Knopf zeigt sein Dorf", m.camp == v and m.hud.camp.visible)
	await _tap(press.call(m.hud.leave_button))
	await _wait(0.2)
	_check("Dorf verlassen", v.leader == null and c.visible and m.chosen == [c] and not m.hud.camp.visible)
	await _wait(0.6)
	_check("Er bleibt draussen, bis man ihn schickt", v.leader == null)
	await _tap(at.call(v.at))
	_check("Mit Anfuehrer geht der Tipp hinein", m.camp == null and not c.path.is_empty())
	await _wait(9.0)
	_check("Hauptmann ist wieder im Dorf", v.leader == c and m.chosen.is_empty())
	var guard: Squad = m.squads[1]
	# Sammelpunkt setzen und wieder zuruecknehmen
	m._choose([])
	await _tap(at.call(v.at))
	await _wait(0.1)
	_check("Sammelpunkt-Knopf und Fahne vor dem Tor", m.camp == v and m.hud.rally_button.is_visible_in_tree() and m._flag.visible and m.mission.gather(v).distance_to(v.at) > v.yard)
	await _shot("sammelpunkt_tor")
	await _tap(press.call(m.hud.rally_button))
	await _wait(0.1)
	_check("Menue macht Platz zum Zielen", not m.hud.camp.visible and m.aiming == "rally")
	var meet: Vector2 = m.mission._free_near(v.at + Vector2(-8, 24))
	await _tap(at.call(meet))
	await _wait(0.1)
	_check("Sammelpunkt gesetzt", v.rally.distance_to(meet) < 2.5 and m.camp == v and m.hud.camp.visible and m.aiming == "", str(v.rally - meet))
	await _shot("sammelpunkt")
	v.folk = 60.0
	m.mission.recruit(v, "archer")
	v.queue[-1]["left"] = 0.1
	for i in 40:
		await _wait(0.5)
		if v.queue.is_empty() and m.squads[-1].path.is_empty():
			break
	var fresh: Squad = m.squads[-1]
	_check("Neuer Trupp geht zur Fahne", fresh.kind == "archer" and fresh.pos.distance_to(v.rally) < 9.0, "%.1f" % fresh.pos.distance_to(v.rally))
	await _tap(press.call(m.hud.rally_button))
	await _tap(at.call(v.at))
	_check("Tipp aufs Dorf setzt zurueck", v.rally == Vector2.INF and m.camp == v)
	fresh.hurt(9999.0)
	# Ein Trupp dicht am Zaun stoert beim Antippen des Dorfs nicht
	m.camp = null
	_put(guard, m.terrain.outside(v.at + Vector2(0, 4)))
	m._choose([])
	await _wait(0.2)
	await _tap(at.call(v.at + Vector2(0, 8)))
	await _wait(0.1)
	_check("Dorf laesst sich trotz Trupp am Zaun antippen", m.camp == v and m.chosen.is_empty())
	m.camp = null
	await _tap(at.call(guard.pos))
	_check("Trupp am Zaun laesst sich antippen", m.chosen == [guard])
	m._send(v.at)
	_check("Trupp bleibt vor dem Dorf", guard.path.is_empty() or m.terrain.yard(guard.path[-1]) == Vector3.ZERO)
	var lair: Village = m.mission.villages[2]
	for s2: Squad in m.squads:
		if s2.side == Squad.EVIL:
			s2.hurt(99999.0)
	m._choose([guard])
	cam.look_to(lair.at)
	await _wait(0.3)
	await _tap(at.call(lair.at))
	_check("Hordendorf antippen heisst zerstoeren", guard.raze == lair and m.camp == null)
	await _wait(0.2)
	m._find_captain()
	await _wait(0.2)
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
		_check("Wieder Deutsch", m.hud.goal.text.begins_with("Das Tal"))


## Ein einfacher Spieler, der die Balance prueft. Der Hauptmann nimmt das erste Dorf ein und
## bildet dort aus, ein Unterhauptmann zieht mit der Armee weiter.
## --ohne: hebt nie Truppen aus. --truppen N: greift das zweite Dorf nach N ausgebildeten
## Trupps an (0 = stuermt sofort) und hoert auf, sobald sich dort alles entschieden hat.
func _bot(m: Node) -> void:
	m.manual = true
	var ms: Mission = m.mission
	var b: Battle = m.battle
	m.start()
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
	var kind: String = ms.level["kind"]
	_trained = 0
	_first_t = 0.0
	_second_t = 0.0
	_hop = Vector2.INF
	ms.mustered.connect(func(s: Squad) -> void: _trained += int(not s.leads()))
	var had := _army(b).size()
	var trial := int(args[args.find("--truppen") + 1]) if "--truppen" in args else -1
	await _look(m, Vector2.ZERO, 95.0, "karte%d" % Levels.current)
	if kind == "waves":
		await _castle_bot(m)
		return
	while not ms.over and ms.clock < 1500.0:
		if ms.phase == "parley":
			ms.decide(answer)
		for i in 40:
			var u := Time.get_ticks_usec()
			m.advance(0.05)
			worst = maxi(worst, Time.get_ticks_usec() - u)
		if ms.over:
			break
		_command(m, trial, "--ohne" in args)
		if trial >= 0 and (_second_t > 0.0 or _army(b).is_empty() or ms.clock > 600.0):
			break
		if not shot and ms.clock > 60.0 and b.squads.any(func(s: Squad) -> bool: return s.fighting):
			shot = true
			await _look(m, b.squads.filter(func(s: Squad) -> bool: return s.fighting)[0].pos, 48.0, "kampf%d" % Levels.current)
	var won: bool = ms.won if trial < 0 else _second_t > 0.0
	var sum := "%.0f s, Wagen %d, Eigene %d, Feinde %d, Dorf 1 nach %.0f s, Dorf 2 nach %.0f s, ausgebildet %d, verloren %d, Hauptmann %s" % [ms.clock, ms.wagons.size(), ms.squads_of(Squad.GOOD), ms.squads_of(Squad.EVIL), _first_t, _second_t, _trained, had + _trained - _army(b).size(), "lebt" if ms.captain() else "tot"]
	if ms.over and trial >= 0:
		sum += ", Mission " + ("gewonnen" if ms.won else "verloren")
	_check(("Mission %d mit einfachem Spieler" % (Levels.current + 1)) if trial < 0 else ("Mission %d, zweites Dorf mit %d Trupps, einfach" % [Levels.current + 1, trial]), won, sum)
	if m.squads.size() > 0:
		await _look(m, ms.wagons[0].pos if not ms.wagons.is_empty() and is_instance_valid(ms.wagons[0]) else ms.fort().at, 60.0, "ende%d" % Levels.current)
	for v in ms.villages:
		print("  ", v.title, " ", v.side, " ", int(v.folk), " %.2f" % v.damage)
	if ms.clock > 1490.0:
		for s: Squad in b.squads:
			if not s.dead:
				print("  haengt: %s bei %s, will nach %s, Weg %d, Feind %s, Kampf %.1f, gesehen %s" % [s.kind, s.pos, s.home, s.path.size(), s.foe.kind if s.foe else "-", s.combat_t, s.seen])
	print("  Rechenzeit %d ms, laengster Schritt %.1f ms" % [Time.get_ticks_msec() - t0, worst / 1000.0])


var _trained := 0
var _first_t := 0.0 # wann das erste und das zweite Dorf fielen
var _second_t := 0.0
var _hop := Vector2.INF # naechster Halt der Armee
var _hop_t := 0.0


func _army(b: Battle) -> Array:
	return b.squads.filter(func(s: Squad) -> bool: return s.side == Squad.GOOD and not s.dead and not s.ally and not s.leads() and s.kind != "wagon")


## Entscheidet alle zwei Sekunden fuer die Missionen mit Karte und Doerfern.
func _command(m: Node, trial: int, never: bool) -> void:
	var ms: Mission = m.mission
	var b: Battle = m.battle
	var kind: String = ms.level["kind"]
	var army := _army(b)
	var c := ms.captain()
	var own := ms.villages.filter(func(v: Village) -> bool: return v.side == Squad.GOOD and v.title != "Wachturm")
	if _first_t == 0.0 and not own.is_empty():
		_first_t = ms.clock
	if _second_t == 0.0 and (own.size() >= 2 or ms.phase == "defend"):
		_second_t = ms.clock
	var officer: Squad = null
	for s in ms.leaders():
		if s.kind == "officer":
			officer = s
	# Ausbilden: zuerst zwei Trupps, dann der Unterhauptmann, dann weiter
	var fresh := ms.villages.any(func(v: Village) -> bool: return v.queue.any(func(q: Dictionary) -> bool: return q["kind"] == "officer"))
	for v: Village in own:
		if v.leader and v.queue.size() < 2 and not never:
			var due := army.size() + ms.in_training() >= 4 and kind == "capture" if trial < 0 else trial > 0 and _trained + ms.in_training() >= trial and kind != "parley"
			if officer == null and not fresh and due:
				ms.recruit(v, "officer")
			elif trial < 0 or _trained + ms.in_training() < trial or (officer and kind != "capture"):
				var want: String = ["guard", "archer", "dwarf", "archer", "healer", "guard", "wolf"][(_trained + ms.in_training()) % 7]
				if ms.refusal(v, want) == "":
					ms.recruit(v, want)
	for s: Squad in army:
		if s.kind == "wolf" and s.fighting:
			b.use_skill(s)
	if c == null:
		return
	if ms.phase == "defend" or (trial < 0 and kind in ["hold", "escort"]):
		_guard(m, c)
		return
	# Naechstes Ziel der Reihe nach, die Hauptburg zuletzt
	var order: Array = ms.villages.filter(func(v: Village) -> bool: return v.side != Squad.GOOD)
	if kind == "parley":
		order = order.filter(func(v: Village) -> bool: return v.title != "Zählposten")
	elif trial >= 0 and kind != "capture":
		order = [ms.villages[{"hold": 1, "escort": 0 if own.is_empty() else 2}[kind]]]
	if order.is_empty():
		return
	var next: Village = order[0]
	var needs := [0, 6, 7, 9] if kind == "capture" else [0, 7, 9, 9]
	# Bei der Probe zaehlt, wie viele fertig ausgebildet wurden, nicht wer noch lebt
	var ready: bool = own.is_empty() or (army.size() >= needs[ms.villages.find(next)] if trial < 0 else _trained >= trial and (officer != null or trial == 0 or kind == "parley"))
	# Wacht und Wagen behalten ihre Startbesetzung, nur die neuen Trupps ziehen los
	var home: Array = []
	if trial > 0 and kind in ["hold", "escort"] and not own.is_empty():
		home = army.slice(0, 3 if kind == "hold" else 4)
		army = army.slice(home.size())
		_guard(m, c, home)
	var goal := next.at
	if not ready:
		goal = own[-1].at
	var mid := Vector2.ZERO
	for s: Squad in army:
		mid += s.pos / army.size()
	for v: Village in own:
		if b.nearby(v.at, 40.0, Squad.EVIL) > 0 and home.is_empty() and mid.distance_to(next.at) > 45.0 and trial != 0:
			goal = v.at
	_march(m, army, goal)
	# Wer nimmt das Dorf ein? Im ersten und fuer das Gespraech der Hauptmann, sonst der Unterhauptmann
	var taker := officer
	if own.is_empty() or trial == 0 or (next == ms.fort() and kind == "parley"):
		taker = c
	for lead: Squad in ms.leaders():
		var go := Vector2.INF
		if lead == taker and ready and goal == next.at:
			go = next.at if b.nearby(next.at, 26.0, Squad.EVIL) == 0 and (army.is_empty() or mid.distance_to(next.at) < 40.0) else mid + (mid - next.at).normalized() * 13.0
			if go != next.at and not m.terrain.walkable(go):
				go = mid
		elif lead.inside == null:
			var free := own.filter(func(v: Village) -> bool: return v.leader == null)
			go = mid if free.is_empty() else free[0].at
			for v: Village in free:
				if v.at.distance_to(lead.pos) < go.distance_to(lead.pos):
					go = v.at
		if go == Vector2.INF:
			continue
		if lead.inside:
			ms.leave(lead.inside)
		lead.hold = true
		if lead.home.distance_to(go) > (1.0 if go == next.at else 8.0):
			lead.order(go)


## Die Armee rueckt geschlossen in Etappen vor und kaempft unterwegs alles nieder.
func _march(m: Node, army: Array, goal: Vector2) -> void:
	if army.is_empty():
		return
	var b: Battle = m.battle
	_hop_t -= 2.0
	if army.any(func(s: Squad) -> bool: return s.foe != null or s.combat_t > 0.0):
		for s: Squad in army:
			if s.foe == null and s.combat_t <= 0.0 and not s.stats.has("shy"):
				var best: Squad = null
				for e in b.squads:
					if e.side == Squad.EVIL and e.seen and not e.dead and e.pos.distance_to(s.pos) < (45.0 if best == null else best.pos.distance_to(s.pos)):
						best = e
				if best:
					s.attack(best)
		_hop = Vector2.INF
		return
	var late := army.any(func(s: Squad) -> bool: return not s.path.is_empty())
	if _hop != Vector2.INF and late and _hop_t > 0.0:
		return
	var mid := Vector2.ZERO
	for s: Squad in army:
		mid += s.pos / army.size()
	var lead: Squad = army[0]
	for s: Squad in army:
		if s.pos.distance_to(mid) < lead.pos.distance_to(mid):
			lead = s
	if _hop == goal and lead.pos.distance_to(goal) < 14.0:
		return
	# Ein Stueck weiter auf dem Weg
	var left := randf_range(17.0, 28.0) # nicht jeder Lauf gleich
	var at := lead.pos
	for p in m.terrain.find_path(lead.pos, goal):
		var d := at.distance_to(p)
		at = at.move_toward(p, left)
		left -= d
		if left <= 0.0:
			break
	_hop = goal if left > 0.0 else at
	_hop_t = 20.0
	m._choose(army)
	m._send(_hop)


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
	while not ms.over and ms.clock < 2400.0 and ms.wave < 16:
		if ms.phase == "boon":
			print("  Welle %d nach %.0f s, eigene %d" % [ms.wave, ms.clock, ms.squads_of(Squad.GOOD)])
			ms.pick(ms.offered.pick_random())
		_sim(m, 2.0)
		ms.recruit(v, ["archer", "guard", "dwarf", "archer", "healer", "wolf"][(ms.squads_of(Squad.GOOD) + ms.in_training()) % 6])
		var i := 0
		for s: Squad in b.squads:
			if s.side == Squad.EVIL:
				if s.path.is_empty() and s.foe == null and s.combat_t <= 0.0 and s.pos.distance_to(v.at) > 30.0:
					idle[s] = idle.get(s, 0) + 1
					stuck = maxi(stuck, idle[s])
					if idle[s] == 8:
						print("  steht: ", s.kind, s.pos, s.home, s.standing())
				else:
					idle.erase(s)
				continue
			if s.leads():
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


## Haelt den Trupp am Lager oder am vordersten Wagen zusammen.
func _guard(m: Node, c: Squad, only: Array = []) -> void:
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
	if c.inside == null and c.home.distance_to(chief) > 4.0:
		c.order(chief)
	var i := 0
	for s: Squad in m.battle.squads:
		if s.side != Squad.GOOD or s == c or s.leads() or s.kind == "wagon" or (not only.is_empty() and s not in only):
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
	var spot := _clearing(m, Vector2(-30, -28) * GROW, 26.0)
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
			s.pos = Vector2(110, 110) * GROW # aus dem Weg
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
	var at := dwarf.pos
	b._think(dwarf, 0.05)
	dwarf.step(0.05)
	_check("Ambossstand halbiert und steht", is_equal_approx(loss.call(dwarf, true), 5.0) and dwarf.pos == at)
	var field := _clearing(m, Vector2(-20, 90) * GROW, 14.0)
	var rider: Squad = ms.spawn.call("rider", field, 0.0)
	var victim: Squad = ms.spawn.call("goblin", rider.pos + Vector2(0, 3), PI)
	b._look()
	b.use_skill(rider)
	b._think(rider, 0.05)
	_check("Sturmangriff trifft doppelt", rider.charge_t > 2.0 and victim.shaken_t > 1.0 and b._factor(rider, victim) >= 2.0)
	victim.yaw = 0.0
	guard.pos = victim.pos + Vector2(0, -3)
	_check("Kein Bonus von hinten", is_equal_approx(b._factor(guard, victim), 1.0), str(b._factor(guard, victim)))
	victim.hurt(99999.0)
	rider.pos = _clearing(m, Vector2(-60, -30) * GROW, 14.0)
	rider.home = rider.pos
	for i in rider.men:
		rider._men[i] = rider.pos
	rider.path = PackedVector2Array([rider.pos + Vector2(6, 6)])
	_sim(m, 1.5)
	await _look(m, rider.pos, 20.0, "reiter")
	_check("Reiter bleiben beim Trupp", rider.men == 14 and Array(rider._men).all(func(p: Vector2) -> bool: return p.distance_to(rider.pos) < 9.0))
	var chief := ms.captain()
	if chief.inside:
		ms.leave(chief.inside)
	guard.pos = chief.pos + Vector2(6, 0)
	guard.shaken_t = 5.0
	b.use_skill(chief)
	b._think(guard, 0.0)
	_check("Banner macht Mut und schneller", guard.shaken_t <= 0.0 and is_equal_approx(guard.drag, 1.2), str(guard.drag))
	var volleys := func(stand: bool) -> int:
		var bow: Squad = ms.spawn.call("archer", field, 0.0)
		var mark: Squad = ms.spawn.call("goblin", field + Vector2(0, 12), 0.0)
		b._look()
		if stand:
			b.use_skill(bow)
		var shots := 0
		var last := bow.volley_t
		for i in 400:
			b._think(bow, 0.05)
			shots += int(bow.volley_t > last + 1.0)
			last = bow.volley_t
		_check("Haltung der Schuetzen", (bow.skill_t > 0.0) == stand)
		bow.hurt(9999.0)
		mark.hurt(9999.0)
		return shots
	var slow: int = volleys.call(false)
	var quick: int = volleys.call(true)
	_check("Fester Stand schiesst schneller", quick >= slow + 2, "%d gegen %d Salven" % [quick, slow])
	m._choose([])


## Schnee in Mission 2, Nebelbaenke in Mission 3.
func _weather(m: Node) -> void:
	m.manual = true
	var t: Terrain = m.terrain
	var b: Battle = m.battle
	var w: Weather = m.weather
	for s in b.squads:
		s.pos = Vector2(-110, 110) * GROW if s.side == Squad.EVIL else Vector2(110, 110) * GROW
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
		await _look(m, Vector2(0, 10) * GROW, 80.0, "schnee_wacht")
		await _look(m, Vector2(62, 76) * GROW, 60.0, "schnee_dorf")
		await _look(m, Vector2(-60, -20) * GROW, 95.0, "schnee_fern")
		m.start()
		_check("Neustart loescht Spuren", w.prints == 0)
		return
	var ford := Vector2(35, 14) * GROW
	_check("Nebel nur stellenweise", t.in_fog(ford) and not t.in_fog(t.start) and t.level["fog"].size() == 4)
	var part := 0
	for z in 64:
		for x in 64:
			part += 1 if t.in_fog((Vector2(x, z) + Vector2.ONE * 0.5) * Terrain.SIZE / 64.0 - Vector2.ONE * Terrain.HALF) else 0
	_check("Kleiner Teil der Karte", part < 64 * 64 * 0.06, "%.1f Prozent" % (part / 40.96))
	var own: Squad = m.mission.spawn.call("archer", ford + Vector2(-20, 0), 0.0)
	var foe: Squad = m.mission.spawn.call("goblin", ford, 0.0)
	b._look()
	_check("Im Nebel erst spaet zu sehen", not foe.seen and not own.seen)
	own.pos = ford + Vector2(-12, 0)
	b._look()
	_check("Aus der Naehe zu sehen", foe.seen and own.seen)
	foe.pos = Vector2(62, 14) * GROW
	own.pos = foe.pos + Vector2(0, 24)
	foe.hidden = false
	b._look()
	_check("Ohne Nebel volle Sicht", t.in_forest(foe.pos) or foe.seen)
	await _look(m, ford, 55.0, "nebel_furt")
	await _look(m, Vector2(28, -30) * GROW, 95.0, "nebel_fern")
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
	for z in range(-104, 104, 4):
		for x in range(-104, 104, 4):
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
	foe.pos = Vector2(110, 110) * GROW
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
	_check("Nach dem Wellenmodus ins Hauptmenue", m.hud.title.visible or not m.mission.over)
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
		_check("Pixelgroesse auf dem Fold", rows > 560 and rows < 740, "%s, Pixel %.1f" % [m.pixels.view.size, m.pixels.grain()])
		await _shot("fold_%d" % size.x)
	await _scale(m)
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
	var goal := _clearing(m, at + Vector2(30, -12), 12.0)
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
	var crew: Squad = ms.spawn.call("engineer", _clearing(m, Vector2(-84, 92) * GROW, 10.0), 0.0)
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
				q.pos = Vector2(-40, 90) * GROW
				q.home = q.pos
				q.path.clear()
		foe.home = foe.pos
		_sim(m, 9.0)
		_check("Feinde reissen ihn ab", b.outposts.is_empty())
		foe.hurt(99999.0)
	# Brennendes Dorf
	var v: Village = ms.villages[0]
	v.side = Squad.GOOD
	ms.captain().pos = m.terrain.start
	var raider: Squad = ms.spawn.call("goblin", v.at, 0.0)
	_sim(m, 22.0)
	_check("Dorf brennt", v.damage > 0.4 and v.damage < 0.5, "%.2f" % v.damage)
	await _look(m, v.at, 60.0, "brand")
	raider.hurt(99999.0)
	crew.pos = v.at + Vector2(4, 4)
	crew.home = crew.pos
	crew.path.clear()
	var burnt := v.damage
	_sim(m, 7.0)
	_check("Pioniere reparieren", v.damage < burnt - 0.4, "%.2f auf %.2f" % [burnt, v.damage])
	# Schildkroete
	var g: Squad = ms.spawn.call("guard", _clearing(m, Vector2(-84, 92) * GROW, 10.0), 0.0)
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
	var lane := _clearing(m, Vector2(4, 28) * GROW, 14.0)
	var one: Squad = ms.spawn.call("goblin", lane + Vector2(0, 7.5), 0.0)
	var two: Squad = ms.spawn.call("goblin", lane + Vector2(0, 10.5), 0.0)
	one.path = [lane + Vector2(0, 8.6), lane + Vector2(0, 5), lane + Vector2(0, -8)]
	two.path = [lane + Vector2(0, 9.4), lane + Vector2(0, 5), lane + Vector2(0, -8)]
	for i in 60:
		one.step(0.05)
		two.step(0.05)
		b._separate(0.05)
	_check("Trupps blockieren sich nicht", one.pos.y < lane.y + 2.0 and two.pos.y < lane.y + 6.0, "%s %s" % [one.pos, two.pos])


## Regler fuer die Feinheit der Pixel und die beiden Hasen mit ihren Tieren.
func _scale(m: Node) -> void:
	var t: Title = m.hud.title
	var before: int = m.pixels.fine
	get_window().size = Vector2i(930, 378)
	t.open()
	t._show(true)
	await _wait(0.2)
	t.grade.value = 5
	_check("Regler wirkt sofort", m.pixels.fine == 5 and t.peek)
	_check("Regler passt ins Bild", t.back_button.get_global_rect().end.y <= 378, str(t.back_button.get_global_rect().end))
	t.grade.value = before
	t._show(false)
	_check("Startbild ist wieder da", t._art.visible and not t.peek)
	t.hide()
	get_window().size = Vector2i(1280, 950)
	m.manual = true
	m.cam.dist = 30.0
	await _wait(0.3)
	var rows: Array[int] = []
	for i in 6:
		m.pixels.fine = i
		await get_tree().process_frame
		await get_tree().process_frame
		rows.append(m.pixels.view.size.y)
	var up := true
	for i in 5:
		up = up and rows[i + 1] >= rows[i]
	_check("Jede Stufe ist feiner", up and rows[5] > rows[0] * 2, str(rows))
	m.pixels.fine = before
	var b: Battle = m.battle
	var h: Squad = m.mission.spawn.call("hare", m.terrain.start + Vector2(4, 2), 0.3)
	_sim(m, 0.5)
	_check("Zwei Hasen, zwei Tiere", h.men == 2 and b.critters.size() == 2 and b.critters.all(func(c: Critter) -> bool: return c.visible))
	_check("Fuchs zieht los, Kauz bleibt", b.critter(h, "fox").send(h.pos + Vector2(20, 0)))
	_sim(m, 1.0)
	_check("Nur der Fuchs ist unterwegs", b.critter(h, "owl").state == Critter.HOME and b.critter(h, "fox").state != Critter.HOME)
	h.hurt(41.0)
	_sim(m, 0.15)
	_check("Ein Hase weniger, ein Tier weniger", h.men == 1 and h.pets.size() == 1 and b.critters.size() == 1, str(h.pets))
	h.heal(100.0)
	_sim(m, 0.15)
	_check("Geheilt sind beide zurueck", h.men == 2 and b.critters.size() == 2)
	m.start()
	m.manual = false


## Wo sich zwei Spielstaende unterscheiden.
func _differ(a: Variant, b: Variant, at: String) -> PackedStringArray:
	var out := PackedStringArray()
	if typeof(a) != typeof(b):
		out.append(at)
	elif a is Dictionary:
		for k: Variant in a:
			out.append_array(_differ(a[k], b.get(k), at + "." + str(k)))
		for k: Variant in b:
			if k not in a:
				out.append(at + ".+" + str(k))
	elif a is Array:
		if a.size() != b.size():
			out.append(at + ".size")
		else:
			for i in a.size():
				out.append_array(_differ(a[i], b[i], at + "[%d]" % i))
	elif a != b and not (a is float and (is_nan(a) and is_nan(b) or absf(a - b) < 0.001)):
		out.append(at)
	return out


## Speichern und Laden. Liefert false, solange der Kartenwechsel noch aussteht.
func _saving(m: Node) -> bool:
	m.manual = true
	if Story._now.has("probe"):
		if not Story._now.has("probe_laden"):
			Story._now["probe_laden"] = true
			m._load("2")
			return false
		_check("Laden aus einer anderen Mission", Levels.current == Story._now["probe"] and is_equal_approx(m.mission.clock, Story._now["probe_uhr"]) and m.paused and not m.hud.title.visible)
		m.paused = false
		_sim(m, 5.0)
		_check("Geladene Mission laeuft", m.mission.over or m.mission.clock > Story._now["probe_uhr"] + 4.0)
		_wipe()
		return true
	_wipe()
	TranslationServer.set_locale("de")
	m.start()
	_check("Ohne Spielstand kein Laden", not SaveGame.any())
	get_window().size = Vector2i(930, 378)
	if Levels.current == 0:
		# Moeglichst viele verschiedene Zustaende auf einmal
		var v: Village = m.mission.villages[1]
		v.side = Squad.GOOD
		m.mission.enter(m.mission.captain(), v)
		v.folk = 72.0
		_check("Ausbildung vor dem Speichern", m.mission.recruit(v, "archer") and m.mission.recruit(v, "hare"))
		_sim(m, 14.0)
		var at: Vector2 = m.terrain.start
		var hare: Squad = m.mission.spawn.call("hare", at, 0.0)
		var bow: Squad = m.mission.spawn.call("archer", at + Vector2(0, 8), 0.0)
		var crew: Squad = m.mission.spawn.call("engineer", at + Vector2(8, 8), 0.0)
		var wolf: Squad = m.mission.spawn.call("wolf", at + Vector2(-8, 8), 0.0)
		wolf.hurt(60.0)
		_sim(m, 0.3)
		m.battle._raise(crew)
		m.battle.outposts[0].climb(bow)
		m.battle.outposts[0].strength = 0.6
		m.battle.critter(hare, "fox").send(hare.pos + Vector2(30, 0))
		m.groups[1] = [bow, hare]
		wolf.use_skill()
		_sim(m, 1.0)
	else:
		_sim(m, 75.0)
	_check("Speichern", SaveGame.write("2", m) and SaveGame.head("2")["level"] == Levels.current and SaveGame.any())
	var a: Dictionary = SaveGame.read("2")["body"]
	_sim(m, 20.0)
	m._load("2")
	var off := _differ(a, SaveGame._collect(m), "")
	_check("Gleicher Stand nach dem Laden", off.is_empty(), ", ".join(off.slice(0, 8)))
	_check("Geladen wartet in der Pause", m.paused)
	m.paused = false
	_sim(m, 40.0)
	_check("Laeuft nach dem Laden weiter", m.mission.over or m.mission.clock > a["mission"]["clock"] + 30.0)
	m.start()
	m.manual = false
	await _wait(0.3)
	m._back()
	_check("Zurueck-Taste pausiert zuerst", m.paused and not m.hud.saves.visible)
	await _wait(0.1)
	_check("Pausenmenue passt", m.hud.pause_menu.visible and m.hud.pause_menu.get_global_rect().end.y <= 378 and m.hud.save_button.is_visible_in_tree())
	await _shot("pausenmenue")
	m._back()
	_check("Danach die Frage vor dem Verlassen", m.hud.saves.visible and not m.hud.title.visible)
	m.hud.saves.rows[0].pressed.emit()
	await _wait(0.1)
	_check("Liste passt", m.hud.saves.back.get_global_rect().end.y <= 378, str(m.hud.saves.back.get_global_rect().end))
	var old: float = SaveGame.head("2")["clock"]
	m.hud.saves.rows[1].pressed.emit()
	_check("Rueckfrage vor dem Ueberschreiben", m.hud.saves.visible and m.hud.saves._sure == "2" and is_equal_approx(SaveGame.head("2")["clock"], old))
	await _shot("ueberschreiben")
	m.hud.saves.rows[0].pressed.emit()
	_check("Speichert und geht ins Hauptmenue", m.hud.title.visible and not SaveGame.head("1").is_empty())
	_check("Laden im Hauptmenue", not m.hud.title.load_button.disabled)
	var f := FileAccess.open("user://spielstand_3.sav", FileAccess.WRITE)
	f.store_string("Unsinn, kein Spielstand")
	f.close()
	_check("Kaputte Datei gilt als leer", SaveGame.head("3").is_empty() and SaveGame.read("3").is_empty())
	Story._now["probe"] = Levels.current
	Story._now["probe_uhr"] = old
	Levels.current = 0 if Levels.current == 2 else 2
	get_tree().reload_current_scene()
	return false


func _wipe() -> void:
	for file in DirAccess.get_files_at("user://"):
		if file.begins_with("spielstand_"):
			DirAccess.remove_absolute("user://" + file)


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

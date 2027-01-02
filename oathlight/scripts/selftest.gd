extends Node
## Selbsttest am PC: Godot mit "-- --test <Ordner>" starten.

const GROW := Levels.GROW

var _dir := ""
var pilot := Autoplay.new() # der Testspieler


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	_dir = a[a.find("--test") + 1]
	await _wait(0.6)
	if "--laden" in a:
		if not await _loading(get_parent()):
			return # die Karte wird gewechselt, danach geht es hier weiter
	elif "--switch" in a and Levels.current == 0:
		# Laedt die Szene neu, danach laeuft dieser Test in Mission 3 weiter
		get_parent()._open_menu()
		get_parent()._play(2)
		return
	elif "--switch" in a:
		await _wait(1.0)
		_check("Missionswechsel", get_parent().mission.wagons.size() == 3 and not get_parent().hud.choice.visible)
	elif "--speichern" in a:
		if not await _saving(get_parent()):
			return # die Karte wird gewechselt, danach geht es hier weiter
	else:
		await _run()
	get_tree().quit()


## Schaut dem Ladebildschirm zu, auch ueber den Wechsel der Karte hinweg.
class Watcher extends Node:
	var frames := 0
	var worst := 0
	var where := 0.0 # dort war die laengste Pause
	var last := 0
	var parts: Array[float] = []
	var shots := 0
	var dir := ""

	func _process(_delta: float) -> void:
		var now := Time.get_ticks_msec()
		if Veil.up():
			frames += 1
			if last > 0:
				if now - last > worst:
					where = Veil._it.part
				worst = maxi(worst, now - last)
			parts.append(Veil._it.part)
			if DisplayServer.get_name() != "headless" and Veil._it._shown > shots * 0.3 + 0.1 and shots < 3:
				shots += 1
				get_viewport().get_texture().get_image().save_png(dir.path_join("laden%d.png" % shots))
		last = now if Veil.up() else 0


## Ladebildschirm: Start, Weltkarte, neue Mission. Er bewegt sich, haelt das Spiel an und verschwindet wieder.
func _loading(m: Node) -> bool:
	if not get_tree().root.has_node("Waechter"):
		_check("Das Spiel ist nach dem Laden bereit", not m.loading and m.can_process() and m.hud.title.visible == false)
		await _until(func() -> bool: return not is_instance_valid(Veil._it))
		_check("Der Ladebildschirm verschwindet", not is_instance_valid(Veil._it))
		var w := Watcher.new()
		w.name = "Waechter"
		w.dir = _dir
		get_tree().root.add_child(w)
		m._open_menu()
		_check("Weltkarte wird hinter ihm gebaut", Veil.up() and not m.hud.choice.visible)
		await _until(func() -> bool: return m.hud.choice.visible and not is_instance_valid(Veil._it))
		_check("Danach ist sie da", m.hud.choice.visible and not is_instance_valid(Veil._it))
		w.frames = 0
		w.worst = 0
		w.parts.clear()
		w.shots = 0
		m._play(2)
		_check("Beim Missionsstart deckt er zu", Veil.up() and m.loading)
		m._back() if not m.loading else m.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
		_check("Zurueck-Taste tut solange nichts", m.loading and not m.hud.title.visible)
		return false
	var w: Watcher = get_tree().root.get_node("Waechter")
	_check("Neue Karte ist geladen", Levels.current == 2 and m.mission.wagons.size() == 3 and not m.loading)
	_check("Er bewegt sich beim Laden", w.frames > 25 and w.worst < 700, "%d Bilder, laengste Pause %d ms bei %.2f" % [w.frames, w.worst, w.where])
	var up := true
	for i in w.parts.size() - 1:
		up = up and w.parts[i + 1] >= w.parts[i]
	_check("Der Fortschritt laeuft nur vorwaerts", up and w.parts[-1] > 0.9)
	await _until(func() -> bool: return not is_instance_valid(Veil._it))
	_check("Danach laeuft die Kamerafahrt", m.intro.visible and not is_instance_valid(Veil._it))
	_check("Die Karte wird gezeichnet", m.pixels.on or not get_viewport().disable_3d)
	await _shot("laden_fertig")
	# In Haeppchen gebaut kommt dieselbe Karte heraus
	var t := Terrain.new()
	add_child(t)
	_check("Karte ist dieselbe wie ohne Pausen", t.heights == m.terrain.heights and t._road == m.terrain._road and t._forest == m.terrain._forest and t._worn == m.terrain._worn and t._cliff == m.terrain._cliff, str([t.heights == m.terrain.heights, t._road == m.terrain._road, t._forest == m.terrain._forest, t._worn == m.terrain._worn, t._cliff == m.terrain._cliff]))
	t.queue_free()
	w.queue_free()
	return true


func _wait(t: float) -> void:
	await get_tree().create_timer(t).timeout


## Wartet, bis etwas eintritt, hoechstens zehn Sekunden.
func _until(done: Callable) -> void:
	for i in 100:
		if done.call():
			return
		await _wait(0.1)


func _touch(p: Vector2, down: bool, i := 0) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = p
	e.pressed = down
	Input.parse_input_event(e)
	await get_tree().process_frame
	await get_tree().process_frame


func _key(code: Key, secs := 0.05) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		Input.parse_input_event(e)
		await _wait(secs)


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


## Der Felswall am Rand: nichts Wichtiges steht dahinter, und niemand kommt hinauf
func _rim(m: Node) -> void:
	var t: Terrain = m.terrain
	var out := []
	for s: Squad in m.squads:
		if t.beyond(s.pos) > -1.0:
			out.append(s.kind)
	for p: Vector2 in t.places + [t.start]:
		if t.beyond(p) > -12.0:
			out.append(p)
	if t.castle == null:
		for road: Array in t.level["roads"]:
			for p: Vector2 in road:
				if t.beyond(p) > -2.0:
					out.append(p)
	_check("Alles Wichtige liegt im Feld", out.is_empty(), str(out))
	var gaps := 0
	for i in 160:
		var p := Vector2.from_angle(i * TAU / 160.0) * 100.0
		while t.beyond(p) < 1.6:
			p *= 1.004
		if t.walkable(p) and t.castle == null:
			gaps += 1
	_check("Rand ist dicht, Ecken sind rund", gaps == 0 and t.beyond(Vector2.ONE * (Terrain.HALF - 10.0)) > 3.0, str(gaps))


func _run() -> void:
	var m := get_parent()
	TranslationServer.set_locale("de")
	m.start()
	_rim(m)
	if "--karte" in OS.get_cmdline_user_args():
		_map(m)
	elif "--zaunfilm" in OS.get_cmdline_user_args():
		await _palisade_film(m)
	elif "--zaun" in OS.get_cmdline_user_args():
		await _palisade(m)
	elif "--kroeten" in OS.get_cmdline_user_args():
		await _toads(m)
	elif "--kroetenfilm" in OS.get_cmdline_user_args():
		await _toad_film(m)
	elif "--rollfilm" in OS.get_cmdline_user_args():
		await _belfry_film(m)
	elif "--rollturm" in OS.get_cmdline_user_args():
		await _belfry(m)
	elif "--sturm" in OS.get_cmdline_user_args():
		await _storming(m)
	elif "--rettungfilm" in OS.get_cmdline_user_args():
		await _rescue_film(m)
	elif "--rettung" in OS.get_cmdline_user_args():
		await _rescue(m)
	elif "--talfilm" in OS.get_cmdline_user_args():
		await _valley_film(m)
	elif "--spar" in OS.get_cmdline_user_args():
		await _thrift(m)
	elif "--messen" in OS.get_cmdline_user_args():
		await _measure(m)
	elif "--erwecker" in OS.get_cmdline_user_args():
		await _rebirth(m)
	elif "--tal" in OS.get_cmdline_user_args():
		await _valley(m)
	elif "--erzaehlt" in OS.get_cmdline_user_args():
		await _told(m)
	elif "--dorf" in OS.get_cmdline_user_args():
		await _claims(m)
	elif "--jagd" in OS.get_cmdline_user_args():
		await _chase(m)
	elif "--esse" in OS.get_cmdline_user_args():
		await _smithy(m)
	elif "--salz" in OS.get_cmdline_user_args():
		await _salt(m)
	elif "--moor" in OS.get_cmdline_user_args():
		await _swamp(m)
	elif "--feste" in OS.get_cmdline_user_args():
		await _keep(m)
	elif "--ziele" in OS.get_cmdline_user_args():
		await _aims(m)
	elif "--uebung" in OS.get_cmdline_user_args():
		await _taught(m)
	elif "--posten" in OS.get_cmdline_user_args():
		await _posts(m)
	elif "--automodus" in OS.get_cmdline_user_args():
		await _auto(m)
	elif "--bot" in OS.get_cmdline_user_args():
		await _bot(m)
	elif "--flacker" in OS.get_cmdline_user_args():
		await _flicker(m)
	elif "--weather" in OS.get_cmdline_user_args():
		await _weather(m)
	elif "--bauen" in OS.get_cmdline_user_args():
		await _planning(m)
	elif "--titelflug" in OS.get_cmdline_user_args():
		await _title_tour(m)
	elif "--aussehen" in OS.get_cmdline_user_args():
		await _outfits(m)
	elif "--neu" in OS.get_cmdline_user_args():
		await _news(m)
	elif "--rundgang" in OS.get_cmdline_user_args():
		await _walkabout(m)
	elif "--hof" in OS.get_cmdline_user_args():
		m.manual = true
		Gfx.apply(2, m.terrain, m.pixels)
		for i in 20:
			await get_tree().process_frame
		await _yard_views(m)
		Gfx.apply(Gfx.stored(), m.terrain, m.pixels)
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


## Zwei gleich grosse Gruppen weit auseinander: Die Kamera entscheidet sich, statt dazwischen zu haengen
func _two_fights(m: Node) -> void:
	var bot: Autoplay = m.pilot
	var men := bot.army(m.battle)
	if men.size() < 4:
		return
	men = men.slice(0, 4)
	var was := men.map(func(s: Squad) -> Vector2: return s.pos)
	for i in 4:
		men[i].fighting = true
		men[i].pos = Vector2(-90 + 180 * (i / 2), 0) + Vector2(i % 2 * 4, 0)
	var eye: Vector3 = m.cam.target
	m.cam.target = Vector3(-20, 0, 0)
	for i in 80:
		men.reverse()
		men[i % 4].pos += Vector2(0.1, 0)
		bot._film(m, 0.1)
	_check("Automodus: Zwei Kaempfe zugleich, die Kamera bleibt bei einem", absf(absf(m.cam.target.x) - 88.0) < 12.0, str(m.cam.target))
	for i in 4:
		men[i].fighting = false
	for s: Squad in men:
		s.pos = was[men.find(s)]
	m.cam.target = eye


## Der Automodus im echten Ablauf, mit Gespraechen und Belohnungen, nur schneller
func _auto(m: Node) -> void:
	var ms: Mission = m.mission
	var bot: Autoplay = m.pilot
	_two_fights(m)
	m.manual = false
	Autoplay.on = true
	Engine.time_scale = 10.0
	var t := Time.get_ticks_msec()
	var cards := 0
	var up := false
	var far := 0.0
	var shots := 0
	var freed := false
	while not ms.over and Time.get_ticks_msec() - t < 145000:
		await get_tree().process_frame
		var now: bool = m.hud.story.visible or m.hud.boons.visible
		if now and not up:
			cards += 1
			print("  Fenster %d bei %d s: %s" % [cards, ms.clock, "Belohnung" if m.hud.boons.visible else ms.topic])
		up = now
		if not up and bot.view_t <= 0.0 and bot.focus(m) != Vector2.INF:
			far = lerpf(far, Vector2(m.cam.target.x, m.cam.target.z).distance_to(bot.focus(m)), 0.01)
		if ms.clock > 60.0 + shots * 150.0 and shots < 4 and not now and DisplayServer.get_name() != "headless":
			shots += 1
			await _shot("auto_%d_%d" % [ms.level["seed"], shots])
		if not freed and ms.clock > 90.0 and not now and not m.intro.visible:
			freed = true
			Autoplay.on = false
			await get_tree().process_frame
			await get_tree().process_frame
			var turn: float = bot.beat
			var view: Vector3 = m.cam.target
			for i in 30:
				await get_tree().process_frame
			_check("Automodus: Abgeschaltet gibt er keine Befehle mehr", bot.beat == turn and Vector2(m.cam.target.x - view.x, m.cam.target.z - view.z).length() < 0.5, "%.2f %.2f, %s" % [bot.beat, turn, m.cam.target - view])
			_check("Automodus: Danach haengt kein Anfuehrer an alten Befehlen", not ms.leaders().any(func(l: Squad) -> bool: return l.hold))
			Autoplay.on = true
		if ms.level["kind"] == "waves" and cards >= 3:
			break
	print("  Stand: %d s, ausgebildet %d, Fenster %d, Abstand der Kamera %.0f m, gewonnen %s" % [ms.clock, bot.trained, cards, far, ms.won])
	_check("Automodus: Der Computer spielt selbst", bot.trained > 2 or ms.won)
	_check("Automodus: Die Kamera folgt ihm", far < 60.0, "%.0f m" % far)
	_check("Automodus: Kein Fenster bleibt offen", not up or m.hud.boons.visible)
	if ms.level["kind"] != "waves":
		_check("Automodus: Er gewinnt oder spielt noch", ms.won or not ms.over)
	Engine.time_scale = 1.0
	Autoplay.on = false


func _look(m: Node, p: Vector2, dist: float, name: String) -> void:
	m.cam.look_to(p)
	m.cam.dist = dist
	await get_tree().process_frame
	await get_tree().process_frame
	await _shot(name)


func _sim(m: Node, secs: float) -> void:
	for i in int(secs * 20.0):
		m.advance(0.05)
	m.hud.bars.squads = m.battle.squads
	m.hud.map.squads = m.battle.squads


## Kurzer Film der Testecke: Einzelbilder nach _dir/film, daraus macht ffmpeg ein Video
var _reel := 0
var _cut := []


func _film(m: Node, secs: float, speed: float, from: Vector2, to: Vector2, near: float, far: float, words: String) -> void:
	var many := int(secs * 20.0)
	_cut.append("%d|%d|%s" % [_reel, _reel + many, words])
	for i in many:
		for k in int(speed):
			m.advance(0.05)
		m.hud.bars.squads = m.battle.squads
		m.hud.map.squads = m.battle.squads
		var part := smoothstep(0.0, 1.0, float(i) / many)
		m.cam.look_to(from.lerp(to, part))
		m.cam.dist = lerpf(near, far, part)
		m.hud.hint.text = ""
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(_dir.path_join("film/%05d.jpg" % _reel), 0.93)
		_reel += 1


func _palisade_film(m: Node) -> void:
	DirAccess.make_dir_recursive_absolute(_dir.path_join("film"))
	var b: Battle = m.battle
	var ms: Mission = m.mission
	var r: Rampart = m.terrain.rampart
	var g := r.gates[0]
	var west := r.gates[1]
	var v := ms.fort()
	Hud.metered = false
	m.manual = true
	m.weather.visible = false
	var of := func(kinds: Array) -> Array: return b.squads.filter(func(s: Squad) -> bool: return s.side == Squad.GOOD and s.kind in kinds)
	var send := func(kinds: Array, to: Vector2) -> void:
		m._choose(of.call(kinds))
		m._send(to)
		m._choose([])
	# Anmarsch: Schuetzen und Fusstruppen bis vor das Tor
	send.call(["guard", "spear"], g.at + Vector2(0, 26))
	send.call(["archer", "captain", "engineer"], g.at + Vector2(0, 34))
	_sim(m, 16.0)
	await _film(m, 5.0, 2.0, g.at + Vector2(0, 14), g.at + Vector2(0, 2), 74.0, 62.0, "Der Außenposten der Horde: Schützen stehen oben auf dem Zaun")
	m._choose(of.call(["ram"]))
	m._tap_door(g)
	m._choose([])
	send.call(["archer"], g.at + Vector2(-4, 15))
	await _film(m, 6.0, 4.0, g.at + Vector2(0, 2), g.at + Vector2(0, 2), 62.0, 50.0, "Der Rammbock bricht das Tor auf")
	for i in 90:
		if g.broken:
			break
		await _film(m, 0.5, 4.0, g.at + Vector2(0, 2), g.at + Vector2(0, 2), 50.0, 50.0, "Der Rammbock bricht das Tor auf")
	send.call(["guard", "spear", "captain"], r.at + Vector2(0, 8))
	await _film(m, 7.0, 2.0, g.at + Vector2(0, 2), r.at + Vector2(0, 10), 50.0, 56.0, "Das Tor ist offen, der Kampf geht im Hof weiter")
	# Den Rest der Eroberung ueberspringen
	for i in 200:
		var foes := b.squads.filter(func(s: Squad) -> bool: return s.side == Squad.EVIL and s.within)
		if foes.is_empty():
			break
		for s: Squad in of.call(["guard", "spear", "captain", "archer"]):
			if s.foe == null and not s.fighting and s.path.is_empty():
				m._choose([s])
				m._send(foes[0].pos)
		m._choose([])
		_sim(m, 1.0)
	print("FILM Hof leer ", b.squads.map(func(s: Squad) -> String: return "%s%d %d" % [s.kind, s.side, s.men]))
	m._choose(of.call(["guard", "spear", "ram"]))
	m._tap_village(v)
	m._choose([])
	for i in 150:
		if v.side == Village.NONE:
			break
		_sim(m, 1.0)
	send.call(["engineer"], v.post)
	for i in 90:
		if v.side == Squad.GOOD:
			break
		_sim(m, 1.0)
	print("FILM Lager ", v.side, " ", ms.phase)
	ms.timer = 200.0
	send.call(["engineer"], g.at - g.out * 20.0)
	_sim(m, 14.0)
	m._tap_gate(g)
	await _film(m, 4.0, 2.0, r.at + Vector2(0, 0), g.at + Vector2(0, -2), 66.0, 46.0, "Erobert! Ein Hammer zeigt, was kaputt ist")
	for i in 60:
		if g.hp >= g.full:
			break
		await _film(m, 0.5, 6.0, g.at + Vector2(0, -2), g.at + Vector2(0, -2), 46.0, 46.0, "Nur Pioniere können das Tor reparieren")
	send.call(["archer"], r.at + Vector2(-13, 32))
	await _film(m, 6.0, 4.0, g.at + Vector2(-8, -6), g.at + Vector2(-10, -4), 46.0, 44.0, "Eigene Schützen steigen auf den Zaun")
	_sim(m, 14.0)
	var foot: Array = of.call(["guard", "spear"])
	for i in foot.size():
		m._choose([foot[i]])
		m._send(r.at + [Vector2(2, 16), Vector2(-24, 1), Vector2(-22, -8)][i])
	send.call(["captain", "healer"], r.at + Vector2(-10, 12))
	_sim(m, 12.0)
	ms.timer = 0.05
	_sim(m, 24.0)
	await _film(m, 6.0, 4.0, west.at, west.at, 58.0, 54.0, "Gegenangriff! Jetzt schlägt die Horde auf euer Tor ein")
	await _film(m, 9.0, 4.0, g.at + Vector2(-4, 6), g.at + Vector2(-4, 4), 58.0, 50.0, "Von oben schießen, unten das Tor halten")
	await _film(m, 6.0, 4.0, west.at + Vector2(8, 0), west.at + Vector2(12, 0), 56.0, 56.0, "Bricht ein Tor, haltet ihr die Lücke")
	print("FILM Ende ", ms.status(), " ", ms.over, " ", ms.won)
	var f := FileAccess.open(_dir.path_join("film/schnitt.txt"), FileAccess.WRITE)
	f.store_string("\n".join(_cut))


## Aussenposten: Laufgang, Tor aufbrechen, einnehmen, reparieren, verteidigen
func _palisade(m: Node) -> void:
	var b: Battle = m.battle
	var ms: Mission = m.mission
	var t: Terrain = m.terrain
	var r := t.rampart
	m.manual = true
	m.weather.visible = false
	await _look(m, r.at, 95.0, "zaun_ganz")
	await _look(m, r.gates[0].at, 48.0, "zaun_tor")
	var holes := 0
	for i in 720:
		var way := Vector2.from_angle(i * TAU / 720.0)
		var free := true
		for k in 90:
			free = free and (not t.grid.is_point_solid(t.cell_of(r.at + way * (30.0 + k * 0.3))))
		if free and not r.gates.any(func(g: Gate) -> bool: return (r.at + way * 34.0).distance_to(g.at) < 13.0):
			holes += 1
	_check("Der Zaun hat keine Luecken", holes == 0, str(holes))
	_check("Laufgang ist hoch und begehbar", t.height(-18, r.at.y + 34 - 4.8) > 4.5 and t.walkable(Vector2(-18, r.at.y + 34 - 4.8)))
	var up := t.find_path(r.at + Vector2(12, 20), r.settle(r.at + Vector2(28, 26)), false)
	_check("Vom Hof fuehrt eine Rampe hinauf", not up.is_empty() and up[-1].distance_to(r.settle(r.at + Vector2(28, 26))) < 2.0, str(up))
	_sim(m, 0.1)
	var foes := b.squads.filter(func(s: Squad) -> bool: return s.side == Squad.EVIL and s.within)
	_check("Besatzung steht drin, Schuetzen oben", foes.size() == 7 and foes.filter(func(s: Squad) -> bool: return b.ground(s) > 4.5).size() == 3, str(foes.map(func(s: Squad) -> String: return "%s %.1f" % [s.kind, b.ground(s)])))
	# Ohne Rammbock gegen das Tor
	var g := r.gates[0]
	var men: Squad = b.squads.filter(func(s: Squad) -> bool: return s.kind == "guard")[0]
	var ram: Squad = b.squads.filter(func(s: Squad) -> bool: return s.kind == "ram")[0]
	for s in b.squads.filter(func(o: Squad) -> bool: return o.side == Squad.EVIL):
		s.truce = Squad.PEACE
	m._choose([men])
	m._tap_door(g)
	_sim(m, 32.0)
	_check("Schildtraeger schlagen auf das Tor ein", men.breach == g and g.hp < g.full, "%.0f von %.0f, Tiefe %.1f" % [g.hp, g.full, g.depth(men.pos)])
	_check("Niemand kommt durch das geschlossene Tor", not men.within)
	var slow := g.hp
	_sim(m, 5.0)
	slow -= g.hp
	m._choose([ram])
	m._tap_door(g)
	_sim(m, 26.0)
	var was := g.hp
	_sim(m, 5.0)
	_check("Rammbock ist viel schneller", was - g.hp > slow * 2.5, "%.0f statt %.0f in 5 s" % [was - g.hp, slow])
	await _look(m, g.at, 44.0, "zaun_ramme")
	for i in 60:
		if g.broken:
			break
		_sim(m, 1.0)
	_check("Das Tor bricht", g.broken)
	_sim(m, 12.0)
	_check("Danach geht es von selbst hinein", men.within and ram.within, "%s %s" % [men.pos, ram.pos])
	await _look(m, g.at, 48.0, "zaun_bruch")
	# Einnehmen
	for s in b.squads.filter(func(o: Squad) -> bool: return o.side == Squad.EVIL):
		s.hurt(s.hp + 1.0)
	_sim(m, 0.5)
	_check("Ein Tor heilt nicht von selbst", g.broken and g.hp <= 0.0)
	var v := ms.fort()
	for s in b.squads:
		if s.kind in ["guard", "spear", "ram"] and s.side == Squad.GOOD:
			m._choose([s])
			m._tap_village(v)
	for i in 120:
		if v.side == Village.NONE:
			break
		_sim(m, 1.0)
	_check("Der Turm der Horde faellt", v.side == Village.NONE)
	var crew: Squad = b.squads.filter(func(s: Squad) -> bool: return s.kind == "engineer")[0]
	m._choose([crew])
	m._send(v.post)
	for i in 90:
		if v.side == Squad.GOOD:
			break
		_sim(m, 1.0)
	_check("Das Lager gehoert dem Bund, die Tore auch", v.side == Squad.GOOD and r.side == Squad.GOOD and ms.phase == "mend", "%s %s" % [v.side, ms.phase])
	# Reparieren und Schuetzen hinauf
	var bows := b.squads.filter(func(s: Squad) -> bool: return s.kind == "archer")
	m._choose(bows)
	m._send(r.at + Vector2(-15, 32))
	ms.timer = 130.0 # die Pruefung braucht laenger als ein Spieler
	m._choose([])
	m._tap_gate(g)
	_sim(m, 8.0)
	await _look(m, g.at, 44.0, "zaun_flicken")
	for i in 60:
		if g.hp >= g.full:
			break
		_sim(m, 1.0)
	_check("Pioniere machen das Tor wieder heil", g.hp >= g.full and not g.broken, "noch %.0f s bis zum Angriff" % ms.timer)
	_sim(m, 6.0)
	_check("Beide Schuetzentrupps stehen auf dem Laufgang", bows.all(func(s: Squad) -> bool: return r.on_walk(s.pos) and b.ground(s) > 4.5), str(bows.map(func(s: Squad) -> Vector2: return s.pos - r.at)))
	_check("Sie schauen nach draussen", bows.all(func(s: Squad) -> bool: return absf(angle_difference(s.yaw, r.outlook(s.pos))) < 0.2))
	await _look(m, r.at + Vector2(-10, 30), 44.0, "zaun_schuetzen")
	# Tuerme im Zaun: hinauf, oben bleiben, wieder herunter
	_check("Zu jedem Turm im Zaun fuehrt ein Weg", r.nests.size() == 7 and r.nests.all(func(n: Outpost) -> bool: return _ends(t, r.at, n.foot)), str(r.nests.filter(func(n: Outpost) -> bool: return not _ends(t, r.at, n.foot)).map(func(n: Outpost) -> Vector2: return n.at - r.at)))
	m._choose(bows)
	var up_there := r.nests[0]
	await _look(m, up_there.at, 46.0, "zaun_turm_frei")
	m._tap_nest(m.cam.unproject_position(up_there.position + Vector3(0, up_there.floor_y, 0)))
	_check("Ein Tipp auf den Turm schickt Schuetzen hinauf", bows.all(func(s: Squad) -> bool: return s.goal != null and s.goal.fixed) and bows[0].goal != bows[1].goal)
	_sim(m, 25.0)
	_check("Beide Trupps stehen in Tuermen, hoeher als der Laufgang", bows.all(func(s: Squad) -> bool: return s.post != null and s.post.fixed and s.post.crew == s and b.ground(s) > Rampart.TOP + 1.5), str(bows.map(func(s: Squad) -> float: return b.ground(s))))
	_check("Das Tor bleibt trotz Besatzung zu", g.shut())
	await _look(m, g.at, 44.0, "zaun_turm_besetzt")
	m._choose([bows[0]])
	m._tap_nest(m.cam.unproject_position(r.nests[4].position + Vector3(0, 8, 0)))
	var beside := r.nests[4].at
	bows[0].order(r.nests[4].foot)
	bows[0].goal = r.nests[4]
	_sim(m, 30.0)
	_check("Umzug in einen Turm im Zaun", bows[0].post == r.nests[4] and bows[0].pos == beside, str(bows[0].pos - r.at))
	await _look(m, beside, 46.0, "zaun_turm_ecke")
	var foe: Squad = m._spawn("goblin", bows[0].pos + (beside - r.at).normalized() * 20.0, 0.0)
	b.squads = m.squads.filter(func(s: Squad) -> bool: return not s.dead)
	var had := foe.hp
	_sim(m, 6.0)
	_check("Die Besatzung schiesst nach draussen und bleibt oben", foe.hp < had and bows[0].post == r.nests[4])
	foe.hurt(9999.0)
	bows[0].order(r.at + Vector2(-18, 29))
	_sim(m, 12.0)
	_check("Ein Marschbefehl holt sie herunter", bows[0].post == null and r.nests[4].crew == null and bows[0].pos.distance_to(r.at + Vector2(-18, 29)) < 4.0, str(bows[0].pos - r.at))
	bows[1].order(r.at + Vector2(-13, 29))
	_check("Eigene Trupps gehen durch das eigene Tor", _passes(m, men, g))
	# Aufstellung wie ein aufmerksamer Spieler: Fusstruppen hinter den Toren, ein Schuetzentrupp zur Westseite
	var foot := b.squads.filter(func(s: Squad) -> bool: return s.kind in ["guard", "spear"])
	for i in foot.size():
		m._choose([foot[i]])
		m._send(r.at + [Vector2(3, 18), Vector2(-24, 1), Vector2(-22, -8)][i])
	m._choose([bows[1]])
	m._send(r.at + Vector2(-34, 13))
	m._choose(b.squads.filter(func(s: Squad) -> bool: return s.kind in ["captain", "healer", "hare"]))
	m._send(r.at + Vector2(-14, 12))
	for i in 90:
		if ms.phase == "guard" or ms.over:
			break
		_sim(m, 1.0)
	_check("Der Gegenangriff kommt", ms.phase == "guard" and ms._storm_left() == 6)
	_sim(m, 24.0)
	await _look(m, g.at, 52.0, "zaun_sturm")
	var hurt := false
	for i in 320:
		_sim(m, 1.0)
		hurt = hurt or r.gates.any(func(o: Gate) -> bool: return o.hp < o.full)
		if ms.over:
			break
	_check("Die Horde beschaedigt ein Tor", hurt)
	_check("Der Aussenposten haelt", ms.over and ms.won, "%s, noch %s, eigene %s" % [ms.status(), str(b.squads.filter(func(s: Squad) -> bool: return s.side == Squad.EVIL).map(func(s: Squad) -> String: return "%s %s Ziel %s Weg %d Feind %s Tor %s drin %s Turm %s Kampf %.1f Flucht %.1f" % [s.kind, s.pos - r.at, s.home - r.at, s.path.size(), s.foe.kind if s.foe else "-", s.breach != null, s.within, s.post != null, s.combat_t, s.rout_t])), str(b.squads.filter(func(s: Squad) -> bool: return s.side == Squad.GOOD).map(func(s: Squad) -> String: return "%s%d %s" % [s.kind, s.men, Vector2i(s.pos - r.at)]))])
	# Speichern mit besetztem Turm
	m.start()
	b.squads = m.squads.filter(func(s: Squad) -> bool: return not s.dead)
	var bow: Squad = b.squads.filter(func(s: Squad) -> bool: return s.kind == "darkelf")[0]
	bow.order(r.nests[4].foot)
	bow.goal = r.nests[4]
	_sim(m, 40.0)
	_check("Auch die Horde besetzt einen Turm", bow.post == r.nests[4], str(bow.pos - r.at))
	var kept: Dictionary = SaveGame._collect(m)
	m.start()
	_check("Neustart leert die Tuerme", r.nests.all(func(n: Outpost) -> bool: return n.crew == null))
	SaveGame.apply(m, kept)
	var who := r.nests[4].crew
	_check("Besatzung steht nach dem Laden wieder oben", who != null and who.kind == "darkelf" and who.post == r.nests[4] and b.ground(who) > Rampart.TOP + 1.5)


## Kapitel 1: Burg mit drei Toren, Hilfe aus Bachweiler, Aldwins Feuer, Gegenangriff, Sieg und Niederlage
func _valley(m: Node) -> void:
	m.manual = true
	m.weather.visible = false
	var b: Battle = m.battle
	var ms: Mission = m.mission
	var t: Terrain = m.terrain
	var r := t.rampart
	var q := ms.reclaim
	var foes := func() -> Array: return b.squads.filter(func(s: Squad) -> bool: return s.side == Squad.EVIL and not s.dead)
	var clear := func() -> void:
		for s: Squad in foes.call():
			s.floor_hp = 0.0 # die Goblins vor Eichenhof sind anfangs geschuetzt
			s.hurt(99999.0)
		_sim(m, 0.2)
	var claim := func(v: Village, who: int) -> void:
		v.side = who
		v.look()
	var bach: Village = ms.villages.filter(func(v: Village) -> bool: return v.title == "Bachweiler")[0]
	_sim(m, 0.1)
	_check("Genug Trupps der Horde", foes.call().size() in range(34, 43), str(foes.call().size()))
	# Die Streife geht zwischen Lichtung und Strasse hin und her und greift an, wer ihr begegnet
	var round_trip: Array = foes.call().filter(func(s: Squad) -> bool: return s.has_meta("stroll"))
	_check("Eine Streife ist unterwegs", round_trip.size() == 1 and round_trip[0].beat.size() == 2)
	if round_trip.size() == 1:
		var watch: Squad = round_trip[0]
		var ends := watch.beat.duplicate()
		var seen := [false, false, false] # an der Strasse, wieder an der Lichtung, wieder an der Strasse
		var took := 0.0
		while took < 150.0 and not seen[2]:
			_sim(m, 0.5)
			took += 0.5
			if watch.pos.distance_to(ends[1]) < 5.0:
				seen[2 if seen[1] else 0] = true
			elif watch.pos.distance_to(ends[0]) < 5.0 and seen[0]:
				seen[1] = true
		_check("Die Streife pendelt", seen[2], "%s nach %.0f s, Weg %.0f m, %d Mann" % [seen, took, ends[0].distance_to(ends[1]), watch.men])
		var prey: Squad = _raise_at(m, "guard", t.clearing(ends[1] + Vector2(-16, 0)), 0.0)
		for i in 60:
			_sim(m, 0.5)
			if watch.combat_t > 0.0 and prey.combat_t > 0.0:
				break
		_check("Die Streife greift an", watch.combat_t > 0.0 and prey.combat_t > 0.0, "%.1f m" % watch.pos.distance_to(prey.pos))
		await _look(m, prey.pos, 46.0, "streife")
		prey.dead = true
		_sim(m, 0.1)
	_check("Die Burg ist gut besetzt", foes.call().filter(func(s: Squad) -> bool: return s.within).size() in range(8, 11), str(foes.call().filter(func(s: Squad) -> bool: return s.within).map(func(s: Squad) -> String: return s.kind)))
	var holes := 0
	for i in 720:
		var way := Vector2.from_angle(i * TAU / 720.0)
		var free := true
		for k in 90:
			free = free and (not t.grid.is_point_solid(t.cell_of(r.at + way * (30.0 + k * 0.3))))
		if free and not r.gates.any(func(g: Gate) -> bool: return absf(way.angle_to(g.at - r.at)) < 0.35):
			holes += 1
	_check("Der Zaun hat keine Luecken", holes == 0, str(holes))
	_check("Alle Tuerme sind zu erreichen", r.nests.size() == 7 and r.nests.all(func(n: Outpost) -> bool: return _ends(t, r.at, n.foot)), str(r.nests.filter(func(n: Outpost) -> bool: return not _ends(t, r.at, n.foot)).map(func(n: Outpost) -> Vector2: return n.at - r.at)))
	_check("Zu Aldwins Turm fuehrt ein Weg", t.find_path(t.start, q.at + Vector2(0, 7), false)[-1].distance_to(q.at) < 9.0)
	for g in r.gates:
		var by := t.find_path(g.at + g.out * 20.0, r.at, false)
		_check("Weg durch " + g.title, not by.is_empty() and g.crossed(g.at + g.out * 20.0, by))
	_check("Zwei Tore", r.gates.size() == 2)
	_check("Nur Volk des Flusstals", ["darkelf", "undead", "imp", "goblin", "orc"].all(func(k: String) -> bool: return ms._folk(k) in ["goblin", "orc", "slinger", "toad"]))
	_check("Eichenhof steht nur als Hilferuf bei den Zielen", ms.goals().filter(func(g: Array) -> bool: return "Eichenhof" in g[0]).size() == 1 and not ms.goals().any(func(g: Array) -> bool: return "Zuerst" in g[0]))
	# Steinkuppe ist verteidigt, die Schuetzen an der Furt treffen wirklich
	var rock: Village = ms.villages.filter(func(v: Village) -> bool: return v.title == "Steinkuppe")[0]
	_check("Steinkuppe wird verteidigt", foes.call().filter(func(s: Squad) -> bool: return s.pos.distance_to(rock.at) < 45.0 and not s.has_meta("lurk")).size() == 4)
	var ford: Vector2 = t.fords[0].at
	for s: Squad in foes.call().filter(func(s: Squad) -> bool: return s.kind == "slinger" and s.pos.distance_to(ford) < 40.0):
		_check("Der Huegel beherrscht die Furt", b.ground(s) > t.height(ford.x, ford.y) + Battle.UP and s.pos.distance_to(ford) < b.range_of(s) * b.downhill(s), "%.1f von %.1f m" % [s.pos.distance_to(ford), b.range_of(s) * b.downhill(s)])
	# Belagerungsturm und Geraet
	var smiths: Squad = b.squads.filter(func(s: Squad) -> bool: return s.kind == "engineer" and s.side == Squad.GOOD)[0]
	_check("Belagerungsturm im Angebot", b.crafts.offers(smiths).has("belfry"))
	_check("Keine Dunkelelfen im Tal", foes.call().all(func(s: Squad) -> bool: return s.kind != "darkelf") and foes.call().any(func(s: Squad) -> bool: return s.kind == "slinger"))
	var roller: Squad = b.crafts.spawn.call("belfry", t.clearing(t.start), 0.0)
	var sites := {}
	for i in 90:
		var spot := r.berth(r.at + Vector2.from_angle(i * TAU / 90.0) * 45.0)
		if not spot.is_empty() and spot[1] not in sites:
			var by := roller.way(spot[0] - spot[1] * 9.0)
			if not by.is_empty() and by[-1].distance_to(spot[0] - spot[1] * 9.0) < 5.0:
				sites[spot[1]] = spot[0]
	_check("Platz fuer den Belagerungsturm an mindestens zwei Seiten", sites.size() >= 2, str(sites))
	for spot: Vector2 in sites.values():
		await _look(m, spot, 60.0, "tal_platz_%d" % sites.values().find(spot))
	_check("Belagerungsturm meidet Baeume", _brushes(t, roller) == 0, "%d von 40 Wegen" % _brushes(t, roller))
	roller.hurt(roller.hp + 1.0)
	var pusher: Squad = b.crafts.spawn.call("hordram", t.clearing(t.start), 0.0)
	for i in 200:
		var glade := t.clearing(Vector2.from_angle(i * 2.4) * sqrt(i) * 11.0)
		if t.pocket(glade) and t.linked(pusher.pos, glade):
			var stop := t.halt(pusher.pos, glade)
			_check("Vor einer zugewachsenen Lichtung haelt er", t.roomy(stop) and not t.pocket(stop), "%s %s roomy %s pocket %s von %s" % [glade, stop, t.roomy(stop), t.pocket(stop), pusher.pos])
			break
	_check("Rammbock meidet Baeume", _brushes(t, pusher) == 0, "%d von 40 Wegen" % _brushes(t, pusher))
	pusher.hurt(pusher.hp + 1.0)
	_sim(m, 0.1)
	if DisplayServer.get_name() != "headless":
		await _look(m, r.at, 105.0, "tal_burg")
		await _look(m, r.at + Vector2(0, 40), 60.0, "tal_suedtor")
		await _look(m, r.at + Vector2(3, -58), 65.0, "tal_schleichweg")
		await _look(m, q.at, 45.0, "tal_turm_kalt")
		await _look(m, Vector2(30, 52), 75.0, "tal_furt")
		await _look(m, Vector2(22, -103), 75.0, "tal_bruecke")
	# Hilfe aus Bachweiler
	r.gates[0].hit(1.0)
	_sim(m, 0.1)
	var sent: Array = foes.call().filter(func(s: Squad) -> bool: return s.advance and not s.has_meta("stroll") and not s.has_meta("plight"))
	_check("Bachweiler schickt Hilfe", q.helps == 1 and sent.size() == 2, "%d, %d" % [q.helps, sent.size()])
	r.gates[0].hit(1.0)
	_sim(m, 1.0)
	_check("Nicht zweimal hintereinander", q.helps == 1)
	q.help_t = 0.0
	_sim(m, 0.1)
	_check("Die Hilfe hoert nicht auf, bis drei unterwegs sind", q.helps == 2, str(q.helps))
	await _lurkers(m)
	m.start()
	# Geliehene Schuetzen
	_sim(m, 6.0)
	var lent: Array = foes.call().filter(func(s: Squad) -> bool: return s.has_meta("lent"))
	_check("Drei Schuetzen aus Bachweiler auf den Tuermen", lent.size() == 3 and lent.all(func(s: Squad) -> bool: return s.post != null), str(lent.map(func(s: Squad) -> bool: return s.post != null)))
	# Der Hof ist leer gekaempft: Wer noch auf einem Turm steht, kommt herunter
	var lone: Squad = foes.call().filter(func(s: Squad) -> bool: return s.kind == "slinger" and s.within and not s.has_meta("lent"))[0]
	for s: Squad in foes.call():
		if s != lone and not s.has_meta("lent") and not s.has_meta("lurk"):
			s.hurt(1e9)
	_sim(m, 0.2)
	_check("Ohne Angreifer bleibt er stehen", lone.path.is_empty() and not lone.has_meta("jumped"))
	for k in 3:
		_raise_at(m, "guard", r.at + Vector2(4 * k, 16), 0.0)
	_sim(m, 0.2)
	_check("Der letzte Schuetze springt herunter", lone.has_meta("jumped") and lone.post == null and (lone.advance or lone.fighting), "%s %s" % [lone.post, lone.path.size()])
	claim.call(bach, Squad.GOOD)
	_sim(m, 30.0)
	_check("Gehoert Bachweiler dir, ziehen sie ab", not foes.call().any(func(s: Squad) -> bool: return s.has_meta("lent")))
	m.start()
	clear.call()
	claim.call(bach, Squad.GOOD)
	r.gates[0].hit(1.0)
	_sim(m, 0.2)
	_check("Ohne Bachweiler kommt keine Hilfe", q.helps == 0)
	# Aldwins Feuer erst nach der Eroberung, und nicht neben Feinden
	var lamp := ms.captain()
	if lamp.inside:
		ms.leave(lamp.inside)
	for i in 8:
		_put(lamp, q.at + Vector2(0, 7))
		_sim(m, 1.0)
	_check("Vor der Eroberung laesst sich das Feuer nicht anzuenden", not q.kindle() and not q.lit and q.stage == Reclaim.TAKE and lamp.pos.distance_to(q.at) < Reclaim.NEAR, "%s, %.1f m" % [q.lit, lamp.pos.distance_to(q.at)])
	claim.call(ms.fort(), Squad.GOOD)
	var guard := _raise_at(m, "goblin", q.at + Vector2(0, 14))
	_sim(m, 0.1)
	_check("Neben Feinden geht es auch danach nicht", not q.kindle() and not q.lit and q.stage == Reclaim.LIGHT)
	guard.hurt(guard.hp + 1.0)
	_sim(m, 0.5)
	_sim(m, 130.0)
	_check("Ohne Knopf bleibt es aus, und niemand greift an", not q.lit and q.stage == Reclaim.LIGHT and ms._storm_left() == 0)
	_check("Burg erobert, Tarin da, kein Feind: Der Knopf zuendet es an", q.ready_to_light() and q.kindle() and q.lit, "%s innen %s, %.1f m, Feinde %d" % [q.stage, lamp.inside, lamp.pos.distance_to(q.at), b.nearby(q.at, 16.0, Squad.EVIL)])
	m.start()
	clear.call()
	claim.call(bach, Squad.GOOD)
	# Eroberung: ein Tor ist danach immer kaputt, aber nur eines
	r.gates[1].hit(INF)
	claim.call(ms.fort(), Squad.GOOD)
	_sim(m, 0.2)
	_check("Ist schon ein Tor kaputt, bleibt das Suedtor heil", q.stage == Reclaim.LIGHT and not r.gates[0].broken and r.gates[1].broken)
	m.start()
	clear.call()
	claim.call(ms.fort(), Squad.GOOD)
	_sim(m, 0.2)
	_check("Die Goblins reissen das Suedtor ein", q.stage == Reclaim.LIGHT and r.gates[0].broken and not ms.over)
	_sim(m, 5.0)
	_check("Ohne Tarin bleibt der Turm kalt", not q.lit and not q._flame.visible)
	var c := ms.captain()
	if c.inside:
		ms.leave(c.inside)
	_put(c, q.at + Vector2(0, 22))
	c.order(q.at + Vector2(0, 7))
	var told := []
	var ear := func(id: String) -> void: told.append(id)
	ms.scene.connect(ear)
	for i in 200:
		m.advance(0.05)
		if q.ready_to_light():
			m._process(0.01)
			_check("Der Knopf erscheint", m.hud.fire.visible)
			if DisplayServer.get_name() != "headless":
				await _look(m, q.at, 45.0, "tal_knopf")
			m.hud.fire.pressed.emit()
			break
	ms.scene.disconnect(ear)
	_check("Tarin entzuendet das Feuer, Aldwin spricht", q.lit and q._flame.visible and told == ["aldwin"] and q.stage == Reclaim.MEND, str(told))
	q._process(3.0)
	if DisplayServer.get_name() != "headless":
		await _look(m, q.at, 45.0, "tal_turm_brennt")
		var shots := Story.scene("aldwin", ms)
		m.hud.visible = false
		m.intro.play({}, shots)
		m.manual = false
		for i in shots.size():
			await _wait(1.6)
			Sound.hush()
			await _wait(0.1)
			_check("Text passt %d" % i, m.intro._text.get_line_count() * m.intro._text.get_line_height() <= 92)
			await _shot("tal_aldwin_%d" % i)
			m.intro._next()
		if m.intro.visible:
			m.intro.finish()
		await _wait(0.2)
		m.manual = true
	# Speichern in der Pause
	var kept: PackedByteArray = var_to_bytes(SaveGame._collect(m))
	var rest := q.left
	m.start()
	_check("Neustart loescht das Feuer", not q.lit and not q._flame.visible and q.stage == Reclaim.TAKE)
	SaveGame.apply(m, bytes_to_var(kept))
	_check("Laden bringt Feuer und Frist zurueck", q.lit and q._flame.visible and q.stage == Reclaim.MEND and is_equal_approx(q.left, rest) and r.gates[0].broken)
	# Reparieren schafft ein Trupp in der Pause
	var crew: Squad = b.squads.filter(func(s: Squad) -> bool: return s.kind == "engineer")[0]
	_put(crew, r.gates[0].bench())
	q.stage = Reclaim.LIGHT # repariert wird in Ruhe vor dem Feuer
	_sim(m, 75.0)
	q.stage = Reclaim.MEND
	_sim(m, q.left - 1.0)
	_check("Ein Trupp Pioniere repariert das Tor", not r.gates[0].broken and r.gates[0].hp > r.gates[0].full * 0.9, "%.0f von %.0f" % [r.gates[0].hp, r.gates[0].full])
	_sim(m, 1.5)
	_check("Der Gegenangriff kommt von zwei Seiten", q.stage == Reclaim.GUARD and ms._storm_left() == ms.level["storm"]["kinds"].size() + ms.level["storm"]["west"].size(), str(ms._storm_left()))
	_sim(m, 60.0)
	_check("Beide Tore werden angegriffen", r.gates[0].hp < r.gates[0].full and r.gates[1].hp < r.gates[1].full, str(r.gates.map(func(g: Gate) -> int: return int(g.hp))))
	kept = var_to_bytes(SaveGame._collect(m))
	clear.call()
	_check("Abgewehrt heisst gewonnen", ms.over and ms.won)
	# Mit der Steinkuppe auf deiner Seite
	m.start()
	clear.call()
	claim.call(ms.fort(), Squad.GOOD)
	claim.call(rock, Squad.GOOD)
	_sim(m, 0.2)
	q.lit = true
	q.stage = Reclaim.MEND
	q.left = 0.05
	_sim(m, 0.2)
	var south: Vector2 = ms.level["storm"]["from"][0]
	_check("Steinkuppe haelt den Westen", ms._storm_left() == 10 and foes.call().all(func(s: Squad) -> bool: return s.pos.distance_to(south) < 50.0), str(ms._storm_left()))
	m.start()
	SaveGame.apply(m, bytes_to_var(kept))
	ms._destroy(ms.fort())
	_check("Faellt die Burg, ist es verloren", ms.over and not ms.won)


## Kapitel 1: Eichenhof retten, die umzingelten Zwerge, dazu Fuchs, Heiler und Unterhauptmann
func _rescue(m: Node) -> void:
	m.manual = true
	m.weather.visible = false
	var b: Battle = m.battle
	var ms: Mission = m.mission
	var t: Terrain = m.terrain
	var q := ms.reclaim.plight
	var v := q.home()
	var line := func(part: String) -> String: return str(q.crew(part).map(func(s: Squad) -> String: return "%s %d (%d%%)" % [s.kind, s.men, s.strength() * 100]))
	_check("Tarin beginnt mit zwei Trupps und Falk", ms.squads_of(Squad.GOOD) == 3 and ms.bote != null, str(b.squads.filter(func(s: Squad) -> bool: return s.side == Squad.GOOD).map(func(s: Squad) -> String: return s.kind)))
	_check("Das Ziel steht oben", "Eichenhof" in ms.goals()[0][0])
	if DisplayServer.get_name() != "headless":
		_sim(m, 8.0)
		await _look(m, v.post, 58.0, "rettung_kampf")
		await _look(m, ms.level["pinned"]["at"], 62.0, "rettung_zwerge")
		m.start()
	# Niemand hilft
	for i in 4:
		_sim(m, 14.5)
		print("  ohne Hilfe %d s: Freunde %s Goblins %s" % [ms.clock, line.call("friend"), line.call("foe")])
	_check("Eine Minute lang halten sie", q.stage == Plight.FIGHT and v.side == Village.NONE and q.crew("friend").size() == 2)
	var kept: PackedByteArray = var_to_bytes(SaveGame._collect(m))
	_sim(m, 4.0)
	_check("Ohne Hilfe faellt Eichenhof", q.stage == Plight.FALLEN and v.side == Squad.EVIL)
	_sim(m, 25.0)
	_check("Die Verbuendeten ueberleben den Rueckzug", q.crew("friend").size() == 2 and q.crew("friend").all(func(s: Squad) -> bool: return s.pos.distance_to(v.at) > 30.0), line.call("friend"))
	for s: Squad in q.crew("foe"):
		s.hurt(1e9)
	_sim(m, 0.2)
	_check("Auch dann schliessen sie sich an", q.stage == Plight.DONE and not b.squads.any(func(s: Squad) -> bool: return s.ally and not s.vigil) and b.squads.any(func(s: Squad) -> bool: return s.kind == "engineer" and not s.dead))
	m.start()
	SaveGame.apply(m, bytes_to_var(kept))
	_check("Laden mitten im Kampf", q.stage == Plight.FIGHT and q.left < 4.0 and q.crew("friend").size() == 2 and q.crew("foe").size() == 3 and q.crew("siege").size() == 4)
	# Gleich losmarschiert
	m.start()
	var mine: Array = b.squads.filter(func(s: Squad) -> bool: return s.side == Squad.GOOD and not s.ally)
	var men := 0
	for s: Squad in mine:
		men += s.men
	m._choose(mine.filter(func(s: Squad) -> bool: return s.kind != "herald"))
	m._send(q.crew("foe")[0].home)
	var there := -1.0
	for i in 2400:
		m.advance(0.05)
		if there < 0.0 and mine.any(func(s: Squad) -> bool: return s.fighting or s.combat_t > 0.0):
			there = ms.clock
			print("  im Kampf nach %d s: Freunde %s Goblins %s" % [there, line.call("friend"), line.call("foe")])
		if i % 200 == 0:
			for s: Squad in mine.filter(func(x: Squad) -> bool: return x.path.is_empty() and x.foe == null and x.kind in ["guard", "captain"]):
				if not q.crew("foe").is_empty():
					s.attack(q.crew("foe")[0])
		if q.stage == Plight.DONE:
			break
	var now := 0
	for s: Squad in mine:
		now += 0 if s.dead else s.men
	_check("Mit Hilfe ist Eichenhof gerettet", q.stage == Plight.DONE and v.side != Squad.EVIL, "nach %d s, Ankunft %d s, eigene Verluste %d von %d" % [ms.clock, there, men - now, men])
	_check("Starttruppe wie frueher", ["guard", "spear", "archer", "engineer"].all(func(k: String) -> bool: return b.squads.any(func(s: Squad) -> bool: return s.kind == k and not s.ally and not s.dead)), str(b.squads.filter(func(s: Squad) -> bool: return s.side == Squad.GOOD and not s.dead).map(func(s: Squad) -> String: return "%s %d" % [s.kind, s.men])))
	_sim(m, 40.0)
	_check("Die Pioniere bauen von selbst den Flaggenturm", v.side == Squad.GOOD)
	# Die Zwerge
	var dwarf: Squad = q.crew("pinned")[0]
	_check("Die Zwerge werden belagert, aber niemand greift an", dwarf.men == dwarf._full and q.crew("siege").size() == 4 and not q.woken)
	_put(ms.bote, dwarf.pos + Vector2(4, 0))
	_sim(m, 0.5)
	_check("Umzingelt kommen sie nicht mit", dwarf.vigil)
	_put(ms.bote, t.start)
	var bach: Village = ms.villages.filter(func(w: Village) -> bool: return w.title == "Bachweiler")[0]
	for s: Squad in b.squads:
		if s.side == Squad.EVIL and not s.has_meta("plight"):
			s.hurt(1e9)
	bach.side = Squad.GOOD
	bach.look()
	_sim(m, 0.2)
	_check("Bachweiler erzaehlt von ihnen", q.told and not q.woken and ms.pleas().any(func(p: Dictionary) -> bool: return p["at"].distance_to(dwarf.pos) < 2.0))
	var band: Array = [_raise_at(m, "guard", dwarf.pos + Vector2(-60, -14)), _raise_at(m, "archer", dwarf.pos + Vector2(-64, -8))]
	m._choose(band)
	band.append(_raise_at(m, "spear", dwarf.pos + Vector2(-66, 0)))
	band.append(_raise_at(m, "hunter", dwarf.pos + Vector2(-70, -14)))
	_sim(m, 20.0)
	_check("Die Horde wartet ringsum, tiefer als die Zwerge", q.crew("siege").all(func(s: Squad) -> bool: return s.pos.distance_to(dwarf.pos) > 18.0 and s.pos.distance_to(dwarf.pos) < 40.0 and t.height(dwarf.pos.x, dwarf.pos.y) > t.height(s.pos.x, s.pos.y) + 2.5), str(q.crew("siege").map(func(s: Squad) -> String: return "%s %s %.1f tiefer" % [s.kind, (s.pos - dwarf.pos).round(), t.height(dwarf.pos.x, dwarf.pos.y) - t.height(s.pos.x, s.pos.y)])))
	if DisplayServer.get_name() != "headless":
		await _look(m, dwarf.pos, 84.0, "rettung_huegel")
	m._choose(band)
	m._send(q.crew("siege")[0].pos)
	var most := 0
	for i in 4800:
		m.advance(0.05)
		most = maxi(most, q.crew("siege").filter(func(s: Squad) -> bool: return s.truce == Squad.NONE).size())
		if i % 200 == 199 and not q.freed:
			for s: Squad in band:
				var prey: Squad = q.crew("siege")[0]
				if not s.dead and s.foe == null and s.path.is_empty():
					if prey.truce == Squad.NONE:
						s.attack(prey)
					else:
						s.order(prey.pos)
		if q.freed:
			break
	print("  hoechstens %d zugleich wach, uebrig %s" % [most, str(band.map(func(s: Squad) -> int: return 0 if s.dead else s.men))])
	_check("Sind alle besiegt, sind die Zwerge frei und unverletzt", q.freed and dwarf.men == dwarf._full, "nach %d s, Zwerge %d von %d" % [ms.clock, dwarf.men, dwarf._full])
	_sim(m, 8.0)
	_check("Ohne Anfuehrer bleiben sie, wo sie sind", dwarf.vigil)
	_put(ms.bote, t.clearing(dwarf.pos + Vector2(-30, -4)))
	ms.bote.order(dwarf.pos + Vector2(-9, 0))
	_sim(m, 8.0)
	_check("Falk holt sie ab", not dwarf.ally and not dwarf.vigil and ms.goals().any(func(g: Array) -> bool: return g[1]))
	# Fuchs: Der Hase zieht weiter, der Fuchs bleibt
	for s: Squad in b.squads:
		if s.side == Squad.EVIL:
			s.hurt(1e9)
	var hare: Squad = b.squads.filter(func(s: Squad) -> bool: return s.kind == "hare")[0]
	_put(hare, t.start)
	_sim(m, 30.0)
	var fox := b.critter(hare, "fox")
	fox.send(t.start + Vector2(30, -30))
	_sim(m, 20.0)
	var force := fox.energy
	_put(hare, t.start + Vector2(0, -130))
	_sim(m, 20.0)
	_check("Der Fuchs bleibt, auch wenn der Hase weggeht", fox.state == Critter.WAIT and fox.energy >= force - 0.01, "%.0f und %.0f" % [force, fox.energy])
	_check("Er laesst sich weiterschicken", fox.send(fox.pos + Vector2(8, 0)))
	# Heiler: sucht selbst, auch weiter weg, und heilt schon im Gehen
	var medic: Squad = b.squads.filter(func(s: Squad) -> bool: return s.kind == "healer")[0]
	_put(medic, t.start)
	var sick := _raise_at(m, "guard", t.start + Vector2(45, -36))
	for s: Squad in b.squads:
		if s != sick:
			s.heal(1e9)
	sick.hurt(sick.cap() * 0.3)
	sick.hp = sick.cap() * 0.6
	sick.combat_t = 0.0
	_sim(m, 20.0)
	_check("Der Heiler geht von selbst 58 Meter weit", sick.health() > 0.75, "%.2f" % sick.health())
	sick.hp = sick.cap() * 0.4
	m._choose([sick, medic])
	m._send(t.start)
	_sim(m, 6.0)
	_check("Er heilt auch unterwegs", sick.health() > 0.44 and not medic.path.is_empty(), "%.2f" % sick.health())
	# Unterhauptmann: doppelt so lange Puste
	var runs := []
	for with: bool in [false, true]:
		var s := _raise_at(m, "guard", t.start + Vector2(40, -30))
		if with:
			_raise_at(m, "officer", s.pos + Vector2(6, 0))
		_sim(m, 0.1)
		s.running = true
		s.path = PackedVector2Array([s.pos + Vector2(0.1, 0)])
		var secs := 0.0
		while s.wind > 0.5 and secs < 60.0:
			s.running = true
			s.path = PackedVector2Array([s.pos + Vector2(0, 5)])
			s.pos = t.start + Vector2(40, -30)
			m.advance(0.05)
			secs += 0.05
		runs.append(secs)
		s.hurt(1e9)
	_check("Beim Unterhauptmann reicht die Puste doppelt so lange", runs[1] > runs[0] * 1.7, str(runs))


## Film vom neuen Anfang: Eichenhof, danach die Zwerge
func _rescue_film(m: Node) -> void:
	DirAccess.make_dir_recursive_absolute(_dir.path_join("film"))
	seed(7)
	var ms: Mission = m.mission
	var b: Battle = m.battle
	var q := ms.reclaim.plight
	Hud.metered = false
	m.manual = true
	m.weather.visible = false
	var shoot := func(secs: float, speed: int, eye: Callable, near: float, far: float, words: String) -> void:
		var many := int(secs * 20.0)
		_cut.append("%d|%d|%s" % [_reel, _reel + many, words])
		var at: Vector2 = eye.call()
		for i in many:
			for k in speed:
				m.advance(0.05)
			m.hud.bars.squads = b.squads
			m.hud.map.squads = b.squads
			at = at.lerp(eye.call(), 0.07)
			m.cam.look_to(at)
			m.cam.dist = lerpf(near, far, smoothstep(0.0, 1.0, float(i) / many))
			m.hud.hint.text = ""
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg(_dir.path_join("film/%05d.jpg" % _reel), 0.93)
			_reel += 1
	var c := ms.captain()
	var post := q.home().post
	var mine: Array = b.squads.filter(func(s: Squad) -> bool: return s.side == Squad.GOOD and not s.ally)
	_sim(m, 0.3)
	await shoot.call(4.0, 1, func() -> Vector2: return post + Vector2(0, -6), 56.0, 50.0, "Eichenhof wird angegriffen: Verbündete halten das Dorf")
	m._choose(mine)
	m._send(post + Vector2(-14, 0))
	m._choose([])
	await shoot.call(6.0, 2, func() -> Vector2: return c.pos, 44.0, 50.0, "Du startest mit Tarin, Falk und zwei Trupps")
	for i in 600:
		if mine.any(func(s: Squad) -> bool: return s.fighting):
			break
		m.advance(0.05)
	for s: Squad in mine:
		if s.kind in ["guard", "captain"] and not q.crew("foe").is_empty():
			s.attack(q.crew("foe")[0])
	await shoot.call(7.0, 1, func() -> Vector2: return post + Vector2(0, -6), 54.0, 48.0, "Hilf ihnen, bevor das Dorf fällt")
	for i in 1200:
		if q.stage == Plight.DONE:
			break
		if i % 40 == 0:
			for s: Squad in mine:
				if s.kind in ["guard", "captain", "archer"] and s.foe == null and not q.crew("foe").is_empty():
					s.attack(q.crew("foe")[0])
		m.advance(0.05)
	await shoot.call(6.0, 2, func() -> Vector2: return post, 50.0, 46.0, "Gerettet: Jetzt gehören sie dir und bauen den Flaggenturm")
	# Spaeter, hinter Bachweiler
	for s: Squad in b.squads:
		if s.side == Squad.EVIL and not s.has_meta("plight"):
			s.hurt(1e9)
	var dwarf: Squad = q.crew("pinned")[0]
	var band: Array = []
	for g: Array in [["guard", Vector2(-58, -12)], ["spear", Vector2(-62, -2)], ["archer", Vector2(-68, -8)], ["hunter", Vector2(-68, 2)]]:
		band.append(_raise_at(m, g[0], m.terrain.clearing(dwarf.pos + g[1])))
	_put(ms.bote, dwarf.pos + Vector2(-72, -4))
	_sim(m, 0.3)
	await shoot.call(3.5, 1, func() -> Vector2: return dwarf.pos, 62.0, 56.0, "Hinter Bachweiler: umzingelte Zwerge")
	m._choose(band)
	m._send(q.crew("siege")[0].pos)
	m._choose([])
	for i in 800:
		if q.woken:
			break
		m.advance(0.05)
	await shoot.call(7.0, 2, func() -> Vector2: return dwarf.pos + Vector2(-16, -4), 66.0, 58.0, "Vertreibe die Belagerer, die Zwerge kämpfen mit")
	for i in 3000:
		if q.freed:
			break
		if i % 60 == 0:
			for s: Squad in band:
				if not s.dead and s.foe == null and not q.crew("siege").is_empty():
					s.attack(q.crew("siege")[0])
		m.advance(0.05)
	_put(ms.bote, dwarf.pos + Vector2(-34, -4))
	ms.bote.order(dwarf.pos + Vector2(-9, 0))
	await shoot.call(7.0, 2, func() -> Vector2: return dwarf.pos + Vector2(-9, 0), 46.0, 42.0, "Falk holt sie ab, jetzt hören sie auf dich")
	print("FILM Ende ", q.stage, " ", q.freed, " ", dwarf.vigil)
	var f := FileAccess.open(_dir.path_join("film/schnitt.txt"), FileAccess.WRITE)
	f.store_string("\n".join(_cut))


## Automodus vor dem Zaun: Er baut Turm und Rammbock, deckt sie und stuermt erst durch das offene Tor
func _storming(m: Node) -> void:
	var ms: Mission = m.mission
	var b: Battle = m.battle
	var r: Rampart = m.terrain.rampart
	m.weather.visible = false
	ms._raid_t = INF
	for v in ms.villages:
		if not v.main:
			v.side = Squad.GOOD
			v.look()
	for s: Squad in b.squads:
		if s.side == Squad.EVIL and not s.within:
			s.hurt(1e9)
	_sim(m, 0.2)
	var camp := r.gates[0].at + r.gates[0].out * 60.0
	var i := 0
	for kind: String in ["guard", "guard", "spear", "spear", "guard", "hunter", "hunter", "hunter", "archer", "archer", "healer", "engineer", "guard", "spear"]:
		_raise_at(m, kind, m.terrain.clearing(camp + Vector2((i % 5 - 2) * 9.0, i / 5 * 8.0)), PI)
		i += 1
	pilot.fresh()
	pilot.hop = camp
	var rash := 0
	var built := {}
	var docked := false
	for k in 130:
		pilot.command(m, -1, true)
		_sim(m, 2.0)
		for s: Squad in b.squads:
			if s.side == Squad.GOOD and s.kind in ["belfry", "ram"]:
				built[s.kind] = true
			rash += int(s.side == Squad.GOOD and s.breach != null and not s.stats.has("machine"))
		if not docked and not r.docks.is_empty():
			docked = true
			if DisplayServer.get_name() != "headless":
				await _look(m, r.docks[0]["mid"], 70.0, "sturm_turm")
		if r.breached():
			break
	_check("Automodus baut Turm und Rammbock", built.size() == 2, str(built))
	_check("Automodus bringt den Turm an den Zaun", docked)
	_check("Automodus bricht das Tor mit dem Rammbock auf", r.breached() and rash <= 2, "%s, %d mal mit Schwertern" % [r.breached(), rash])
	pilot.command(m, -1, true)
	_check("Danach ist die Belagerung vorbei", pilot.siege.is_empty() and not b.squads.any(func(s: Squad) -> bool: return s.has_meta("gear")))


## Hinterhalte: still, Voegel, Ausbruch, Spaeher, Speichern
func _lurkers(m: Node) -> void:
	var b: Battle = m.battle
	var q: Reclaim = m.mission.reclaim
	var l := q.lurk
	for i in 3:
		m.start()
		_sim(m, 0.1)
		var band := l.crew(i)
		_check("Hinterhalt %d liegt im Wald" % i, band.size() >= 2 and band.all(func(s: Squad) -> bool: return s.hidden and not s.visible), str(band.map(func(s: Squad) -> String: return "%s %s" % [s.pos.round(), s.hidden])))
		for s: Squad in b.squads:
			if s.side == Squad.EVIL and not s.has_meta("lurk"):
				s.hurt(1e9)
		_sim(m, 0.2)
		var spot: Vector2 = l.traps[i]["at"]
		var mine: Array = []
		var far: Vector2 = spot + (m.terrain.start - spot).normalized() * 30.0
		mine.append(_raise_at(m, "guard", m.terrain.clearing(spot), 0.0))
		_sim(m, 0.3)
		_check("Hinterhalt %d: Voegel, aber noch kein Angriff" % i, l.traps[i]["stage"] == Lurk.WARNED and not l._flock.is_empty() and band.all(func(s: Squad) -> bool: return s.foe == null), str(l.traps[i]))
		if i == 0:
			l._flock.map(func(f: Array) -> void: f[1] = maxf(f[1], 0.0))
			for k in 14:
				l._fly(0.06)
			await _look(m, band[0].pos, 42.0, "tal_voegel")
		mine.append(_raise_at(m, "archer", m.terrain.clearing(spot + Vector2(0, 8)), 0.0))
		mine.append(_raise_at(m, "spear", m.terrain.clearing(spot + Vector2(0, -8)), 0.0))
		_sim(m, 0.1)
		_check("Hinterhalt %d bricht los" % i, l.traps[i]["stage"] == Lurk.OUT and band.all(func(s: Squad) -> bool: return s.truce == Squad.NONE and not s.path.is_empty()), str(l.traps[i]))
		var bonus := false
		for k in 120:
			_sim(m, 0.1)
			bonus = bonus or band.any(func(s: Squad) -> bool: return is_instance_valid(s) and s.ambush_t > 0.0)
		_check("Hinterhalt %d ueberrascht sie" % i, bonus)
	m.start()
	_sim(m, 0.1)
	var band := l.crew(0)
	var hare: Squad = _raise_at(m, "hare", m.terrain.clearing(band[0].pos + (Vector2(l.traps[0]["at"]) - band[0].pos).normalized() * 16.0), 0.0)
	_sim(m, 0.5)
	_check("Ein Spaeher deckt sie auf", l.traps[0]["stage"] == Lurk.FOUND and band.all(func(s: Squad) -> bool: return s.truce == Squad.NONE), "%s, %.0f m" % [l.traps[0], hare.pos.distance_to(band[0].pos)])
	var kept: PackedByteArray = var_to_bytes(SaveGame._collect(m))
	m.start()
	SaveGame.apply(m, bytes_to_var(kept))
	_sim(m, 0.1)
	_check("Laden kennt die Hinterhalte", l.traps.size() == 3 and l.traps[0]["stage"] == Lurk.FOUND and l.crew(1).size() == 2 and l.crew(1).all(func(s: Squad) -> bool: return s.truce == Squad.PEACE), str(l.traps))


## Belagerungsturm und Schleuderer in der Testecke: bauen, andocken, stuermen, verlieren, laden
func _belfry(m: Node) -> void:
	await _siege(m)
	_homecoming(m)


func _homecoming(m: Node) -> void:
	m.start()
	var r: Rampart = m.terrain.rampart
	for s: Squad in m.battle.squads:
		if s.side == Squad.EVIL:
			s.hurt(s.hp + 1.0)
	_sim(m, 0.2)
	# Wer draussen steht, kommt zurueck, wenn jemand im Hof ist
	var late := _raise_at(m, "orc", m.terrain.clearing(r.gates[0].at + r.gates[0].out * 45.0))
	var foot: Squad = _raise_at(m, "guard", r.at)
	for i in 80:
		_sim(m, 0.5)
		if r.inside(late.pos):
			break
	_check("Die Horde draussen eilt in ihren Hof zurueck", r.inside(late.pos), "%s, dein Trupp %s" % [late.pos, foot.pos])
	if not late.dead:
		late.hurt(late.hp + 1.0)
	_sim(m, 0.2)
	# Aufstellung: nie mehr als vier nebeneinander, keiner doppelt
	var crowd: Array[Squad] = []
	for kind: String in ["hunter", "hunter", "hunter", "hunter", "hunter", "hunter", "hunter", "hunter", "hunter", "spear", "spear", "guard", "dwarf", "rider", "rider", "rider", "healer", "officer"]:
		crowd.append(_raise_at(m, kind, m.terrain.start + Vector2(crowd.size() * 6.0 - 50.0, 0)))
	for size: int in [2, 5, 9, 18]:
		var part: Array[Squad] = crowd.slice(0, size)
		var plan: Dictionary = m._lineup(part, m.terrain.start, Vector2.RIGHT)
		var lines := {}
		for q: Vector2 in plan.values():
			lines[q.y] = lines.get(q.y, 0) + 1
		var spots := {}
		for q: Vector2 in plan.values():
			spots[q] = true
		_check("Hoechstens vier nebeneinander bei %d" % size, plan.size() == size and spots.size() == size and lines.values().max() <= 4, str(lines))
	for s in crowd:
		s.hurt(s.hp + 1.0)
	_sim(m, 0.2)


func _siege(m: Node) -> void:
	var b: Battle = m.battle
	var r: Rampart = m.terrain.rampart
	var mine := func(kind: String) -> Array: return b.squads.filter(func(s: Squad) -> bool: return s.side == Squad.GOOD and s.kind == kind and not s.dead)
	var foes := func() -> Array: return b.squads.filter(func(s: Squad) -> bool: return s.side == Squad.EVIL and not s.dead)
	m.weather.visible = false
	var crew: Squad = mine.call("engineer")[0]
	var free: Vector2 = m.terrain.clearing(crew.pos)
	_check("Neben einem Baum ist kein Bauplatz", m.terrain._loners.any(func(l: Array) -> bool: return b.spot("belfry", l[2] + Vector2(3, 0)).contains("Bäume")))
	_check("Die Pioniere koennen ihn bauen", b.crafts.offers(crew).has("belfry") and b.crafts.start(crew, "belfry", free), b.crafts.refusal(crew, "belfry", free))
	_sim(m, 36.0)
	_check("Der Turm ist fertig", mine.call("belfry").size() == 1)
	if mine.call("belfry").is_empty():
		return
	var t: Squad = mine.call("belfry")[0]
	await _look(m, t.pos, 34.0, "belfry_fertig")
	for s in foes.call(): # erst nur der Weg, ohne Gegner
		s.hurt(s.hp + 1.0)
	_sim(m, 0.3)
	var target := r.at + Vector2(10, 41)
	for x in range(-36, 44, 3):
		var p := r.at + Vector2(x, 41)
		if not r.berth(p).is_empty():
			target = p
			break
	var spot := r.berth(target)
	_check("Am Suedzaun ist Platz", not spot.is_empty(), str(target))
	if spot.is_empty():
		return
	m._choose([t])
	m._send(target)
	_check("Der Turm bekommt einen Platz am Zaun", t.berth == spot[0], str(t.berth))
	var foot: Squad = mine.call("guard")[0]
	var over: Vector2 = spot[0] + spot[1] * (Rampart.OFF + Rampart.MID)
	var brushed := 0
	b.crafts.spawn.call("darkelf", r.settle(spot[0] + spot[1] * (Rampart.OFF + Rampart.MID)), 0.0) # beschiesst ihn beim Ankommen
	for i in 360:
		if not r.docks.is_empty():
			break
		if not foes.call().is_empty():
			t.foe = foes.call()[0] # wie nach einem Treffer
		_sim(m, 0.25)
		brushed += int(m.terrain._loners.any(func(l: Array) -> bool: return t.pos.distance_to(l[2]) < 4.0) or m.terrain.in_forest(t.pos))
	_check("Unterwegs streift er keinen Baum", brushed == 0, "%d mal" % brushed)
	_check("Der Turm dockt an", r.docks.size() == 1, "%s Ziel %s" % [t.pos, t.berth])
	if r.docks.is_empty():
		return
	_check("Auch unter Beschuss", t.hp < t.stats["hp"], "%.0f" % t.hp)
	await _look(m, t.pos, 34.0, "belfry_dock")
	for s in foes.call():
		s.hurt(s.hp + 1.0)
	_sim(m, 0.3)
	m._choose([foot])
	m._send(over)
	var high := 0.0
	for i in 160:
		_sim(m, 0.5)
		high = maxf(high, foot.position.y)
		if i % 6 == 0 and not r.lane(foot.pos, -2.3).is_empty():
			await _look(m, t.pos, 32.0, "belfry_lauf%d" % i)
		if foot.path.is_empty():
			break
	_check("Zu Fuss ueber die Bruecke auf den Laufgang", r.on_walk(foot.pos) and not r.breached(), "%s hoch %.1f" % [foot.pos, high])
	_check("Sie laufen oben ueber die Bruecke", high > Rampart.TOP + 1.5, "%.1f" % high)
	await _look(m, foot.pos, 32.0, "belfry_oben")
	var ram: Squad = mine.call("ram")[0]
	_check("Der Rammbock nimmt den Turm nicht", not _crosses(r, ram.way(r.at)))
	_check("Die Horde nimmt ihn auch nicht", not _crosses(r, _as_foe(ram, r.at)))
	m._choose([mine.call("spear")[0]])
	m._tap_door(r.gates[0])
	_check("Auf Wunsch geht es trotzdem ans Tor", not _crosses(r, mine.call("spear")[0].path))
	# Laden mitten darin
	SaveGame.write("3", m)
	var stand := SaveGame.read("3")
	m._choose([])
	SaveGame.apply(m, stand["body"])
	_sim(m, 0.5)
	t = mine.call("belfry")[0]
	_check("Nach dem Laden liegt die Bruecke noch", r.docks.size() == 1 and r.docks[0]["tower"] == t, str(r.docks.size()))
	DirAccess.remove_absolute(SaveGame._file("3"))
	# Verlust, waehrend jemand darauf steht
	var cells: Array = r.docks[0]["cells"].duplicate()
	var man: Squad = mine.call("spear")[0]
	man.order(over)
	man.path.clear()
	man.pos = t.pos + r.docks[0]["n"] * 4.0
	var hp := man.hp
	t.hurt(t.hp + 1.0)
	_sim(m, 0.3)
	_check("Faellt der Turm, ist der Weg zu", r.docks.is_empty() and cells.all(func(c: Vector2i) -> bool: return m.terrain.grid.is_point_solid(c)))
	_check("Wer darauf stand, faellt herunter", man.hp < hp and m.terrain.walkable(man.pos), "%s" % man.pos)
	# Schleuderer gegen Schildtraeger, Schuetzen schiessen weiter
	var sl: Squad = b.crafts.spawn.call("slinger", r.at + Vector2(0, 75), 0.0)
	var g2: Squad = mine.call("guard")[-1]
	g2.order(g2.pos)
	g2.path.clear()
	g2.pos = sl.pos + Vector2(0, 14)
	var was := g2.hp
	var stones := 0
	for i in 60:
		_sim(m, 0.1)
		stones = maxi(stones, b._stone_mm.visible_instance_count)
	_check("Die Schleuderer werfen Steine", stones > 5 and g2.hp < was, "%d Steine, %.0f -> %.0f" % [stones, was, g2.hp])
	_check("Weniger Reichweite als die Elfen", b.range_of(sl) < float(Squad.KINDS["archer"]["range"]))
	await _look(m, sl.pos, 22.0, "belfry_steine")


## Auf wie vielen von 40 zufaelligen Wegen steckt dieses Geraet in einem Baum?
func _brushes(t: Terrain, s: Squad) -> int:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var was := s.pos
	var bad := 0
	for i in 40:
		s.pos = t.clearing(Vector2(rng.randf_range(-150, 150), rng.randf_range(-150, 150)))
		if t.pocket(s.pos):
			continue
		var way := s.way(t.halt(s.pos, Vector2(rng.randf_range(-150, 150), rng.randf_range(-150, 150))))
		var from := s.pos
		var hits := false
		for p in way:
			for k in 30:
				var q := from.lerp(p, k / 29.0)
				hits = hits or t.in_forest(q) or t._loners.any(func(l: Array) -> bool: return q.distance_to(l[2]) < 3.4)
			from = p
		bad += int(hits)
	s.pos = was
	return bad


func _crosses(r: Rampart, way: PackedVector2Array) -> bool:
	for i in range(1, way.size()):
		for k in 20:
			if not r.lane(way[i - 1].lerp(way[i], k / 20.0), 2.0, 7.0).is_empty():
				return true
	return false


func _as_foe(s: Squad, to: Vector2) -> PackedVector2Array:
	var was := s.side
	var kind := s.stats
	s.side = Squad.EVIL
	s.stats = Squad.KINDS["goblin"]
	var out := s.way(to)
	s.side = was
	s.stats = kind
	return out


## Film: Belagerungsturm bauen, andocken, ueber den Zaun, dazu die Schleuderer
func _belfry_film(m: Node) -> void:
	DirAccess.make_dir_recursive_absolute(_dir.path_join("film"))
	var b: Battle = m.battle
	var r: Rampart = m.terrain.rampart
	var mine := func(kinds: Array) -> Array: return b.squads.filter(func(s: Squad) -> bool: return s.side == Squad.GOOD and s.kind in kinds and not s.dead)
	Hud.metered = false
	m.manual = true
	m.weather.visible = false
	var spot := r.berth(r.at + Vector2(16, 41))
	var mid: Vector2 = spot[0]
	var crew: Squad = mine.call(["engineer"])[0]
	var yard := mid + Vector2(-6, 38)
	m._choose([crew])
	m._send(yard + Vector2(0, 6))
	m._choose(mine.call(["guard", "spear", "captain"]))
	m._send(yard + Vector2(4, 14))
	m._choose(mine.call(["archer"]))
	m._send(yard + Vector2(14, 6))
	m._choose([])
	_sim(m, 16.0)
	for i in 30:
		if b.crafts.start(crew, "belfry", yard + Vector2.from_angle(i * 2.4) * sqrt(i) * 1.5):
			break
	_sim(m, 4.0)
	await _film(m, 6.0, 4.0, crew.pos, crew.pos, 40.0, 34.0, "Sechs Pioniere bauen den Belagerungsturm")
	for i in 40:
		if not mine.call(["belfry"]).is_empty():
			break
		_sim(m, 0.5)
	var t: Squad = mine.call(["belfry"])[0]
	m._choose([t])
	m._send(mid)
	m._choose([])
	await _film(m, 4.0, 2.0, t.pos, mid + Vector2(0, 8), 44.0, 40.0, "Tippe auf den Zaun: Er rollt langsam dorthin")
	for i in 200:
		if t.path.is_empty():
			break
		_sim(m, 0.25)
	m.cam.swing = -1.45
	await _film(m, 5.0, 1.0, mid + Vector2(0, -3), mid + Vector2(0, -5), 34.0, 32.0, "Am Zaun klappt die Brücke herunter")
	for i in 20:
		if not r.docks.is_empty():
			break
		_sim(m, 0.5)
	m._choose(mine.call(["guard", "spear", "captain"]))
	m._send(mid + Vector2(0, -(Rampart.OFF + Rampart.MID)))
	m._choose([])
	for i in 60:
		if mine.call(["guard", "spear"]).any(func(s: Squad) -> bool: return s.pos.distance_to(mid) < 9.0):
			break
		_sim(m, 0.5)
	await _film(m, 9.0, 2.0, mid + Vector2(0, -3), mid + Vector2(0, -7), 34.0, 36.0, "Eure Fußtruppen stürmen über die Brücke auf den Laufgang")
	m.cam.swing = 0.0
	m._choose(mine.call(["guard", "spear", "captain"]))
	m._send(r.at + Vector2(8, 4), NAN, "strike")
	m._choose([])
	await _film(m, 8.0, 3.0, mid + Vector2(0, -14), r.at + Vector2(6, 8), 46.0, 50.0, "Von oben geht es in den Hof, alle Tore sind noch heil")
	# Schleuderer im freien Feld, der Rammbock stuende im Bild
	for s: Squad in mine.call(["ram"]):
		s.hurt(s.hp + 1.0)
	m._choose(mine.call(["archer"]))
	m._send(mid + Vector2(0, -(Rampart.OFF + Rampart.MID)))
	m._choose([])
	_sim(m, 25.0)
	var open := r.at + Vector2(0, 122)
	for i in 2:
		b.crafts.spawn.call("slinger", open + Vector2(-9 + 18 * i, -14), 0.0)
	var shield: Squad = b.crafts.spawn.call("guard", open + Vector2(0, 2), PI)
	shield.hold = true
	m.sight.shown.append(Vector3(open.x, open.y, 40.0))
	await _film(m, 7.0, 1.0, open + Vector2(0, -8), open + Vector2(0, -5), 25.0, 30.0, "Neu bei der Horde: Goblin-Schleuderer mit Steinen")
	print("FILM Ende ", r.docks.size(), " ", b.squads.map(func(s: Squad) -> String: return "%s%d %d" % [s.kind, s.side, s.men]))
	var f := FileAccess.open(_dir.path_join("film/schnitt.txt"), FileAccess.WRITE)
	f.store_string("\n".join(_cut))


## Freies Feld fuer die Kroetenreiter, alle anderen sind weg
func _toad_field(m: Node) -> Vector2:
	Hud.metered = false
	m.manual = true
	m.weather.visible = false
	for s: Squad in m.battle.squads.duplicate():
		if s.kind != "captain":
			s.hurt(s.hp + 1.0)
	_sim(m, 0.2)
	var open: Vector2 = m.terrain.rampart.at + Vector2(0, 118)
	m.battle.chief.pos = open + Vector2(-34, 24)
	m.battle.chief.home = m.battle.chief.pos
	return open


func _raise_at(m: Node, kind: String, at: Vector2, yaw := 0.0) -> Squad:
	var s: Squad = m.battle.crafts.spawn.call(kind, at, yaw)
	s.home = at
	return s


func _toads(m: Node) -> void:
	var b: Battle = m.battle
	var open := _toad_field(m)
	var race := {}
	for kind: String in ["toad", "goblin"]:
		var s := _raise_at(m, kind, open + Vector2(0, -24))
		s.go(open + Vector2(0, 16))
		_sim(m, 3.0)
		race[kind] = s.pos.distance_to(open + Vector2(0, -24))
		s.hurt(s.hp + 1.0)
		_sim(m, 0.2)
	_check("Viel schneller als Goblins", race["toad"] > race["goblin"] * 1.5, str(race))
	# Schilde vorn, Schuetzen dahinter
	var shield := _raise_at(m, "guard", open + Vector2(-7, 0), PI)
	var bow := _raise_at(m, "archer", open + Vector2(9, 8), PI)
	var toad := _raise_at(m, "toad", open + Vector2(0, -13))
	var was := bow.hp
	_sim(m, 6.0)
	_check("Sie jagen die Schuetzen, nicht die Schilde", bow.fighting and toad.fighting and toad.pos.distance_to(bow.pos) < toad.pos.distance_to(shield.pos), "%s %s %s" % [toad.pos, bow.pos, shield.pos])
	_check("Sie kommen bei den Schuetzen an", bow.hp < was - 5.0, "%.0f -> %.0f" % [was, bow.hp])
	for s: Squad in [shield, bow, toad]:
		if not s.dead:
			s.hurt(s.hp + 1.0)
	_sim(m, 0.2)
	# Schuetzen zu weit weg: dann eben die Schilde
	shield = _raise_at(m, "guard", open + Vector2(-2, 0), PI)
	bow = _raise_at(m, "archer", open + Vector2(4, 22), PI)
	toad = _raise_at(m, "toad", open + Vector2(-2, -20))
	_sim(m, 4.0)
	_check("Sie stehen nicht untaetig herum", toad.pos.distance_to(open + Vector2(-2, -20)) > 4.0, str(toad.pos))
	for s: Squad in [shield, bow, toad]:
		if not s.dead:
			s.hurt(s.hp + 1.0)
	_sim(m, 0.2)
	var left := {}
	for kind: String in ["spear", "dwarf", "archer"]:
		var mine := _raise_at(m, kind, open + Vector2(0, 2), PI)
		var foe := _raise_at(m, "toad", open + Vector2(0, -5))
		for i in 240:
			_sim(m, 0.25)
			if mine.dead or foe.dead:
				break
		left[kind] = mine.strength() - foe.strength()
		for s: Squad in [mine, foe]:
			if not s.dead:
				s.hurt(s.hp + 1.0)
		_sim(m, 0.2)
	_check("Speertraeger stoppen sie leicht", left["spear"] > 0.5 and left["spear"] > left["dwarf"], str(left))
	_check("Schuetzen allein verlieren", left["archer"] < 0.0, str(left))
	# Tiefes Wasser: dieselben Wege wie jeder andere Trupp
	toad = _raise_at(m, "toad", open)
	_check("Kein eigener Weg durchs Wasser", not toad.mounted() and toad.way(m.terrain.rampart.at) == _as_kind(toad, "goblin", m.terrain.rampart.at))
	await _look(m, open, 24.0, "kroeten")


func _as_kind(s: Squad, kind: String, to: Vector2) -> PackedVector2Array:
	var was := s.kind
	s.kind = kind
	var way := s.way(to)
	s.kind = was
	return way


func _toad_film(m: Node) -> void:
	DirAccess.make_dir_recursive_absolute(_dir.path_join("film"))
	var open := _toad_field(m)
	m.battle.chief.pos = open + Vector2(-60, 40)
	m.battle.chief.home = m.battle.chief.pos
	m.sight.shown = [Vector3(open.x, open.y, 60.0)] as Array[Vector3]
	var a := _raise_at(m, "toad", open + Vector2(-4, -42))
	var c := _raise_at(m, "toad", open + Vector2(5, -50))
	var hare := _raise_at(m, "hare", open + Vector2(0, -26))
	hare.go(open + Vector2(0, 40))
	await _film(m, 6.5, 1.0, open + Vector2(0, -29), open + Vector2(0, 12), 28.0, 28.0, "Neu bei der Horde: Krötenreiter, fast so schnell wie deine Reiter")
	for s: Squad in [a, c, hare]:
		if not s.dead:
			s.hurt(s.hp + 1.0)
	_sim(m, 6.0)
	var shield := _raise_at(m, "guard", open + Vector2(-13, 0), PI)
	var bow := _raise_at(m, "archer", open + Vector2(8, 7), PI)
	a = _raise_at(m, "toad", open + Vector2(3, -19))
	await _film(m, 8.0, 1.0, open + Vector2(0, -5), open + Vector2(3, 3), 34.0, 30.0, "Sie reiten an den Schilden vorbei und jagen deine Schützen")
	for s: Squad in [shield, bow, a]:
		if not s.dead:
			s.hurt(s.hp + 1.0)
	_sim(m, 6.0)
	_raise_at(m, "spear", open + Vector2(-3, 4), PI)
	bow = _raise_at(m, "archer", open + Vector2(-3, 14), PI)
	a = _raise_at(m, "toad", open + Vector2(-3, -16))
	await _film(m, 9.0, 1.0, open + Vector2(-2, -4), open + Vector2(-2, 3), 28.0, 28.0, "Speerträger davor stoppen sie")
	var f := FileAccess.open(_dir.path_join("film/schnitt.txt"), FileAccess.WRITE)
	f.store_string("\n".join(_cut))


## Film von Kapitel 1: Der Testspieler spielt, aufgenommen werden nur die wichtigen Stellen
func _valley_film(m: Node) -> void:
	DirAccess.make_dir_recursive_absolute(_dir.path_join("film"))
	seed(7)
	var ms: Mission = m.mission
	var b: Battle = m.battle
	var r: Rampart = m.terrain.rampart
	var q := ms.reclaim
	Hud.metered = false
	m.manual = true
	m.weather.visible = false
	var beat := [0]
	var rest := [false] # der Testspieler haelt still, damit man den Knopf sieht
	var play := func() -> void:
		if beat[0] % 40 == 0 and not ms.over and not rest[0]:
			pilot.command(m, -1, false)
		beat[0] += 1
		m.advance(0.05)
	var until := func(ok: Callable) -> void:
		for i in 20 * 2000:
			if ms.over or ok.call():
				break
			play.call()
	var shoot := func(secs: float, speed: int, eye: Callable, near: float, far: float, words: String) -> void:
		var many := int(secs * 20.0)
		_cut.append("%d|%d|%s" % [_reel, _reel + many, words])
		var at: Vector2 = eye.call()
		for i in many:
			for k in speed:
				play.call()
			m.hud.bars.squads = b.squads
			m.hud.map.squads = b.squads
			m.hud.fire.visible = q.ready_to_light()
			at = at.lerp(eye.call(), 0.06)
			m.cam.look_to(at)
			m.cam.dist = lerpf(near, far, smoothstep(0.0, 1.0, float(i) / many))
			m.hud.hint.text = ""
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg(_dir.path_join("film/%05d.jpg" % _reel), 0.93)
			_reel += 1
	var rock: Village = ms.villages.filter(func(v: Village) -> bool: return v.title == "Steinkuppe")[0]
	var trap := func(k: int) -> Dictionary: return q.lurk.traps[k]
	var den := func(k: int) -> Vector2:
		var band := q.lurk.crew(k)
		return trap.call(k)["at"] if band.is_empty() else band[0].pos
	until.call(func() -> bool: return trap.call(1)["stage"] != Lurk.STILL)
	await shoot.call(3.5, 1, func() -> Vector2: return den.call(1), 50.0, 46.0, "Vögel fliegen auf: Im Wald wartet jemand")
	until.call(func() -> bool: return trap.call(1)["stage"] == Lurk.OUT)
	await shoot.call(6.0, 1, func() -> Vector2: return den.call(1).lerp(pilot.focus(m), 0.5), 56.0, 62.0, "Hinterhalt! Krötenreiter jagen deine Schützen")
	until.call(func() -> bool: return b.squads.any(func(s: Squad) -> bool: return s.side == Squad.GOOD and s.fighting and s.pos.distance_to(rock.at) < 45.0))
	await shoot.call(5.0, 2, func() -> Vector2: return pilot.focus(m).lerp(rock.at, 0.4), 70.0, 62.0, "Steinkuppe wird jetzt verteidigt")
	until.call(func() -> bool: return trap.call(0)["stage"] == Lurk.OUT)
	await shoot.call(7.0, 2, func() -> Vector2: return den.call(0).lerp(pilot.focus(m), 0.5), 70.0, 62.0, "An der Furt: Schützen vom Hügel, dann der Überfall aus dem Wald")
	until.call(func() -> bool: return q.lit or ms.captain() != null and ms.captain().inside == null and q.stage == Reclaim.LIGHT and ms.captain().pos.distance_to(q.at) < Reclaim.NEAR + 6.0)
	rest[0] = true
	await shoot.call(5.0, 1, func() -> Vector2: return q.at + Vector2(0, -2), 46.0, 44.0, "Burg erobert: Du entscheidest, wann das Feuer brennt")
	rest[0] = false
	until.call(func() -> bool: return q.lit)
	await shoot.call(4.5, 1, func() -> Vector2: return q.at + Vector2(0, -2), 44.0, 40.0, "Das Feuer ruft die Horde")
	until.call(func() -> bool: return r.gates[0].harried > 0.0 and q.stage == Reclaim.GUARD)
	await shoot.call(8.0, 2, func() -> Vector2: return r.gates[0].at + Vector2(0, 3), 68.0, 58.0, "Steinkuppe gehört dir: Der Gegenangriff kommt nur von Süden" if q.allied() else "Der Gegenangriff kommt von zwei Seiten")
	until.call(func() -> bool: return false)
	await shoot.call(4.0, 1, func() -> Vector2: return q.at + Vector2(-8, 2), 52.0, 88.0, "Geschafft: Aldwins Feuer brennt wieder")
	print("FILM Ende ", ms.over, " ", ms.won, " ", ms.clock)
	var f := FileAccess.open(_dir.path_join("film/schnitt.txt"), FileAccess.WRITE)
	f.store_string("\n".join(_cut))


func _ends(t: Terrain, a: Vector2, b: Vector2) -> bool:
	var way := t.find_path(a, b, false)
	return not way.is_empty() and way[-1].distance_to(b) < 2.0


## Geht hinaus und wieder herein, das Tor schliesst sich danach.
func _passes(m: Node, s: Squad, g: Gate) -> bool:
	m._choose([s])
	m._send(g.at + g.out * 16.0)
	_sim(m, 16.0)
	var out := not s.within
	m._send(g.at - g.out * 14.0)
	_sim(m, 16.0)
	return out and s.within and g.shut()


## Kapitel 5: Nacht, Feuerschalen und die Jagd auf Ysmeth
func _chase(m: Node) -> void:
	var b: Battle = m.battle
	var ms: Mission = m.mission
	var h: Hunt = ms.hunt
	var t: Terrain = m.terrain
	m.manual = true
	var c := ms.captain()
	_check("Es ist und bleibt Nacht", m.daylight.night > 0.99 and b.dark)
	for i in h.bowls.size():
		var way := t.find_path(t.start, h.bowls[i].beside(t, t.start), false)
		_check("Weg zur Feuerschale " + h.bowls[i].title, not way.is_empty() and way[-1].distance_to(h.bowls[i].at) < Brazier.NEAR and t.places.all(func(p: Vector2) -> bool: return p.distance_to(h.bowls[i].at) > 24.0), "%.1f" % (way[-1].distance_to(h.bowls[i].at) if not way.is_empty() else -1.0))
	for i in ms.level["dens"].size():
		var den: Vector2 = ms.level["dens"][i]
		var way := t.find_path(t.start, den)
		_check("Versteck %d auf einer Lichtung im Wald, neben seiner Schale und erreichbar" % (i + 1), not t.in_forest(den) and range(12).filter(func(k: int) -> bool: return t.in_forest(den + Vector2.from_angle(k * TAU / 12.0) * 15.0)).size() >= 6 and den.distance_to(h.bowls[i].at) < Brazier.LIGHT - 4.0 and not way.is_empty() and way[-1].distance_to(den) < 3.0, "%.1f" % den.distance_to(h.bowls[i].at))
	_check("Ysmeth wartet mit Leibwache", h.boss.kind == "ysmeth" and b.nearby(h.boss.pos, 14.0, Squad.EVIL) >= 4, str(b.nearby(h.boss.pos, 14.0, Squad.EVIL)))
	_sim(m, 0.3)
	await _look(m, t.start, 50.0, "jagd_start")
	# Sileth an Tarins Seite
	var muse := ms.friend()
	_check("Sileth ist dabei und muss ueberleben", muse != null and b.muse == muse and ms.goals().any(func(g: Array) -> bool: return g[0] == tr("Tarin und Sileth müssen überleben")))
	var bow: Squad = b.squads.filter(func(s: Squad) -> bool: return s.kind == "archer" and not s.ally)[0]
	var stood := muse.pos
	muse.pos = bow.pos + Vector2(8, 0)
	var plain := b._spirit(bow)
	muse.pos += Vector2(60, 0)
	_check("Schuetzen bei Sileth treffen haerter", plain > b._spirit(bow) + 0.15)
	muse.pos = stood
	_check("Ohne ihr Licht ist es dunkel", b.gloom(muse.pos) and b.use_skill(muse) and not b.gloom(muse.pos + Vector2(12, 0)))
	_sim(m, 0.3)
	await _look(m, muse.pos, 30.0, "jagd_licht")
	_sim(m, 12.5)
	_check("Silberlicht erlischt", b.gloom(muse.pos) and muse.skill_wait > 20.0)
	# Sicht und Staerke im Dunkeln
	var guard: Squad = b.squads.filter(func(s: Squad) -> bool: return s.kind == "guard")[0]
	var gob: Squad = b.squads.filter(func(s: Squad) -> bool: return s.kind == "goblin")[0]
	_check("Im Dunkeln sieht man weniger weit", absf(b.view(guard) - Battle.SIGHT * Battle.DARK) < 0.1, "%.1f" % b.view(guard))
	_check("Horde ist im Dunkeln staerker", b._spirit(gob) > 1.15 and b._spirit(guard) <= 1.15)
	# Nur der Spieler und sein Lager, damit nichts dazwischenkommt
	var cross := h.bowls[5]
	for s in b.squads:
		if s.side == Squad.EVIL and s != h.boss and s.pos.distance_to(cross.at) < 70.0:
			s.hurt(9999.0)
	_sim(m, 0.5)
	_drop(guard, cross.beside(t, t.start))
	_sim(m, 2.0)
	var half := cross.work
	_sim(m, 3.0)
	_check("Ein Trupp zuendet in vier Sekunden an", half > 0.3 and half < 0.7 and cross.lit, "%.2f" % half)
	_check("Im Feuerschein sieht man normal weit", absf(b.view(guard) - Battle.SIGHT) < 0.1)
	_check("Der Feuerschein macht die Karte hell", m.sight.at(cross.at + Vector2(20, 0)) > 0.9)
	gob = m._spawn("goblin", cross.at + Vector2(0, -22), 0.0)
	b.squads = m.squads.filter(func(s: Squad) -> bool: return not s.dead)
	_drop(guard, t.start)
	b._look()
	_check("Im Feuerschein ist jeder Feind zu sehen", gob.visible and not gob.hidden and b._spirit(gob) < 1.1)
	# Loeschen
	_drop(gob, cross.beside(t, gob.pos))
	_sim(m, 8.0)
	_check("Die Horde loescht das Feuer", not cross.lit)
	_drop(guard, cross.beside(t, t.start))
	_sim(m, 1.0)
	_check("Solange Feinde da sind, brennt nichts an", not cross.lit and cross.work == 0.0)
	gob.hurt(9999.0)
	_drop(c, cross.beside(t, t.start))
	_drop(guard, t.start)
	_sim(m, 0.3)
	_check("Tarin entzuendet sofort", cross.lit)
	_sim(m, 0.4)
	await _look(m, cross.at, 46.0, "jagd_feuer")
	# Ein Trupp zieht zum Loeschen los und kehrt zurueck
	h._douse_t = 0.0
	_sim(m, 0.2)
	var sent := b.squads.filter(func(s: Squad) -> bool: return s.douse >= 0)
	_check("Ein Trupp zieht zum Loeschen los", sent.size() == 1, str(sent.map(func(s: Squad) -> String: return s.kind)))
	_drop(c, t.start)
	if not sent.is_empty():
		var far := 0
		while cross.lit and far < 90:
			_sim(m, 1.0)
			far += 1
		_check("und loescht das Feuer", not cross.lit, "%d s" % far)
		_sim(m, 0.3)
		_check("und kehrt danach um", sent[0].dead or (sent[0].douse == -1 and sent[0].home.distance_to(sent[0].lair) < 1.0))
	# Jagd
	var first := h.boss.pos
	h.bowls[1].lit = true
	h.bowls[2].lit = true
	var free := h.dark_dens()
	_check("Verstecke im Licht fallen aus", free.size() == 2 and 1 not in free and 2 not in free and 0 not in free, str(free))
	for s in b.squads:
		if s.side == Squad.EVIL and s != h.boss:
			s.hurt(9999.0)
	_sim(m, 0.2)
	_drop(guard, h.boss.pos + Vector2(-5, 5))
	m.manual = false
	for i in 20:
		if not m.intro.visible:
			m.advance(0.05)
	_check("Die Begegnung beginnt mit einer Szene", m.intro.visible and h.met)
	for i in 3:
		await _wait(1.6)
		await _shot("jagd_szene_%d" % (i + 1))
		m.intro._t = 9.0
		m.intro._hold = 0.0
		await _wait(0.1)
	m.intro.finish()
	_check("Danach geht es weiter", not m.intro.visible and m.intro.actors.is_empty())
	m.manual = true
	_sim(m, 0.4)
	await _look(m, h.boss.pos, 34.0, "jagd_ysmeth")
	h.boss.hurt(5000.0)
	_check("Sie faellt nicht vor der Zeit", not h.boss.dead and h.boss.hp > 800.0, "%.0f" % h.boss.hp)
	guard.foe = h.boss
	_sim(m, 0.1)
	_check("Erste Flucht ins Dunkel", h.stage == 2 and h.boss.pos.distance_to(first) > 60.0 and h.den in free and guard.foe == null, h.where())
	_check("Dort wartet Verstaerkung", b.nearby(h.boss.pos, 16.0, Squad.EVIL) >= 4, str(b.nearby(h.boss.pos, 16.0, Squad.EVIL)))
	var body := SaveGame._collect(m)
	h.bowls[1].reset()
	h.stage = 1
	SaveGame.apply(m, body)
	h = ms.hunt
	_check("Laden behaelt Feuer, Runde und Versteck", h.stage == 2 and h.bowls[1].lit and h.bowls[1]._flames[0].visible and h.boss != null and h.boss in b.squads and h.boss.pos.distance_to(h.place()) < 1.0 and h.boss.floor_hp > 400.0)
	h.boss.hurt(5000.0)
	_sim(m, 0.1)
	_check("Zweite Flucht", h.stage == 3, h.where())
	_check("Zielliste nennt Runde und Ort", h.where() in ms.goals()[1][0] and "3 von 3" in ms.goals()[1][0], str(ms.goals()[1][0]))
	h.boss.hurt(5000.0)
	_sim(m, 0.1)
	m.manual = false
	ms.parley.emit("sileth")
	for i in 2:
		await _wait(1.6)
		await _shot("jagd_ende_%d" % (i + 1))
		m.intro._t = 9.0
		m.intro._hold = 0.0
		await _wait(0.1)
	m.intro.finish()
	await _wait(0.3)
	_check("Nach der Szene spricht Sileth", m.hud.story.visible)
	Sound.hush()
	await _shot("jagd_sileth")
	ms.parley.emit("ysmeth")
	await _wait(0.3)
	Sound.hush()
	await _wait(0.1)
	await _shot("jagd_wahl")
	m.hud.story.hide()
	m.manual = true
	_check("Beim dritten Mal ist sie gestellt", ms.phase == "parley" and ms.topic == "sileth" and not ms.over)
	ms.decide("weiter")
	await get_tree().process_frame
	_check("Nach Sileth redet Ysmeth", ms.topic == "ysmeth" and not ms.over)
	ms.decide("frei")
	_check("Die Entscheidung beendet das Kapitel", ms.over and ms.won and Story.choice("ysmeth") == "frei")
	# Brennt es ueberall, kann sie nicht mehr fliehen
	m.start()
	h = ms.hunt
	_check("Neustart loescht alle Feuer", h.burning() == 0 and h.stage == 1 and b.squads.filter(func(s: Squad) -> bool: return s.kind == "ysmeth").size() == 1)
	for f in h.bowls:
		f.lit = true
	h.boss.hurt(5000.0)
	_sim(m, 0.1)
	_check("Ohne dunkles Versteck muss sie bleiben", h.stage == 3 and h.den == 0 and h.boss.floor_hp == 1.0)


## Kapitel 6: Lava, Schleusen, Odruns Kerker und Merrowins Buch.
func _smithy(m: Node) -> void:
	m.manual = true
	Story._now["ysmeth"] = "gefangen"
	m.start()
	var ms: Mission = m.mission
	var b: Battle = m.battle
	var t: Terrain = m.terrain
	var y := ms.tally
	var stem := t.lava.sluices[0]
	var forge := t.lava.sluices[1]
	var home: Vector2 = ms.level["start"]
	_sim(m, 0.3)
	await _look(m, Vector2(0, -20), 150.0, "esse_karte")
	await _look(m, Vector2(0, -150), 95.0, "esse_vulkan")
	await _look(m, stem.at, 46.0, "esse_schleuse")
	await _look(m, y.cage.at, 40.0, "esse_kerker")
	await _look(m, y.boss.pos, 50.0, "esse_general")
	_check("Kerker und Esse liegen anfangs hinter Lava", not t.linked(home, y.cage.at) and not t.linked(home, y.boss.pos) and not t.linked(y.cage.at, y.boss.pos))
	_check("Der Westen ist nicht zu erreichen", not t.linked(home, t.find_path(home, y.cage.at)[-1] if not t.find_path(home, y.cage.at).is_empty() else y.cage.at) or t.find_path(home, y.cage.at)[-1].distance_to(y.cage.at) > 20.0)
	for v in ms.villages:
		print("  Dorf ", v.title, " verbunden mit dem Start: ", t.linked(home, v.post))
	_check("Kettengrund und Russwinkel sind frei erreichbar", t.linked(home, ms.villages[0].post) and t.linked(home, ms.villages[1].post))
	var own := b.squads.filter(func(s: Squad) -> bool: return s.side == Squad.GOOD and s.kind != "captain")
	var guard: Squad = own[0]
	for s in b.squads:
		if s.side == Squad.EVIL and s.pos.distance_to(stem.at) < 70.0:
			s.hurt(9999.0)
	_sim(m, 0.2)
	m.chosen.assign([guard])
	_check("Schleuse antippen gibt den Befehl", m._tap_sluice(stem.at) and guard.crank == 0 and not guard.path.is_empty())
	_drop(guard, stem.bench(home))
	guard.path.clear()
	var over: Squad = ms.spawn.call("orc", stem.bench(y.cage.at), 0.0)
	over.home = over.pos
	_check("Drueben steht ein Feind an der Schleuse", over.pos.distance_to(stem.at) < Sluice.FREE and not t.linked(over.pos, guard.pos))
	var secs := 0
	while stem.hot == 0 and secs < 20:
		_sim(m, 1.0)
		secs += 1
	_check("Ein Trupp legt die Schleuse um", stem.hot == 1 and y.turns == 1, "%d s" % secs)
	over.hurt(9999.0)
	_sim(m, 2.0)
	await _look(m, stem.at, 90.0, "esse_umlenken")
	_sim(m, 16.0)
	await _look(m, stem.at, 90.0, "esse_umgelenkt")
	_check("Links ist jetzt der Weg frei, rechts zu", t.linked(home, y.cage.at) and not t.linked(home, ms.villages[3].post))
	var way := t.find_path(home, y.cage.at + Vector2(0, 8))
	_check("Der Weg fuehrt bis zum Kerker", not way.is_empty() and way[-1].distance_to(y.cage.at) < 14.0, str(way[-1] if not way.is_empty() else "leer"))
	# Odrun befreien
	for s in b.squads:
		if s.side == Squad.EVIL and s.pos.distance_to(y.cage.at) < 60.0:
			s.hurt(9999.0)
	_sim(m, 0.2)
	_drop(guard, t.nearest_open(y.cage.at + Vector2(0, 7)) if t.has_method("nearest_open") else y.cage.at + Vector2(0, 7))
	m.manual = false
	secs = 0
	while not m.intro.visible and secs < 500:
		m.advance(0.05)
		secs += 1
	_check("Der Kerker geht auf, mit Szene", y.freed and m.intro.visible, "%.1f s" % (secs * 0.05))
	for i in 3:
		await _wait(1.6)
		await _shot("esse_frei_%d" % (i + 1))
		m.intro._t = 9.0
		m.intro._hold = 0.0
		await _wait(0.1)
	m.intro.finish()
	m.manual = true
	_sim(m, 0.2)
	var o := ms.friend()
	_check("Odrun kaempft mit und zaehlt nicht als Trupp", o != null and o.kind == "odrun" and b.smith == o and "Odrun" in str(ms.goals()))
	_drop(o, guard.pos + Vector2(5, 0))
	guard.hp = guard.cap()
	var full := guard.hp
	b._wound(guard, 20.0)
	_check("Neben Odrun tut es weniger weh", absf(full - guard.hp - 15.0) < 0.1, "%.1f" % (full - guard.hp))
	_check("Odrun laesst die Waffen gluehen", b.use_skill(o))
	_sim(m, 0.2)
	_check("und die Trupps neben ihr auch", guard.ember_t > 0.0)
	await _look(m, o.pos, 30.0, "esse_odrun")
	var normal := b._ledger(own[1], y.boss)
	_check("Nur gluehende Waffen treffen Merrowin voll", normal == 0.5 and b._ledger(guard, y.boss) == 1.0)
	# Das Buch
	var dead := b.squads.filter(func(s: Squad) -> bool: return s.kind == "undead" and s.side == Squad.EVIL).size()
	b.fallen = Tally.DEBT * (y.raised + 1)
	_sim(m, 0.1)
	_check("Eine volle Seite weckt Untote", b.squads.filter(func(s: Squad) -> bool: return s.kind == "undead" and s.side == Squad.EVIL).size() == dead + 1 and y.debt() < Tally.DEBT)
	# Die Horde legt zurueck
	y._crew_t = 0.0
	_drop(guard, home)
	var near: Squad = ms.spawn.call("goblin", stem.bench(y.cage.at), 0.0)
	near.home = near.pos
	_sim(m, 0.1)
	var crew := b.squads.filter(func(s: Squad) -> bool: return s.crank >= 0 and s.side == Squad.EVIL)
	_check("Die Horde schickt jemanden zur Schleuse", crew.size() == 1)
	secs = 0
	while stem.hot == 1 and secs < 60:
		_sim(m, 1.0)
		secs += 1
	_check("und lenkt die Lava zurueck", stem.hot == 0, "%d s" % secs)
	# Speichern
	t.lava.turn(forge, 1, true)
	var body := SaveGame._collect(m)
	t.lava.turn(forge, 0, true)
	y.cage.open = false
	m.chosen.clear()
	SaveGame.apply(m, body)
	y = ms.tally
	_check("Laden behaelt Schleusen, Kerker und General", forge.hot == 1 and stem.hot == 0 and y.freed and y.cage.open and y.boss in b.squads and ms.friend() != null and t.linked(ms.villages[3].post, y.boss.pos))
	# Merrowin
	guard = b.squads.filter(func(s: Squad) -> bool: return s.side == Squad.GOOD and s.kind == "guard")[0]
	for s in b.squads:
		if s.side == Squad.EVIL and s != y.boss:
			s.hurt(9999.0)
	_drop(guard, y.boss.pos + Vector2(-5, 6))
	m.manual = false
	secs = 0
	while not m.intro.visible and secs < 40:
		m.advance(0.05)
		secs += 1
	_check("Merrowin begruesst euch", m.intro.visible and y.met)
	for i in 2:
		await _wait(1.6)
		await _shot("esse_zaehler_%d" % (i + 1))
		m.intro._t = 9.0
		m.intro._hold = 0.0
		await _wait(0.1)
	m.intro.finish()
	m.manual = true
	y.boss.hurt(5000.0)
	_check("Er faellt nicht vor der Zeit", not y.boss.dead and y.boss.hp > 550.0)
	_sim(m, 0.2)
	_check("Bei halber Kraft schliesst er das Buch", y.shut and forge.hot == 0 and b.nearby(y.boss.pos, 20.0, Squad.EVIL) >= 3)
	await _look(m, y.boss.pos, 44.0, "esse_buch")
	y.boss.hurt(5000.0)
	m.manual = false
	for i in 5:
		if ms.phase != "parley":
			m.advance(0.05)
	_check("Dann gibt er auf", ms.phase == "parley" and ms.topic == "merrowin" and not ms.over)
	await _wait(1.8)
	await _shot("esse_ende")
	m.intro.finish()
	await _wait(0.3)
	Sound.hush()
	await _shot("esse_merrowin")
	m.hud.story.hide()
	ms.decide("weiter")
	await _wait(0.4)
	Sound.hush()
	await _shot("esse_wahl")
	_check("Danach geht es um Brumdar", ms.topic == "brumdar" and not ms.over and m.hud.story.visible)
	m.hud.story.hide()
	m.manual = true
	ms.decide("schweigen")
	_check("Die Entscheidung beendet das Kapitel", ms.over and ms.won and Story.choice("brumdar") == "schweigen")
	Story._now["ysmeth"] = "frei"
	m.start()
	_check("Neustart setzt alles zurueck", not ms.tally.freed and stem.hot == 0 and ms.friend() == null and ms.tally.cage.time == 4.0 and not ms.over)
	ms.tally._free()
	_sim(m, 0.1)
	ms.friend().hurt(9999.0)
	_sim(m, 0.3)
	_check("Faellt Odrun, ist das Kapitel verloren", ms.over and not ms.won)


## Stellt einen Trupp ohne Marsch an einen Ort.
## Pikk wartet im Dorf, empfaengt Tarin in einer kurzen Szene, danach kommt die Frage.
func _meet_pikk(m: Node) -> void:
	var ms: Mission = m.mission
	m.start()
	m.manual = true
	m.advance(0.05)
	_check("Pikk ist von weitem nicht zu sehen", ms.elder != null and not ms.elder.visible and ms.elder not in m.squads)
	ms.captain().pos = ms.fort().post
	m.advance(0.05)
	_check("Pikk steht im Dorf", ms.elder.visible and ms.elder.men == 1 and m.terrain.walkable(ms.elder.pos))
	ms.phase = "parley"
	ms.topic = "pikk"
	m.manual = false
	ms.parley.emit("pikk")
	await _through(m, "krummbach", 2, "krumm")
	_check("Danach fragt er", m.hud.story.visible)
	m.hud.story.visible = false
	Sound.hush()
	ms.phase = ""
	m.start()
	m.manual = false


## Ueberspringt eine Szene und macht unterwegs Bilder davon.
func _through(m: Node, name: String, shots: int, tag := "salz") -> void:
	m.manual = false
	var n := 0
	while not m.intro.visible and n < 40:
		m.advance(0.05)
		n += 1
	_check("Szene " + name, m.intro.visible)
	for i in shots:
		if not m.intro.visible:
			break
		await _wait(1.6)
		await _shot("%s_%s_%d" % [tag, name, i + 1])
		m.intro._t = 9.0
		m.intro._hold = 0.0
		await _wait(0.1)
	if m.intro.visible:
		m.intro.finish()
	await _wait(0.1)
	m.manual = true


## Kapitel 9: Verbuendete an den Eidfeuern, Hilferufe, Boeen, Vharoth und die Abloesung.
func _keep(m: Node) -> void:
	var good := "--allein" not in OS.get_cmdline_user_args()
	Story._now["pikk"] = "verschont" if good else "vertrieben"
	Story._now["ysmeth"] = "frei" if good else "gefangen"
	Story._now["brumdar"] = "wahrheit" if good else "schweigen"
	Story._now["urshka"] = "heimkehr" if good else "buendnis"
	m.manual = true
	m.start()
	var ms: Mission = m.mission
	var b: Battle = m.battle
	var t: Terrain = m.terrain
	var q := ms.relief
	var clear := func() -> void:
		for s in b.squads:
			if s.side == Squad.EVIL and s != q.boss:
				s.floor_hp = 0.0
				s.hurt(9999.0)
		_sim(m, 0.2)
	_check("Vertrauen wird gezaehlt", Relief.trust() == (4 if good else 1))
	var film := Story.opening(10, t, ms)
	for i in Relief.LORDS.size():
		var hero := q.lord(Relief.LORDS[i])
		var shown := film.filter(func(shot: Dictionary) -> bool: return shot.get("who", "") == Relief.LORDS[i])
		_check("Vorspann zeigt %s mit Trupps" % Relief.LORDS[i], shown.size() == 1 and q.crew(i).all(func(c: Squad) -> bool: return c.pos.distance_to(Vector2(shown[0]["to"].x, shown[0]["to"].y)) < 16.0) and not t.in_forest(hero.pos + Vector2(0, 8)))
	_check("Jeder Held hat eigene Trupps", q.crew(0).size() == 4 and q.crew(1).size() == (4 if good else 5) and q.crew(2).size() == 4)
	_check("Fuenf eigene Trupps und Pioniere", ms.squads_of(Squad.GOOD) == (6 if good else 7), str(ms.squads_of(Squad.GOOD)))
	_check("Vorsprung durch Urshkas Buendnis", b.squads.filter(func(s: Squad) -> bool: return s.kind == "orc" and s.ally).size() == (0 if good else 2))
	_sim(m, 0.3)
	await _look(m, Vector2(0, -10), 190.0, "feste_karte")
	await _look(m, q.court() + Vector2(0, 14), 92.0, "feste_hof")
	await _look(m, q.mouth() + Vector2(0, 8), 52.0, "feste_tor")
	await _look(m, t.start, 50.0, "feste_start")
	await _look(m, ms.fort().at, 60.0, "feste_dorf")
	for f in q.fires:
		var way := t.find_path(t.start, f.beside(t, t.start), false)
		_check("Weg zum " + f.title, not way.is_empty() and way[-1].distance_to(f.at) < Brazier.NEAR)
		await _look(m, f.at, 60.0, "feste_feuer_" + f.title)
	_check("Das Tor ist zu", t.find_path(t.start, q.throne(), false)[-1].distance_to(q.throne()) > 20.0)
	# Die Verbuendeten holen sich die Feuer allein
	q.rest_t = 999.0
	var n := 0
	while q.burning() < 3 and n < 150:
		_sim(m, 1.0)
		n += 1
	_check("Verbuendete zuenden alle drei Feuer allein an", q.burning() == 3, "%d Feuer nach %d s" % [q.burning(), n])
	_check("Das Tor schmilzt", q.melt > 0.0)
	await _look(m, q.fires[0].at, 60.0, "feste_brennt")
	clear.call()
	# Hilferuf, rechtzeitig
	q.rest_t = 0.05
	q.probe_t = 999.0
	_sim(m, 0.2)
	var i := q.plea
	_check("Einer ruft um Hilfe, die Frist laeuft", i >= 0 and q.left > 55.0 and q.foes().size() == 3 and ms.pleas().size() == 1 and "Hilfe" in q.aim(), q.aim())
	_check("Ysmeths Wissen schenkt Zeit", (q.left > 70.0) != good)
	_sim(m, 24.0)
	_check("Ohne euch steht es auf der Kippe", q.plea == i and q.foes().size() == 3 and q.fires[i].lit and not q.down.has(Relief.LORDS[i]), "%d" % q.foes().size())
	await _look(m, q.fires[i].at, 60.0, "feste_not")
	await _look(m, ms.fort().at, 60.0, "feste_schild")
	var guard: Squad = b.squads.filter(func(s: Squad) -> bool: return s.kind == "guard")[0]
	_drop(guard, q.fires[i].beside(t, t.start))
	var was := q.left
	_sim(m, 1.0)
	_check("Mit eurer Hilfe haelt die Frist an", q.near and absf(q.left - was) < 0.2)
	n = 0
	while q.plea >= 0 and n < 90:
		guard.hp = maxf(guard.hp, guard.cap() * 0.6)
		_sim(m, 1.0)
		n += 1
	_check("Welle abgewehrt", q.saved == 1 and q.plea == -1 and q.fires[i].lit, "%d s" % n)
	clear.call()
	# Hilferuf, zu spaet
	_drop(guard, t.start)
	q.rest_t = 0.05
	_sim(m, 0.2)
	i = q.plea
	_check("Der naechste Ruf kommt von woanders", i >= 0 and i != q.fires.size() and q.calls == 2)
	q.left = 0.1
	_sim(m, 0.3)
	var who := q.lord(Relief.LORDS[i])
	_check("Zu spaet: Feuer aus, Held am Boden", q.failed == 1 and not q.fires[i].lit and q.down.has(who.kind) and not ms.over)
	await _look(m, who.pos, 40.0, "feste_verwundet")
	clear.call()
	_sim(m, Relief.LYING + 1.0)
	_check("Er steht wieder auf, sein Trupp ist voll", not q.down.has(who.kind) and who.hp > who.cap() * 0.6 and q.crew(i).size() >= 4)
	n = 0
	while q.burning() < 3 and n < 120:
		q.rest_t = 99.0
		_sim(m, 1.0)
		n += 1
	_check("Sie holen das Feuer zurueck", q.burning() == 3, "%d s" % n)
	# Eisige Boee
	clear.call()
	q.rest_t = 999.0
	_drop(guard, Vector2(150, 140))
	var archer: Squad = b.squads.filter(func(s: Squad) -> bool: return s.kind == "archer" and not s.ally)[0]
	_drop(archer, q.fires[0].at + Vector2(0, 14))
	guard.hp = guard.cap()
	archer.hp = archer.cap()
	q.warn_t = 0.0
	q.blow_t = 0.0
	q.gust_t = 0.05
	_sim(m, 0.3)
	_check("Die Boee wird angekuendigt", q.warn_t > 7.0 and not q.blowing())
	await _look(m, q.fires[0].at, 70.0, "feste_boeewarnung")
	_sim(m, 9.0)
	await _look(m, ms.fort().at + Vector2(0, 30), 70.0, "feste_boee")
	_sim(m, 8.0)
	_check("Im Freien kostet sie Kraft, am Feuer nicht", guard.hp < guard.cap() * 0.95 and guard.men == guard._full and guard.cold_t > 0.0 and archer.hp >= archer.cap() * 0.99, "%.2f %.2f" % [guard.health(), archer.health()])
	_sim(m, 8.0)
	# Tor
	var c := ms.captain()
	q.melt = 0.9999
	m.manual = false
	n = 0
	while q.stage == Relief.FIRES and n < 60:
		q.rest_t = 99.0
		_sim(m, 0.1)
		n += 1
	await _through(m, "tor", 2, "feste")
	_check("Drei Feuer oeffnen das Tor", q.stage == Relief.GATE and t.find_path(t.start, q.throne(), false)[-1].distance_to(q.throne()) < 4.0)
	clear.call()
	if c.inside:
		ms.leave(c.inside)
	_drop(c, q.mouth() + Vector2(0, 10))
	_sim(m, 30.0)
	_check("Die Verbuendeten folgen Tarin", Relief.LORDS.all(func(k: String) -> bool: return q.lord(k).pos.distance_to(c.pos) < 60.0), str(Relief.LORDS.map(func(k: String) -> int: return int(q.lord(k).pos.distance_to(c.pos)))))
	_drop(c, q.court() + Vector2(0, 26))
	m.manual = false
	_sim(m, 0.1)
	await _through(m, "vharoth", 3, "feste")
	_check("Vharoth stellt sich", q.stage == Relief.BOSS and q.met)
	Sound._it._listen(0.1, b, ms)
	_check("Sein Stueck ist dran", Sound._it._final and Sound._it._want_heat == 1.0)
	var hp := q.boss.hp
	q.boss.hurt(9999.0)
	_check("Er laesst sich nicht erschlagen", not q.boss.dead and q.boss.hp == hp)
	# Die vier Eide
	for turn in 4:
		var kind: String = (Relief.LORDS + ["captain"])[turn]
		if c.inside:
			ms.leave(c.inside)
		_drop(c, q.fires[1].at + Vector2(12, 36))
		q.hunt_t = 0.05
		if turn == 3:
			m.manual = false
		_sim(m, 0.1)
		if turn == 3:
			await _through(m, "dunkel", 3, "feste")
			_check("Alle Feuer sind aus", q.burning() == 0)
			var came := b.squads.filter(func(s: Squad) -> bool: return s.ally and not s.has_meta("fire") and (s.kind in ["pikk", "archer", "dwarf"] or s.kind == "orc" and good)).size()
			_check("Alte Freunde kommen", came == (8 if good else 0), str(came))
			await _look(m, q.fires[1].at, 80.0, "feste_freunde")
		_check("Eid geloescht: " + kind, q.robbed == kind and not q.fires[1 if turn == 3 else turn].lit)
		_sim(m, 1.0)
		_check("Ohne Eid keine Kraft", (b.muse == null if turn == 0 else b.smith == null if turn == 1 else b.guide == null if turn == 2 else b.chief == null))
		if turn == 0:
			await _look(m, q.lord(kind).pos, 60.0, "feste_ohneeid")
		clear.call()
		n = 0
		if turn == 3:
			_drop(c, q.fires[1].beside(t, c.pos))
			m.manual = false
			while q.robbed != "" and n < 50:
				_sim(m, 0.1)
				n += 1
			await _through(m, "vier", 3, "feste")
		while q.robbed != "" and n < 140:
			_sim(m, 1.0)
			q.hunt_t = 30.0
			n += 1
		_check("Eid erneuert: " + kind, q.robbed == "" and q.turn == turn + 1, "%d s" % n)
	_check("Vier Eide, Vharoth wartet", q.stage == Relief.LAST and q.boss.truce == Squad.PEACE and q.burning() == 3)
	clear.call()
	_sim(m, 4.0)
	await _look(m, q.throne() + Vector2(0, 8), 60.0, "feste_wartet")
	_drop(c, q.boss.pos + Vector2(0, 7))
	m.manual = false
	_sim(m, 0.1)
	await _through(m, "abloesung", 19 if good else 18, "feste")
	_check("Schlussmusik statt Siegesmusik", Sound._it._song == "ende", Sound._it._song)
	_check("Kapitel und Feldzug gewonnen", ms.over and ms.won and q.stage == Relief.DONE and Story.choice("ende") == ("wache" if good else "allein"))
	m.start()
	_check("Neustart setzt alles zurueck", q.burning() == 0 and q.stage == Relief.FIRES and q.melt == 0.0 and q.turn == 0 and not ms.over and q.crew(0).size() == 4 and q._gate.visible)


## Kapitel 8: Nebel, Laternen, Qarrith und seine Abbilder.
func _swamp(m: Node) -> void:
	for who: String in Squad.PALS:
		if "--" + who in OS.get_cmdline_user_args():
			Lang._store("begleitung", who)
	m.manual = true
	m.start()
	var ms: Mission = m.mission
	var b: Battle = m.battle
	var t: Terrain = m.terrain
	var q := ms.moor
	_sim(m, 0.3)
	_check("Gewaehlte Begleitung ist dabei", ms.friend() != null and ms.friend().kind == Roster.mate() and ms.goals().any(func(g: Array) -> bool: return tr(ms._pal()[0]) in g[0] and Roster.mate() == String(ms._pal()[0]).to_lower()))
	await _look(m, Vector2(0, 20), 190.0, "moor_karte")
	await _look(m, t.start, 50.0, "moor_start")
	for i in 3:
		await _look(m, q.lamps[i].at, 60.0, "moor_laterne_%d" % i)
	await _look(m, ms.villages[0].at, 60.0, "moor_dorf")
	for i in q.banks():
		await _look(m, Vector2(q.bank(i).x, q.bank(i).y), 70.0, "moor_nebel_%d" % i)
	for l in q.lamps:
		var way := t.find_path(t.start, l.beside(t, t.start), false)
		_check("Weg zur " + l.title, not way.is_empty() and way[-1].distance_to(l.at) < Brazier.NEAR)
	_check("Der Turm ist gesperrt", q.place(1).distance_to(t.find_path(t.start, q.place(1), false)[-1]) > 10.0)
	# Nebel
	var guard: Squad = b.squads.filter(func(s: Squad) -> bool: return s.side == Squad.GOOD and s.kind == "guard")[0]
	var orc: Squad = b.squads.filter(func(s: Squad) -> bool: return s.kind == "orc")[0]
	var fog := q.bank(0)
	var mid := Vector2(fog.x, fog.y)
	for s in b.squads:
		if s.side == Squad.EVIL and s != orc and s.pos.distance_to(mid) < 60.0:
			s.hurt(9999.0)
	_drop(guard, mid + Vector2(10, 0))
	_drop(orc, mid + Vector2(-10, 0))
	b._look()
	_check("Im Nebel sieht man einander nicht", guard.misty and not orc.seen and not guard.seen and b.view(guard) <= Battle.MIST)
	_drop(orc, mid + Vector2(-2, 0))
	b._look()
	_check("nur ganz nah", orc.seen)
	orc.hurt(9999.0)
	var at := q.bank(0)
	_sim(m, 10.0)
	_check("Die Baenke kriechen den kleinen Schwaden nach", q.scouts(0).size() == 2 and q.body(0).size() == 3 and Vector2(q.bank(0).x, q.bank(0).y).distance_to(Vector2(at.x, at.y)) > 14.0)
	for s in b.squads:
		if s.side == Squad.EVIL:
			s.hurt(9999.0)
	_sim(m, 0.2)
	# Laternen
	var r := q._r
	for i in 3:
		_drop(guard, q.lamps[i].beside(t, t.start))
		if i == 2:
			m.manual = false
			var n := 0
			while not q.lamps[i].lit and n < 200:
				_sim(m, 0.1)
				n += 1
			await _through(m, "laternen", 2, "moor")
		else:
			_sim(m, 5.0)
		_check("Laterne %d brennt, die Dunkelheit weicht" % (i + 1), q.lamps[i].lit and q._r < r, "%.0f" % q._r)
		r = q._r
		if i < 2:
			_check("Die Horde antwortet", ms._storm_left() > 0)
			await _look(m, q.lamps[i].at, 60.0, "moor_licht_%d" % i)
			await _look(m, q.tower(), 110.0, "moor_dunkel_%d" % i)
			for s in b.squads:
				if s.side == Squad.EVIL:
					s.hurt(9999.0)
			_sim(m, 0.2)
	await _look(m, q.tower() + Vector2(0, 12), 80.0, "moor_turm")
	for i in 4:
		_check("Platz frei: " + Moor.PLACES[i], t.walkable(q.place(i)) and t.find_path(t.start, q.place(i), false)[-1].distance_to(q.place(i)) < 3.0)
	# Der General
	var c := ms.captain()
	_drop(c, q.tower() + Vector2(0, 37))
	m.manual = false
	_sim(m, 0.1)
	await _through(m, "turm", 3, "moor")
	_check("Vier Qarriths, einer echt", q.stage == Moor.MASKS and q.figures().size() == 4)
	_drop(guard, q.tower() + Vector2(0, 46))
	_sim(m, 3.2)
	_check("Er verplappert sich", m.hud.hint.text == tr(q.riddle()), m.hud.hint.text)
	await _look(m, q.tower() + Vector2(0, 16), 78.0, "moor_vier")
	for round_ in 3:
		if round_ == 0:
			var fake := q.fakes[0]
			guard.hp = guard.cap()
			_drop(guard, fake.pos + Vector2(0, 14))
			guard.foe = fake
			var before := ms.squads_of(Squad.EVIL)
			_sim(m, 3.0)
			_check("Das falsche Abbild platzt, die Horde steht da", q.wrong == 1 and q.fakes.filter(func(f: Squad) -> bool: return is_instance_valid(f) and not f.dead).size() == 2 and q.stage == Moor.MASKS, "%d %d" % [before, ms.squads_of(Squad.EVIL)])
			await _look(m, guard.pos, 60.0, "moor_falsch")
			for s in b.squads:
				if s.side == Squad.EVIL and s not in q.figures():
					s.hurt(9999.0)
		# Dunkelheit
		_drop(guard, q.boss.pos + Vector2(0, 12))
		guard.hp = guard.cap()
		guard.foe = q.boss
		_sim(m, 2.0)
		_check("Der echte ist gefunden, die anderen sind fort", q.stage == Moor.OPEN and q.figures().size() == 1, str(q.stage))
		if round_ == 0:
			q.veil_t = 0.05
			_sim(m, 0.2)
			_check("Er verraet, wohin die Dunkelheit faellt", q.veil_left > 6.0 and m.hud.hint.text == tr(Moor.WARNS[q.veil_i]))
			_drop(guard, q.place(q.veil_i) + Vector2(2, 3))
			_sim(m, 5.4)
			await _look(m, q.place(q.veil_i), 60.0, "moor_warnung")
			guard.hp = guard.cap()
			_sim(m, 1.8)
			_check("Wer bleibt, wird getroffen", guard.hp < guard.cap() * 0.87, "%.0f von %.0f" % [guard.hp, guard.cap()])
			await _look(m, q.place(q.veil_i), 60.0, "moor_schleier")
		for s in b.squads:
			if s.side == Squad.EVIL and s != q.boss:
				s.hurt(9999.0)
		if round_ == 2:
			m.manual = false
		q.boss.hurt(9999.0)
		_sim(m, 0.1)
		if round_ < 2:
			_check("Er entkommt, neue Runde", q.turn == round_ + 2 and q.stage == Moor.MASKS and q.figures().size() == 4 and not ms.over)
	await _through(m, "wachbuch", 9, "moor")
	_check("Kapitel gewonnen", ms.over and ms.won and q.stage == Moor.DONE)
	m.start()
	_check("Neustart setzt alles zurueck", q.burning() == 0 and q.stage == Moor.LAMPS and q._r > 50.0 and not ms.over and not q.met)
	Lang._store("begleitung", "sileth")


## Kapitel 7: Gewitter, Zweikampf, Raunas Tierform und Qarriths Angriff.
func _salt(m: Node) -> void:
	var answer := "heimkehr" if "--heimkehr" in OS.get_cmdline_user_args() else "buendnis"
	m.manual = true
	m.start()
	var ms: Mission = m.mission
	var b: Battle = m.battle
	var d := ms.duel
	var th := ms.thunder
	_sim(m, 0.3)
	await _look(m, Vector2(0, 20), 170.0, "salz_karte")
	await _look(m, th.pillars[0], 60.0, "salz_saeule")
	await _look(m, d.ring() + Vector2(0, -8), 62.0, "salz_ring")
	await _look(m, ms.villages[0].at, 60.0, "salz_dorf")
	await _look(m, ms.villages[3].at, 60.0, "salz_lager")
	var r := ms.friend()
	var c := ms.captain()
	_check("Rauna ist von Anfang an dabei", r != null and r.kind == "rauna" and b.guide == r)
	_check("Ihre Tierform verschweigt sie", not b.use_skill(r) and r.secret)
	# Tempo in ihrer Naehe
	var own := b.squads.filter(func(s: Squad) -> bool: return s.side == Squad.GOOD and s.kind == "guard")
	var guard: Squad = own[0]
	# Wen der Blitz erschlaegt, der verschwindet sofort aus allen Listen, sonst stuerzt das Spiel ab
	var prey: Squad = b.squads.filter(func(s: Squad) -> bool: return s.side == Squad.GOOD and not s.leads() and s != r and s.kind != "guard")[0]
	_drop(prey, th.pillars[1] + Vector2(5, 0))
	prey.hp = 1.0
	th.mark = 1
	th.left = 0.01
	m.advance(0.05)
	_check("Vom Blitz erschlagen heisst sofort weg", prey.dead and prey not in b.squads and prey not in m.squads)
	th.start()
	# Gewitter
	_drop(guard, th.pillars[0] + Vector2(5, 0))
	var foe: Squad = ms.spawn.call("orc", th.pillars[0] + Vector2(-5, 0), 0.0)
	foe.truce = Squad.PEACE
	guard.hp = guard.cap()
	foe.hp = foe.cap()
	var before := [guard.hp, foe.hp]
	th.mark = 0
	th.left = Thunder.WARN
	_sim(m, 2.6)
	await _look(m, th.pillars[0], 60.0, "salz_warnung")
	_sim(m, 2.3)
	_check("Der Blitz trifft beide Seiten", guard.hp < before[0] - 1.0 and foe.hp < before[1] - 1.0, "%.0f und %.0f" % [before[0] - guard.hp, before[1] - foe.hp])
	_check("Ein Blitz zeigt alle Feinde", b.flare and b.squads.all(func(s: Squad) -> bool: return s.dead or s.side == Squad.GOOD or s.seen))
	th._since = 0.02
	th._draw()
	th.flash = 1.0
	await _look(m, th.pillars[0], 60.0, "salz_blitz")
	_sim(m, 6.0)
	_check("Danach sind sie wieder verborgen", not b.flare and b.squads.any(func(s: Squad) -> bool: return s.side == Squad.EVIL and not s.seen))
	foe.hurt(9999.0)
	# Vor der Forderung bleibt Urshka unangetastet
	_drop(guard, d.boss.pos + Vector2(0, 6))
	guard.foe = d.boss
	_sim(m, 1.0)
	_check("Urshka wartet und wird nicht angegriffen", d.boss.hp >= d.boss.cap() - 0.1 and guard.foe == null)
	_drop(guard, ms.level["start"])
	for s in b.squads:
		if s.side == Squad.EVIL and s.truce == Squad.NONE:
			s.hurt(9999.0)
	_sim(m, 0.2)
	for v in ms.villages:
		if v.side == Squad.EVIL:
			v.side = Squad.GOOD
	m.manual = false
	_sim(m, 0.1)
	_check("Beide Aussenlager gefallen: Urshka fordert Tarin", d.stage == Duel.CALL)
	await _through(m, "forderung", 3)
	# Erster Versuch: verloren
	_drop(c, d.ring() + Vector2(0, 6))
	_drop(r, d.ring() + Vector2(6, 24))
	_drop(guard, d.ring() + Vector2(-5, 26))
	m.manual = false
	_sim(m, 0.1)
	_check("Der Zweikampf beginnt im Kreis", d.stage == Duel.FIGHT)
	await _through(m, "zweikampf", 2)
	_sim(m, 4.0)
	await _look(m, d.ring(), 62.0, "salz_kampf")
	var n := 0
	while d.blow_left <= 0.0 and n < 300:
		_sim(m, 0.1)
		n += 1
	_check("Urshka holt sichtbar aus", d.blow_left > 0.0, "%.1f s" % (n * 0.1))
	_sim(m, 1.2)
	await _look(m, d.ring(), 46.0, "salz_hieb")
	var hp := c.hp
	_sim(m, 1.4)
	_check("Wer stehen bleibt, wird schwer getroffen", hp - c.hp > 50.0, "%.0f" % (hp - c.hp))
	n = 0
	m.manual = false
	while d.stage == Duel.FIGHT and n < 1200:
		_sim(m, 0.1)
		n += 1
	_check("Ohne Ausweichen verliert Tarin, das Kapitel geht weiter", d.tries == 1 and not ms.over and not c.dead and d.wait_t > 0.0, "%.0f s" % (n * 0.1))
	await _through(m, "verschont", 1)
	_check("In der Pause greift ihr Heer an", ms._storm_left() > 0)
	for s in b.squads:
		if s.wave:
			s.hurt(9999.0)
	c.hp = c.cap()
	d.wait_t = 0.3
	_sim(m, 0.5)
	# Zweiter Versuch, mit Einmischung
	_drop(c, d.ring() + Vector2(0, 6))
	m.manual = false
	_sim(m, 0.1)
	await _through(m, "zweikampf", 2)
	_drop(guard, d.ring() + Vector2(5, 5))
	n = 0
	while not d.broken and n < 100:
		guard.path.clear()
		_sim(m, 0.1)
		n += 1
	_check("Mischt sich ein Trupp ein, greift ihr Heer ein", d.broken, "%.1f s" % (n * 0.1))
	_check("und ihre Orks kaempfen wirklich", d.crew().all(func(s: Squad) -> bool: return s.truce == Squad.NONE))
	# Ausweichen
	c.hp = c.cap()
	d.blow_t = 0.0
	_drop(c, d.boss.pos + Vector2(0, 3))
	n = 0
	while d.blow_left <= 0.0 and n < 100:
		_sim(m, 0.1)
		n += 1
	hp = c.hp
	c.order(d.ring() + (c.pos - d.ring()).rotated(1.6).limit_length(9.0))
	_drop(c, d.blow_at + (d.ring() - d.blow_at).normalized() * 7.0)
	_sim(m, 2.4)
	_check("Ausgewichen: Urshka steht offen", d.dodged > 0 and d.boss.open_t > 0.0)
	await _look(m, d.ring(), 46.0, "salz_offen")
	d.boss.hp = d.boss.floor_hp
	m.manual = false
	_sim(m, 0.1)
	_check("Bei halber Kraft will sie reden", ms.phase == "parley" and ms.topic == "urshka" and not d.boss.dead)
	n = 0
	while not m.hud.story.visible and n < 60:
		if m.intro.visible:
			await _wait(1.4)
			await _shot("salz_gespraech")
			m.intro.finish()
		await _wait(0.1)
		n += 1
	await _wait(1.0)
	await _shot("salz_wahl")
	_check("Die Entscheidung ist zu sehen", m.hud.story.visible)
	m.hud.story.visible = false
	m.get_tree().paused = false
	ms.decide(answer)
	_check("Die Wahl ist gespeichert", Story.choice("urshka") == answer and d.stage == Duel.LAST)
	await _through(m, "verrat", 4)
	if answer == "buendnis":
		_check("Die Orks kaempfen mit", d.boss.side == Squad.GOOD and d.crew().all(func(s: Squad) -> bool: return s.ally and s.side == Squad.GOOD))
	else:
		_check("Die Orks ziehen ab", b.squads.all(func(s: Squad) -> bool: return s.side == Squad.GOOD or s.has_meta("gone")))
		_sim(m, 36.0)
		_check("und sind bald fort", not b.squads.any(func(s: Squad) -> bool: return s.has_meta("gone") and not s.dead))
	# Raunas Tierform
	d.wave_t = 60.0 if d.sent == 0 else d.wave_t
	for s in b.squads:
		if s.wave:
			s.hurt(9999.0)
	_drop(r, d.ring())
	_drop(guard, d.ring() + Vector2(4, 0))
	r.combat_t = 4.0
	d.fought = 2.0
	m.manual = false
	_sim(m, 0.1)
	_check("Der Wolf bricht hervor", d.woken and r.beast() and not r.secret)
	await _through(m, "wolf", 3)
	r.skill_t = 9.0
	_sim(m, 0.1)
	await _look(m, r.pos, 28.0, "salz_wolf")
	r.skill_t = 9.0
	_sim(m, 0.1)
	_check("Neben einem Trupp bleibt sie lenkbar", not r.raging())
	for s in b.squads:
		if s.side == Squad.GOOD and s != r:
			_drop(s, ms.level["start"])
	r.skill_t = 9.0
	_sim(m, 0.1)
	_check("Allein verliert sie die Kontrolle", r.raging())
	r.skill_t = 0.1
	_sim(m, 0.3)
	_check("Danach ist sie wieder Rauna", not r.beast() and not r.raging())
	d.wave_t = 0.0
	n = 0
	while not ms.over and n < 80:
		for s in b.squads:
			if s.wave and n % 3 == 2:
				s.hurt(9999.0)
		_sim(m, 1.0)
		n += 1
	_check("Nach drei Angriffen ist das Kapitel gewonnen", ms.over and d.sent == Duel.WAVES, "%d Angriffe, %d s" % [d.sent, n])


func _drop(s: Squad, at: Vector2) -> void:
	s.pos = at
	s.home = at
	s.path.clear()
	s.foe = null
	s.chasing = false
	s.combat_t = 0.0
	for i in s._men.size():
		s._men[i] = at


## Kamerafahrt vor der Mission: laeuft, haelt das Spiel an, laesst sich weitertippen und ueberspringen.
func _told(m: Node) -> void:
	for v: Village in m.mission.villages:
		_check("Turm steht auf keinem Feld: " + v.title, not m.terrain.near_field(v.post, 3.0), str(v.post))
	if Levels.current in Story.PATH: # mit Truppenwahl, wie im echten Spiel
		var cfg := ConfigFile.new() # Lang._store schreibt in Pruefungen nichts
		cfg.load(Lang.FILE)
		var plain := cfg.encode_to_text()
		cfg.set_value("spiel", "alles_offen", true)
		cfg.set_value("spiel", "truppen", ["guard", "archer", "wolf", "dwarf", "rider", "cat"])
		cfg.save(Lang.FILE)
		Roster.on = true
		m.start()
		cfg.clear()
		cfg.parse(plain)
		cfg.save(Lang.FILE)
		_check("Gewaehlte Truppen sind da", "wolf" in m.mission.picks and "rider" in m.mission.picks)
	m._tell()
	var shots: Array = m.intro._shots
	_check("Kapitelkarte zuerst", m.intro.visible and not m.hud.visible and m.intro.step == -1 and shots.size() >= 4)
	if DisplayServer.get_name() != "headless":
		m.intro._t = 3.4
		await _wait(0.2)
		await _shot("fahrt_%d_karte" % Levels.current)
	await _wait(0.4)
	await _tap(Vector2(300, 300))
	_check("Danach die erste Szene", m.intro.step == 0)
	var was: float = m.mission.clock
	for i in shots.size():
		var s: Dictionary = shots[i]
		m.intro.step = i - 1
		m.intro._next()
		await _wait(0.1)
		_check("Kamera ist auf der Karte %d" % i, maxf(absf(m.cam.target.x), absf(m.cam.target.z)) < Terrain.HALF - 12.0, str(m.cam.target))
		for a: Squad in m.intro._cast[i]:
			_check("Darsteller steht gut %d" % i, a.visible and a not in m.squads and m.terrain.walkable(a.pos) and not m.terrain.in_forest(a.pos), "%s %s" % [a.kind, a.pos])
		if DisplayServer.get_name() != "headless":
			await _wait(1.6)
			Sound.hush() # Text ganz zeigen
			await _wait(0.1)
			await _shot("fahrt_%d_%d" % [Levels.current, i])
			var box: Rect2 = m.intro._text.get_global_rect()
			_check("Text passt", m.intro._text.get_line_count() * m.intro._text.get_line_height() <= 92, str(box))
		else:
			await _wait(0.5)
	for i in shots.size(): # wer schnell weitertippt, sieht trotzdem alle an ihrem Platz
		for c: Dictionary in shots[i].get("cast", []):
			if c.get("kind") == "herald":
				var falk: Squad = m.intro._cast[i][0]
				var hero: Squad = m.mission.captain()
				var to := hero.pos - falk.pos
				_check("Falk steht vor Tarin", falk.visible and falk.path.is_empty() and to.length() < 8.0 and absf(angle_difference(falk.yaw, atan2(to.x, to.y))) < 0.4, "%.1f m, %s" % [to.length(), falk.pos])
	# Wer im Film stehen bleibt, steht in keinem Trupp
	for a: Squad in m.intro.actors:
		if a.side == Squad.GOOD and a.get_meta("stay"):
			for o: Squad in m.squads:
				if o.side == Squad.GOOD and o.visible and o.kind != a.kind:
					var gap := INF
					for one: Vector2 in o._men:
						gap = minf(gap, one.distance_to(a.path[-1] if not a.path.is_empty() else a.pos))
					_check("%s steht frei von %s" % [a.kind, o.kind], gap > 1.6, "%.1f m" % gap)
	m.intro.step = 0
	await _tap(Vector2(300, 300))
	_check("Tippen geht zum naechsten Satz", m.intro.step >= 1 and shots[m.intro.step].has("text"), str(m.intro.step))
	_check("Das Spiel wartet", m.mission.clock == was)
	if "--ende" in OS.get_cmdline_user_args():
		m._back()
	else:
		await _tap(m.intro.skip.get_global_rect().get_center())
	await _wait(0.2)
	_check("Darsteller sind weg", m.intro.actors.is_empty())
	if m.mission.level["kind"] == "parley":
		await _meet_pikk(m)
	_check("Danach beginnt die Mission", not m.intro.visible and m.hud.visible and m.sight.shown.is_empty() and m.cam.swing == 0.0 and m.cam.lean == 0.0)
	await _wait(0.4)
	_check("Die Zeit laeuft", m.mission.clock > was)


## Flaggenturm, Einzug des Hauptmanns, Abstand der Schuetzentuerme und streunende Hasen.
func _claims(m: Node) -> void:
	m.manual = true
	var ms: Mission = m.mission
	var b: Battle = m.battle
	var t: Terrain = m.terrain
	var v: Village = ms.villages.filter(func(o: Village) -> bool: return o.side != Squad.GOOD)[0]
	var c := ms.captain()
	ms._raid_t = INF
	if ms.relief:
		ms.relief.probe_t = INF
		ms.relief.rest_t = INF
		ms.relief.gust_t = INF
		v.side = Village.NONE # hier gehoeren alle Doerfer von Anfang an der Horde
		v.look()
	var crew: Squad = null
	var bow: Squad = null
	for s: Squad in b.squads:
		if s.kind == "engineer" and s.side == Squad.GOOD:
			crew = s
		if s.kind == "archer" and s.side == Squad.GOOD:
			bow = s
	_check("Pioniere sind von Anfang an dabei", crew != null)
	for s: Squad in b.squads.duplicate():
		if s.side == Squad.EVIL and s.pos.distance_to(v.at) < 100.0:
			s.floor_hp = 0.0
			s.hurt(99999.0)
	_sim(m, 0.2)
	if c.inside:
		ms.leave(c.inside)
	_put(crew, t.clearing(t.start)) # im Flusstal stehen sie nach der Rettung schon am Dorf
	_put(c, ms._gate(v))
	c.order(v.at)
	_sim(m, 6.0)
	_check("Turm steht dicht vor dem Dorf", v.post.distance_to(v.at) > v.yard + 3.0 and v.post.distance_to(v.at) < v.yard + 11.0 and absf(t.height(v.post.x, v.post.y) - t.height(v.at.x, v.at.y)) < 1.7, "%.1f vom Zaun" % (v.post.distance_to(v.at) - v.yard))
	_check("Ohne Turm kommt der Hauptmann nicht hinein", v.leader == null and c.pos.distance_to(v.at) > v.yard - 1.0, "%.1f" % c.pos.distance_to(v.at))
	_put(c, v.post + Vector2(4, 0))
	_sim(m, 4.0)
	_check("Ohne Pioniere waechst kein Turm", v.side != Squad.GOOD and v.progress == 0.0, "%.2f" % v.progress)
	_put(crew, v.post + Vector2(0, 5))
	_sim(m, 3.0)
	v._process(5.0)
	if DisplayServer.get_name() != "headless":
		await _look(m, v.post, 42.0, "flagge_bau")
	_sim(m, 6.0)
	v._process(5.0)
	_check("Pioniere bauen den Turm schnell", v.side == Squad.GOOD and v._towers[Squad.GOOD].visible and v._pennants[Squad.GOOD].visible, "%.2f %s, Pioniere %.0f vom Dorf, Weg %d, Gefecht %.1f, Feinde %s" % [v.progress, v.title, crew.pos.distance_to(v.at), crew.path.size(), crew.combat_t, b.squads.filter(func(s: Squad) -> bool: return s.side == Squad.EVIL and s.pos.distance_to(v.at) < v.yard + 30.0).map(func(s: Squad) -> String: return "%s %.0f" % [s.kind, s.pos.distance_to(v.at)])])
	_sim(m, 12.0)
	_check("Hauptmann zieht von selbst ein", v.leader == c, "%s %.0f vom Dorf %s, Feind %s, Haltung %s, links %s" % [ms.over, c.pos.distance_to(v.at), v.side, c.foe.kind if c.foe else "-", c.hold, c.left.title if c.left else "-"])
	if DisplayServer.get_name() != "headless":
		m.camp = v
		await _look(m, v.post, 42.0, "flagge_fertig")
		m.camp = null
		await _look(m, v.at.lerp(v.post, 0.5), 75.0, "dorf_eigen")
	ms.leave(v)
	_sim(m, 5.0)
	_check("Herausgeholt bleibt er draussen", v.leader == null)
	c.order(v.at)
	_sim(m, 8.0)
	_check("Geschickt geht er wieder hinein", v.leader == c)
	# Die Horde muss den Turm erst einreissen und dann selbst einen bauen
	c.hold = true
	var away := v.post
	for i in 16: # weit genug weg, damit niemand eingreift
		if away.distance_to(v.post) < 60.0:
			away = _clearing(m, v.at + Vector2.from_angle(PI * 0.8 + i * 0.4) * 85.0, 8.0)
	_put(crew, away)
	for s: Squad in b.squads:
		if s.side == Squad.GOOD and s != c and s != crew:
			_put(s, crew.pos + Vector2(randf_range(-9, 9), randf_range(-9, 9)))
	var raider: Squad = ms.spawn.call("goblin", v.post + Vector2(5, 0), 0.0)
	raider.wave = true
	ms.leave(v)
	_put(c, crew.pos + Vector2(6, 0))
	_sim(m, 8.0)
	_check("Horde reisst am Turm, nicht am Dorf", v.side == Squad.GOOD and v.damage > 0.05, "%.2f" % v.damage)
	if DisplayServer.get_name() != "headless":
		await _look(m, v.post, 42.0, "flagge_brennt")
	for i in 80:
		if v.side == Squad.GOOD:
			_sim(m, 1.0)
	_check("Ohne Turm gehoert das Dorf niemandem", v.side == Village.NONE and v.lost)
	_sim(m, 40.0)
	_check("Goblins bauen einen Hordenturm", v.side == Squad.EVIL, "%.2f" % v.progress)
	if DisplayServer.get_name() != "headless":
		v.look()
		v._process(5.0)
		await _look(m, v.post, 42.0, "flagge_horde")
	v.folk = 60.0
	raider.hurt(9999.0)
	for s: Squad in b.squads: # sonst ist die Obergrenze der Horde schon erreicht
		if s.side == Squad.EVIL and s.pos.distance_to(v.at) > 60.0:
			s.hurt(99999.0)
	_sim(m, 0.2)
	var had := ms.squads_of(Squad.EVIL)
	var axe: Squad = ms.spawn.call("dwarf", v.post + Vector2(4, 0), 0.0)
	axe.raze = v
	_sim(m, 1.0)
	_check("Die Besatzung macht einen Ausfall", ms.squads_of(Squad.EVIL) == had + 1, "%d statt %d, Grenze %d, Leute %.0f, Turm %.2f" % [ms.squads_of(Squad.EVIL), had + 1, ms.level["raid"]["cap"], v.folk, v.damage])
	for s: Squad in b.squads:
		if s.side == Squad.EVIL and s.pos.distance_to(v.at) < 60.0:
			s.hurt(99999.0)
	v.folk = 0.0
	_put(crew, v.post + Vector2(0, 6))
	for i in 90:
		if v.side != Squad.GOOD:
			_sim(m, 1.0)
	_check("Einreissen und neu bauen gewinnt das Dorf zurueck", v.side == Squad.GOOD, "%d %.2f" % [v.side, v.damage])
	# Turmabstand
	_put(crew, ms._gate(v))
	_check("Kein Schuetzenturm am Dorf", b.refusal(crew) != "" and b.crafts.refusal(crew, "tower") != "")
	_put(crew, _clearing(m, v.at + Vector2(50, -40), 12.0))
	_check("Abseits geht der Turm", b.refusal(crew) == "", b.refusal(crew))
	# Hasen
	var hare: Squad = ms.spawn.call("hare", ms._gate(v), 0.0)
	m._choose([hare])
	m._roam()
	_check("Hasen ziehen los", hare.scouting)
	var full := hare.men * float(hare.stats["hp"])
	var trail := 0.0
	var stormed := false
	var fields := {}
	var near := INF
	var last := hare.pos
	for i in 240:
		_sim(m, 1.0)
		stormed = stormed or hare.breach != null
		if hare.dead:
			break
		trail += hare.pos.distance_to(last)
		last = hare.pos
		fields[b.roam._index(hare.pos)] = true
		for e: Squad in b.squads:
			if e.side == Squad.EVIL and not e.dead:
				near = minf(near, e.pos.distance_to(hare.pos))
	_check("Hasen greifen kein Tor an", not stormed)
	for g in m.terrain.gates():
		_check("Hasen meiden das Tor " + g.title, g.side != Squad.EVIL or b.roam._barred(g.at + g.out * 9.0, PackedVector2Array([g.at - g.out * 9.0])))
	_check("Hasen ueberleben die Erkundung", not hare.dead and hare.men == 1, "naechster Feind %.1f" % near)
	_check("Hasen kommen weit herum", fields.size() >= 25 and trail > 700.0, "%d Felder, %d m" % [fields.size(), trail])
	if not hare.dead:
		hare.order(hare.pos + Vector2(3, 0))
		_check("Befehl beendet das Erkunden", not hare.scouting)


## Wege, Verstecke, Anhoehen und Doerfer, ohne Bedienung.
## Am Felsrand steht niemand im anderen und niemand auf der falschen Hoehe, auch nicht nach einem Marsch.
## Dazu die Lebensleiste und die einfachen Figuren von weit oben.
func _ledge(m: Node) -> void:
	var t: Terrain = m.terrain
	var list: Array[Squad] = []
	for plateau: Array in t.level["plateaus"]:
		var top := Vector2(plateau[0].x, plateau[0].y)
		for k in 12:
			for r: float in [plateau[0].z - 4.0, plateau[0].z + 7.0]:
				var p := top + Vector2.from_angle(k * TAU / 12.0) * r
				if t.open(p) and t.near_cliff(p) and list.size() < 40:
					list.append(m._spawn(["guard", "archer", "dwarf", "rider"][k % 4], p, k * 1.0))
	var judge := func(name: String) -> void:
		var wrong := 0
		var inside := 0
		for s in list:
			for i in s.men:
				wrong += int(not t.level_with(s.pos, s._men[i]))
				for j in i:
					inside += int(s._men[i].distance_to(s._men[j]) < 0.5)
		_check(name, list.size() > 10 and wrong == 0 and inside == 0, "%d Trupps, %d falsche Hoehe, %d ineinander" % [list.size(), wrong, inside])
	judge.call("Am Felsrand hat jeder seinen Platz")
	for s in list:
		s.yaw += 1.2
		s.stand_yaw = s.yaw
		for i in 60:
			s.wake()
			s._place(0.05)
	judge.call("Auch nach dem Drehen bleiben alle oben")
	var s := list[0]
	var full := s.hp
	s.hp = full * 0.6
	_check("Leiste bleibt voll und wird gelb", s.bar() == 1.0 and Bars.tone(s) == Color("f4c53c") and s.men == s._full)
	s.hurt(full * 0.25)
	_check("Erst im Roten wird sie kuerzer und Leute fallen", s.bar() < 0.9 and Bars.tone(s) == Color("ec4632") and s.men < s._full, "%.2f %d" % [s.bar(), s.men])
	Squad.see_from(Squad.AWAY + 1.0, get_tree())
	var tris := func() -> int: return (s._mm.mesh as ArrayMesh).surface_get_array_index_len(0) / 3
	var plain: int = tris.call()
	Squad.see_from(Squad.AWAY - 3.0, get_tree())
	var held: bool = tris.call() == plain
	Squad.see_from(20.0, get_tree())
	# Grafik umstellen, waehrend die Kamera weit weg ist
	Squad._sets.clear()
	Squad._dressed = -1
	Squad.see_from(Squad.AWAY + 30.0, get_tree())
	var size_of := func() -> Array: return [Squad.figure("goblin").surface_get_array_index_len(0) / 3, Squad.figure("goblin").surface_get_array_len(0)]
	var thin: Array = size_of.call()
	Squad.see_from(20.0, get_tree())
	var thick: Array = size_of.call()
	_check("Auch frisch gebaut ist die Fernfassung einfacher", thin[0] < thick[0] and thin[1] < thick[1], "Dreiecke und Ecken %s statt %s" % [thin, thick])
	_check("Von weit oben einfachere Figuren", held and plain * 1.6 < tris.call(), "%d statt %d" % [plain, tris.call()])
	for q in list:
		q.hurt(1e9)
	m.start()


## Jeder Wald ist fuer sich: Drinnen sieht man einander, von draussen und aus dem naechsten Wald nicht.
func _one_wood(m: Node, s: Squad, wood: Vector2) -> void:
	var t: Terrain = m.terrain
	var b: Battle = m.battle
	var id := t.wood_at(wood)
	var deep := Vector2.INF
	var edge := Vector2.INF
	var next := Vector2.INF
	for k in 4000:
		var p := wood + Vector2.from_angle(k * 2.4) * (k * 0.02)
		if not t.walkable(p):
			continue
		var far := p.distance_to(wood)
		if deep == Vector2.INF and t.wood_at(p) == id and far > 11.0:
			deep = p
		elif deep != Vector2.INF and edge == Vector2.INF and t.wood_at(p) == 0 and p.distance_to(deep) > 10.0 and p.distance_to(deep) < 24.0 and absf(t.height(p.x, p.y) - t.height(deep.x, deep.y)) < 1.0:
			edge = p
		if next == Vector2.INF and t.wood_at(p) > 0 and t.wood_at(p) != id:
			next = p
	_check("Zwei Waelder haben zwei Nummern", id > 0 and deep != Vector2.INF and edge != Vector2.INF and next != Vector2.INF, "%s %s %s" % [deep, edge, next])
	var all := b.squads.duplicate()
	var foe: Squad = all.filter(func(q: Squad) -> bool: return q.side == Squad.EVIL and q.kind == "goblin")[0]
	var pal: Squad = all.filter(func(q: Squad) -> bool: return q.side == Squad.GOOD and q.kind == "archer")[0]
	var was := [s.pos, foe.pos, pal.pos]
	b.squads.assign([s, foe, pal])
	var state := func(a: Vector2, c: Vector2) -> Array:
		s.pos = a
		pal.pos = c
		foe.pos = deep
		for q: Squad in [s, foe, pal]:
			q.combat_t = 0.0
			q.spotted_t = 0.0
		b._look()
		return [foe.visible, s.seen, pal.seen]
	var far_off := wood + (wood - deep).normalized() * 200.0
	_check("Im selben Wald sieht man einander", state.call(wood, far_off) == [true, true, false])
	_check("Von draussen bleibt der Feind verborgen", not state.call(edge, far_off)[0])
	_check("Geht ein Trupp hinein, sehen ihn auch die draussen", state.call(wood, edge)[0])
	_check("Aus einem anderen Wald sieht man nicht hinein", not state.call(next, far_off)[0] or next.distance_to(deep) < Battle.SPOT_HIDDEN)
	b.squads.assign(all)
	s.pos = was[0]
	foe.pos = was[1]
	pal.pos = was[2]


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
			cliff = cliff or not t.walkable(top + side * (t.rim(plateau, side) - 6.0 + k * 0.5))
		_check("Steilhang gesperrt", cliff)
	_ledge(m)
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
	_one_wood(m, s, wood)
	await _look(m, s.pos, 34.0, "entdeckt")
	m.start()
	var c := ms.captain()
	var v := ms.villages[0]
	c.order(v.at)
	for e: Squad in m.battle.squads:
		if e.kind == "engineer":
			e.order(v.post)
	_sim(m, 40.0)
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
	_orders(m)
	await _fresh(m)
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
	if ms.moor:
		# Alle Laternen an, sonst ist der Turm gesperrt. Das prueft --moor
		for l in ms.moor.lamps:
			l.lit = true
		ms.moor._close()
	if ms.relief:
		ms.relief._bar(false) # das Eis am Tor prueft --feste
	_woods(t)
	if t.lava:
		# Mit allen Armen erkaltet muss alles zu erreichen sein. Ob die Lava sperrt, prueft --esse
		for s in t.lava.sluices:
			for a in s.arms:
				t.lava._gate(a, false)
		t.lava._count()
	var from: Vector2 = t.start
	_check("Start ist frei", t.walkable(from))
	for v in ms.villages:
		var way := t.find_path(from, v.at)
		_check("Weg nach " + v.title, not way.is_empty() and way[-1].distance_to(v.at) < 2.0, "%d Punkte" % way.size())
		if v.towered:
			var foot := t.find_path(from, v.post + (from - v.post).normalized() * 5.0, false)
			_check("Turm von " + v.title, v.post.distance_to(v.at) < v.yard + 11.0 and absf(t.height(v.post.x, v.post.y) - t.height(v.at.x, v.at.y)) < 1.7 and not foot.is_empty() and foot[-1].distance_to(v.post) < 8.0, "%.0f vom Zaun, Hoehe %.1f, Dorf %.1f" % [v.post.distance_to(v.at) - v.yard, t.height(v.post.x, v.post.y), t.height(v.at.x, v.at.y)])
		_check("Tor von " + v.title, t.walkable(ms._gate(v)) and ms._gate(v).distance_to(v.at) > minf(Village.FENCE, v.yard))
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
	for br in t.bridges:
		var a := br.bench(br.at - br.along)
		var z := br.bench(br.at + br.along)
		var far := _length(a, t.find_path(a, z, false))
		br.set_left(0.0)
		var near_by := _length(a, t.find_path(a, z, false))
		var hoof := _length(a, t.find_path(a, z, false, true))
		br.set_left(Bridge.TIME)
		_check("Bruecke kuerzt ab", t.walkable(a) and t.walkable(z) and near_by < 45.0 and hoof < 60.0 and far > near_by * 2.0, "%.0f, Reiter %.0f, sonst %.0f" % [near_by, hoof, far])
		_check("Kaputte Bruecke sperrt wieder", not t.walkable(br.at) and _length(a, t.find_path(a, z, false)) > near_by * 2.0)
	for s: Squad in m.squads:
		_check("Beginnt ausserhalb: " + s.kind, s.leads() or (t.open(s.pos) and (s.pos == from or t.find_path(from, s.pos, false)[-1].distance_to(s.pos) < 2.0)), str(s.pos / GROW))
	var near := 99.0
	for i in m.squads.size():
		for j in i:
			near = minf(near, m.squads[i].pos.distance_to(m.squads[j].pos))
	_check("Niemand beginnt ineinander", near > 3.0, "%.1f" % near)
	for g: Array in t.level["troops"]:
		if t.yard(g[1]) != Vector3.ZERO:
			continue # wird beim Aufstellen vor den Zaun gesetzt
		var way := t.find_path(from, g[1])
		_check("Trupp steht frei: " + g[0], t.walkable(g[1]) and (g[1] == from or way[-1].distance_to(g[1]) < 2.0), str(g[1] / GROW))
	for stream: Array in t.level.get("streams", []):
		var wet := 0
		var all := 0
		for i in range(1, stream.size() - 1):
			for k in 20:
				var p: Vector2 = stream[i].lerp(stream[i + 1], k / 20.0)
				all += 1
				wet += int(t.walkable(p) and t.height(p.x, p.y) < Terrain.WATER)
		_check("Bach am Wasserdorf ist seicht und begehbar", wet > all * 0.7, "%d von %d" % [wet, all])
		var joined := 0
		for k in 10:
			var p: Vector2 = stream[0] + (stream[1] - stream[0]).normalized() * (13.0 + k)
			var aside: Vector2 = (stream[1] - stream[0]).normalized().orthogonal() * 6.0
			joined += int([p, p + aside, p - aside].any(func(q: Vector2) -> bool: return t.height(q.x, q.y) < Terrain.WATER))
		for v: Village in m.mission.villages:
			if v.at == stream[0]:
				var dry := 0
				var steps := 0
				for trail: Array in t.level["trails"]:
					for i in trail.size() - 1:
						for k in 21:
							var p: Vector2 = trail[i].lerp(trail[i + 1], k / 20.0)
							if p.distance_to(v.at) < 45.0 and p.distance_to(v.at) > 6.0 and t.soaked(p):
								steps += 1
								dry += int(t.height(p.x, p.y) > Terrain.WATER)
				_check("Hinter dem Steg geht es trocken ans Ufer", dry >= steps * 0.9, "%d von %d" % [dry, steps])
		_check("Dorfwasser laeuft in den Bach", joined >= 6, "%d von 10" % joined)
	for i in t.level.get("trails", []).size():
		var trail: Array = t.level["trails"][i]
		var guards: Array = t.level["troops"].filter(func(g: Array) -> bool: return g[1].distance_to(from) > 25.0 and t._line_dist(g[1], [trail]) < 8.0)
		_check("Schleichweg %d ist bewacht" % (i + 1), not guards.is_empty(), str(guards.size()))
		var off := 0
		for k in trail.size() - 1:
			for q in 20:
				off += int(t.road_dist(trail[k].lerp(trail[k + 1], q / 20.0)) > 12.0)
		_check("Schleichweg %d liegt abseits" % (i + 1), off > trail.size() * 8, "%d von %d" % [off, trail.size() * 20 - 20])
	if t.castle == null:
		# Der Weg eines Anfuehrers in ein Dorf fuehrt um alle anderen Doerfer herum
		var through := 0
		var lost := 0
		for a: Vector2 in t.places:
			for b: Vector2 in t.places:
				if a == b:
					continue
				for start: Vector2 in [t.outside(a), t.outside(a, b), t.outside(a, a - (b - a))]:
					var walk := t.find_path(start, b, true)
					lost += int(walk.is_empty() or walk[-1].distance_to(b) > 2.0)
					var at := start
					for q in walk:
						for k in 30:
							var home := t.yard(at.lerp(q, k / 30.0))
							through += int(home != Vector3.ZERO and Vector2(home.x, home.y).distance_to(at.lerp(q, k / 30.0)) < home.z - 1.0 and home != t.yard(b))
						at = q
		_check("Anfuehrer gehen um fremde Doerfer herum", through == 0 and lost == 0, "%d quer, %d ohne Weg" % [through, lost])
	_river(m, t)
	for br in t.bridges:
		br.set_left(0.0) # eine Strasse fuehrt ueber die Bruecke
	for road: Array in t.level["roads"] + t.level.get("trails", []):
		var bad := PackedVector2Array()
		for i in road.size() - 1:
			for k in 41:
				var p: Vector2 = road[i].lerp(road[i + 1], k / 40.0)
				if maxf(absf(p.x), absf(p.y)) < Terrain.RIM - 8.0 and not t.walkable(p): # draussen laeuft die Strasse nur zum Schein weiter
					bad.append(p / GROW)
		_check("Weg ohne Hindernis", bad.is_empty(), str(bad))
	for br in t.bridges:
		br.set_left(Bridge.TIME)
	# Alles Begehbare haengt zusammen
	var seen := {t.cell_of(t.outside(from)): true}
	var open: Array[Vector2i] = [t.cell_of(t.outside(from))]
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
## Waelder sind geschlossen: jedes Loch ist entweder ein Weg oder eine grosse Lichtung, jeder Wald hat genug Baeume.
func _woods(t: Terrain) -> void:
	var n := Terrain.N
	var seen := {}
	var sizes := []
	var holes := []
	for i in n * n:
		if seen.has(i):
			continue
		var kind := t._forest[i]
		var patch := [i]
		var fixed := false
		seen[i] = true
		var k := 0
		while k < patch.size():
			var c: int = patch[k]
			k += 1
			var p := t.cell_pos(Vector2i(c % n, c / n))
			fixed = fixed or t._peaks.any(func(q: Vector4) -> bool: return p.distance_to(Vector2(q.x, q.y)) < q.z + 2.0) or t.way_dist(p) < 7.5 or t._in_field(p) or t.on_plateau(p, 5.0) or p.distance_to(t.start) < 15.0 or c % n < 2 or c % n > n - 3 or c / n < 2 or c / n > n - 3 or t.places.any(func(v: Vector2) -> bool: return p.distance_to(v) < 19.0)
			for j: int in [c - 1 if c % n > 0 else -1, c + 1 if c % n < n - 1 else -1, c - n, c + n]:
				if j >= 0 and j < n * n and not seen.has(j) and t._forest[j] == kind:
					seen[j] = true
					patch.append(j)
		if kind == 1:
			sizes.append(patch.size())
		elif not fixed:
			holes.append(patch.size())
	_check("Keine kleinen Loecher im Wald", holes.all(func(s: int) -> bool: return s >= Terrain.GLADE), str(holes))
	_check("Keine Waldsplitter", sizes.all(func(s: int) -> bool: return s >= Terrain.GROVE), "%d Waelder, zusammen %d Felder, kleinster %d" % [sizes.size(), sizes.reduce(func(a: int, b: int) -> int: return a + b, 0), sizes.min() if not sizes.is_empty() else 0])
	if t.castle == null:
		var lost := t._loners.filter(func(l: Array) -> bool: return t.in_forest(l[2]) or t._in_field(l[2]) or not t.walkable(l[2]) or t.places.any(func(v: Vector2) -> bool: return l[2].distance_to(v) < 18.0))
		_check("Einzelne Baeume stehen frei", t._loners.size() > 100 and lost.is_empty(), "%d Baeume, %d falsch" % [t._loners.size(), lost.size()])
		var middle := true
		for road: Array in t.level["roads"]:
			for k in road.size() - 1:
				var q: Vector2 = road[k].lerp(road[k + 1], 0.5)
				middle = middle and t.on_road(q)
		_check("Wege sind durchgehend", middle)
		var one: Array = t._loners[0]
		for k in 6:
			t.thin_crowns([one[2] - Vector2(0, 3)] as Array[Vector2])
		_check("Krone vor einem Trupp wird durchsichtig", is_equal_approx(one[3], 0.3), "%.2f" % one[3])
		for k in 6:
			t.thin_crowns([] as Array[Vector2])
		_check("Krone wird wieder dicht", is_equal_approx(one[3], 1.0))
	for g: Array in t.level["troops"]:
		_check("Reiter beginnen nicht im Wald", g[0] != "rider" or not t.in_forest(g[1]))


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


## Angreifen, Halten, Patrouille und die Schussweite.
func _orders(m: Node) -> void:
	m.start()
	var b: Battle = m.battle
	var ms: Mission = m.mission
	var at := _clearing(m, m.terrain.start, 16.0)
	for q: Squad in b.squads:
		if q.kind != "captain":
			q.hurt(99999.0)
	_sim(m, 0.1)
	var s: Squad = ms.spawn.call("guard", at + Vector2(-15, 0), 0.0)
	var foe: Squad = ms.spawn.call("goblin", at + Vector2(0, 8), 0.0)
	foe.hold = true
	foe.firm = true
	var goal := at + Vector2(15, 0)
	s.order(goal)
	var fought := false
	for k in 160:
		m.advance(0.05)
		fought = fought or s.fighting
	_check("Marsch geht am Feind vorbei", not fought and s.pos.distance_to(goal) < 2.0, str(s.pos.distance_to(goal)))
	_put(s, at + Vector2(-15, 0))
	s.charge_on(goal)
	fought = false
	for k in 80:
		m.advance(0.05)
		fought = fought or s.fighting
	_check("Angreifen kaempft unterwegs", fought and s.advance)
	foe.hurt(99999.0)
	_sim(m, 9.0)
	_check("Danach weiter zum Ziel", s.pos.distance_to(goal) < 2.5 and not s.advance, str(s.pos.distance_to(goal)))
	# Halten: kein Nachlaufen, aber Gegenwehr
	_put(s, at)
	s.stand()
	foe = ms.spawn.call("goblin", at + Vector2(9, 0), 0.0)
	foe.firm = true
	_sim(m, 3.0)
	_check("Halten laeuft niemandem nach", s.pos.distance_to(at) < 0.8 and not s.fighting, str(s.pos.distance_to(at)))
	_put(foe, at + Vector2(4, 0))
	_sim(m, 0.6)
	_check("Halten wehrt sich", s.fighting and s.firm)
	foe.hurt(99999.0)
	_sim(m, 4.0)
	s.order(goal)
	_check("Marschbefehl beendet das Halten", not s.firm and s.marching)
	# Patrouille
	_put(s, at + Vector2(-12, 0))
	s.charge_on(at + Vector2(12, 0), PackedVector2Array([at + Vector2(-12, 0), at + Vector2(12, 0)]))
	var ends := [0, 0]
	var was := 0
	for k in 1100:
		m.advance(0.05)
		for i in 2:
			if s.pos.distance_to(s.beat[i]) < 1.5 and was != i + 1:
				was = i + 1
				ends[i] += 1
	_check("Patrouille geht hin und her", ends[0] >= 2 and ends[1] >= 2, str(ends))
	s.order(at)
	_check("Befehl beendet die Patrouille", s.beat.is_empty() and not s.advance)
	# Der gezeigte Kreis ist die Reichweite im Kampf
	var bow: Squad = ms.spawn.call("archer", at, 0.0)
	var r := b.range_of(bow)
	bow.use_skill()
	_check("Hinknien weitet den Schusskreis", is_equal_approx(b.range_of(bow), r * Battle.KNEEL) and is_equal_approx(r, 24.0))
	for gap: float in [-2.0, 2.5]:
		foe = ms.spawn.call("goblin", at + Vector2(r * Battle.KNEEL + gap, 0), 0.0)
		foe.firm = true
		foe.combat_t = 3.0
		bow.volley_t = 0.0
		bow.combat_t = 0.0
		for k in 8:
			foe.seen = true
			b._think(bow, 0.05)
		_check("Schuss %s des Kreises" % ("innerhalb" if gap < 0 else "ausserhalb"), (bow.combat_t > 0.0) == (gap < 0), "%.1f" % bow.combat_t)
		foe.hurt(99999.0)
	var goals := ms.goals()
	_check("Zielliste offen", goals.size() == 4 and not goals[0][1] and not goals[1][1])
	for v in ms.villages:
		if v.title == "Eichenhof":
			v.side = Squad.GOOD
	_check("Erledigtes Ziel ist abgehakt", ms.goals()[0][1] and not ms.goals()[1][1])


## Bilder des Titels an mehreren Stellen des Rundflugs, zum Ansehen.
func _title_tour(m: Node) -> void:
	get_window().size = Vector2i(1280, 960)
	for g: int in [0, 3, 5]:
		Story._now["stage"] = g
		m.hud.title.open()
		await _wait(0.5)
		while m.hud.title.scene.stage != g:
			await _wait(0.2)
		await _wait(4.0)
		for t: float in [10.0, 50.0, 62.0]:
			m.hud.title.scene._ride = t
			await _wait(0.1)
			await _shot("flug_%d_%d" % [g, int(t)])
	Story._now.erase("stage")
	if "--film" in OS.get_cmdline_user_args():
		m.hud.title.open()
		await _wait(4.0)
		m.hud.title.scene.set_process(false)
		for i in 150:
			m.hud.title.scene._ride = 44.0 + i / 10.0
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg(_dir.path_join("film_%03d.jpg" % i), 0.9)


## Bauplatz waehlen, Schussarten des Katapults und der Befehl Verteidigen.
func _planning(m: Node) -> void:
	m.start()
	m.manual = true
	var b: Battle = m.battle
	var ms: Mission = m.mission
	var t: Terrain = m.terrain
	ms._raid_t = INF
	for q: Squad in b.squads:
		if q.kind != "captain":
			q.hurt(99999.0)
	_sim(m, 0.1)
	var at := _clearing(m, t.start, 18.0)
	var crew: Squad = ms.spawn.call("engineer", at, 0.0)
	_sim(m, 0.5)
	m._choose([crew])
	m.cam.look_to(at)
	m.cam.dist = 45.0
	m.hud.skills["engineer"].pressed.emit()
	m._process(0.0)
	_check("Vorbau steht bei den Pionieren", m.builder.placing() and m.builder._plan.visible and m.builder.spot.distance_to(crew.pos) < 1.0, str(m.builder.spot - crew.pos))
	m.builder.menu.medals["catapult"].pressed.emit()
	var goal := at + Vector2(12, 5)
	await _wait(0.4)
	await _tap(m.cam.unproject_position(Vector3(goal.x, t.height(goal.x, goal.y), goal.y)))
	m._process(0.0)
	_check("Tipp verschiebt den Vorbau", m.builder.spot.distance_to(goal) < 1.0 and crew.path.is_empty() and m.chosen == [crew], str(m.builder.spot - goal))
	await _look(m, at, 45.0, "vorbau")
	goal = m.builder.spot
	for v in ms.villages:
		m.builder.place(v.at)
		m._process(0.0)
		_check("Im Dorf geht es nicht", m.builder.menu.go.disabled)
		break
	m.builder.menu.medals["tower"].pressed.emit()
	var wood := Vector2.INF
	for i in 2000:
		var p := at + Vector2.from_angle(i * 2.4) * sqrt(i) * 2.0
		if t.in_forest(p) and t.walkable(p):
			wood = p
			break
	m.builder.place(wood)
	m._process(0.0)
	_check("Kein Turm im Wald", m.builder.menu.go.disabled and m.builder._refusal(crew, "tower") != "")
	await _look(m, wood, 60.0, "vorbau_rot")
	m.builder.menu.medals["catapult"].pressed.emit()
	m.builder.place(goal)
	m._process(0.0)
	_check("Zurueck auf Gruen", not m.builder.menu.go.disabled)
	m.builder.menu.go.pressed.emit()
	_check("Pioniere gehen zum Bauplatz", crew.craft.get("walk", false) and not crew.path.is_empty())
	_sim(m, 1.0)
	_check("Vorbau bleibt stehen", b.crafts._plans.size() == 1 and b.crafts._yards.is_empty())
	await _look(m, at, 45.0, "unterwegs")
	_sim(m, 9.0)
	_check("Gebaut wird genau dort", b.crafts._yards.size() == 1 and b.crafts._plans.is_empty() and Vector2(b.crafts._yards[crew].position.x, b.crafts._yards[crew].position.z).distance_to(goal) < 0.1 and crew.ring.distance_to(goal) < 0.1)
	var round_it := range(crew.men).all(func(i: int) -> bool: return absf(crew._men[i].distance_to(goal) - 4.95) < 1.0)
	_check("Alle stehen ringsum", round_it)
	await _look(m, goal, 26.0, "ringsum")
	_sim(m, 13.0)
	var cats := b.squads.filter(func(s: Squad) -> bool: return s.kind == "catapult")
	_check("Katapult steht genau am Bauplatz", cats.size() == 1 and cats[0].pos.distance_to(goal) < 0.5 and b.crafts._yards.is_empty(), str(cats[0].pos.distance_to(goal)) if cats else "keins")
	_check("Pioniere machen Platz", crew.pos.distance_to(goal) > 3.0, str(crew.pos.distance_to(goal)))
	await _look(m, goal, 30.0, "katapult_fertig")
	if cats.is_empty():
		return
	# Turm an einem gewaehlten Ort
	var high := b.crafts.battle.squads.size()
	var place := Vector2.INF
	for i in 400:
		var p := at + Vector2.from_angle(i * 2.4) * sqrt(i) * 1.5
		if p.distance_to(crew.pos) > 9.0 and p.distance_to(cats[0].pos) > 9.0 and b.spot("tower", p) == "":
			place = p
			break
	crew.skill_wait = 0.0
	_check("Turm beauftragt", b.crafts.start(crew, "tower", place), b.crafts.refusal(crew, "tower", place))
	_sim(m, 24.0)
	_check("Turm steht am gewaehlten Ort", b.outposts.size() == 1 and b.outposts[0].at.distance_to(place) < 0.1 and high == b.squads.size())
	# Schussarten
	var cat: Squad = cats[0]
	m._choose([cat])
	m._process(0.0)
	_check("Knopf fuer die Schussart", m.hud.throw_button.visible and m.hud.throw_button.caption == "Einzelschuss")
	await _look(m, cat.pos, 45.0, "schussart")
	var loss := {}
	for mode: bool in [false, true]:
		for who: String in ["orc", "hurler"]:
			var foes: Array[Squad] = []
			for i in 3 if who == "orc" else 1:
				var e: Squad = ms.spawn.call(who, cat.pos + Vector2(-24, 0).rotated(0.22 * (i - 1)), 0.0)
				e.hold = true
				e.firm = true
				e.volley_t = INF
				foes.append(e)
			var had := foes.reduce(func(sum: float, e: Squad) -> float: return sum + e.hp, 0.0) as float
			cat.scatter = mode
			cat.volley_t = 0.0
			cat.foe = foes[foes.size() / 2]
			var pause := 0.0
			for k in 60:
				m.advance(0.05)
				pause = maxf(pause, cat.volley_t)
				if k == 28 and who == "orc":
					await _look(m, cat.pos + Vector2(-12, 0), 40.0, "wurf_%s" % mode)
			loss[[mode, who]] = (had - foes.reduce(func(sum: float, e: Squad) -> float: return sum + e.hp, 0.0)) / pause
			for e in foes:
				e.hurt(99999.0)
			_sim(m, 0.2)
	print("Schaden je Sekunde: ", loss)
	_check("Streuschuss ist gegen Truppen besser", loss[[true, "orc"]] > loss[[false, "orc"]] * 1.3)
	_check("Einzelschuss ist gegen Gebautes besser", loss[[false, "hurler"]] > loss[[true, "hurler"]] * 1.5)
	m._throw_mode()
	_check("Umschalten", not cat.scatter)
	m._throw_mode()
	_check("Und zurueck", cat.scatter)
	cat.scatter = false
	for v in ms.villages:
		if v.side == Squad.EVIL and v.towered:
			v.known = Squad.EVIL
			v.sally_t = INF
			for q: Squad in b.squads:
				if q.side == Squad.EVIL:
					q.hurt(99999.0)
			_put(cat, t.outside(v.post + (v.post - v.at).normalized() * 30.0))
			_sim(m, 14.0)
			_check("Felsen treffen den Turm der Horde", v.damage > 0.15, "%.2f" % v.damage)
			break
	cat.hurt(99999.0)
	# Verteidigen
	_put(crew, at)
	var guard: Squad = ms.spawn.call("guard", at + Vector2(-14, 0), 0.0)
	_sim(m, 0.2)
	m._choose([guard])
	m._order_mode("ward")
	_check("Verteidigen wartet auf ein Ziel", m.aiming == "ward")
	m.cam.look_to(at)
	m.cam.dist = 45.0
	await _wait(0.5)
	var man: Vector2 = crew._men[0]
	await _tap(m.cam.unproject_position(Vector3(man.x, t.height(man.x, man.y) + 0.9, man.y)))
	_check("Trupp beschuetzt die Pioniere", guard.ward == crew and guard.warding() and m.aiming == "" and m.chosen == [guard])
	_sim(m, 4.0)
	m._process(0.0)
	_check("Knopf leuchtet", m.hud.orders["ward"].button_pressed)
	await _look(m, at, 45.0, "verteidigen")
	var stay := guard.ward_stay
	_check("Er stellt sich nicht um", guard.pos.distance_to(at + Vector2(-14, 0)) < 1.0, "%.1f" % guard.pos.distance_to(at + Vector2(-14, 0)))
	crew.order(at + Vector2(13, 8))
	_sim(m, 8.0)
	_check("Auch wenn der Schuetzling weiterzieht", guard.pos.distance_to(stay) < 1.0 and guard.warding(), "%.1f" % guard.pos.distance_to(stay))
	var near := crew.pos
	for i in 32:
		var p := crew.pos + Vector2.from_angle(i * TAU / 32.0) * 12.0
		if p.distance_to(guard.pos) > 13.0 and t.open(p) and not t.in_forest(p) and not t.near_cliff(p):
			near = p
			break
	var thief: Squad = ms.spawn.call("goblin", near, 0.0)
	thief.firm = true
	var met := false
	for k in 200:
		m.advance(0.05)
		met = met or (guard.fighting and is_instance_valid(thief) and guard.foe == thief)
	_check("Er stellt sich dem Angreifer", met, "Feind %s, gesehen %s, Wache %s, Pioniere %s" % [thief.pos if is_instance_valid(thief) else "tot", thief.seen if is_instance_valid(thief) else "", guard.pos, crew.pos])
	if is_instance_valid(thief):
		thief.hurt(99999.0)
	_sim(m, 14.0)
	_check("Danach zurueck an seinen Platz", guard.warding() and guard.pos.distance_to(stay) < 3.0, "%.1f" % guard.pos.distance_to(stay))
	thief = ms.spawn.call("goblin", crew.pos + Vector2(-34, 0), 0.0)
	thief.firm = true
	var far := 0.0
	for k in 100:
		m.advance(0.05)
		far = maxf(far, guard.pos.distance_to(stay))
	_check("Ferne Feinde locken ihn nicht weg", far < 4.0, "%.1f" % far)
	thief.hurt(99999.0)
	var saved: Dictionary = SaveGame._collect(m)
	SaveGame.apply(m, saved)
	var back: Array = m.squads.filter(func(s: Squad) -> bool: return s.kind == "guard")
	_check("Spielstand merkt sich den Schuetzling", back.size() == 1 and back[0].warding() and back[0].ward != null and back[0].ward.kind == "engineer")
	guard = back[0]
	guard.ward.hurt(99999.0)
	_sim(m, 0.3)
	_check("Ohne Schuetzling endet der Befehl", not guard.warding() and guard.ward == null)
	m._choose([guard])
	m._order_mode("ward")
	var tower: Vector2 = b.outposts[0].at
	m.cam.look_to(tower)
	await _wait(0.5)
	await _tap(m.cam.unproject_position(Vector3(tower.x, t.height(tower.x, tower.y) + 0.2, tower.y)))
	_check("Auch einen Turm", guard.warding() and guard.ward == null and guard.ward_at.distance_to(tower) < 0.1, str(guard.ward_at - tower))
	guard.order(at)
	_check("Marschbefehl beendet das Verteidigen", not guard.warding())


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
	_check("Unterhauptmann ausheben", ms.recruit(v, "officer") and v.queue.size() == 1 and not ms.recruit(v, "officer"))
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
	var hands: Squad = ms.spawn.call("engineer", w.post + Vector2(4, 0), 0.0)
	_put(o, ms._gate(w))
	o.order(w.at)
	_sim(m, 20.0)
	_check("Unterhauptmann nimmt zweites Dorf ein", w.side == Squad.GOOD and w.leader == o and v.leader == c)
	_check("Banner am Haupthaus", w._seat != null)
	_check("Er bildet dort aus", ms.recruit(w, "guard") and w.queue.size() == 1 and v.queue.is_empty())
	w.queue.clear()
	v.folk = 70.0
	v.queue.clear()
	ms.recruit(v, "officer")
	_check("Ein Unterhauptmann je Dorf", ms.posts() == 2 and v.queue.size() == 1 and not ms.recruit(v, "officer") and ms.refusal(v, "guard") == "")
	_limits(m, v)
	v.queue.clear()
	hands = ms.spawn.call("engineer", w.post + Vector2(4, 0), 0.0)
	# Hordendorf: Turm einreissen, dann neu bauen
	var lair: Village = ms.villages[2]
	lair.folk = 0.0
	var g: Squad = ms.spawn.call("dwarf", lair.post + Vector2(0, 4), 0.0)
	g.hold = true
	_sim(m, 6.0)
	_check("Wer lauert, laesst den Turm stehen", lair.side == Squad.EVIL and lair.damage == 0.0)
	g.raze = lair
	_sim(m, 10.0)
	_check("Hordenturm nimmt Schaden", lair.damage > 0.2 and lair.damage < 0.5, "%.2f" % lair.damage)
	lair.folk = 0.0
	for i in 60:
		if lair.side == Squad.EVIL:
			lair.folk = 0.0
			_sim(m, 1.0)
	_check("Hordenturm faellt, das Dorf bleibt stehen", lair.side == Village.NONE and not lair.ruined() and lair._whole.visible and g.raze == null and not ms.over)
	ms.leave(w)
	_put(o, ms._gate(lair))
	_put(hands, lair.post + Vector2(4, 0))
	_sim(m, 25.0)
	_check("Neuer Turm, neuer Besitzer", lair.side == Squad.GOOD and lair.leader == o)
	# Die Horde reisst einen eigenen Turm ein, der Anfuehrer entkommt verletzt
	for s: Squad in b.squads:
		if not s.leads():
			s.hurt(99999.0)
	_sim(m, 0.2)
	var had := c.hp
	var foe: Squad = ms.spawn.call("goblin", v.post + Vector2(0, 4), 0.0)
	v.damage = 0.99
	_sim(m, 2.0)
	_check("Eigenes Dorf verloren, Hauptmann entkommt", v.side == Village.NONE and c.inside == null and c in b.squads and c.hp < had and not ms.over, "Seite %d, %.0f von %.0f" % [v.side, c.hp, had])
	foe.hurt(9999.0)
	# Hauptburg: Turm einreissen allein reicht nicht, erst der eigene gewinnt
	var fort := ms.fort()
	fort.damage = 0.99
	fort.folk = 0.0
	for e: Squad in b.squads:
		if e.side == Squad.EVIL:
			e.hurt(99999.0)
	g = ms.spawn.call("dwarf", fort.post + Vector2(0, 4), 0.0)
	g.raze = fort
	_sim(m, 4.0)
	_check("Turm der Schartenburg gefallen", fort.side == Village.NONE and not ms.over)
	ms.spawn.call("engineer", fort.post + Vector2(4, 0), 0.0)
	_sim(m, 12.0)
	_check("Eigener Turm an der Schartenburg gewinnt", ms.over and ms.won)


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


## Schadensstufen, Spezialtruppen, Heiler von selbst, Verhalten der Horde, Dorf als eigene Auswahl.
func _fresh(m: Node) -> void:
	m.start()
	var ms: Mission = m.mission
	var b: Battle = m.battle
	var t: Terrain = m.terrain
	ms._raid_t = INF
	var clear := func() -> void:
		for s: Squad in b.squads:
			if not s.leads():
				s.hurt(99999.0)
		_sim(m, 0.2)
	clear.call()
	var at := _clearing(m, t.start * 0.4, 20.0)
	# Gruen, gelb, rot
	var g: Squad = ms.spawn.call("guard", at, 0.0)
	var full := g.men
	g.hurt(g.cap() * 0.55)
	_check("Im gelben Bereich faellt niemand", g.men == full and g.health() < 0.46, "%d von %d" % [g.men, full])
	g.hurt(g.cap() * 0.15)
	var left := g.men
	_check("Im roten Bereich fallen Leute", left < full and left > full / 2, "%d von %d" % [left, full])
	g.hurt(3.0)
	g.heal(9999.0)
	_check("Heilen bringt Gefallene nicht zurueck", g.men <= left and is_equal_approx(g.hp, g.cap()))
	# Erwecker
	var r: Squad = ms.spawn.call("reviver", at + Vector2(6, 0), 0.0)
	_sim(m, 8.0)
	_check("Erwecker belebt nur auf Knopfdruck", g.men == left and m.battle.use_skill(r) and g.men == mini(full, left + ceili(full / 3.0)) and r.men == 1, "%d, dann %d von %d" % [left, g.men, full])
	g.revive(full)
	r.hurt(9999.0)
	# Heiler geht von selbst hin, aber nicht beim Lauern
	g.hurt(g.cap() * 0.5)
	var h: Squad = ms.spawn.call("healer", at + Vector2(-17, 6), 0.0)
	h.hold = true
	_sim(m, 4.0)
	_check("Lauernder Heiler bleibt stehen", h.pos.distance_to(at + Vector2(-17, 6)) < 0.5)
	h.hold = false
	_sim(m, 25.0)
	_check("Heiler sucht Verwundete", h.pos.distance_to(g.pos) < 15.0 and g.health() > 0.8 and h.men == 1, "%.1f m, %.2f" % [h.pos.distance_to(g.pos), g.health()])
	g.hurt(g.cap() * 0.4)
	h.order(at + Vector2(12, 0))
	_sim(m, 6.0)
	_check("Befehl geht vor", h.pos.distance_to(at + Vector2(12, 0)) < 1.5)
	# Begrenzung
	var v: Village = ms.villages[0]
	for w: Village in ms.villages:
		if w.side == Squad.GOOD:
			v = w
	v.side = Squad.GOOD
	v.folk = 500.0
	var c := ms.captain()
	if c.inside == null:
		_put(c, ms._gate(v))
		c.order(v.at)
		_sim(m, 8.0)
	_check("Hauptmann ist im Dorf", v.leader != null)
	for s: Squad in m.battle.squads:
		if s.kind == "healer" and s != h and not s.dead:
			s.hurt(9999.0) # der Heiler, der immer dabei ist
	_sim(m, 0.2)
	_check("Zweiter Heiler erlaubt", ms.recruit(v, "healer"), ms.refusal(v, "healer"))
	_check("Dritter Heiler nicht", not ms.recruit(v, "healer"), ms.refusal(v, "healer"))
	v.queue.clear()
	for i in 3:
		ms.spawn.call("healer", ms._gate(v) + Vector2(i, 4), 0.0)
	_check("Zwei Erwecker, kein dritter", ms.recruit(v, "reviver") and ms.recruit(v, "reviver") and not ms.recruit(v, "reviver"))
	for s: Squad in m.battle.squads:
		if s.kind == "healer" and s != h and not s.dead:
			s.hurt(9999.0)
	# Dorf allein ausgewaehlt
	m._choose([g])
	m._tap_village(v)
	_check("Dorf waehlt Trupps ab", m.camp == v and m.chosen.is_empty() and not g.selected)
	var stood := g.pos
	m.cam.look_to(at)
	await _wait(0.3)
	m._on_tap(get_viewport().get_visible_rect().size * Vector2(0.4, 0.4))
	_sim(m, 1.0)
	_check("Tipp auf die Karte schickt niemanden los", m.camp == null and g.path.is_empty() and g.pos.distance_to(stood) < 0.5)
	m._open_camp(v)
	m._choose([g])
	_check("Trupp waehlt das Dorf ab", m.camp == null and m.chosen.size() == 1 and g.selected)
	# Reiter und Wald
	var ride: Squad = ms.spawn.call("rider", at, 0.0)
	var wood := Vector2.INF
	for i in 4000:
		var p := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 110.0
		if t.in_forest(p) and t.open(p) and p.distance_to(at) < wood.distance_to(at):
			wood = p
	ride.order(wood)
	var inside := false
	for i in 500:
		m.advance(0.05)
		inside = inside or t.in_forest(ride.pos)
	_check("Reiter bleiben aus dem Wald", not inside and ride.pos.distance_to(at) > 4.0, "%.1f m vom Ziel" % ride.pos.distance_to(wood))
	clear.call()
	# Eigene Trupps auf dem Weg halten einen Wagen nicht auf
	var cart: Squad = ms.spawn.call("wagon", at + Vector2(-12, 0), PI / 2)
	for i in 4:
		ms.spawn.call("guard", at + Vector2(-4 + i * 4, (i % 2) * 2.0 - 1.0), 0.0)
	cart.go(at + Vector2(12, 0))
	_sim(m, 25.0)
	_check("Trupps machen dem Wagen Platz", cart.pos.distance_to(at + Vector2(12, 0)) < 6.0, "noch %.1f m" % cart.pos.distance_to(at + Vector2(12, 0)))
	clear.call()
	# Beschuss: Wer die Schuetzen erreicht, stuermt sie, auch wenn er schwaecher ist
	for case: Array in [["orc", 3, true], ["goblin", 1, true]]:
		var bow: Squad = ms.spawn.call("archer", at + Vector2(-15, 0), PI / 2)
		var pals := []
		if not case[2]:
			pals = [ms.spawn.call("guard", at + Vector2(-15, 6), PI / 2), ms.spawn.call("dwarf", at + Vector2(-15, -6), PI / 2)]
			for p: Squad in pals:
				p.hold = true
		bow.hold = true
		var foes := []
		for i: int in case[1]:
			foes.append(ms.spawn.call(case[0], at + Vector2(12, (i - 1) * 6.0), -PI / 2))
			foes[-1].hold = true
		_sim(m, 0.3)
		for f: Squad in foes:
			f.hold = false
		var before: float = foes[0].pos.distance_to(bow.pos)
		b.wits.under_fire(foes[0], bow)
		_sim(m, 2.0)
		var now: float = foes[0].pos.distance_to(bow.pos)
		_check("Unter Beschuss: " + case[0], now < before - 4.0 if case[2] else now > before + 4.0, "%.1f auf %.1f m" % [before, now])
		clear.call()
	# Im Nahkampf kommt niemand weg, auch wenn es schlecht steht
	var gob: Squad = ms.spawn.call("goblin", at, 0.0)
	var one: Squad = ms.spawn.call("dwarf", at + Vector2(5, 0), 0.0)
	var two: Squad = ms.spawn.call("dwarf", at + Vector2(-5, 0), 0.0)
	for i in 700:
		m.advance(0.05)
		if gob.dead:
			break
	_check("Aus dem Nahkampf flieht kein Goblin", gob.dead, "Staerke %.2f" % gob.strength())
	# Wer auf der Flucht eingeholt wird, muss kaempfen
	gob = ms.spawn.call("goblin", at, 0.0)
	m.battle.wits._leave(gob, at + Vector2(0, 30), 14.0)
	one.pos = gob.pos + Vector2(1.5, 0)
	one.foe = gob
	_sim(m, 1.5)
	_check("Eingeholt heisst kaempfen", gob.rout_t <= 0.0 and gob.fighting, "%.1f" % gob.rout_t)
	gob.hurt(9999.0)
	# Auch schwer angeschlagen und allein kaempft die Horde bis zum Ende
	clear.call()
	for kind: String in ["goblin", "imp", "orc", "darkelf"]:
		var weak: Squad = ms.spawn.call(kind, at, 0.0)
		weak.hurt(weak.hp * 0.7)
		weak.combat_t = 3.0
		for d: Vector2 in [Vector2(8, 2), Vector2(8, -5)]:
			ms.spawn.call("dwarf", at + d, 0.0)
		var far := 0.0
		for i in 600:
			m.advance(0.05)
			if weak.dead:
				break
			far = maxf(far, weak.pos.distance_to(at))
		_check("Niemand flieht aus dem Kampf: " + kind, weak.dead and weak.rout_t <= 0.0 and far < 9.0, "%.1f m" % far)
		clear.call()
	await _running(m, at)
	clear.call()


## Rennen: schneller, aber nur, solange die Puste reicht. Dazu Speertraeger und Jaeger.
func _running(m: Node, at: Vector2) -> void:
	var ms: Mission = m.mission
	var one: Squad = ms.spawn.call("guard", at, 0.0)
	var far := Vector2.INF
	for i in 400:
		var p := at + Vector2.from_angle(i * 2.4) * (40.0 + i * 0.1)
		if m.terrain.open(p) and one.way(p).size() > 0 and one.way(p)[-1].distance_to(p) < 1.0:
			far = p
			break
	one.order(far)
	_sim(m, 3.0)
	var slow := one.pos.distance_to(at)
	one.pos = at
	one.order(far)
	_check("Rennen beginnt", one.dash() and one.running)
	_sim(m, 3.0)
	var fast := one.pos.distance_to(at)
	_check("Rennen ist schneller", fast > slow * 1.3, "%.1f statt %.1f m" % [fast, slow])
	one.wind = 0.4
	_sim(m, 1.0)
	_check("Puste geht aus", not one.running and one.wind < 1.0 and not one.dash())
	one.order(one.pos)
	_sim(m, 40.0)
	_check("Puste kommt zurueck", one.wind > Squad.WIND - 0.1, "%.1f" % one.wind)
	one.order(at)
	one.dash()
	one.order(far)
	_check("Neuer Befehl heisst wieder gehen", not one.running)
	one.hurt(99999.0)
	# Speertraeger gegen grosse Gegner
	var b: Battle = m.battle
	var spear: Squad = ms.spawn.call("spear", at, 0.0)
	var big: Squad = ms.spawn.call("ogre", at + Vector2(30, 0), 0.0)
	var mob: Squad = ms.spawn.call("goblin", at + Vector2(36, 0), 0.0)
	_check("Speere treffen Oger doppelt", is_equal_approx(b._factor(spear, big), 2.0 * b._factor(spear, mob)))
	var before := b._factor(spear, mob)
	b.use_skill(spear)
	_check("Speerwall", spear.standing() and is_equal_approx(b._factor(spear, mob), before * 1.5))
	for s: Squad in [spear, big, mob]:
		s.hurt(99999.0)
	_sim(m, 0.2)
	var hunt: Squad = ms.spawn.call("hunter", at, 0.0)
	var prey: Squad = ms.spawn.call("undead", at + Vector2(0, 14), 0.0)
	b.use_skill(hunt)
	var hot := false
	for i in 100:
		m.advance(0.05)
		hot = hot or prey.burn_t > 0.0
	_check("Brandpfeile zuenden", hot)
	hunt.hurt(99999.0)
	prey.hurt(99999.0)
	_sim(m, 0.2)


## Boeen kommen ab und zu, ziehen durch und aendern nichts am Spiel.
func _gusts(m: Node) -> void:
	var w: Weather = m.weather
	w._still()
	var first := w.gusts
	var windy := 0
	var top := 0.0
	var spread := {}
	for i in 3600: # drei Minuten
		w._blow(0.05)
		windy += int(w.gust > 0.02)
		top = maxf(top, w.gust)
		if w.gusts > first:
			spread[w.gusts] = w._gust_dir
	_check("Boeen kommen nur ab und zu", w.gusts - first >= 4 and w.gusts - first <= 9 and windy < 3600 * 0.55, "%d in drei Minuten, windig %.0f %%" % [w.gusts - first, windy / 36.0])
	_check("Boeen sind verschieden", spread.values()[0] != spread.values()[1] and top <= 1.0)
	w._still()
	_check("Danach windstill", w.gust == 0.0 and not w._leaves.emitting)


## Truppenwahl: Plaetze, Freischalten, Aufstellung, Ausbildung und die Bedienung.
func _roster(m: Node) -> void:
	var ms: Mission = m.mission
	var menu: RosterMenu = m.hud.roster
	_check("Plaetze wachsen mit den Kapiteln", [0, 1, 2, 3].map(Roster.slots) == [3, 4, 5, 6])
	_check("Voelker kommen nacheinander", not Roster.ready("archer", 0) and Roster.ready("archer", 1) and not Roster.ready("dwarf", 1) and Roster.ready("dwarf", 2) and not Roster.ready("wolf", 2) and Roster.ready("wolf", 3))
	for size: Vector2i in [Vector2i(930, 378), Vector2i(823, 707)]:
		get_window().size = size
		await _wait(0.3)
		for step: int in [0, 3, 7]:
			menu.open(Story.PATH[step])
			await _wait(0.3)
			_check("Truppenwahl passt", menu.go.get_global_rect().end.y <= size.y - 2.0 and menu.head.get_global_rect().position.y >= 0.0, "%s %s" % [menu.go.get_global_rect(), menu.head.get_global_rect()])
			_check("Vorschlag ist vollstaendig", menu.picks.size() == Roster.slots(step) and not menu.go.disabled)
			await _shot("wahl_%d_%d" % [size.x, step])
		menu.open(Story.PATH[0])
		await _wait(0.2)
		await _tap(menu.medals["archer"].get_global_rect().get_center())
		_check("Gesperrte Truppe bleibt draussen", "archer" not in menu.picks and menu.picks.size() == 3)
		await _wait(0.1)
		await _shot("wahl_%d_gesperrt" % size.x)
		await _tap(menu.medals["guard"].get_global_rect().get_center())
		_check("Abgewaehlt", "guard" not in menu.picks and menu.go.disabled)
		await _tap(menu.medals["rider"].get_global_rect().get_center())
		_check("Ausgetauscht", "rider" in menu.picks and not menu.go.disabled)
		menu.hide()
	Roster.on = true
	m.start()
	var own := func() -> Array: return m.battle.squads.filter(func(s: Squad) -> bool: return s.side == Squad.GOOD and not s.ally and s.kind in Roster.NEED).map(func(s: Squad) -> String: return s.kind)
	_check("Kapitel 1 beginnt mit der Auswahl", own.call() == ["guard", "spear", "hunter"], str(own.call()))
	var spots: Array = m.battle.squads.filter(func(s: Squad) -> bool: return s.side == Squad.GOOD)
	var near := INF
	for i in spots.size():
		for j in i:
			near = minf(near, spots[i].pos.distance_to(spots[j].pos))
	_check("Ein Spaeher ist immer dabei", spots.filter(func(s: Squad) -> bool: return s.kind == "hare" and s.men == 1).size() == 1)
	_check("Ein Heiler ist immer dabei", spots.filter(func(s: Squad) -> bool: return s.kind == "healer" and s.men == 1).size() == 1)
	_check("Alle haben Platz", near > 5.0, "%.1f m" % near)
	var home: Village = ms.villages[0]
	home.side = Squad.GOOD
	home.folk = 90.0
	home.leader = ms.captain()
	_check("Nur Gewaehltes wird ausgebildet", ms.refusal(home, "spear") == "" and ms.refusal(home, "engineer") == "" and ms.refusal(home, "officer") == "" and ms.refusal(home, "dwarf") != "" and ms.refusal(home, "archer") != "")
	m.camp = home
	await _wait(0.3)
	var shown: Array = m.hud.camp_buttons.keys().filter(func(k: String) -> bool: return m.hud.camp_buttons[k].visible)
	_check("Das Dorf zeigt nur Gewaehltes", shown == ["guard", "spear", "hunter", "healer", "engineer", "hare", "officer"], str(shown))
	await _shot("wahl_dorf")
	m.camp = null
	_check("Mehr Plaetze als Arten: Trupps doppelt", Roster.muster(["guard", "reviver"] as Array[String], 4) == ["guard", "guard", "guard", "reviver"])
	Roster.on = false
	m.start()
	_check("Ohne Auswahl wie frueher", ms.picks.is_empty() and own.call() == ["guard", "archer"], str(own.call()))
	# Optionen in der Pause
	for size: Vector2i in [Vector2i(930, 378), Vector2i(823, 707)]:
		get_window().size = size
		await _wait(0.3)
		var pm: PauseMenu = m.hud.pause_menu
		m.paused = true
		await _wait(0.2)
		await _shot("pause_%d" % size.x)
		_check("Pause passt", pm.go_button.get_global_rect().position.y >= 4.0 and pm.quit_button.get_global_rect().end.y <= size.y - 4.0)
		await _tap(pm.options_button.get_global_rect().get_center())
		await _wait(0.2)
		var t: Title = m.hud.title
		_check("Pause zeigt die Optionen", t.options.is_visible_in_tree() and t.quality.is_visible_in_tree() and not t.visible and not pm.go_button.is_visible_in_tree())
		_check("Optionen passen", pm._pages.get_global_rect().end.y <= size.y - 2.0 and pm._pages.get_global_rect().position.y >= 2.0, str(pm._pages.get_global_rect()))
		await _shot("pause_%d_optionen" % size.x)
		t.shade.pressed.emit()
		t.quality.value_changed.emit(t.quality.value)
		await _wait(0.2)
		_check("Umstellen blendet nichts aus", is_equal_approx(pm.modulate.a, 1.0) and pm.visible)
		t.shade.pressed.emit()
		for i in 4:
			await _tap(t.tabs[i].get_global_rect().get_center())
			await _wait(0.2)
			_check("Reiter %d passt" % i, t.tab == i and t.options.get_global_rect().grow(Title.BOARD - 1.0).end.y <= size.y and t.options.get_global_rect().position.y >= Title.BOARD - 1.0 and pm._pages.get_global_rect().end.y <= size.y - 2.0 and pm._pages.get_global_rect().end.x <= size.x - 2.0 and t._room.size.y <= t._room.custom_minimum_size.y + 1.0, "%s %s" % [pm._pages.get_global_rect(), t._room.size])
			await _shot("reiter_%d_%d" % [size.x, i])
		for kind: String in ["goblin", "slinger", "toad"]:
			Wiki._met[kind] = true
		t.wiki.turn(1)
		t.wiki.pick(2)
		await _wait(0.2)
		await _shot("wiki_%d" % size.x)
		if size.x == 930:
			t.outfit.pressed.emit()
			await _wait(0.5)
			t.turn(0)
			await _shot("reiter_wald_0")
			t.turn(3)
			t.wiki.turn(1)
			t.wiki.pick(2)
			await _wait(0.2)
			await _shot("reiter_wald_3")
			while Looks.now != Looks.PLAIN:
				t.outfit.pressed.emit()
				await _wait(0.3)
		for page in 4:
			t.wiki.turn(page)
			for row in t.wiki._rows.size():
				t.wiki.pick(row)
		await _tap(t.tabs[2].get_global_rect().get_center())
		await _wait(0.1)
		_check("Lizenzknopf passt", t.license_button.get_global_rect().end.y <= size.y - 2.0, str(t.license_button.get_global_rect()))
		await _tap(t.license_button.get_global_rect().get_center())
		await _wait(0.3)
		var all := "\n".join(LicensePage.texts())
		_check("Lizenzseite vollstaendig", t.page != null and ["Copyright (c) 2026 MonoSoda", "Godot Engine contributors", "SIL OPEN FONT LICENSE", "Christian Collins", "THE SOFTWARE IS PROVIDED"].all(func(w: String) -> bool: return w in all))
		_check("Lizenzseite passt und laesst sich schieben", t.page.close_button.get_global_rect().end.y <= size.y and t.page.scroll.get_v_scroll_bar().max_value > size.y)
		await _shot("lizenzen_%d" % size.x)
		m._back()
		await _wait(0.1)
		_check("Zurueck schliesst die Lizenzen", t.page == null and t.options.is_visible_in_tree() and m.paused)
		await _tap(t.tabs[1].get_global_rect().get_center())
		await _wait(0.2)
		_check("Sound in der Pause", t.sounds.is_visible_in_tree())
		await _shot("pause_%d_sound" % size.x)
		m._back()
		await _wait(0.1)
		_check("Zurueck zur Pause", pm.go_button.is_visible_in_tree() and not t.options.is_visible_in_tree() and m.paused)
		m.paused = false
		await _wait(0.1)
		t.open()
		t._show(true)
		await _wait(0.1)
		_check("Optionen sind wieder im Startmenue", t.options.is_visible_in_tree() and not pm.visible)
		t.back()
		t.hide()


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
	e.hold = true # sonst ginge er zum freien Turmplatz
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
				if p.distance_to(c) > t.rim(pl, p - c) + 5.0:
					leak = p
		_check("Steilhang ist dicht", leak == Vector2.INF, "%s %s" % [c, leak])
	# Ein Trupp marschiert dicht um den Huegel herum
	var hill: Vector4 = t.level["plateaus"][-1][0]
	var mid := Vector2(hill.x, hill.y)
	var s: Squad = m.squads.filter(func(q: Squad) -> bool: return q.side == Squad.GOOD and q.kind == "guard")[0]
	var worst := 0
	var ring := PackedVector2Array()
	for i in 24:
		var p := mid + Vector2.from_angle(i * TAU / 24.0) * (t.rim(t.level["plateaus"][-1], Vector2.from_angle(i * TAU / 24.0)) + 5.5)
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


## Banner, Bilderleiste und Befehlsknoepfe mit dem Finger.
func _bar(m: Node) -> void:
	m.start()
	await _wait(0.3)
	var t: Terrain = m.terrain
	var cam: CameraRig = m.cam
	var mid := func(b: Control) -> Vector2: return b.get_global_rect().get_center()
	var own: Array = m.squads.filter(func(q: Squad) -> bool: return q.side == Squad.GOOD)
	_check("Ohne Auswahl sind Befehle gesperrt", m.hud.orders["strike"].disabled and not m.hud.tray.visible)
	var tag: Rect2 = m.hud.bars._tags.filter(func(a: Array) -> bool: return a[1] == own[1])[0][0]
	await _tap(tag.position + Vector2(tag.size.x / 2.0, 8))
	_check("Banner antippen waehlt aus", m.chosen == [own[1]], str(m.chosen.size()))
	m._choose(own)
	await _wait(0.2)
	_check("Ein Bild je Trupp", m.hud.cards.get_child_count() == own.size() and m.hud.tray.is_visible_in_tree())
	await _tap(mid.call(m.hud.cards.get_child(2)))
	await _wait(0.1)
	_check("Bild antippen waehlt nur diesen Trupp", m.chosen == [own[2]] and m.hud.cards.get_child_count() == 1)
	m._choose([own[1]])
	await _wait(0.1)
	await _tap(mid.call(m.hud.orders["strike"]))
	_check("Angreifen wartet auf ein Ziel", m.aiming == "strike")
	var s: Squad = own[1]
	var to := s.pos + Vector2(7, -3)
	await _tap(cam.unproject_position(Vector3(to.x, t.height(to.x, to.y), to.y)))
	_check("Vorruecken befohlen", s.advance and s.beat.is_empty() and m.aiming == "" and s.path[-1].distance_to(to) < 1.6)
	await _tap(mid.call(m.hud.orders["firm"]))
	await _wait(0.1)
	_check("Halten sofort", s.firm and s.path.is_empty() and m.hud.orders["firm"].button_pressed)
	await _tap(mid.call(m.hud.orders["patrol"]))
	to = s.pos + Vector2(9, -4)
	await _tap(cam.unproject_position(Vector3(to.x, t.height(to.x, to.y), to.y)))
	await _wait(0.1)
	_check("Patrouille befohlen", s.beat.size() == 2 and not s.firm and m.hud.orders["patrol"].button_pressed)
	await _shot("befehle")
	var before := get_window().size
	get_window().size = Vector2i(930, 378)
	await _wait(0.3)
	m._choose(own)
	await _wait(0.2)
	var shown: Array = m.hud.menu.get_children().filter(func(b: Control) -> bool: return b.visible)
	_check("Handy: eine Zeile Befehle", shown.size() <= 5 and m.hud.menu.size.y < 64.0 and m.hud.tray.size.y < 64.0, "%d Knoepfe" % shown.size())
	_check("Handy: Bilder und Befehle ueberlappen nicht", not m.hud.tray.get_global_rect().intersects(m.hud.menu.get_global_rect()))
	await _tap(mid.call(m.hud.skill_button))
	await _wait(0.1)
	_check("Handy: Stern zeigt Faehigkeiten", m.hud.skill_row.get_children().any(func(b: Control) -> bool: return b.visible))
	await _tap(mid.call(m.hud.skill_button))
	m._choose([own[1]])
	await _wait(0.1)
	_check("Handy: eigene Faehigkeit steht direkt da", m.hud.skills[own[1].kind].visible)
	await _tap(Vector2(60, 24))
	await _wait(0.1)
	_check("Handy: Ziel antippen zeigt die ganze Liste", m.hud.goals_open and m.hud.stats.visible)
	await _tap(Vector2(60, 24))
	get_window().size = before
	await _wait(0.3)
	m._choose([own[1]])
	await _wait(0.1)
	await _tap(mid.call(m.hud.orders["patrol"]))
	_check("Patrouille abbestellt", s.beat.is_empty() and s.path.is_empty() and not s.firm)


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
	var goal := s.pos + Vector2(-1, 8) # rechts oben liegen die Gruppenknoepfe
	await _tap(at.call(goal))
	_check("Bodentipp gibt Befehl", not s.path.is_empty() and s.path[-1].distance_to(goal) < 1.5, "%s nach %s, Weg %s, gewaehlt %s, Tipp %s" % [s.pos, goal, s.path, m.chosen.map(func(q: Squad) -> String: return q.kind), at.call(goal)])
	var p0 := s.pos
	var pause: Button = m.hud.pause_button
	await _tap(pause.global_position + pause.size / 2.0)
	p0 = s.pos
	var t0: float = m.mission.clock
	await _wait(0.6)
	_check("Pause haelt alles an", m.paused and s.pos == p0 and m.mission.clock == t0)
	goal = s.pos + Vector2(5, 5)
	var way := s.path.duplicate()
	await _tap(Vector2(60, 400)) # neben den Knoepfen
	_check("In der Pause keine Befehle", m.paused and s.path == way and s.pos == p0 and m.chosen == [s])
	var pilot_button: Button = m.hud.pause_menu.robot_button
	var was := Autoplay.on
	await _tap(pilot_button.get_global_rect().get_center())
	_check("Pause: Automodus laesst sich direkt schalten", Autoplay.on != was and pilot_button.text == "%s: %s" % [m.hud.title.robot.text, m.hud.title.robot.value] and m.paused, pilot_button.text)
	await _tap(pilot_button.get_global_rect().get_center())
	_check("Pause: Automodus wieder wie vorher", Autoplay.on == was)
	_check("Pausenmenue fuellt den Bildschirm", m.hud.pause_menu.visible and m.hud.pause_menu.get_global_rect().size.is_equal_approx(m.hud.pause_menu.get_viewport_rect().size))
	await _wait(0.2)
	await _shot("pause")
	var on: Button = m.hud.pause_menu.go_button
	await _tap(on.global_position + on.size / 2.0)
	_check("Weiter nach der Pause", not m.paused)
	await _tap(at.call(goal))
	await _wait(5.0)
	_check("Trupp kommt an", s.pos.distance_to(goal) < 1.5, "%s, Ziel %s, Weg %s" % [s.pos, goal, s.path])
	await _key(KEY_ESCAPE)
	_check("Esc haelt an", m.paused)
	await _key(KEY_ESCAPE)
	_check("Esc geht weiter", not m.paused)
	var eye: Vector3 = cam.target
	await _key(KEY_D, 0.3)
	_check("Taste D schiebt die Karte", cam.target.x > eye.x + 1.0, "%s nach %s" % [eye, cam.target])
	cam.look_to(Vector2(eye.x, eye.z))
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
	var tag := func(q: Squad) -> Vector2:
		for a: Array in m.hud.bars._tags:
			if a[1] == q:
				return a[0].position + Vector2(a[0].size.x / 2.0, 6)
		return at.call(q.pos)
	await _tap(tag.call(own[0]))
	await _tap(tag.call(own[1]))
	_check("Mehrere Trupps auswaehlen", m.multi and m.chosen.size() == 2 and own[0] in m.chosen and own[1] in m.chosen, str(m.chosen.size()))
	await _tap(tag.call(own[2]))
	await _tap(tag.call(own[1]))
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
	for i in 8:
		await get_tree().process_frame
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
	await _bar(m)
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
	_check("Hordendorf antippen heisst Turm angreifen", guard.raze == lair and m.camp == null)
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
		if m.hud.slim:
			_check("Handy beginnt eingeklappt", not m.hud.unfolded and m.hud.menu.size.y < 64.0 and not m.hud.stats.visible, str(m.hud.menu.size))
			m.hud.goals_open = true
			await _tap(mid)
			await _wait(0.2)
			_check("Handy-Menue klappt auf", m.hud.unfolded)
		await _tap(fold.global_position + fold.size / 2.0)
		await _wait(0.2)
		_check("Alles im Bild", m.hud._box.size.y <= m.get_viewport().get_visible_rect().size.y + 0.5 and fold.get_global_rect().end.y <= m.get_viewport().get_visible_rect().size.y, "%s %s" % [m.hud._box.size, fold.get_global_rect().end])
		_check("Menue eingeklappt", not m.hud.multi_button.is_visible_in_tree() and fold.get_global_rect().has_point(mid))
		await _shot("%dx%d_zu" % [size.x, size.y])
		m.paused = true
		await _wait(0.1)
		_check("Pausenmenue passt", m.hud.pause_menu.quit_button.get_global_rect().end.y <= m.get_viewport().get_visible_rect().size.y - 8.0 and m.hud.pause_menu.go_button.get_global_rect().position.y >= 8.0)
		var pilot_rect: Rect2 = m.hud.pause_menu.robot_button.get_global_rect()
		_check("Pause: Automodus im Bild und nicht ueber anderen Knoepfen", m.get_viewport().get_visible_rect().encloses(pilot_rect) and not pilot_rect.intersects(m.hud.pause_menu.options_button.get_global_rect()) and not pilot_rect.intersects(m.hud.pause_menu.quit_button.get_global_rect()), "%s %s" % [pilot_rect, m.hud.pause_menu.options_button.get_global_rect()])
		await _shot("%dx%d_pause" % [size.x, size.y])
		m.paused = false
		await _wait(0.1)
		await _tap(fold.global_position + fold.size / 2.0)
		await _wait(0.2)
		_check("Menue wieder offen", fold.symbol == "close" and m.hud.multi_button.is_visible_in_tree() == (m.camp == null))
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
		var team: RosterMenu = m.hud.roster
		await _wait(0.1)
		_check("Tarin jubelt beim Aufbruch", m.hud.choice.world.cheer >= 0.0 and not team.visible)
		await _wait(1.5)
		_check("Erst die Truppenwahl", team.visible and not m.intro.visible)
		_check("Truppenwahl passt ins Bild", team.go.get_global_rect().end.y <= m.get_viewport().get_visible_rect().size.y - 2.0 and team.head.get_global_rect().position.y >= 2.0)
		await _tap(team.go.global_position + team.go.size / 2.0)
		_check("Mission beginnt mit der Kamerafahrt", m.intro.visible and not m.hud.choice.visible and m.mission.clock < 1.0)
		await _wait(0.8)
		await _shot("%dx%d_fahrt" % [size.x, size.y])
		m.intro.finish()
		await _wait(0.2)
		m.hud.goals_open = true
		await _wait(0.1)
		_check("Wieder Deutsch", m.hud.goal.text.begins_with("Das Tal"))


## Ein einfacher Spieler, der die Balance prueft. Der Hauptmann nimmt das erste Dorf ein und
## bildet dort aus, ein Unterhauptmann zieht mit der Armee weiter.
## --ohne: hebt nie Truppen aus. --truppen N: greift das zweite Dorf nach N ausgebildeten
## Trupps an (0 = stuermt sofort) und hoert auf, sobald sich dort alles entschieden hat.
func _bot(m: Node) -> void:
	m.manual = true
	var ms: Mission = m.mission
	var b: Battle = m.battle
	for who: String in Squad.PALS:
		if "--" + who in OS.get_cmdline_user_args():
			Lang._store("begleitung", who)
	m.start()
	var args := OS.get_cmdline_user_args()
	var answer := "vertrieben" if "--vertrieben" in args else "verschont"
	if "--neutral" not in args:
		Story._now["pikk"] = answer
	else:
		Story._now["pikk"] = ""
	if m.mission.relief:
		var good := "--allein" not in args
		Story._now["pikk"] = "verschont" if good else "vertrieben"
		Story._now["ysmeth"] = "frei" if good else "gefangen"
		Story._now["brumdar"] = "wahrheit" if good else "schweigen"
		Story._now["urshka"] = "heimkehr" if good else "buendnis"
	m.start()
	var t0 := Time.get_ticks_msec()
	var worst := 0
	var shot := false
	var kind: String = ms.level["kind"]
	pilot.trained = 0
	pilot.first_t = 0.0
	pilot.second_t = 0.0
	pilot.hop = Vector2.INF
	ms.mustered.connect(func(s: Squad) -> void: pilot.trained += int(not s.leads()))
	var had := pilot.army(b).size()
	var trial := int(args[args.find("--truppen") + 1]) if "--truppen" in args else -1
	await _look(m, Vector2.ZERO, 95.0, "karte%d" % Levels.current)
	if kind == "waves":
		await _castle_bot(m)
		return
	while not ms.over and ms.clock < (2400.0 if ms.reclaim else 1800.0):
		if ms.phase == "parley":
			ms.decide({"sileth": "weiter", "merrowin": "weiter", "ysmeth": "frei", "brumdar": "schweigen", "urshka": "heimkehr" if "--heimkehr" in OS.get_cmdline_user_args() else "buendnis"}.get(ms.topic, answer))
			await get_tree().process_frame
			continue
		for i in 40:
			var u := Time.get_ticks_usec()
			m.advance(0.05)
			worst = maxi(worst, Time.get_ticks_usec() - u)
		if ms.over:
			break
		pilot.command(m, trial, "--ohne" in args)
		if trial >= 0 and (pilot.second_t > 0.0 or pilot.army(b).is_empty() or ms.clock > 600.0):
			break
		if not shot and ms.clock > 60.0 and b.squads.any(func(s: Squad) -> bool: return s.fighting):
			shot = true
			await _look(m, b.squads.filter(func(s: Squad) -> bool: return s.fighting)[0].pos, 48.0, "kampf%d" % Levels.current)
	var won: bool = ms.won if trial < 0 else pilot.second_t > 0.0
	var sum := "%.0f s, Wagen %d, Eigene %d, Feinde %d, Dorf 1 nach %.0f s, Dorf 2 nach %.0f s, ausgebildet %d, verloren %d, Hauptmann %s" % [ms.clock, ms.wagons.size(), ms.squads_of(Squad.GOOD), ms.squads_of(Squad.EVIL), pilot.first_t, pilot.second_t, pilot.trained, had + pilot.trained - pilot.army(b).size(), "lebt" if ms.captain() else "tot"]
	if ms.over and trial >= 0:
		sum += ", Mission " + ("gewonnen" if ms.won else "verloren")
	_check(("Mission %d mit einfachem Spieler" % (Levels.current + 1)) if trial < 0 else ("Mission %d, zweites Dorf mit %d Trupps, einfach" % [Levels.current + 1, trial]), won, sum)
	if m.squads.size() > 0:
		await _look(m, ms.wagons[0].pos if not ms.wagons.is_empty() and is_instance_valid(ms.wagons[0]) else ms.fort().at, 60.0, "ende%d" % Levels.current)
	for v in ms.villages:
		print("  ", v.title, " ", v.side, " ", int(v.folk), " %.2f" % v.damage)
	if ms.clock > 1790.0:
		for s: Squad in b.squads:
			if not s.dead:
				print("  haengt: %s bei %s, will nach %s, Weg %d, Feind %s, Kampf %.1f, gesehen %s" % [s.kind, s.pos, s.home, s.path.size(), s.foe.kind if s.foe else "-", s.combat_t, s.seen])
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
	b.crafts.start(crew, "ram")
	ms.wave = 4
	ms._prepare(3.0)
	ms.call_wave()
	_sim(m, 20.0)
	var state := func() -> Array: return [castle.gates[2].broken, castle.works.sites[2].field != null, b.squads.filter(func(s: Squad) -> bool: return s.kind == "catapult").size()]
	var before: Array = state.call()
	SaveGame.write("test", m)
	var was: Dictionary = SaveGame.read("test")["body"]
	_sim(m, 20.0)
	castle.works.clear(castle.works.sites[1])
	m._load("test")
	# Wer gerade gesehen wird, rechnet das Spiel nach dem Laden sofort neu aus
	var off := Array(_differ(was, SaveGame._collect(m), "")).filter(func(x: String) -> bool: return not x.ends_with(".seen"))
	_check("Gleicher Stand nach dem Laden", off.is_empty(), str(off.slice(0, 8)))
	# Was in den 20 Sekunden vor dem Sichern verloren ging, darf auch nach dem Laden fehlen
	_check("Burg geladen", state.call() == before and before[0] and before[1], "%s %s" % [before, state.call()])
	m.paused = false
	_sim(m, 30.0)
	_check("Laeuft nach dem Laden weiter", ms.over or ms.clock > was["mission"]["clock"] + 25.0)
	DirAccess.remove_absolute(SaveGame._file("test"))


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
	for s: Works.Site in w.sites.filter(func(q: Works.Site) -> bool: return q.open):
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
	_check("Alles steht", w.sites.all(func(s: Works.Site) -> bool: return s.ready() or not s.open))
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


static func _length(from: Vector2, way: PackedVector2Array) -> float:
	var sum := 0.0
	for p in way:
		sum += from.distance_to(p)
		from = p
	return sum


## Jeder Fluss hat genau eine Furt, weit weg von der Bruecke. Sonst kommt niemand durchs Wasser.
func _river(m: Node, t: Terrain) -> void:
	if t.bridges.is_empty():
		return
	var gaps := 0
	var spots := []
	var open := false
	for z in range(-190, 191):
		var now := t.walkable(Vector2(t.river_x(z), z))
		if now and not open and (spots.is_empty() or z - spots[-1] > 12):
			gaps += 1
		if now:
			spots.append(z)
		open = now
	_check("Genau eine Furt", gaps == 1 and t.fords.size() == 1, "%s bis %s, %d Furten" % [spots.front(), spots.back(), t.fords.size()])
	_check("Furt und Bruecke liegen weit auseinander", t.fords[0].at.distance_to(t.bridges[0].at) > 100.0, "%.0f m" % t.fords[0].at.distance_to(t.bridges[0].at))
	# Ohne die Furt gibt es keinen Weg zum anderen Ufer
	var shut: Array[Vector2i] = []
	var mid := t.cell_of(t.fords[0].at)
	for z in range(-14, 15):
		for x in range(-14, 15):
			var c := mid + Vector2i(x, z)
			if not t.outer.is_point_solid(c) and t.height(t.cell_pos(c).x, t.cell_pos(c).y) < Terrain.WATER:
				shut.append(c)
				t.outer.set_point_solid(c, true)
	var br: Bridge = t.bridges[0]
	var z2 := br.bench(br.at + br.along)
	var way := t.find_path(br.bench(br.at - br.along), z2, false)
	_check("Daneben fuehrt nichts durchs Wasser", way.is_empty() or way[-1].distance_to(z2) > 15.0)
	for c in shut:
		t.outer.set_point_solid(c, false)
	var post := func(p: Vector2) -> int: return m.battle.nearby(p, 38.0, Squad.EVIL)
	_check("Die Furt ist staerker bewacht als die Bruecke", post.call(t.fords[0].at) > post.call(br.at), "%d gegen %d" % [post.call(t.fords[0].at), post.call(br.at)])


## Beide Seiten reissen die Bruecke ein: Pioniere auf Befehl, die Horde von selbst, solange niemand sie bewacht.
func _raze(m: Node, br: Bridge) -> void:
	var b: Battle = m.battle
	var ms: Mission = m.mission
	br.set_left(0.0)
	var a := br.bench(br.at - br.along)
	var crew: Squad = ms.spawn.call("engineer", a - br.along * 9.0, 0.0)
	_check("Auswahl bietet das Einreissen an", b.crafts.offers(crew).has("raze") and b.crafts.start(crew, "raze"))
	_sim(m, 9.0)
	_check("Pioniere reissen ein", br.harm > 0.05 and br.whole(), "%.2f" % br.harm)
	await _look(m, br.at, 40.0, "bruecke_%d_abriss" % Levels.current)
	var rider: Squad = ms.spawn.call("guard", br.at, 0.0)
	_sim(m, 16.0)
	_check("Die Bruecke faellt, wer drauf steht, kommt ans Ufer", not br.whole() and m.terrain.walkable(rider.pos) and not rider.dead, "%s %s" % [br.left, rider.pos - br.at])
	_check("Der Auftrag ist erledigt", crew.craft.is_empty() and not b.crafts.offers(crew).has("raze"))
	crew.hurt(99999.0)
	rider.hurt(99999.0)
	_sim(m, 0.3)
	br.set_left(0.0)
	br.stood = Mission.WRECK
	ms._wreck_t = 0.1
	var all := b.squads.duplicate()
	var nests := ms.villages.filter(func(v: Village) -> bool: return v.side == Squad.EVIL)
	if nests.is_empty():
		return
	nests[0].folk = 40.0
	ms._saboteurs(0.2)
	var gang := b.squads.filter(func(s: Squad) -> bool: return s.has_meta("wreck"))
	_check("Die Horde schickt einen Trupp zur Bruecke", gang.size() == 1 and not gang[0].path.is_empty())
	if gang.is_empty():
		return
	b.squads.assign([gang[0], ms.captain()]) # ohne Tarin waere die Mission verloren
	for i in 60:
		if br.whole():
			_sim(m, 2.0)
	_check("Unbewacht reisst er sie ein und zieht weiter", not br.whole() and not gang[0].has_meta("wreck"), "%s Schaden %.2f" % [gang[0].pos - br.at, br.harm])
	b.squads.assign(all)
	gang[0].hurt(99999.0)
	_sim(m, 0.2)


## Eingestuerzte Bruecke: versperrt, Antippen schickt Pioniere, danach fuehrt der Weg hinueber.
func _bridges(m: Node) -> void:
	var t: Terrain = m.terrain
	if t.bridges.is_empty():
		return
	var br: Bridge = t.bridges[0]
	var a := br.bench(br.at - br.along)
	var z := br.bench(br.at + br.along)
	_check("Beide Ufer frei", t.walkable(a) and t.walkable(z), "%s %s" % [a, z])
	_check("Kaputte Bruecke sperrt", not t.walkable(br.at) and t.height(br.at.x, br.at.y) < Terrain.WATER)
	var far := _length(a, t.find_path(a, z, false))
	await _look(m, br.at, 44.0, "bruecke_%d_0" % Levels.current)
	var crew: Squad = m.mission.spawn.call("engineer", a - br.along * 8.0, 0.0)
	m._choose([crew])
	_check("Antippen schickt Pioniere", m._tap_wreck(t.wreck_at(br.at)))
	for goal: int in [20, 55]:
		for i in 80:
			if br.share() * 100.0 < goal:
				_sim(m, 0.5)
		await _look(m, br.at, 34.0, "bruecke_%d_%d" % [Levels.current, goal])
	_check("Pioniere arbeiten sichtbar", crew.work == "baut" and not br.whole(), crew.work)
	_sim(m, 14.0)
	_check("Bruecke steht", br.whole() and t.wreck_at(br.at) == null, "%.1f" % br.left)
	_check("Fahrbahn liegt ueber dem Wasser", t.height(br.at.x, br.at.y) > Terrain.WATER + 0.6)
	var near := _length(a, t.find_path(a, z, false))
	_check("Bruecke ist eine Abkuerzung", near < 45.0 and far > near * 2.0, "%.0f statt %.0f" % [near, far])
	var guard: Squad = m.mission.spawn.call("guard", a, 0.0)
	guard.order(z)
	_sim(m, 3.0)
	await _look(m, br.at, 34.0, "bruecke_%d_100" % Levels.current)
	_sim(m, 9.0)
	_check("Trupp geht hinueber", guard.pos.distance_to(z) < 5.0, str(guard.pos - z))
	guard.hurt(99999.0)
	crew.hurt(99999.0)
	await _raze(m, br)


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
	_check("Keine Fallen mehr im Angebot", m.builder.menu.medals.keys() == ["tower", "catapult", "ram"], str(m.builder.menu.medals.keys()))
	idle.hurt(9999.0)
	cat.pos = Vector2(-30, 0)
	cat.home = cat.pos
	var crew2: Squad = ms.spawn.call("engineer", Vector2(0, 30), 0.0)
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


## Belohnungen, die an der Burg selbst etwas aendern
func _perks(m: Node) -> void:
	var ms: Mission = m.mission
	var b: Battle = m.battle
	var castle: Castle = m.terrain.castle
	var g: Gate = castle.gates[0]
	m.start()
	ms.timer = 1e9
	g.hit(300.0)
	b.boons["watch"] = 2
	b.boons["pits"] = 2
	b.boons["oil"] = 2
	b.boons["plots"] = 1
	castle.gain("plots", b)
	castle.gain("gates", b)
	_check("Eichentore: staerker und heil", is_equal_approx(g.full, Gate.FULL * 1.34) and g.hp == g.full)
	_check("Dritter Bauplatz je Tor", castle.works.sites.filter(func(w: Works.Site) -> bool: return w.open).size() == 9)
	for w: Works.Site in castle.works.sites.slice(6):
		_check("Platz frei und erreichbar", w.cells.size() >= 4 and not m.terrain.walkable(w.at) and not m.terrain.grid.get_id_path(m.terrain.cell_of(Vector2(0, 20)), m.terrain.cell_of(w.at.move_toward(Vector2.ZERO, 5.5))).is_empty(), "%s %d" % [w.at, w.cells.size()])
		await _look(m, w.at, 40.0, "platz_%d" % castle.works.sites.find(w))
	await _look(m, Vector2(0, 72), 62.0, "belohnungen_tor")
	g.hit(g.full * 0.8)
	castle.works.sites[0].kind = "ballista"
	castle.works.sites[0].life = 0.2
	castle.patch(0.5)
	_check("Nachtschicht flickt", g.hp > g.full * 0.65 and castle.works.sites[0].life > 0.65)
	castle.works.clear(castle.works.sites[0])
	var foe: Squad = ms.spawn.call("orc", Vector2(0, 88), PI)
	var had := foe.hp
	g.pits = 0
	_sim(m, 2.5)
	g.pits = 2
	_check("Turmwachen schiessen", foe.hp < had, "%.0f -> %.0f" % [had, foe.hp])
	foe.pos = Vector2(0, 60.8 + 27.0)
	had = foe.hp
	m.advance(0.05)
	_check("Fallgrube schnappt zu", g.pits == 1 and foe.hp < had * 0.75 and foe.shaken_t > 3.0, "%d, %.0f -> %.0f" % [g.pits, had, foe.hp])
	var mate: Squad = ms.spawn.call("orc", Vector2(3, 68), PI)
	foe.heal(500.0)
	foe.pos = Vector2(-2, 68)
	m.advance(0.05)
	_check("Ein Fass rollt, das zweite wartet", g.casks == 1, str(g.casks))
	had = mate.hp
	_sim(m, 1.6)
	await _look(m, Vector2(0, 66), 45.0, "belohnungen_fass")
	_check("Das Fass brennt", mate.dead or mate.hp < had - 20.0, "%.0f -> %.0f" % [had, mate.hp])
	SaveGame.write("test", m)
	var left := [g.pits, g.casks, g.full]
	m.start()
	_check("Neustart nimmt alles zurueck", g.pits == 0 and g.casks == 0 and is_equal_approx(g.full, Gate.FULL) and castle.works.sites.filter(func(w: Works.Site) -> bool: return w.open).size() == 6 and m.terrain.walkable(castle.works.sites[6].at))
	m._load("test")
	_check("Belohnungen geladen", [g.pits, g.casks, g.full] == left and castle.works.sites[8].open, str([g.pits, g.casks, g.full, left]))
	b.boons["shade"] = 1
	ms.phase = "boon"
	ms.offered = ["dread"]
	Boons.tidy(ms)
	_check("Alte Belohnungen verschwinden", not b.boons.has("shade") and ms.offered.size() == 3)
	DirAccess.remove_absolute(SaveGame._file("test"))
	m.paused = false
	m.start()
	var bad := 0
	for i in 200:
		var three := Boons.offer({}, i % 2 == 0, Boons.need(ms))
		if three.size() != 3 or "bell" in three or "plots" in three or not three.any(func(id: String) -> bool: return Boons.LIST[id].has("fort")):
			bad += 1
	_check("Angebot passt zur Lage", bad == 0, str(bad))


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
	var eye: Vector3 = m.cam.target
	m.cam.look_to(Vector2(-150, -150))
	m.hud.all_squads.emit()
	var crowd: Array = m.battle.squads.filter(func(q: Squad) -> bool: return q.side == Squad.GOOD and not q.dead and not q.ally and q.inside == null and q.kind != "wagon")
	_check("In der Burg waehlt Alle die ganze Besatzung", m.chosen.size() >= crowd.size() - 1 and m.chosen.size() > 0 and m.chosen.all(func(q: Squad) -> bool: return q.inside == null), "%d von %d" % [m.chosen.size(), crowd.size()])
	m.cam.target = eye
	m._choose([])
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
			ms.pick(pilot.boon(ms))
		_sim(m, 2.0)
		pilot.castle(m)
		for s: Squad in b.squads:
			if s.side == Squad.EVIL:
				if s.path.is_empty() and not s.fighting and s.foe == null and s.craft.is_empty() and s.kind != "hurler" and s.combat_t <= 0.0 and s.pos.distance_to(v.at) > 30.0:
					idle[s] = idle.get(s, 0) + 1
					stuck = maxi(stuck, idle[s])
					if idle[s] == 8:
						print("  steht: ", s.kind, s.pos, s.home, s.standing())
				else:
					idle.erase(s)
		if ms.wave in [0, 4, 7] and ms.wave not in shots:
			var busy := b.squads.filter(func(s: Squad) -> bool: return s.fighting and s.side == Squad.EVIL)
			if not busy.is_empty():
				shots[ms.wave] = true
				await _look(m, busy[0].pos, 60.0, "burgkampf%d" % (ms.wave + 1))
	_check("Burg mit einfachem Spieler", ms.wave >= 5, "Wellen %d, %.0f s, eigene %d, Feinde %d, Schaden %.2f, Stillstand %d" % [ms.wave, ms.clock, ms.squads_of(Squad.GOOD), ms.squads_of(Squad.EVIL), v.damage, stuck])
	print("  WELLEN ", ms.wave, " ", b.boons, " Hauptmann lebt: ", ms.captain() != null, ", Rechenzeit ", Time.get_ticks_msec() - t0, " ms")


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
	var crowd := 99.0
	for k in 18:
		for j in k:
			crowd = minf(crowd, Formation.place("wolf", k, 18).distance_to(Formation.place("wolf", j, 18)))
	_check("Rudel steht locker, aber niemand ineinander", Formation.loose("wolf") and not Formation.loose("guard") and crowd > 0.55, str(crowd))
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
	_check("Reiter bleiben beim Trupp", rider.men == 12 and Array(rider._men).all(func(p: Vector2) -> bool: return p.distance_to(rider.pos) < 9.0))
	var chief := ms.captain()
	if chief.inside:
		ms.leave(chief.inside)
	guard.pos = chief.pos + Vector2(6, 0)
	guard.shaken_t = 5.0
	b.use_skill(chief)
	b._think(guard, 0.0)
	_check("Eidflamme macht Mut und schneller", guard.shaken_t <= 0.0 and is_equal_approx(guard.drag, 1.2), str(guard.drag))
	b.chief = chief
	var singed: Squad = ms.spawn.call("orc", chief.pos + Vector2(0, 6), 0.0)
	var strong: float = b._spirit(chief)
	chief.skill_wait = 0.0
	b.use_skill(chief)
	b._think(guard, 0.0)
	chief.skill_t = 0.0
	_check("Eidflamme zuendet Feinde an und verdoppelt die Kraft", singed.burn_t > 4.0 and strong > 1.9 and is_equal_approx(b._spirit(chief), 1.0), "%.1f %.1f" % [singed.burn_t, strong])
	_check("Trupps beim Hauptmann schlagen haerter zu", guard.led and b._spirit(guard) > 1.1)
	guard.pos += Vector2(40, 0)
	b._think(guard, 0.0)
	_check("Weit weg nicht mehr", not guard.led)
	guard.pos -= Vector2(40, 0)
	singed.hp = 0.0
	singed.dead = true
	_check("Hauptmann haelt viel mehr aus als ein Unterhauptmann", Squad.KINDS["captain"]["hp"] > 3.0 * Squad.KINDS["officer"]["hp"])
	var shots := func(kneel: bool, far: float) -> bool:
		var bow: Squad = ms.spawn.call("archer", field, 0.0)
		var mark: Squad = ms.spawn.call("goblin", field + Vector2(0, far), 0.0)
		b._look()
		mark.seen = true
		if kneel:
			b.use_skill(bow)
		var hit := false
		for i in 80:
			b._think(bow, 0.05)
			hit = hit or bow.combat_t > 0.0
			bow.path.clear()
		bow.hurt(9999.0)
		mark.hurt(9999.0)
		return hit
	_check("Knien schiesst weiter", shots.call(true, 28.0) and not shots.call(false, 28.0) and not shots.call(true, 34.0))
	_check("Stehend trifft man bis 24", shots.call(false, 22.0))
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
	fox.energy = 80.0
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
	for kind: String in ["fox", "owl"]:
		var far: float = b.eyes(b.critter(hare, kind))
		_check("Sicht knapp unter dem Spaeher: " + kind, far < Battle.FAR_EYES["hare"] and far >= Battle.FAR_EYES["hare"] * 0.9 or b.dark, str(far))
	_check("Fuchs findet Versteckte", found and not before)
	_check("Fuchs wird verscheucht und muss ruhen", fox.scared and not fox.ready_to_go() and fox.wait_left() > 10.0, "%.0f s" % fox.wait_left())
	foe.pos = Vector2(110, 110) * GROW
	fox.scared = false
	fox.energy = 80.0
	fox.send(Vector2(-100, -100) if from.x > 0 else Vector2(100, -100))
	var far := 0.0
	var fair := true
	for i in 500:
		m.advance(0.05)
		if fox.state == Critter.BACK:
			break
		far = maxf(far, fox.pos.distance_to(hare.pos))
		fair = fair and absf(fox.share() - clampf(1.0 - fox.pos.distance_to(hare.pos) / 80.0, 0.0, 1.0)) < 0.02
	_check("Ausdauer begrenzt den Fuchs", far < 84.0 and fair, "%.0f m" % far)
	_check("Ohne Kraft kehrt der Fuchs um", fox.state == Critter.BACK and not fox.send(wood))
	for i in 800:
		if fox.state == Critter.HOME:
			break
		m.advance(0.05)
	foe.pos = Vector2(110, 110) * GROW
	fox.send(wood)
	for i in 300:
		m.advance(0.05)
	_check("Der Fuchs bleibt am Ziel", fox.state == Critter.WAIT, str(fox.state))
	m.chosen.assign([hare])
	m._aim("fox")
	_check("Fuchs wartet auf ein neues Ziel", m.aiming == "fox" and fox.state == Critter.WAIT)
	var stood := fox.pos
	var spot := from.lerp(wood, 0.4)
	_check("Der Fuchs geht von dort weiter", fox.send(spot) and fox.pos == stood and fox.state == Critter.OUT)
	for i in 200:
		m.advance(0.05)
	_check("Der Fuchs erreicht das neue Ziel", fox.state == Critter.WAIT and fox.pos.distance_to(spot) < 6.0, "%.1f m" % fox.pos.distance_to(spot))
	m._aim("fox")
	_check("Der Fuchs laesst sich rufen", fox.state == Critter.BACK and m.aiming == "")
	hare.order(from + (from - fox.pos).limit_length(60.0))
	hare.running = true
	var took := 0.0
	while fox.state != Critter.HOME and took < 40.0:
		m.advance(0.05)
		took += 0.05
	_check("Er holt den laufenden Spaeher ein", fox.state == Critter.HOME and fox.ready_to_go(), "%.0f s" % took)
	hare.pos = from
	hare.order(from)
	var kauz := b.critter(hare, "owl")
	kauz.energy = 130.0
	kauz.send(from + (Vector2.ZERO - from).limit_length(40.0))
	var turned := 0.0
	var last := Vector2.ZERO
	for i in 1200:
		m.advance(0.05)
		if kauz.state == Critter.WAIT:
			var now := kauz.pos - kauz._target
			if last != Vector2.ZERO:
				turned += absf(last.angle_to(now))
			last = now
		if kauz.state == Critter.HOME:
			break
	_check("Der Kauz kreist gut dreimal und kommt heim", kauz.state == Critter.HOME and (kauz.scared or absf(turned / TAU - Critter.LAPS) < 0.25), "%.1f Kreise" % (turned / TAU))
	kauz.scared = false
	kauz.energy = 130.0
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
	await _perks(m)
	await _gates(m)
	await _sappers(m)
	await _works(m)
	_stored(m)
	await _forge(m)
	m.start()
	await _yard_views(m)
	m.manual = false
	m.start()
	await _wait(0.2)


## Alle Doerfer und Wege eines Kapitels in hoher Grafik, zum Durchsehen von Hand
func _walkabout(m: Node) -> void:
	m.manual = true
	Gfx.apply(2, m.terrain, m.pixels)
	for i in 20:
		await get_tree().process_frame
	m.hud.hint.text = ""
	var n := Levels.current
	m.sight.shown.assign([Vector3(0, 0, 900)])
	_sim(m, 4.0)
	await _look(m, m.terrain.start, 60.0, "rund_%d_start" % n)
	var i := 0
	for v: Village in m.mission.villages:
		await _look(m, v.at, 55.0, "rund_%d_dorf%d" % [n, i])
		await _look(m, v.at + Vector2(34, 30), 75.0, "rund_%d_weit%d" % [n, i])
		i += 1
	Gfx.apply(Gfx.stored(), m.terrain, m.pixels)


## Ansichten der Burg, einzeln mit --hof
func _yard_views(m: Node) -> void:
	for shot: Array in [["burg_weit", Vector2(0, 6), 140.0], ["burg_mittel", Vector2(0, 20), 80.0], ["burg_halle", Vector2(0, 1), 50.0], ["burg_nah", Vector2(0, 46), 40.0], ["burg_west", Vector2(-54, 0), 50.0], ["burg_ost", Vector2(54, 0), 50.0], ["burg_nord", Vector2(0, -36), 55.0], ["burg_boden", Vector2(-22, 48), 20.0]]:
		await _look(m, shot[1], shot[2], shot[0])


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
	var hurt := s.hp
	b.boons["medic"] = 2
	s.pos = Vector2(0, 6)
	s.home = s.pos
	ms.phase = "fight"
	var foe: Squad = ms.spawn.call("goblin", Vector2(100, 28), 0.0)
	_sim(m, 8.0)
	_check("Feldscher heilt, Gefallene bleiben fort", s.hp > hurt and s.men == men, "%.0f -> %.0f" % [hurt, s.hp])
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


## Rundflug hinter dem Startmenue: nirgends durch Boden oder Burg, kein Sprung, auch nicht am Ende der Runde
func _flight(one: TitleScene) -> void:
	var whole: float = TitleScene.REST + TitleScene.FLIGHT[-1][0]
	var low := INF
	var near := INF
	var jump := 0.0
	var turn := 0.0
	var was := Transform3D()
	for i in int(whole * 10.0) + 60:
		one._drive(i * 0.1)
		var p := one.eye.position
		low = minf(low, p.y - one._h(p.x, p.z))
		if p.y < 32.0:
			near = minf(near, Vector2(p.x, p.z).distance_to(TitleScene.KEEP_AT))
		if i > 0:
			jump = maxf(jump, p.distance_to(was.origin))
			turn = maxf(turn, rad_to_deg(was.basis.z.angle_to(one.eye.basis.z)))
		was = one.eye.transform
	_check("Rundflug bleibt frei", low > 1.5 and near > 24.0, "Boden %.1f, Burg %.1f" % [low, near])
	var brink := 0.0
	for i in 72: # die Burg darf nirgends ueber den Huegel haengen
		var to := TitleScene.KEEP_AT + Vector2.from_angle(i * TAU / 72.0) * 22.5
		brink = maxf(brink, absf(one._h(to.x, to.y) + 7.0))
	_check("Burg steht ganz auf dem Huegel", brink < 0.6, "%.2f" % brink)
	_check("Rundflug ohne Sprung", jump < 1.6 and turn < 3.0, "Weg %.2f, Drehung %.2f" % [jump, turn])


## Der Anfang: Name am Himmel, ein Tipp, Schwenk hinunter, dann die Knoepfe.
## Schlachtmusik: wechselnde Fassungen, Ausklang und Rueckkehr der friedlichen Musik
func _war_song(m: Node) -> void:
	Sound.music("mission")
	var me := Sound._it
	me.set_process(false)
	var run := func(secs: float) -> void:
		for i in int(secs * 20.0):
			me._mix(0.05)
	var was := Sound._tune_now
	Sound._tune_now = "a"
	me._want_heat = 0.0
	run.call(12.0)
	_check("Frieden: keine Schlachtmusik", not me._war.playing and me._heat == 0.0)
	var seen := []
	for i in 3:
		me._want_heat = 1.0
		run.call(3.0)
		seen.append(me._war_now)
		_check("Schlachtmusik setzt ein", me._war.playing and me._war.volume_db > -1.0 and me._heat == 1.0)
		me._want_heat = 0.0
		run.call(1.2)
		_check("Sie klingt aus statt abzubrechen", me._war.playing and me._war.volume_db < -3.0 and me._war.volume_db > -20.0 and me._coda.playing and me._heat == 1.0)
		run.call(2.2)
		_check("Nach gut drei Sekunden ist sie verklungen", not me._war.playing)
		run.call(3.5)
		_check("Danach wieder Frieden", not me._war.playing and me._heat == 0.0)
	_check("Zwei Gefechte klingen nie gleich", seen[0] != seen[1] and seen[1] != seen[2], str(seen))
	me._want_heat = 1.0
	run.call(2.0)
	me._final = true
	run.call(3.0)
	_check("Vharoth bekommt sein eigenes Stueck", me._war_file == Sound.FINAL and me._war.playing and me._war.volume_db > -1.0 and me._war.stream.loop and not me._gone.playing)
	me._final = false
	me._want_heat = 0.0
	run.call(14.0)
	var calm := [me._calm_now]
	for i in 3:
		me._deck[me._on].seek(me._tracks["mission"].get_sync_stream(0).get_length() - 1.0)
		await _wait(0.3)
		run.call(2.0)
		calm.append(me._calm_now)
	_check("Friedliche Stuecke wechseln sich ab", calm[0] == calm[3] and calm[0] != calm[1] and calm[1] != calm[2] and calm[2] != calm[0] and me._deck[me._on].volume_db > -1.0, str(calm))
	# Jedes neue Stueck gibt es auch in 8 Bit, gleich lang
	Sound._tune_now = "b"
	var odd := []
	for f: String in Sound.CALM + Sound.WARS["mission"] + Sound.WARS["burg"] + [Sound.FINAL, "burg", "sieg", "niederlage", "ende", "ausklang", "karte_0", "karte_1", "karte_2", "karte_3", "karte_4"]:
		var new := Sound._piece(f)
		if new == null or new == Sound._stream(f + ".ogg") or absf(new.get_length() - Sound._stream(f + ".ogg").get_length()) > 0.2:
			odd.append(f)
	_check("Jedes Stueck auch in 8 Bit", odd.is_empty() and absf(Sound._stream("titel_a.ogg").get_length() - Sound._stream("titel_b.ogg").get_length()) < 0.2 and absf(Sound._stream("prolog_a.ogg").get_length() - Sound._stream("prolog_b.ogg").get_length()) < 0.2, str(odd))
	var mute := (Sound.STEPS.values() + Sound.ARMS.values() + ["marsch", "schwert", "pfeil", "treffer"]).filter(func(n: String) -> bool: return me._kinds(n).is_empty())
	_check("Jeder Truppentyp hat Schritte und Waffen", mute.is_empty() and Sound.STEPS.keys().all(func(k: String) -> bool: return k in Squad.KINDS), str(mute))
	Sound._tune_now = was
	var tales: Array = Prologue.SCENES.duplicate()
	for level in Levels.LIST.size():
		tales += Story._tale(level)
	var dumb := []
	for s: Dictionary in tales:
		if s.get("mood", "") != "" and not Sound._stream("laute/%s_%s.ogg" % [s["who"], s["mood"]]):
			dumb.append(s["who"] + " " + s["mood"])
	_check("Jeder Laut in der Geschichte ist da", dumb.is_empty(), str(dumb))
	var blank := []
	for s: Dictionary in tales:
		var mien: String = s.get("mien", Faces.BY_MOOD.get(s.get("mood", ""), ""))
		var face: String = Intro.WHO.get(s.get("who", "chronik"), ["", ""])[1]
		if mien != "" and face != "" and (mien not in Faces.MIENS or not ResourceLoader.exists(Faces.FILE % (face + "_" + mien))):
			blank.append(face + " " + mien)
	_check("Jede Miene in der Geschichte ist da", blank.is_empty(), str(blank))
	var flat := []
	for k: String in Squad.STARS:
		var net := load("res://figures/game/%s.res" % k) as Mesh
		if net == null or not (net.surface_get_format(0) & Mesh.ARRAY_FORMAT_TEX_UV2):
			flat.append(k)
	_check("Hauptfiguren haben bewegliche Teile", flat.is_empty(), str(flat))
	var t: Squad = m.battle.squads.filter(func(s: Squad) -> bool: return s.kind == "captain")[0]
	t.act(Squad.TALK)
	for i in 30:
		t.pose(0.05)
	var said := t._buf[16]
	t.act(Squad.REST)
	for i in 30:
		t.pose(0.05)
	_check("Tarin redet mit den Haenden und kommt zur Ruhe", KGame.classic or (int(said) == 8 + Squad.TALK and fmod(said, 1.0) > 0.9 and is_equal_approx(t._buf[16], 8.0)), "%.2f %.2f" % [said, t._buf[16]])
	var style := Sound._style_now
	var menu := m.hud.title.sounds as SoundMenu
	var voices := []
	for i in 2:
		menu.voice.pressed.emit()
		voices.append(Sound.style())
	_check("Stimmen wechseln zwischen Lauten und Textton", voices.size() == 2 and Sound.STYLES.all(func(v: String) -> bool: return v in voices), str(voices))
	Sound._style_now = "ton"
	Sound.voice("tarin", "Dann finden wir es heraus.", "denkt")
	var bare: float = me._long
	Sound._style_now = "laute"
	Sound.voice("tarin", "Dann finden wir es heraus.")
	var plain: float = me._long
	Sound.voice("tarin", "Dann finden wir es heraus.", "denkt")
	_check("Nur Textton laesst den Laut weg", absf(bare - plain) < 0.01, "%.2f statt %.2f s" % [bare, plain])
	_check("Erst der Laut, dann der Text", me._long > plain + 0.3 and me._long < plain + 1.2, "%.2f statt %.2f s" % [me._long, plain])
	Sound.hush()
	Sound._style_now = style
	me.set_process(true)


func _greeting(t: Title) -> void:
	var mid := get_viewport().get_visible_rect().get_center()
	t.greet()
	await _wait(0.2)
	_check("Anfang ohne Knoepfe", t._sky.visible and not t.start_button.is_visible_in_tree() and t.scene.lift == 1.0)
	t._t = 4.0
	await _wait(0.2)
	await _shot("titel_himmel_%d" % get_window().size.x)
	var all := get_viewport().get_visible_rect()
	_check("Name und Zeilen passen", all.encloses(t._big.get_global_rect()) and t._motto.get_global_rect().end.y < t._touch.position.y and all.encloses(t._touch.get_global_rect()), "%s %s" % [t._big.get_global_rect(), t._touch.get_global_rect()])
	await _tap(mid)
	await _wait(0.3)
	_check("Tipp startet den Schwenk", t._down and t._sky.visible and t.scene.lift < 1.0, str(t.scene.lift))
	await _tap(mid)
	await _wait(0.2)
	_check("Doppelt tippen startet nichts", not get_parent().hud.offer.visible and not get_parent().hud.choice.visible)
	_check("Zweiter Tipp kuerzt ab", not t._sky.visible and t.start_button.is_visible_in_tree() and t.scene.lift == 0.0)
	await _wait(1.4)
	_check("Alle Knoepfe sind da", t.exit_button.modulate.a == 1.0 and t.start_button.modulate.a == 1.0)
	t.greet()
	t._t = 4.0
	t._go()
	t._t = Title.SINK - 0.1
	await _wait(0.4)
	_check("Der Schwenk endet im Menue", not t._sky.visible and t.scene._ride < 2.0)
	t._shown = 2.9


## Armeeformation, Heiler, Pioniere, Feldzug und Menues.
func _news(m: Node) -> void:
	await _war_song(m)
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
	await _roster(m)
	await _gusts(m)
	for size: Vector2i in [Vector2i(930, 378), Vector2i(823, 707)]:
		get_window().size = size
		var tall: float = size.y
		m.hud.title.open()
		await _wait(0.3)
		_check("Startmenue passt", m.hud.title.exit_button.get_global_rect().end.y <= tall and m.hud.title.start_button.get_global_rect().position.y > 40.0, str(m.hud.title.exit_button.get_global_rect().end))
		var t: Title = m.hud.title
		_check("Knoepfe bilden ein Viereck", t._rest.get_child_count() == 4 and is_equal_approx(t.exit_button.get_global_rect().end.x, t.start_button.get_global_rect().end.x) and t.wave_button.size == t.start_button.size and t.load_button.size == t.exit_button.size and is_equal_approx(t.options_button.position.y, t.exit_button.position.y), "%s %s" % [t.start_button.get_global_rect(), t.exit_button.get_global_rect()])
		await _shot("titel_%d" % size.x)
		_flight(m.hud.title.scene)
		await _greeting(m.hud.title)
		Story._now["stage"] = 3
		m.hud.title.open()
		await _wait(0.2)
		_check("Titelbild folgt dem Feldzug", m.hud.title._want == 3)
		await _shot("titel_%d_drei" % size.x)
		Story._now.erase("stage")
		m.hud.title.open()
		await _wait(0.2)
		_check("Titelbild folgt ihm auch zurueck", m.hud.title._want == 0)
		await _tap(m.hud.title.options_button.get_global_rect().get_center())
		await _wait(0.1)
		_check("Optionen", m.hud.title.options.visible and m.hud.title.back_button.get_global_rect().end.y <= tall, "%s %s, Knopf %s" % [m.hud.title.options.visible, m.hud.title.back_button.get_global_rect(), m.hud.title.options_button.get_global_rect()])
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
		if m.hud.offer.visible: # Falks Frage beim ersten Mal
			await _tap(m.hud.offer.answers[1].get_global_rect().get_center())
			await _wait(0.2)
		if size.x == 930:
			var probe := WorldMap.new()
			var t0 := Time.get_ticks_msec()
			probe.build()
			print("Weltbau %d ms" % (Time.get_ticks_msec() - t0))
			probe.free()
		_check("Kampagne oeffnet die Karte", m.hud.choice.visible and not m.hud.title.visible)
		await _shot("feldzug_%d" % size.x)
		m.hud.choice.tale.emit()
		await _wait(0.4)
		_check("Prolog laeuft", m.prologue.visible and m.prologue.step == 0 and m.prologue._text.get_minimum_size().y <= 60.0)
		for i in Prologue.SCENES.size():
			m.prologue._show(i)
			_check("Prologtext %d laesst Zeit zum Lesen" % (i + 1), Sound.left() <= Prologue.SCENES[i]["secs"] * 0.65 and m.prologue._hold == Prologue.SCENES[i]["secs"], str(Sound.left()))
			_check("Prologbild %d ist gemalt" % (i + 1), m.prologue.paint.visible and m.prologue.film == null and not m.prologue.paint._layers.is_empty())
			_check("Prologtext %d passt in den Balken" % (i + 1), m.prologue._text.get_minimum_size().y <= 60.0)
			for part: float in ([0.1, 0.3, 0.5, 0.7, 0.92] if size.x == 930 else [0.3, 0.8]):
				m.prologue._drawn = 3
				m.prologue._t = m.prologue._hold * part
				Sound._it._t = 99.0
				for j in 2:
					await get_tree().process_frame
				await _shot("prolog_%d_%d_%d" % [size.x, i + 1, int(part * 10.0)])
		m._back()
		_check("Prolog endet auf der Karte", not m.prologue.visible and m.hud.choice.visible and m.prologue.film == null)
		for i in ([0, 5, 8] if size.x == 930 else [3]): # Szene am Turm nach dem Sieg
			m.prologue.kindle(i)
			_check("Feuer %d: Text passt" % (i + 1), m.prologue.visible and m.prologue.film is Kindling and m.prologue._text.get_minimum_size().y <= 60.0)
			while not m.prologue.film.ready_for(0):
				await get_tree().process_frame
			for at: float in [1.5, 4.2, 6.2, 10.0]:
				m.prologue._drawn = 3
				m.prologue._t = at
				for j in 2:
					await get_tree().process_frame
				await _shot("feuer_%d_%d_%d" % [size.x, i + 1, int(at)])
			var film: Kindling = m.prologue.film
			_check("Feuer %d brennt, die naechsten noch nicht" % (i + 1), film._lights[film._where][0]["k"] > 0.9 and (i > 6 or film._lights[0][i + 1]["k"] == 0.0))
			if i == 8: # danach das Endbild, je nach Geschichte mit anderen Helden
				var was := Story._now.duplicate()
				for way: Array in [["wache", "verschont", "frei", "heimkehr", 6], ["wache", "vertrieben", "gefangen", "", 4], ["allein", "vertrieben", "gefangen", "", 3]]:
					for j in 4:
						Story._now[["ende", "pikk", "ysmeth", "urshka"][j]] = way[j]
					m.prologue.kindle(8)
					m.prologue._show(1)
					m.prologue._drawn = 3
					m.prologue._t = 9.0
					for j in 2:
						await get_tree().process_frame
					var seen: int = m.prologue.paint._layers["ende_" + way[0]].filter(func(e: Dictionary) -> bool: return e.has("wer")).size()
					_check("Endbild %s" % way[0], m.prologue.paint.visible and m.prologue._name.visible and m.prologue._text.get_minimum_size().y <= 60.0 and seen == (0 if way[0] == "allein" else way[4]), str(seen))
					await _shot("ende_%d_%s_%d" % [size.x, way[0], way[4]])
				Story._now = was
			m._back()
			_check("Danach wieder die Karte", not m.prologue.visible and m.prologue.film == null and m.hud.choice.visible and not m.hud.choice.wait)
		for i in Prologue.FIRES.size():
			for tongue: String in ["de", "en"]:
				TranslationServer.set_locale(tongue)
				m.prologue._text.text = tr(Prologue.FIRES[i]["text"])
				await get_tree().process_frame
				_check("Feuertext %d (%s)" % [i + 1, tongue], m.prologue._text.get_minimum_size().y <= 60.0 and (tongue == "de" or tr(Prologue.FIRES[i]["text"]) != Prologue.FIRES[i]["text"]))
		TranslationServer.set_locale("de")
		_check("Gesperrte Mission", not Story.open(2) and Story.open(0))
		var map: MissionMenu = m.hud.choice
		_check("Welt fuellt den Bildschirm", map._picture.size == Vector2(size) and map._card.get_global_rect().end.y <= tall, str(map._card.get_global_rect()))
		await _tap(map.next.get_global_rect().get_center())
		await _wait(1.0)
		_check("Pfeil dreht die Welt", map.step == 1)
		var side: float = map.world.turn
		map.world.at = 8.0
		_check("Zur Feste geht es hinauf, nicht weiter im Kreis", is_equal_approx(map.world.turn, 7 * WorldMap.STEP) and map.world.rise == 1.0)
		map.world.at = 1.0
		map.world.turn = side
		await _tap(map.spot(0))
		await _wait(1.0)
		_check("Turm antippen", map.step == 0, str(map.spot(0)))
		await _tap(map.next.get_global_rect().get_center())
		await _wait(1.2)
		_check("Welt folgt der Auswahl", map.step == 1 and absf(map.world.at - 1.0) < 0.05 and map.play.disabled, "%d %.2f" % [map.step, map.world.turn])
		for i in 2:
			var from := Vector2(size.x * 0.75, tall * 0.3)
			await _touch(from, true)
			await _drag(from - Vector2(size.x * 0.04, 0))
			await _drag(from - Vector2(size.x * 0.1, 0))
			await _touch(from - Vector2(size.x * 0.1, 0), false)
			await _wait(0.8)
		_check("Kurzer Wisch dreht genau einen Turm weiter", map.step == 3, str(map.step))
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
		m.hud.story.open("pikk", "Pikk (Häuptling von Krummbach)", "„Krieger? Hier? Schau dich um, Mensch. Alte, Kinder und drei Ziegen. Die Horde hat unsere Leute mitgenommen und uns nur den Hunger gelassen. Dein Feuer haben wir nicht gelöscht. Es ging von selbst aus.“", {"a": "Verschonen: „Dann steht ihr ab heute unter unserem Schutz.“", "b": "Vertreiben: „Packt eure Sachen. Die Vorräte bleiben hier.“"})
		await _wait(0.2)
		_check("Gespraech passt", m.hud.story.answers[1].get_global_rect().end.y <= tall)
		await _shot("gespraech_%d" % size.x)
		m.hud.story.hide()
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
	var raider: Squad = ms.spawn.call("goblin", v.post + Vector2(5, 0), 0.0)
	_sim(m, 22.0)
	_check("Turm brennt", v.damage > 0.4 and v.damage < 0.5, "%.2f" % v.damage)
	await _look(m, v.post, 50.0, "brand")
	raider.hurt(99999.0)
	crew.pos = v.post + Vector2(4, 4)
	crew.home = crew.pos
	crew.path.clear()
	var burnt := v.damage
	_sim(m, 7.0)
	_check("Pioniere reparieren", v.damage < burnt - 0.4, "%.2f auf %.2f" % [burnt, v.damage])
	# Freies Bauen gilt auch im Feldzug
	var smiths: Squad = ms.spawn.call("engineer", _clearing(m, Vector2(-84, 92) * GROW, 10.0), 0.0)
	_sim(m, 0.5)
	_check("Rammbock im Feldzug", b.crafts.start(smiths, "ram"), b.crafts.refusal(smiths, "ram"))
	_sim(m, 14.0)
	var rams := b.squads.filter(func(s: Squad) -> bool: return s.kind == "ram")
	_check("Pioniere geben 5 Leute ab", rams.size() == 1 and smiths.men == 11)
	await _bridges(m)
	var nest: Array = ms.villages.filter(func(o: Village) -> bool: return o.side == Squad.EVIL)
	if not nest.is_empty() and not rams.is_empty():
		for s: Squad in b.squads:
			if s.side == Squad.EVIL and s.pos.distance_to(nest[0].post) < 45.0:
				s.hurt(99999.0) # erst sind die Verteidiger zu besiegen
		nest[0].sally_t = INF
		rams[0].pos = nest[0].post + (nest[0].post - nest[0].at).normalized() * 7.0
		m._choose(rams)
		m._tap_village(nest[0])
		_sim(m, 8.0)
		_check("Rammbock zertruemmert das Hordendorf", nest[0].damage > 0.2, "%.2f" % nest[0].damage)
		m._choose([])
		rams[0].hurt(9999.0)
	smiths.hurt(9999.0)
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
	_gang(m)
	_seen_speakers()


## Truppengrenze erreicht: Unterhauptleute, Heiler und Erwecker zaehlen getrennt, ein Fusstrupp und Pioniere gehen immer.
func _limits(m: Node, v: Village) -> void:
	var ms: Mission = m.mission
	var b: Battle = m.battle
	var had := b.squads.duplicate()
	v.queue.clear()
	for s: Squad in had:
		if s.side == Squad.GOOD and (s.kind in Mission.FOOT or s.kind in ["engineer", "healer", "reviver", "hare"]):
			s.hurt(99999.0)
	_sim(m, 0.2)
	while ms.squads_of(Squad.GOOD) < ms.most():
		ms.spawn.call("archer", v.at + Vector2(30, 30), 0.0)
	v.folk = 500.0
	_check("Voll: keine Schuetzen mehr", ms.refusal(v, "archer") != "")
	_check("Voll: Unterhauptmann, Heiler und Spaeher gehen noch", ["officer", "healer", "hare"].all(func(k: String) -> bool: return ms.refusal(v, k) == ""))
	_check("Voll: ein Fusstrupp und Pioniere gehen, wenn sie fehlen", ms.refusal(v, "guard") == "" and ms.refusal(v, "engineer") == "")
	ms.recruit(v, "guard")
	_check("Der zweite Fusstrupp braucht Platz", ms.refusal(v, "dwarf") != "" and ms.refusal(v, "engineer") == "")
	v.queue.clear()
	var before := ms.squads_of(Squad.GOOD)
	var extra: Array[Squad] = []
	for k: String in ["healer", "healer", "reviver", "reviver", "hare", "hare"]:
		extra.append(ms.spawn.call(k, v.at + Vector2(-30, 30), 0.0))
	_check("Zwei Heiler, zwei Erwecker und zwei Spaeher, sie zaehlen nicht mit", ms.squads_of(Squad.GOOD) == before and ms.refusal(v, "hare") != "" and ms.refusal(v, "healer") != "" and ms.refusal(v, "reviver") != "")
	for s: Squad in b.squads.duplicate():
		if s not in had and s.side == Squad.GOOD:
			s.hurt(99999.0)
	_sim(m, 0.2)


## Mehrere Trupps gehen gemeinsam auf einen Gegner, ohne sich wegzuschieben.
func _gang(m: Node) -> void:
	var ms: Mission = m.mission
	var b: Battle = m.battle
	for s: Squad in b.squads:
		s.hurt(99999.0 if s.side == Squad.EVIL else 0.0)
	_sim(m, 0.2)
	var at := _clearing(m, Vector2(4, 28) * GROW, 16.0)
	var foe: Squad = ms.spawn.call("orc", at, 0.0)
	foe.toughen(30.0)
	var pack: Array[Squad] = []
	for i in 4:
		var s: Squad = ms.spawn.call("guard", at + Vector2(-9 + i * 6, 14), PI)
		s.toughen(10.0)
		pack.append(s)
	for s in pack:
		s.attack(foe)
	var held := 0
	for i in 200:
		m.advance(0.05)
		if i >= 100 and pack.all(func(s: Squad) -> bool: return s.fighting):
			held += 1
	var least := INF
	for i in 4:
		for j in i:
			least = minf(least, pack[i].pos.distance_to(pack[j].pos))
	_check("Vier Trupps kaempfen zugleich gegen einen", held > 80, "%d von 100" % held)
	_check("Sie verteilen sich um ihn herum", least > 1.8, "%.1f" % least)
	_check("Der Gegner wird nicht weggeschoben", foe.pos.distance_to(at) < 8.0, "%.1f" % foe.pos.distance_to(at))
	pack.append(foe)
	for s in pack:
		s.hurt(999999.0)
	_sim(m, 0.2)


## In jeder Eroeffnung ist zu sehen, wer von den Generaelen spricht. Die Hasen aus Kapitel 2 spielen danach mit.
func _seen_speakers() -> void:
	for n in Levels.LIST.size():
		for shot: Dictionary in Story._tale(n):
			var who: String = shot.get("who", "")
			if who in ["ysmeth", "merrowin", "urshka", "qarrith", "vharoth"]:
				_check("%s ist im Bild" % who, shot.get("cast", []).any(func(c: Dictionary) -> bool: return c["kind"] == who and c["at"].distance_to(shot["to"][0]) < shot["to"][1] * 0.3))
	var scout: Array = Story._tale(4)[0]["cast"][0]["way"]
	_check("Hasen bleiben, wo sie im Film ankommen", Levels.LIST[4]["troops"].any(func(t: Array) -> bool: return t[0] == "hare" and t[1] == scout[-1]))


## Regler fuer die Feinheit der Pixel und die beiden Hasen mit ihren Tieren.
func _scale(m: Node) -> void:
	var t: Title = m.hud.title
	var before: int = m.pixels.fine
	get_window().size = Vector2i(930, 378)
	t.open()
	t._show(true)
	await _wait(0.2)
	t.grade.value = 5
	_check("Regler wirkt sofort", m.pixels.fine == 5)
	# Das Titelbild zeigt jede Einstellung selbst
	for i in 600:
		if t.scene.stage >= 0:
			break
		await get_tree().process_frame
	await _wait(0.1)
	_check("Optionen: Titelbild im Pixel-Stil", not t.scene.crisp)
	var full: int = t.scene.size.y
	t.grade.value = 0
	await _wait(0.1)
	_check("Optionen: groebere Pixel im Titelbild", t.scene.size.y < full, "%d %d" % [t.scene.size.y, full])
	t.shade.pressed.emit()
	await _wait(0.1)
	_check("Optionen: Schatten im Titelbild aus", not t.scene._lamp.shadow_enabled)
	t.shade.pressed.emit()
	t.quality.value = 3
	await get_tree().process_frame
	_check("Optionen: altes Bild bleibt beim Umbau stehen", t._live.modulate.a > 0.0)
	for i in 900:
		if t.scene.stage >= 0 and t.scene.level == 3:
			break
		await get_tree().process_frame
	_check("Optionen: Titelbild auf Ultra", t.scene.stage >= 0 and t.scene.level == 3 and t.scene._lamp.shadow_enabled)
	t.quality.value = Gfx.stored()
	t.grade.value = 5
	_check("Regler passt ins Bild", t.back_button.get_global_rect().end.y <= 378, str(t.back_button.get_global_rect().end))
	# Grafikstufen: Aussehen wechselt sofort und wieder zurueck, die Regeln bleiben
	var ground: Terrain = m.terrain
	var troop: Squad = m.squads[1]
	var simple: Mesh = troop._mm.mesh
	var crown: Mesh = ground._groves[0][0].mesh
	var solid := ground.grid.is_point_solid(Vector2i(40, 40))
	Gfx.apply(3, ground, m.pixels)
	_check("Ultra: belaubte Baeume", ground._groves[0][0].mesh != crown and ground._clutter.visible)
	_check("Ultra: verzierte Truppen", troop._mm.mesh != simple)
	ground.see_from(84.0)
	_check("Ultra: weit weg leichtere Kronen", ground._shown == 1)
	ground.see_from(30.0)
	_check("Ultra: nah wieder dichte Kronen", ground._shown == 2)
	_pace()
	_hero_moves()
	Gfx.apply(2, ground, m.pixels)
	_check("Hoch: eigene Baeume", ground._leafage == 1 and troop._mm.mesh != simple)
	Gfx.apply(0, ground, m.pixels)
	_check("Sparsam: wieder schlicht", ground._groves[0][0].mesh == crown and troop._mm.mesh == simple and not ground._clutter.visible)
	# Klassische Figuren: sofort umgeschaltet, auf jeder Stufe, und wieder zurueck
	t.models.pressed.emit()
	_check("Figuren: klassisch gewaehlt", KGame.classic and troop._mm.mesh != simple)
	Gfx.apply(3, ground, m.pixels)
	_check("Figuren: klassisch auch auf Ultra", troop._mm.mesh == Squad.figure(troop.stats.get("mesh", troop.kind)))
	t.models.pressed.emit()
	Gfx.apply(0, ground, m.pixels)
	_check("Figuren: wieder neu", not KGame.classic and troop._mm.mesh == simple)
	for id: String in Intro.WHO:
		var file: String = Intro.WHO[id][1]
		if file != "" and (not ResourceLoader.exists(Faces.FILE % file) or Faces.of(file).get_width() < 500):
			_check("Gespraechsbild scharf: " + id, false)
	_check("Grafik versperrt keinen Weg", ground.grid.is_point_solid(Vector2i(40, 40)) == solid)
	Gfx.apply(Gfx.stored(), ground, m.pixels)
	t.grade.value = before
	t._show(false)
	for i in 900:
		if t.scene.stage >= 0:
			break
		await get_tree().process_frame
	await _wait(0.1)
	_check("Startbild zeigt dieselben Einstellungen", t._live.visible and not t.scene.crisp and t.scene._rim.visible)
	t.look.pressed.emit()
	for i in 900: # solange die Szene umgebaut wird, bleibt das alte Bild stehen
		if t.scene.crisp:
			break
		await get_tree().process_frame
	_check("Glatt: kein Rand, der die Tiefe liest", t.scene.crisp and not t.scene._rim.visible)
	t.look.pressed.emit()
	m.hud._clock = 9.0
	m.hud.tick(0.0, 1, 1)
	var with: String = m.hud.stats.text
	t.meter.pressed.emit()
	m.hud._clock = 9.0
	m.hud.tick(0.0, 1, 1)
	_check("FPS-Anzeige laesst sich abschalten", with.contains("FPS") and not m.hud.stats.text.contains("FPS"), m.hud.stats.text)
	t.meter.pressed.emit()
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
	_check("Ein Spaeher, zwei Tiere", h.men == 1 and b.critters.filter(func(c: Critter) -> bool: return c.keeper == h).size() == 2 and b.critters.all(func(c: Critter) -> bool: return c.visible))
	_check("Fuchs zieht los, Kauz bleibt", b.critter(h, "fox").send(h.pos + Vector2(20, 0)))
	_sim(m, 1.0)
	_check("Nur der Fuchs ist unterwegs", b.critter(h, "owl").state == Critter.HOME and b.critter(h, "fox").state != Critter.HOME)
	h.hurt(h.cap() + 1.0)
	_sim(m, 0.15)
	_check("Faellt der Spaeher, gehen auch seine Tiere", h.dead and b.critters.all(func(c: Critter) -> bool: return c.keeper != h))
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
	for br: Bridge in m.terrain.bridges:
		br.set_left(9.5)
	_check("Speichern", SaveGame.write("2", m) and SaveGame.head("2")["level"] == Levels.current and SaveGame.any())
	var past := FileAccess.open(SaveGame._file("3"), FileAccess.WRITE)
	past.store_var({"format": SaveGame.FORMAT - 1, "level": 0})
	past.close()
	SaveGame.sweep()
	_check("Alte Spielstaende werden geloescht, neue nicht", not FileAccess.file_exists(SaveGame._file("3")) and not SaveGame.head("2").is_empty())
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


## Bildrate halten: spart bei Ruckeln, wird bei Luft wieder schaerfer, gibt auf, wenn es nichts bringt
func _pace() -> void:
	var p := Pace.new()
	p.aim(57.5, 59.0)
	for i in 60 * 6:
		p.feed(1.0 / 60.0)
	_check("Tempo: bei 60 Bildern volle Schaerfe", p.scale == 1.0)
	for i in 60 * 40: # je weniger Bildpunkte, desto schneller
		p.feed(1.0 / minf(60.0, 45.0 / p.scale))
	_check("Tempo: spart, bis es fluessig ist", p.scale < 0.8 and 45.0 / p.scale >= 57.5, str(p.scale))
	for i in 60 * 200:
		p.feed(1.0 / 60.0)
	_check("Tempo: wird wieder scharf", p.scale == 1.0, str(p.scale))
	p.aim(57.5, 59.0)
	for i in 30 * 12: # etwas anderes bremst
		p.feed(1.0 / 30.0)
	for i in 30 * 30:
		p.feed(1.0 / 30.0)
	_check("Tempo: spart nicht umsonst", p.scale == 1.0 and p.ease == 0, "%s %d" % [p.scale, p.ease])
	p.aim(57.5, 59.0)
	var slow := 0
	for i in 40 * 180: # warmes Handy: Bildpunkte allein reichen nicht, und es wird langsam immer waermer
		var fps := minf(60.0, (34.0 - i / 1800.0) / (0.4 + 0.6 * p.scale) * (1.0 + 0.22 * p.ease))
		p.feed(1.0 / fps)
		slow += int(i > 40 * 25 and fps < 40.0)
	_check("Tempo: warmes Handy bekommt die Sparstufen und behaelt sie", p.ease >= 2 and slow < 40 * 5, "%d %s, %d" % [p.ease, p.scale, slow])
	for i in 60 * 400:
		p.feed(1.0 / 60.0)
	_check("Tempo: bei Luft wieder das volle Bild", p.scale == 1.0 and p.ease == 0)
	p.aim(57.5, 59.0, 120)
	for i in 120 * 30:
		p.feed(1.0 / 120.0)
	_check("Tempo: 120 Bilder bleiben 120", p.cap == 120 and p.scale == 1.0)
	for i in 120 * 40:
		p.feed(1.0 / minf(120.0, 90.0 / p.scale))
	_check("Tempo: spart fuer 120 Bilder", p.cap == 120 and p.scale < 0.85, str(p.scale))
	p.aim(57.5, 59.0, 120)
	for i in 70 * 20: # fuer 120 reicht es nie, dann gleichmaessig 60
		p.feed(1.0 / minf(p.cap, 70.0))
	_check("Tempo: sonst ruhige 60", p.cap == 60 and p.scale == 1.0, "%d %s" % [p.cap, p.scale])
	for i in Gfx.LIST.size():
		var g: Dictionary = Gfx.LIST[i]
		_check("Stufe %d hat ein Ziel" % i, g["low"] >= 56.0 and g["points"] <= 2.5)


func _hero_moves() -> void:
	var w := WorldMap.new()
	add_child(w)
	w.build()
	w.hero(0, 0.0)
	w._clock = 4.8
	_check("Karte: Tarin hebt das Schwert", w.pose().b > 0.9 and w.pose().g == 0.0)
	w._clock = 1.0
	_check("Karte: Tarin steht ruhig", w.pose().b == 0.0 and w.pose().g == 0.0)
	w.rally(0)
	w.step(0.5)
	_check("Karte: Aufbruch", w.pose().b > 1.0 and w.pose().a == 1.0 and w._hero.position.y > w._stand.y)
	w.cheer = -1.0
	w.hero(0, 0.5)
	_check("Karte: Tarin geht auf Reisen", w.pose().g == 1.0)
	var before: float = w._alive.get_shader_parameter("clock") if w._alive.get_shader_parameter("clock") != null else 0.0
	w.step(0.5)
	_check("Karte: seine Uhr laeuft", w._alive.get_shader_parameter("clock") > before)
	w.queue_free()


## Der Bote und die verbuendeten Posten
func _posts(m: Node) -> void:
	m.manual = true
	var b: Battle = m.battle
	var mi: Mission = m.mission
	var posts := b.squads.filter(func(s: Squad) -> bool: return s.vigil)
	var bote: Squad = mi.bote
	_check("Bote ist da und waehlbar", bote != null and not bote.ally and bote.visible)
	_check("Bote ist nicht ausbildbar", "herald" not in Mission.COST and "herald" not in Roster.NEED)
	_check("Verbuendete auf Posten", posts.size() == mi.level["friends"].size() and posts.size() > 0)
	for s: Squad in posts:
		_check("Posten steht frei " + s.kind, m.terrain.open(s.pos) and not m.terrain.find_path(bote.pos, s.pos, false, true).is_empty(), str(s.pos))
		var close := b.squads.filter(func(e: Squad) -> bool: return e.side == Squad.EVIL and e.pos.distance_to(s.pos) < 28.0)
		_check("Kein Feind gleich daneben", close.is_empty(), str(close.map(func(e: Squad) -> String: return e.kind)))
	var had := mi.squads_of(Squad.GOOD)
	for i in 600:
		m.advance(0.1)
	_check("Nach einer Minute halten alle ihren Posten", posts.all(func(s: Squad) -> bool: return s.vigil and not s.dead and s.pos.distance_to(s.spot) < 4.0), str(posts.map(func(s: Squad) -> float: return s.pos.distance_to(s.spot))))
	# Bedrohter Posten: ohne Hilfe faellt er, dazu kommen keine neuen Feinde
	var risky := posts.filter(func(p: Squad) -> bool: return p.siege_t != INF)
	_check("Bedrohte Posten erst ab Kapitel 3", risky.size() == (0 if Levels.current == 0 else 1), str(risky.size()))
	if "--allein" in OS.get_cmdline_user_args():
		var r: Squad = risky[0]
		var foes := b.squads.filter(func(e: Squad) -> bool: return e.side == Squad.EVIL and not e.wave).size()
		var warned := false
		r.siege_t = 20.0 # frueher, damit der Wagenzug nicht vorher verliert
		for i in 3600:
			m.advance(0.1)
			warned = warned or not mi.pleas().is_empty()
			for w: Squad in mi.wagons: # der unbewachte Wagenzug soll die Angreifer nicht aufhalten
				if is_instance_valid(w) and not w.dead:
					w.path.clear()
			if r.dead or mi.over:
				break
		m.hud.bars.squads = b.squads # ohne Bild dazwischen kennen sie noch Gefallene
		m.hud.map.squads = b.squads
		print("POSTEN %s tot=%s nach %.0f s, Leute %d, Angriff ab %.0f s" % [r.kind, r.dead, mi.clock, r.men, mi.clock + r.siege_t])
		_check("Warnung kam", warned)
		_check("Keine neuen Feinde", b.squads.filter(func(e: Squad) -> bool: return e.side == Squad.EVIL and not e.wave).size() <= foes)
		_check("Ohne Hilfe faellt der Posten", r.dead)
		return
	var s: Squad = posts[0]
	# Sicht: Der Posten kaempft auf volle Weite, der Spieler sieht nur den kleinen Kreis
	m.sight.reset(b, mi)
	_check("Posten ist hell", m.sight.at(s.pos) > 0.9)
	var foe: Squad = m._spawn("goblin", s.pos + Vector2(20, 0), 0.0)
	if foe not in b.squads:
		b.squads.append(foe) # die Liste des Kampfes wird erst im naechsten Schritt erneuert
	b._look()
	var dark: bool = m.sight.at(foe.pos) < 0.3 or b.squads.any(func(o: Squad) -> bool: return o.side == Squad.GOOD and not o.vigil and o.pos.distance_to(foe.pos) < 40.0)
	_check("Zwanzig Schritt weiter ist es dunkel", dark, str(m.sight.at(foe.pos)))
	_check("Posten sieht den Feind, der Spieler nicht", foe.hidden or (foe.seen and foe.faint and not foe.visible), "%s %s %s" % [foe.seen, foe.faint, foe.hidden])
	foe.pos = s.pos + Vector2(12, 0)
	b._look()
	_check("Im Lichtkreis sieht ihn auch der Spieler", foe.visible or foe.hidden)
	m.squads.erase(foe)
	b.squads.erase(foe)
	foe.queue_free()
	m.cam.look_to(s.pos)
	await _wait(0.6)
	await _shot("posten_wach_%d" % Levels.current)
	var grove := Vector2.INF
	for i in 4000:
		var p := bote.pos + Vector2.from_angle(i * 2.4) * sqrt(i) * 1.2
		if m.terrain.in_forest(p) and m.terrain.open(p):
			grove = p
			break
	_check("Der Bote reitet auch in den Wald", grove != Vector2.INF and not bote.way(grove).is_empty() and bote.way(grove)[-1].distance_to(grove) < 2.0)
	_check("Der Bote hat ein Bild", m.hud._icon("herald") != null)
	# Der Bote reitet wirklich hin
	bote.order(s.pos)
	for i in 900:
		m.advance(0.1)
		if not s.vigil or bote.dead:
			break
	if s.vigil and bote.dead:
		print("BOTE gefallen auf dem Weg nach ", s.pos)
	_check("Bote holt den ersten Posten ab", not s.vigil and not s.ally and s.bonus)
	_check("Zaehlt nicht zur Truppengrenze", mi.squads_of(Squad.GOOD) <= had, "%d %d" % [had, mi.squads_of(Squad.GOOD)])
	_check("Ziel zaehlt mit", mi.joined == 1 and mi.goals()[-1][0].contains("1 von"), mi.goals()[-1][0])
	s.order(s.pos + Vector2(-6, 0))
	_check("Hoert auf Befehle", not s.path.is_empty())
	if posts.size() > 1:
		var t: Squad = posts[1]
		mi.captain().pos = t.pos + Vector2(6, 0)
		m.advance(0.1)
		_check("Auch Tarin holt Posten ab", not t.vigil and mi.joined == 2)


## Zielmarken an Truppen und Tuermen, und "Alle" waehlt nur, was im Bild ist.
func _aims(m: Node3D) -> void:
	var ms: Mission = m.mission
	var cam: CameraRig = m.cam
	var bars: Bars = m.hud.bars
	var own := ms.battle.squads.filter(func(s: Squad) -> bool: return s.side == Squad.GOOD and not s.ally and s.kind != "wagon")
	cam.look_to(own[0].pos)
	await _wait(0.4)
	m.hud.all_squads.emit()
	_check("Alle waehlt die Trupps im Bild", m.chosen.size() >= own.size() - 1 and m.chosen.size() > 2, "%d von %d" % [m.chosen.size(), own.size()])
	await _wait(1.5)
	_check("Der Knopf heisst jetzt Abwaehlen", m.hud.all_button.caption == "Abwählen")
	await _shot("alle_abwaehlen")
	m.hud.all_squads.emit()
	_check("Noch einmal Alle hebt die Auswahl auf", m.chosen.is_empty() and own.all(func(s: Squad) -> bool: return not s.selected))
	m._choose([own[0]])
	m.hud.all_squads.emit()
	_check("Nach einem einzelnen Trupp waehlt Alle wieder alle", m.chosen.size() > 2)
	m._choose([])
	var away: Squad = own.filter(func(s: Squad) -> bool: return not s.leads())[0]
	var lair: Village = ms.villages.filter(func(v: Village) -> bool: return v.side == Squad.EVIL)[0]
	_put(away, m.terrain.outside(lair.at + Vector2(0, 60)))
	await _wait(0.2)
	m.hud.all_squads.emit()
	_check("Wer nicht im Bild ist, bleibt stehen", away not in m.chosen and m.chosen.size() > 1)
	var home: Village = ms.villages[0]
	home.side = Squad.GOOD
	await _wait(0.2)
	var c := ms.captain()
	c.order(home.at)
	m._choose([])
	m.hud.all_squads.emit()
	_check("Tarin geht ungestoert ins Dorf", c not in m.chosen, "%s %s" % [c.path, home.at])
	cam.look_to(Vector2(-150, -150))
	await _wait(0.4)
	m.hud.all_squads.emit()
	_check("Leeres Bild waehlt niemanden", m.chosen.is_empty() and m.hud.hint.text != "", m.hud.hint.text)
	var most := ms.most()
	home.side = Village.NONE
	_check("Jedes Dorf erlaubt drei Trupps mehr", most == ms.most() + 3 and ms.most() == 9 + 3 * ms.villages.filter(func(v: Village) -> bool: return v.side == Squad.GOOD).size(), "%d %d" % [most, ms.most()])
	home.side = Squad.GOOD
	# Angriff auf den Turm
	for s: Squad in m.squads:
		if s.side == Squad.EVIL:
			s.hurt(99999.0)
	await _wait(0.1)
	var men := own.filter(func(s: Squad) -> bool: return not s.leads())
	for i in men.size():
		_put(men[i], m.terrain.outside(lair.post + Vector2(-14 + i * 12, 20)))
	m._choose([men[0], men[1]])
	cam.look_to(lair.post)
	await _wait(0.5)
	m._tap_village(lair)
	await _wait(0.5)
	_check("Turm ist als Ziel markiert", bars._aimed.has(lair) and bars._targets()[lair].size() == 2)
	await _shot("ziel_turm")
	_check("Linien nur von den Angreifern", bars._sent.size() == 2, str(bars._sent.size()))
	await _wait(1.8)
	await _shot("ziel_turm_spaeter")
	# Angriff auf einen Trupp
	var foe: Squad = ms.spawn.call("goblin", men[0].pos + Vector2(10, 16), 0.0)
	await _wait(0.3)
	m._choose([men[0], men[1]])
	for s: Squad in m.chosen:
		s.attack(foe)
	cam.look_to(foe.pos)
	await _wait(0.4)
	_check("Trupp ist als Ziel markiert", bars._aimed.has(foe) and not bars._aimed.has(lair))
	await _shot("ziel_trupp")
	await _wait(2.0)
	await _shot("ziel_trupp_spaeter")
	m._choose([])
	await _wait(0.2)
	_check("Marke bleibt ohne Auswahl", bars._aimed.has(foe) and bars._targets()[foe].is_empty())
	_check("Ohne Auswahl keine Linien", bars._sent.is_empty())
	await _shot("ziel_blass")
	foe.hurt(99999.0)
	await _wait(0.2)
	_check("Marke verschwindet mit dem Ziel", bars._aimed.is_empty(), str(bars._aimed.size()))


## Tippt auf einen Ort der Karte, die Kamera faehrt vorher hin.
func _tap_at(m: Node3D, p: Vector2) -> void:
	m.cam.look_to(p)
	await _wait(0.5) # sonst gilt es als Doppeltipp
	await _tap(m.cam.unproject_position(Vector3(p.x, maxf(m.terrain.height(p.x, p.y), 0.0) + 0.3, p.y)))


func _press(b: Control) -> void:
	await _tap(b.get_global_rect().get_center())
	await _wait(0.1)


## Spielt die Uebung mit echten Tippern durch, danach noch einmal nur mit "Überspringen".
func _taught(m: Node3D) -> void:
	var ms: Mission = m.mission
	var l := ms.lesson
	var hud: Hud = m.hud
	var args := OS.get_cmdline_user_args()
	var fast := "--bilder" not in args
	var reached := func(id: String, secs := 60.0) -> bool:
		var t := 0.0
		while not ms.over and l.id() != id and t < secs:
			await _wait(0.1)
			t += 0.1
		return l.id() == id
	var tell := func(id: String) -> void:
		_check("Schritt %s kommt dran" % id, await reached.call(id), "%.0f s, jetzt %s" % [ms.clock, l.id()])
		await _wait(0.4)
		if not fast:
			await _shot("uebung_" + id)
	if "--englisch" in args:
		TranslationServer.set_locale("en")
	_check("Falk erklaert", hud.lesson.visible and not hud.board.visible and ms.battle.squads.size() == 3)
	_check("Kein Speichern in der Uebung", not m._can_save())
	if "--spaet" in args:
		# Zweite Haelfte: bis zum Hinterhalt ueberspringen und die Trupps in den Wald stellen
		while l.id() != "ambush":
			l.skip()
			for kind: String in ["guard", "hunter", "captain"]:
				_put(l.own(kind), Lesson.WOOD + Vector2({"guard": -8, "hunter": 8, "captain": 0}[kind], 0))
		await _wait(0.3)
	else:
		await _taught_early(m, tell, reached)
		if "--frueh" in args:
			return
	await tell.call("ambush")
	var before := ms.battle.ambushes
	var idle := 0.0
	while l.foe() and not l.foe().path.is_empty() and idle < 40.0:
		await _wait(0.2)
		idle += 0.2
	_check("Die Orks kommen bis an den Wald", l.foe() == null or l.foe().path.is_empty(), "%.0f s" % idle)
	_check("Noch unentdeckt", l.foe() != null and l.own("guard").hidden and l.foe().visible, "Abstand %.0f" % l.foe().pos.distance_to(l.own("guard").pos) if l.foe() else "")
	if l.foe():
		m.cam.look_to(l.own("guard").pos)
		await _wait(0.3)
		await _press(hud.all_button)
		if not fast:
			await _shot("uebung_nah")
		await _tap_at(m, l.foe().pos)
	_check("Schritt claim kommt dran", await reached.call("claim"), l.id())
	_check("Der Hinterhalt zaehlt", ms.battle.ambushes > before, "%d" % ms.battle.ambushes)
	if not fast:
		await _shot("uebung_claim")
	m.cam.look_to(l.own("engineer").pos)
	m.cam.dist = 70.0
	await _wait(0.5)
	await _press(hud.all_button)
	_check("Pioniere sind dabei", l.own("engineer") in m.chosen)
	await _tap_at(m, l.home().at)
	await tell.call("enter")
	if l.home().leader == null:
		await _press(hud.captain_button)
		await _tap_at(m, l.home().at)
	await tell.call("open")
	await _tap_at(m, l.home().at)
	await tell.call("train")
	_check("Nur die drei Truppen der Uebung", hud.camp_buttons.values().filter(func(b: Medal) -> bool: return b.visible).size() == 5)
	await _press(hud.camp_buttons["spear"])
	await tell.call("leave")
	await _press(hud.leave_button)
	await tell.call("build")
	var only := func(kind: String) -> void:
		m.cam.look_to(l.own(kind).pos)
		await _wait(0.4)
		await _tap_at(m, l.own(kind).pos)
		await _wait(0.4)
		_check("Zeiger folgt auf %s" % kind, m.chosen == [l.own(kind)] and l.target() is Control and (l.target() as Control).is_visible_in_tree(), "%s %s" % [m.chosen.map(func(s: Squad) -> String: return s.kind), l.target()])
	await only.call("engineer")
	await _press(hud.skills["engineer"])
	await _wait(0.4)
	_check("Falk erklaert den Bauplatz", l.target() == m.builder.menu.go and not m.builder.menu.go.disabled)
	if not fast:
		await _shot("uebung_build_2")
	await _press(m.builder.menu.go)
	await tell.call("wall")
	await only.call("guard")
	if not fast:
		await _shot("uebung_wall_2")
	await _press(hud.skills["guard"])
	await tell.call("firm")
	await _press(hud.orders["firm"])
	await tell.call("ward")
	await _press(hud.orders["ward"])
	m.cam.look_to(l.home().at)
	await _wait(0.5)
	await _tap_at(m, l.home().at)
	_check("Schildtraeger beschuetzen das Dorf", l.own("guard").warding())
	await tell.call("patrol")
	await only.call("hunter")
	await _press(l.target())
	if m.aiming != "patrol":
		await _press(l.target()) # zuerst war das Menue eingeklappt
	m.cam.look_to(Lesson.BEAT)
	await _wait(0.5)
	if not fast:
		await _shot("uebung_patrol_2")
	await _tap_at(m, Lesson.BEAT)
	_check("Jaeger gehen auf Patrouille", not l.own("hunter").beat.is_empty())
	await tell.call("mend")
	_check("Leiste ist gelb und voll", Bars.tone(l.own("guard")) == Color("f4c53c") and l.own("guard").bar() == 1.0)
	await only.call("healer")
	await _press(hud.skills["healer"])
	await tell.call("storm")
	var won := [""]
	ms.ended.connect(func(win: bool, text: String) -> void: won[0] = "gewonnen " + text if win else "verloren " + text)
	for s: Squad in ms.battle.squads:
		if s.side == Squad.GOOD and not s.leads():
			s.attack(l.foe())
	for i in 1200:
		if ms.over:
			break
		await _wait(0.1)
	_check("Uebung gewonnen", ms.won, "%s nach %.0f s" % [won[0], ms.clock])
	await _wait(3.6)
	_check("Danach geht es in den Feldzug", m.prologue.visible or hud.choice.visible)
	m.prologue.finish()
	hud.choice.hide()
	# Nur ueberspringen
	m.start()
	await _wait(0.3)
	for i in Lesson.STEPS.size():
		_check("Ueberspringen %s" % l.id(), l.step == i)
		await _press(hud.lesson.skip_button)
		await _wait(0.15)
	_check("Auch uebersprungen endet sie gut", ms.won and l.home().side == Squad.GOOD)
	# Tarin kann hier nicht verlieren
	m._result_t = 0.0
	m.start()
	await _wait(0.2)
	for s: Squad in ms.battle.squads.duplicate():
		s.hurt(99999.0)
	await _wait(0.5)
	_check("Ohne Niederlage", not ms.over and ms.captain() != null and l.own("guard") != null)
	# Hauptmenue und Falks Frage
	hud.title.open()
	await _wait(1.5 if fast else 6.0)
	_check("Uebung hat einen Knopf", hud.title.lesson_button.is_visible_in_tree() and get_viewport().get_visible_rect().encloses(hud.title.exit_button.get_global_rect()), str(hud.title.exit_button.get_global_rect()))
	await _shot("uebung_menue")
	await _press(hud.title.start_button)
	_check("Falk fragt beim ersten Mal", hud.offer.visible or Lang.won(0))
	await _shot("uebung_frage")
	m._back()
	_check("Zurueck schliesst die Frage", not hud.offer.visible and hud.title.visible)


## Erste Haelfte der Uebung: umsehen, marschieren, angreifen, in den Wald.
func _taught_early(m: Node3D, tell: Callable, reached: Callable) -> void:
	var l: Lesson = m.mission.lesson
	var hud: Hud = m.hud
	await tell.call("look")
	var mid := get_viewport().get_visible_rect().size / 2.0
	await _touch(mid, true)
	for i in 8:
		await _drag(mid + Vector2(0, 25.0 * (i + 1)))
	await _touch(mid + Vector2(0, 200), false)
	if not await reached.call("zoom", 6.0):
		_check("Karte laesst sich schieben", false)
		return
	await tell.call("zoom")
	await _touch(mid - Vector2(60, 0), true, 0)
	await _touch(mid + Vector2(60, 0), true, 1)
	for i in 6:
		await _drag(mid + Vector2(60 - 6 * i, 0), 1)
	await _touch(mid + Vector2(30, 0), false, 1)
	await _touch(mid - Vector2(60, 0), false, 0)
	await tell.call("pick")
	await _tap_at(m, l.own("guard").pos)
	await tell.call("march")
	await _tap_at(m, Lesson.FLAG)
	await tell.call("all")
	m.cam.look_to(l.own("guard").pos)
	await _wait(0.3)
	await _press(hud.all_button)
	await tell.call("strike")
	await _wait(0.5)
	await _tap_at(m, l.foe().pos)
	await tell.call("hide")
	m.cam.look_to(l.own("guard").pos)
	await _wait(0.3)
	await _press(hud.all_button)
	_check("Alle fuer den Wald", m.chosen.size() == 3, str(m.chosen.size()))
	await _tap_at(m, Lesson.WOOD)


## Alle Pakete nacheinander: dieselben drei Bilder (Dorf, Gefecht zwischen Wald und Wasser, Menue).
## --stufe 0 bis 3 waehlt die Grafik, --nur 1 bis 3 zeigt nur ein Paket, --breit nimmt den zugeklappten Bildschirm.
func _outfits(m: Node) -> void:
	var a := OS.get_cmdline_user_args()
	var b: Battle = m.battle
	var t: Terrain = m.terrain
	m.manual = true
	var grade := int(a[a.find("--stufe") + 1]) if "--stufe" in a else Gfx.stored()
	Gfx.apply(grade, t, m.pixels)
	get_window().size = Vector2i(1395, 567) if "--breit" in a else Vector2i(1235, 1060)
	# Dorf mit eigenen Trupps davor
	var home: Village = m.mission.villages[0]
	for v: Village in m.mission.villages:
		if v.at.distance_to(t.start) < home.at.distance_to(t.start):
			home = v
	home.side = Squad.GOOD
	home.look()
	var front := home.at + Vector2(0, 21)
	for i in 5:
		var q := front + Vector2(-16 + 8 * i, 1.5 * (i % 2))
		m._spawn(["guard", "archer", "captain", "dwarf", "healer"][i], q if t.walkable(q) else front, 0.0)
	# Gefecht: freies Feld, Wald auf der einen, Wasser auf der anderen Seite
	var field := t.start
	var best := -INF
	for z in range(-150, 150, 4):
		for x in range(-150, 150, 4):
			var p := Vector2(x, z)
			if not t.walkable(p) or t.in_forest(p) or t.height(x, z) < 0.3 or p.distance_to(home.at) < 40.0:
				continue
			var good := 0.0
			for k in 16:
				var q := p + Vector2.from_angle(k * TAU / 16.0) * Vector2(19, 13)
				good += float(t.in_forest(q)) - 0.04 * absf(t.height(q.x, q.y) - t.height(p.x, p.y))
				good += 1.2 * float(t.height(q.x, q.y) < Terrain.WATER)
				good += 0.5 * float(t.on_road(q))
				q = p + Vector2.from_angle(k * TAU / 16.0) * 8.0
				good -= 1.5 * float(t.in_forest(q) or not t.walkable(q) or t.height(q.x, q.y) < 0.1)
			if good > best:
				best = good
				field = p
	var men: Array[Squad] = []
	for i in 3:
		men.append(m._spawn(["guard", "spear", "archer"][i], field + [Vector2(-5, -3), Vector2(-5, 4), Vector2(-12, 0)][i], PI / 2.0))
		m._spawn(["goblin", "orc", "undead"][i], field + [Vector2(3, -3), Vector2(3.5, 4), Vector2(10, 1)][i], -PI / 2.0)
	b.squads = m.squads.filter(func(s: Squad) -> bool: return not s.dead)
	m.cam.look_to(field)
	m.cam.dist = 38.0
	m.cam.apply()
	_sim(m, 1.6)
	m._choose(men.slice(0, 1))
	var way := t.find_path(t.start, home.at + Vector2(0, 30))
	var tall := t.height(field.x, field.y)
	var ground: Mesh = t._lands[14][0].mesh
	Squad.see_from(30.0, m.get_tree()) # sonst zaehlt je nach Kamera die einfache Fassung
	var figure: int = Squad.figure("guard").surface_get_array_len(0)
	var paint: Shader = load("res://scripts/ground.gdshader")
	var plain: String = Looks._codes["ground"][1] if "ground" in Looks._codes else paint.code # Urtext, auch wenn der Lauf in einem Paket beginnt
	var turns := range(1, Looks.NAMES.size()) + [Looks.PLAIN]
	if "--nur" in a:
		turns = [int(a[a.find("--nur") + 1]), Looks.PLAIN]
	for look: int in turns:
		var t0 := Time.get_ticks_msec()
		Looks.wear(look, t)
		print("  %s: Wechsel in %d ms" % [Looks.NAMES[look], Time.get_ticks_msec() - t0])
		_sim(m, 0.1)
		m.hud.title._label()
		_check("%s: Name im Knopf" % Looks.NAMES[look], tr(Looks.NAMES[look]) in m.hud.title.outfit.value)
		_check("%s: Regeln unveraendert" % Looks.NAMES[look], t.height(field.x, field.y) == tall and t.find_path(t.start, home.at + Vector2(0, 30)) == way)
		_check("%s: Shader" % Looks.NAMES[look], (paint.code == plain) == (look == Looks.PLAIN))
		_check("%s: Stufen im Gelaende" % Looks.NAMES[look], (t._lands[14][0].mesh != ground) == (look == Looks.BLOCKS))
		Squad.see_from(30.0, m.get_tree())
		_check("%s: Figuren" % Looks.NAMES[look], (Squad.figure("guard").surface_get_array_len(0) != figure) == (look == Looks.BLOCKS), "%d statt %d Ecken" % [Squad.figure("guard").surface_get_array_len(0), figure])
		if DisplayServer.get_name() == "headless" or (look == Looks.PLAIN and "--nur" in a):
			continue
		await _look(m, home.at + Vector2(0, 9), 50.0, "aussehen_%d_dorf" % look)
		await _look(m, field, 38.0, "aussehen_%d_kampf" % look)
		if "--zeit" in a: # Bildzeit auf diesem Rechner, nur zum Vergleich der Pakete untereinander
			for spot: Array in [[field, 38.0], [field, 92.0]]:
				m.cam.look_to(spot[0])
				m.cam.dist = spot[1]
				await get_tree().process_frame
				for i in 3:
					RenderingServer.force_draw()
				var quick := INF
				for i in 16:
					var from := Time.get_ticks_usec()
					RenderingServer.force_draw()
					quick = minf(quick, (Time.get_ticks_usec() - from) / 1000.0)
				print("  %s: %.0f ms je Bild, Abstand %d, %d Dreiecke" % [Looks.NAMES[look], quick, spot[1], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
			continue
		if "--nah" in a:
			await _look(m, front, 17.0, "aussehen_%d_nah" % look)
			await _look(m, field, 17.0, "aussehen_%d_nah2" % look)
		if "--orte" in a: # Feld, Kartenrand und Burghof
			m.sight.shown.assign([Vector3(0, 0, 900)])
			_sim(m, 0.7)
			for i in mini(t.fields.size(), 2):
				await _look(m, t.fields[i].get_center(), 34.0, "aussehen_%d_feld%d" % [look, i])
			await _look(m, Vector2(Terrain.HALF - 22.0, -40), 80.0, "aussehen_%d_rand" % look)
			if t.castle:
				await _look(m, Vector2(0, 6), 95.0, "aussehen_%d_hof" % look)
			m.sight.shown.clear()
		if "--kurz" in a:
			continue
		await _look(m, field, 92.0, "aussehen_%d_fern" % look)
		m.hud.title.open()
		for i in 900:
			if m.hud.title.scene.stage >= 0 and m.hud.title._live.modulate.a >= 1.0:
				break
			await get_tree().process_frame
		await _shot("aussehen_%d_titel" % look)
		m.hud.title._show(true)
		await _wait(0.1)
		await _shot("aussehen_%d_menue" % look)
		m.hud.title._show(false)
		m.hud.title.hide()
	# Der Knopf in den Optionen wechselt auch Titelbild und Weltkarte, hin und wieder zurueck
	var title: Title = m.hud.title
	title.open()
	title._show(true)
	Looks.wear(Looks.PLAIN, t) # auch wenn der Lauf mit --mit begann
	for look: int in [Looks.WILDS, Looks.PLAIN]:
		title.outfit.pressed.emit()
		_check("%s: per Knopf gewaehlt" % Looks.NAMES[look], Looks.now == look) # gespeichert wird in Pruefungen nichts
		for i in 1500:
			await get_tree().process_frame
			if title.scene.stage >= 0 and title.scene.level == title._rich:
				break
		_check("%s: Titelbild neu gebaut" % Looks.NAMES[look], title.scene.stage >= 0 and title.scene.level == title._rich)
		m.hud.choice.open("", false)
		var map: WorldMap = m.hud.choice.world
		_check("%s: Weltkarte" % Looks.NAMES[look], map._trees.visible == (look == Looks.PLAIN) and (map._wilds.any(func(w: Node3D) -> bool: return w.visible)) == (look == Looks.WILDS))
		for file: String in ["title_land", "title_leaf", "world_ground", "world_paint", "galaxy"]:
			_check("%s: %s" % [Looks.NAMES[look], file], load("res://scripts/%s.gdshader" % file).code.begins_with("#define LOOK 4") == (look == Looks.WILDS))
		m.hud.choice.hide()
	title._show(false)
	title.hide()
	for word in Looks.NAMES:
		TranslationServer.set_locale("en")
		_check("Uebersetzt: " + word, word == "Original" or tr(word) != word)
	TranslationServer.set_locale("de")


## Rechenzeit bei grosser Armee, nach Teilen des Spiels: --messen --level 12. Zeiten in Millisekunden je Bild, dahinter das laengste
func _measure(m: Node) -> void:
	m.manual = true
	var b: Battle = m.battle
	for size: int in [6, 12, 18]:
		m.start()
		for s: Squad in b.squads.duplicate():
			if s.kind != "captain":
				s.hurt(s.hp + 1.0)
		_sim(m, 0.2)
		var o: Vector2 = m.terrain.clearing(Vector2(-20, 58))
		var mine: Array[Squad] = []
		var foes: Array[Squad] = []
		for i in size:
			mine.append(_raise_at(m, ["hunter", "spear", "guard", "hunter", "dwarf", "archer"][i % 6], m.terrain.clearing(o + Vector2((i % 6) * 9.0 - 22.0, 25.0 + (i / 6) * 8.0)), PI))
			foes.append(_raise_at(m, ["goblin", "orc", "slinger", "toad"][i % 4], m.terrain.clearing(o + Vector2((i % 6) * 9.0 - 22.0, -70.0 - (i / 6) * 8.0)), 0.0))
		_sim(m, 1.0)
		m._choose(mine)
		_clocked(m, "%2d stehen" % size, 90)
		m._send(o + Vector2(0, -5))
		_clocked(m, "%2d marschieren" % size, 90)
		for s in foes:
			if not s.dead:
				s.charge_on(o)
		_sim(m, 7.0)
		_clocked(m, "%2d kaempfen" % size, 240)
	get_tree().quit()
	await _wait(1.0)


func _clocked(m: Node, what: String, frames: int) -> void:
	var b: Battle = m.battle
	var d := 1.0 / 30.0
	var parts := {
		"denken": func() -> void:
			b._look_t = INF
			b.step(d),
		"sehen": func() -> void: b._look(),
		"mission": func() -> void: m.mission.step(d),
		"ton": func() -> void: Sound.field(d, b, m.mission),
		"wetter": func() -> void: m.weather.step(d, m.squads),
		"nebel": func() -> void: m.sight.step(d, b, m.mission),
		"figuren": func() -> void:
			for s: Squad in m.squads:
				if not s.dead and s.inside == null:
					s.step(d),
		"anzeige": func() -> void: m._process(d),
	}
	var sum := {}
	var most := {}
	var worst := 0.0
	var all := 0.0
	for i in frames:
		var whole := 0.0
		for k: String in parts:
			if k == "sehen" and i % 6:
				continue
			var t := Time.get_ticks_usec()
			parts[k].call()
			var ms := (Time.get_ticks_usec() - t) / 1000.0
			sum[k] = sum.get(k, 0.0) + ms / frames
			most[k] = maxf(most.get(k, 0.0), ms)
			whole += ms
		all += whole / frames
		worst = maxf(worst, whole)
		m.advance(0.0) # Gefallene wegraeumen
	if OS.get_environment("TEILE") != "":
		var bits := {
			"pilot": func() -> void: m.pilot.tick(m, d, true),
			"listen": func() -> void: m._listen(true),
			"see_from": func() -> void:
				m.terrain.see_from(m.cam.dist)
				Squad.see_from(m.cam.dist, m.get_tree()),
			"crowns": func() -> void:
				var spots: Array[Vector2] = []
				for s: Squad in m.squads:
					if not s.dead:
						spots.append(s.pos)
				m.terrain.thin_crowns(spots),
			"daylight": func() -> void: m.daylight.follow(m.cam.target, true, true),
			"hud.tick": func() -> void: m.hud.tick(d, m.mission.squads_of(Squad.GOOD), 100),
			"skills": func() -> void: m.hud.show_skills(m.chosen),
			"ring": func() -> void: m.ring.show_for(m.chosen, d),
			"builder": func() -> void: m.builder.tick(),
			"goals": func() -> void: m.hud.show_goals(m.mission, false),
			"orders": func() -> void: m.hud.show_orders(m.chosen, m.aiming),
			"groups": func() -> void: m.hud.show_groups(m.groups, m.chosen),
			"scouts": func() -> void: m.hud.show_scouts(m.chosen, b, m.aiming),
			"fit": func() -> void: m.hud.fit_skills(),
			"can_save": func() -> void: m._can_save(),
			"pleas": func() -> void: m.mission.pleas(),
		}
		var out := []
		for k: String in bits:
			var t := Time.get_ticks_usec()
			for i in 30:
				bits[k].call()
			out.append("%s %.2f" % [k, (Time.get_ticks_usec() - t) / 30000.0])
		print("TEILE ", what, " ", " ".join(out))
	b._look_t = 0.0
	print("MESSEN %-15s ganz %5.2f (%5.1f) | " % [what, all, worst], " ".join(parts.keys().map(func(k: String) -> String: return "%s %.2f (%.1f)" % [k, sum[k], most[k]])))


## Erwecker: Aufstieg im Dorf, heilt einzeln, belebt auf Knopfdruck wieder, haelt weniger aus
func _rebirth(m: Node) -> void:
	m.manual = true
	m.weather.visible = false
	var b: Battle = m.battle
	var ms: Mission = m.mission
	for s: Squad in b.squads:
		if s.side == Squad.EVIL or s.kind in ["hare", "healer", "spear", "archer"]:
			s.hurt(99999.0)
	_sim(m, 0.2)
	var v: Village = ms.villages[0]
	v.side = Squad.GOOD
	v.look()
	v.folk = 40.0
	v.leader = b.squads.filter(func(s: Squad) -> bool: return s.kind == "captain")[0]
	_check("Ohne Heiler kein Aufstieg", "Heiler" in ms.refusal(v, "reviver"), ms.refusal(v, "reviver"))
	var before := ms._gate(v)
	var h := _raise_at(m, "healer", m.terrain.clearing(before + Vector2(0, 6)))
	_sim(m, 0.1)
	_check("Mit Heiler geht er", ms.refusal(v, "reviver") == "" and ms.cost("reviver") == 10, ms.refusal(v, "reviver"))
	_check("Aufstieg beginnt", ms.recruit(v, "reviver") and h.dead and absf(v.folk - 30.0) < 0.5, str(v.folk))
	_sim(m, 40.0)
	var found := b.squads.filter(func(s: Squad) -> bool: return s.kind == "reviver")
	_check("Aus dem Heiler ist ein Erwecker geworden", found.size() == 1 and not b.squads.any(func(s: Squad) -> bool: return s.kind == "healer"))
	var r: Squad = found[0]
	_check("Er haelt weniger aus als ein Heiler", r.cap() < 65.0, str(r.cap()))
	var at: Vector2 = m.terrain.clearing(m.terrain.start + Vector2(30, 10))
	r.pos = at + Vector2(-5, 5)
	r.home = r.pos
	r.path.clear()
	var g := _raise_at(m, "guard", at)
	var full := g.men
	g.hurt(g.cap() * 0.86)
	var left := g.men
	g.combat_t = 0.0
	m.chosen.assign([r])
	r.selected = true
	_sim(m, 0.1)
	m._process(0.05)
	if DisplayServer.get_name() != "headless":
		await _look(m, at, 30.0, "erwecker_vorher")
	_check("Knopf ist da", m.hud.skills["reviver"].visible or DisplayServer.get_name() == "headless")
	_sim(m, 8.0)
	_check("Von selbst steht niemand auf, geheilt wird trotzdem", g.men == left and g.health() > 0.5, "%d Mann, %.2f" % [g.men, g.health()])
	g.combat_t = 3.0
	_check("Nicht mitten im Kampf", not b.use_skill(r))
	g.combat_t = 0.0
	m._use_skill("reviver")
	_check("Ein Drittel steht wieder auf", g.men == mini(full, left + ceili(full / 3.0)), "%d, dann %d von %d" % [left, g.men, full])
	_check("Danach 90 Sekunden Pause", not b.use_skill(r) and r.skill_wait > 85.0, str(r.skill_wait))
	_sim(m, 1.0)
	m._process(0.05)
	if DisplayServer.get_name() != "headless":
		await _look(m, at, 30.0, "erwecker_nachher")
	m.mission.timer = INF # kein Gegenangriff mitten in der Messung
	var second := g.men
	_sim(m, 92.0)
	_check("Dann geht es wieder", b.use_skill(r) and g.men > second, "%d" % g.men)


## Sparsam zeichnet deutlich weniger als Mittel und laesst sich sauber zurueckstellen
func _thrift(m: Node) -> void:
	m.manual = true
	m.weather.visible = false
	var b: Battle = m.battle
	var o: Vector2 = m.terrain.clearing(Vector2(-20, 58))
	for i in 12:
		_raise_at(m, ["hunter", "spear", "guard", "archer"][i % 4], m.terrain.clearing(o + Vector2((i % 6) * 9.0 - 22.0, 8.0 + (i / 6) * 8.0)), PI)
		_raise_at(m, ["goblin", "orc", "slinger", "toad"][i % 4], m.terrain.clearing(o + Vector2((i % 6) * 9.0 - 22.0, -18.0 - (i / 6) * 8.0)), 0.0)
	_sim(m, 0.5)
	var rid: RID = m.pixels.view.get_viewport_rid()
	var cost := {}
	for level: int in [1, 0]:
		Gfx.apply(level, m.terrain, m.pixels)
		for dist: float in [30.0, 46.0, 70.0]:
			m.cam.look_to(o)
			m.cam.dist = dist
			for k in 4:
				m.advance(0.03)
				m._process(0.03)
				await RenderingServer.frame_post_draw
			cost[Vector2i(level, int(dist))] = (RenderingServer.viewport_get_render_info(rid, 0, 1) + RenderingServer.viewport_get_render_info(rid, 1, 1)) / 1000
			get_viewport().get_texture().get_image().save_png(_dir.path_join("spar_%d_%d.png" % [level, dist]))
	for dist: int in [30, 46, 70]:
		_check("Sparsam spart bei %d m" % dist, cost[Vector2i(0, dist)] < cost[Vector2i(1, dist)] * 0.66, "%d statt %d Tausend Dreiecke" % [cost[Vector2i(0, dist)], cost[Vector2i(1, dist)]])
	_check("Jeder Trupp hat Schattenflecken", b.squads.all(func(s: Squad) -> bool: return s.dead or (s._blot != null) != (s.stats.has("machine") or s.kind == "wagon")))
	Gfx.apply(1, m.terrain, m.pixels)
	_check("Mittel hat wieder echte Schatten", b.squads.all(func(s: Squad) -> bool: return s.dead or (s._blot == null and s._body.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON)))
	var p := Pace.new()
	_check("Nur Sparsam darf weiter herunter", p.least == Pace.LEAST and m.pixels.pace.least == Pace.LEAST)

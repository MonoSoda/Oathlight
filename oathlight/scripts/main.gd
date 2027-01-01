extends Node3D
## Verbindet Gelaende, Kamera, Mission und Bedienung.

const MAX_SQUADS := 81

var loading := false # die Karte entsteht gerade, nichts anfassen
var terrain := Terrain.new()
var cam := CameraRig.new()
var hud := Hud.new()
var battle := Battle.new()
var mission := Mission.new()
var weather := Weather.new()
var sight := Sight.new()
var daylight := Daylight.new()
var pixels := PixelView.new()
const ORDERS := ["strike", "patrol", "ward"]
var _note_t := 0.0 # naechster Blick, ob ein neuer Gegner ins Wiki gehoert
var ring := RangeRing.new()
var _arrow := MeshInstance3D.new() # Blickrichtung beim Halten und Ziehen
var paused := false: set = _set_paused
var multi := false # Antippen fuegt Trupps zur Auswahl hinzu
var groups: Array = [[], [], []] # gemerkte Auswahlen
var aiming := "" # Spaehtier, das auf sein Ziel wartet
var camp: Village # angetipptes Dorf
var sun := DirectionalLight3D.new()
var squads: Array[Squad] = [] # alle Trupps, auch die des Belastungstests
var intro := Intro.new() # Kamerafahrt mit Erzaehlung vor der Mission
var prologue := Prologue.new()
var builder := Builder.new() # Bauauswahl der Pioniere
var chosen: Array[Squad] = []
var _by_all := false # mit "Alle" ausgewaehlt
var pilot := Autoplay.new() # Automodus
var manual := false # im Selbsttest wird von Hand weitergerechnet
var _marker := MeshInstance3D.new()
var _flag := MeshInstance3D.new() # Sammelpunkt des offenen Dorfs
var _marker_t := 0.0
var _result := ""
var _result_t := 0.0


func _ready() -> void:
	SaveGame.sweep()
	Lang.setup()
	var args := OS.get_cmdline_user_args()
	if "--level" in args and Levels.ask: # nur beim ersten Start
		Levels.current = int(args[args.find("--level") + 1])
	Gfx.prepare()
	Looks.begin(Looks.stored())
	if OS.has_feature("mobile"):
		Engine.max_fps = 60 # im Kampf regelt das PixelView
		Gfx.ask_screen()
	var veil: Veil = null
	if Veil.wanted(get_tree()):
		# Solange steht hier alles still, nur der Ladebildschirm bewegt sich
		loading = true
		process_mode = Node.PROCESS_MODE_DISABLED
		veil = Veil.over(get_tree(), Story.named(Levels.current) if Levels.tell or not SaveGame.pending.is_empty() else "")
		await veil.covered()
		get_viewport().disable_3d = true
	add_child(daylight)
	_light()
	add_child(sight)
	terrain.sliced = veil != null
	add_child(terrain)
	if veil:
		terrain.progress = func(part: float) -> void: veil.part = part
		await terrain.build()
	cam.terrain = terrain
	add_child(cam)
	cam.make_current()
	pixels.cam = cam
	pixels.on = Lang.read("pixel", true)
	pixels.fine = Lang.read("feinheit", 2)
	add_child(pixels)
	if not OS.has_feature("mobile"):
		var desk := Desk.new()
		desk.main = self
		add_child(desk)
	add_child(weather)
	weather.setup(terrain)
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
	if mission.lesson:
		mission.lesson.main = self
		hud.lesson.lesson = mission.lesson
		hud.lesson.cam = cam
		hud.lesson.terrain = terrain
		hud.all_squads.connect(mission.lesson.pressed_all)
	hud.map.show_map(ImageTexture.create_from_image(terrain.map_image), sight.tex)
	hud.map.jump.connect(func(to: Vector2) -> void: cam.look_to(to))
	_make_marker()
	ring.battle = battle
	add_child(ring)
	cam.tapped.connect(_on_tap)
	cam.aimed.connect(_on_aim)
	cam.may_aim = func() -> bool: return not chosen.is_empty() and aiming == ""
	mission.mustered.connect(func(s: Squad) -> void: pilot.trained += int(not s.leads()))
	mission.mustered.connect(func(s: Squad) -> void: hud.hint.text = tr("%s: ausgebildet und bereit.") % tr(s.stats["name"]))
	mission.entered.connect(func(s: Squad, v: Village) -> void:
		chosen.erase(s)
		if mission.level["kind"] == "waves" and mission.clock < 1.0:
			return # sonst verdraengt das den Hinweis zu Beginn
		hud.hint.text = tr("%s ist jetzt in %s. Tippe das Dorf an, um Truppen auszubilden.") % [tr(s.stats["name"]), tr(v.title)])
	hud.leave.connect(_leave)
	hud.rally.connect(func() -> void:
		if camp:
			aiming = "rally"
			hud.hint.text = tr("Tippe auf die Karte: Dort sammeln sich neue Trupps. Tippe auf das Dorf, dann warten sie wieder vor dem Tor."))
	hud.close_camp.connect(func() -> void: camp = null)
	hud.find_captain.connect(_find_captain)
	hud.recruit.connect(_recruit)
	hud.title.language.connect(func() -> void:
		Lang.toggle()
		hud.hint.text = "")
	hud.title.campaign.connect(func() -> void:
		# Wer zum ersten Mal hier ist, wird einmal gefragt
		if not Lang.read("uebung_gefragt", false) and not Lang.won(Story.PATH[0]):
			Lang._store("uebung_gefragt", true)
			hud.offer.open("falk_froh", "Falk (Bote)", "„Schön, dass du da bist! Ist es dein erstes Mal? Ich kann dir in etwa sieben Minuten zeigen, wie du den Bund führst.“", {"ja": "Ja, zeig es mir", "nein": "Nein, gleich in den Feldzug"})
		else:
			_campaign())
	hud.title.lesson.connect(func() -> void: _play(Story.LESSON))
	hud.offer.picked.connect(func(answer: String) -> void:
		if answer == "ja":
			_play(Story.LESSON)
		else:
			_campaign())
	hud.choice.tale.connect(prologue.play)
	hud.choice.kindled.connect(func(i: int) -> void:
		if "--test" not in OS.get_cmdline_user_args():
			hud.choice.wait = true
			prologue.kindle(i))
	prologue.finished.connect(func() -> void:
		hud.choice.wait = false
		if not hud.choice.visible:
			_open_menu())
	hud.title.waves.connect(func() -> void: hud.forge.open())
	hud.forge.begin.connect(func() -> void: _play(Story.WAVES))
	hud.forge.home.connect(func() -> void: hud.title.open())
	hud.light.pressed.connect(mission.shine)
	hud.fire.pressed.connect(func() -> void:
		if mission.reclaim:
			mission.reclaim.kindle())
	hud.choice.home.connect(func() -> void:
		hud.choice.hide()
		hud.title.open())
	mission.scene.connect(func(id: String) -> void:
		if not manual:
			hud.visible = false
			intro.play({}, Story.scene(id, mission)))
	mission.parley.connect(func(id: String) -> void:
		if manual:
			return
		if id == "sileth":
			hud.visible = false
			intro.play({}, Story.scene("gestellt", mission))
			await intro.finished
			if mission.phase != "parley":
				return
			hud.story.open("sileth_trauer", "Sileth vom Haus Silberlaub", "„Halt! Bitte. Die Karten, die Wege, die Furten ... das war ich, nicht sie. Ysmeth ist meine Schwester. Als unser Haus sie verstieß, habe ich geschwiegen. Ich wollte nur, dass ihr sie nie findet.“", {"weiter": "Tarin senkt das Schwert und sieht Ysmeth an."})
			Sound.voice("sileth", hud.story._text.text)
		elif id == "merrowin":
			hud.visible = false
			intro.play({}, Story.scene("buchende", mission))
			await intro.finished
			if mission.phase != "parley":
				return
			hud.story.open("merrowin_trauer", "Merrowin der Zähler (General)", "„Ein sauberer Abschluss. Erlaubt mir noch die erste Zeile vorzulesen, dort steht der Schmied, der uns jede Klinge gemacht hat: Brumdar Kettengrund. Fragt seine Tochter. Und dann, bitte, seid so gut und schreibt meinen Namen dazu.“", {"weiter": "Tarin nimmt ihm das Buch aus der Hand."})
			Sound.voice("merrowin", hud.story._text.text)
		elif id == "urshka":
			hud.visible = false
			intro.play({}, Story.scene("gespraech", mission))
			await intro.finished
			if mission.phase != "parley":
				return
			hud.story.open("urshka_trauer", "Urshka Breitnarbe (Generalin)", "„Du kämpfst sauber, Hauptmann. Dann rede ich auch sauber. Unter dem Land schläft Somnar, und Vharoth will ihn wecken. Mein Volk soll sein erstes Futter sein. Uns hat er Land versprochen. Sag du mir: Was soll ich jetzt tun?“", {"buendnis": "Bündnis: „Kämpft mit uns. Gleich hier.“", "heimkehr": "Heimkehr: „Bring dein Volk in Sicherheit. Wir halten sie auf.“"})
			Sound.voice("urshka", hud.story._text.text)
		elif id == "brumdar":
			hud.story.open("odrun_trauer", "Odrun Kettengrund", "„Ja, er hat sie geschmiedet. Wegen mir. Aber in jeder Klinge ist ein Riss, gleich unter dem Heft. Man sieht ihn nur, wenn man weiß, wo. Eines Tages brechen sie alle auf einmal. Was sagen wir den anderen?“", {"schweigen": "Schweigen: „Dann soll die Horde es auch nicht erfahren.“", "offen": "Die Wahrheit sagen: „Kettengrund muss das wissen.“"})
			Sound.voice("odrun", hud.story._text.text)
		elif id == "ysmeth":
			hud.story.open("ysmeth_froh", "Ysmeth Halblicht (Generalin)", "„Hörst du das, Hauptmann? Zweihundert Jahre Elfenstolz, und am Ende weint sie um mich. Na los. In Ketten bin ich euch nützlich. Und frei ... wer weiß das schon.“", {"gefangen": "Gefangen nehmen: „Du sagst uns, wo die Horde lagert.“", "frei": "Laufen lassen: „Geh. Und such dir ein besseres Feuer.“"})
			Sound.voice("ysmeth", hud.story._text.text)
		else:
			hud.visible = false
			intro.play({}, Story.scene("krummbach", mission))
			await intro.finished
			if mission.phase != "parley":
				return
			hud.story.open("pikk_zorn", "Pikk (Häuptling von Krummbach)", "„Krieger? Hier? Schau dich um, Mensch. Alte, Kinder und drei Ziegen. Die Horde hat unsere Leute mitgenommen und uns nur den Hunger gelassen. Dein Feuer haben wir nicht gelöscht. Es ging von selbst aus.“", {"verschont": "Verschonen: „Dann steht ihr ab heute unter unserem Schutz.“", "vertrieben": "Vertreiben: „Packt eure Sachen. Die Vorräte bleiben hier.“"})
			Sound.voice("pikk", hud.story._text.text, "brummt"))
	hud.story.picked.connect(mission.decide)
	hud.story.picked.connect(func(_answer: String) -> void: Sound.hush())
	hud.choice.chosen.connect(hud.roster.open)
	hud.roster.begin.connect(_play)
	hud.keep.connect(hud.saves.open_save)
	hud.fetch.connect(hud.saves.open_load)
	hud.quit_mission.connect(_ask_leave)
	hud.saves.save.connect(_save)
	hud.saves.load_from.connect(_load)
	hud.saves.leave.connect(_to_title)
	hud.title.fetch.connect(hud.saves.open_load)
	hud.use_skill.connect(_use_skill)
	hud.throw_mode.connect(_throw_mode)
	hud.roam.connect(_roam)
	hud.scout.connect(_aim)
	hud.multi_toggled.connect(func() -> void: _set_multi(not multi))
	hud.group.connect(_group)
	hud.pause.connect(func() -> void: paused = not paused)
	hud.next_wave.connect(mission.call_wave)
	hud.boons.picked.connect(mission.pick)
	hud.boons.finished.connect(mission.finish)
	mission.reward.connect(func(ids: Array[String]) -> void:
		if not manual:
			var done: bool = mission.wave >= mission.level["waves"]
			var head := tr("Welle %d überstanden, %d Eidfunken verdient. Wähle eine Belohnung.") % [mission.wave, mission.gained]
			if mission.wave == 0:
				head = tr("Ein gutes Vorzeichen! Wähle eine Belohnung für den Anfang.")
			if mission.wave == mission.level["waves"]:
				head = tr("Sieg nach zehn Wellen! Du kannst aufhören oder endlos weiterspielen.")
			hud.boons.open(head, ids, battle.boons, done))
	hud.reset.connect(start)
	add_child(builder)
	builder.setup(self)
	intro.cam = cam
	intro.terrain = terrain
	intro.sight = sight
	intro.daylight = daylight
	add_child(intro)
	add_child(prologue)
	intro.says.connect(func(who: String, text: String, mood: String) -> void: Sound.voice(who, text, mood))
	intro.finished.connect(func() -> void:
		hud.visible = true
		sight.reset(battle, mission))
	hud.title.shadows.connect(func(on: bool) -> void: sun.shadow_enabled = on)
	hud.choice.pixel = pixels.on
	hud.choice.fine = pixels.fine
	hud.title.finer.connect(func(level: int) -> void:
		pixels.fine = level
		hud.choice.fine = level)
	hud.title.pixels.connect(func(on: bool) -> void:
		pixels.on = on
		hud.choice.pixel = on)
	hud.all_squads.connect(func() -> void:
		if undoes():
			_choose([]) # noch einmal tippen hebt die Auswahl wieder auf
			hud.hint.text = tr("Auswahl aufgehoben.")
			return
		var whole: bool = mission.level["kind"] == "waves"
		var list := _everyone()
		_choose(list)
		_by_all = not chosen.is_empty()
		if whole:
			hud.hint.text = tr("Alle %d Trupps ausgewählt.") % list.size()
			return
		hud.hint.text = tr("%d Trupps im Bild ausgewählt.") % list.size() if not list.is_empty() else tr("Hier ist keiner deiner Trupps im Bild."))
	hud.order_mode.connect(_order_mode)
	hud.card.connect(_card)
	mission.news.connect(func(text: String) -> void: hud.hint.text = text)
	mission.ended.connect(func(win: bool, text: String) -> void:
		hud.hint.text = text
		if mission.lesson:
			Lang._store("uebung_gefragt", true)
		elif win and mission.level["kind"] != "waves":
			Lang.mark_won(Levels.current)
		_result = text
		_result_t = 3.0
		if not (intro.visible and intro.scored): # die Schlussszene bringt ihr eigenes Stueck mit
			Sound.music("sieg" if win else "niederlage"))
	hud.title.richer.connect(func(level: int) -> void:
		if level >= 2 and terrain._clutter == null:
			_behind_veil(Gfx.apply.bind(level, terrain, pixels))
		else:
			Gfx.apply(level, terrain, pixels))
	hud.title.faster.connect(func() -> void:
		Gfx.apply(int(hud.title.quality.value), terrain, pixels)
		Gfx.ask_screen())
	Gfx.apply(Gfx.stored(), terrain, pixels)
	hud.title.dressed.connect(func(what: int) -> void: Looks.wear(what, terrain))
	if Looks.now != Looks.PLAIN:
		terrain.wear()
	pixels.eased.connect(func(step: int) -> void: Gfx.ease(step, terrain, pixels))
	if veil:
		get_viewport().disable_3d = false
		process_mode = Node.PROCESS_MODE_INHERIT
		pixels.asleep = pixels.asleep # setzt disable_3d wieder passend
		pixels._set_on(pixels.on)
		loading = false
	start()
	sun.shadow_enabled = Lang.read("schatten", true)
	get_tree().quit_on_go_back = false
	if not SaveGame.pending.is_empty():
		_apply(SaveGame.pending)
		SaveGame.pending = {}
	elif "--test" not in args and Levels.ask:
		hud.title.open()
	elif Levels.tell:
		_tell()
	Levels.ask = false
	if veil:
		veil.lift()
	if "--test" in args:
		add_child(load("res://scripts/selftest.gd").new())


## Deckt alles zu, dann erst die andere Karte laden: Sonst stuende so lange das letzte Bild.
func _travel() -> void:
	if Veil.wanted(get_tree()):
		loading = true
		await Veil.over(get_tree(), Story.named(Levels.current)).covered()
	get_tree().reload_current_scene()


## Kurze Arbeit, die das Bild anhalten wuerde, hinter dem Ladebildschirm erledigen.
func _behind_veil(work: Callable, title := "") -> void:
	if not Veil.wanted(get_tree()) or Veil.up():
		work.call()
		return
	var veil := Veil.over(get_tree(), title)
	veil.part = 0.5
	await veil.covered()
	work.call()
	veil.lift()


func _light() -> void:
	sun.light_color = Color("fff0d2")
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("a9bfc4")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("b8c8dc")
	env.ambient_light_energy = 0.38
	if Levels.now().get("snow", false):
		env.ambient_light_color = Color("bfd2f0")
		sun.light_color = Color("fff6ea")
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun.light_energy = 0.82
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_fade_start = 1.0
	add_child(sun)
	daylight.setup(sun, env, Levels.now().get("snow", false))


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
	Looks.sign(_marker, Color("ffd45c"), Vector2(1.15, 0.09), 3.0)
	var kit := MeshKit.new()
	for w: Array in [[-0.35, 1.5, 0.35, 5.0]]:
		kit.tri(Vector3(w[0], 0, w[1]), Vector3(w[0], 0, w[3]), Vector3(w[2], 0, w[3]), Color.WHITE)
		kit.tri(Vector3(w[0], 0, w[1]), Vector3(w[2], 0, w[3]), Vector3(w[2], 0, w[1]), Color.WHITE)
	kit.tri(Vector3(-1.4, 0, 4.8), Vector3(0, 0, 7.6), Vector3(1.4, 0, 4.8), Color.WHITE)
	var gold := mat.duplicate() as StandardMaterial3D
	gold.cull_mode = BaseMaterial3D.CULL_DISABLED
	_arrow.mesh = kit.build(gold)
	_arrow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_arrow.visible = false
	add_child(_arrow)
	var pole := MeshKit.new()
	pole.cone(Vector3(0, 0.15, 0), 1.5, 1.2, 0.3, 10, Color("ffd45c"))
	pole.box(Vector3(0, 3.0, 0), Vector3(0.24, 6.0, 0.24), Color("6b4d31"))
	pole.box(Vector3(1.4, 5.0, 0), Vector3(2.7, 1.7, 0.12), Color("ffd45c"))
	pole.box(Vector3(1.4, 5.0, 0), Vector3(1.1, 0.7, 0.2), Color("2f69b3"))
	pole.cone(Vector3(0, 6.3, 0), 0.3, 0.0, 0.7, 5, Color("ffd45c"))
	var plain := gold.duplicate() as StandardMaterial3D
	plain.albedo_color = Color.WHITE
	plain.no_depth_test = false
	plain.vertex_color_use_as_albedo = true
	_flag.mesh = pole.build(plain)
	_flag.visible = false
	add_child(_flag)
	Looks.sign(_flag, Color("b8a088"), Vector2.ZERO, 0.0)


func _spawn(kind: String, at: Vector2, facing: float) -> Squad:
	var s := Squad.new()
	add_child(s)
	s.setup(terrain, kind, at, facing)
	if terrain.castle:
		Forge.arm(s)
	squads.append(s)
	return s


func _campaign() -> void:
	hud.title.hide()
	if Prologue.due():
		prologue.play()
	else:
		_open_menu()


func _open_menu() -> void:
	if Levels.current == Story.WAVES and mission.over:
		hud.forge.open(_result)
		return
	if hud.choice.world.is_built():
		_open_map()
	else:
		_behind_veil(_open_map, tr("Kampagne"))


func _open_map() -> void:
	hud.choice.open(_result, not mission.over and mission.clock > 0.0 and Levels.current in Story.PATH)


func _play(index: int) -> void:
	hud.choice.hide()
	hud.title.hide()
	hud.forge.hide()
	Levels.tell = true
	if index == Levels.current:
		start()
		_tell()
		return
	Levels.current = index
	_travel()


## Kamerafahrt vor der Mission. Im Wellenmodus nur beim ersten Mal, dort spielt man viele Runden.
func _tell() -> void:
	Levels.tell = false
	if mission.lesson:
		return # Falk redet waehrend des Spiels
	if mission.level["kind"] == "waves":
		if Lang.read("burg_erzaehlt", false):
			return
		Lang._store("burg_erzaehlt", true)
	hud.visible = false
	intro.play(Story.card(Levels.current), Story.opening(Levels.current, terrain, mission))


func start() -> void:
	intro.finish()
	_result = ""
	_result_t = 0.0
	hud.boons.hide()
	hud.story.hide()
	Sound.hush()
	builder.close()
	for s in squads:
		s.queue_free()
	squads.clear()
	chosen.clear()
	battle.clear()
	weather.clear()
	paused = false
	aiming = ""
	_set_multi(false)
	groups = [[], [], []]
	camp = null
	mission.start()
	hud.bars.squads = battle.squads
	hud.map.squads = battle.squads
	cam.look_to(terrain.start)
	cam.dist = 50.0
	_arrow.visible = false
	daylight.reset()
	battle._look()
	sight.reset(battle, mission)
	hud.hint.text = tr(mission.level["hint"])


## Belastungstest: Trupps, die ohne Pause umhermarschieren und nicht mitkaempfen.
func _more() -> void:
	for i in 10:
		if squads.size() >= MAX_SQUADS:
			return
		var p := Vector2(randf_range(-90, 90), randf_range(-90, 90))
		while not terrain.walkable(p):
			p = Vector2(randf_range(-90, 90), randf_range(-90, 90))
		_spawn("guard", p, randf() * TAU).roaming = true


func _set_paused(on: bool) -> void:
	if is_node_ready() and paused != on:
		Sound.play("auf" if on else "zu")
	paused = on
	hud.show_pause(on)
	hud.hint.text = ""
	if on:
		aiming = ""


## Wird die App verlassen, wartet das Spiel in der Pause.
func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST] and is_node_ready() and not loading and not mission.over:
		# Android darf die App jetzt jederzeit beenden, am PC wurde das Fenster geschlossen
		if _can_save() and not intro.visible and not prologue.visible and not hud.title.visible and not hud.choice.visible:
			SaveGame.write(SaveGame.AUTO, self)
		paused = true
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and is_node_ready() and not loading:
		_back()


## Zurueck-Taste: immer eine Ebene hoeher, geschlossen wird nur aus dem Hauptmenue.
func _back() -> void:
	if prologue.visible:
		prologue.finish()
	elif intro.visible:
		intro.finish()
	elif hud.saves.visible:
		hud.saves.hide()
	elif hud.roster.visible:
		hud.roster.hide()
	elif hud.forge.visible:
		hud.forge.hide()
		hud.title.open()
	elif hud.offer.visible:
		hud.offer.hide()
	elif hud.title.visible:
		if not hud.title.back():
			get_tree().quit()
	elif hud.choice.visible:
		hud.choice.hide()
		hud.title.open()
	elif not hud.story.visible and not hud.boons.visible:
		if paused and hud.pause_menu.back():
			pass
		elif paused or mission.over:
			_ask_leave()
		else:
			paused = true


func _can_save() -> bool:
	return not mission.over and mission.clock > 0.0 and mission.lesson == null


func _save(slot: String, leaving: bool) -> void:
	if not SaveGame.write(slot, self):
		hud.hint.text = tr("Speichern hat nicht geklappt. Ist noch Speicherplatz frei?")
		return
	hud.hint.text = tr("Gespeichert auf Platz %s.") % slot
	Sound.play("speichern")
	if leaving:
		_to_title()


func _load(slot: String) -> void:
	var data := SaveGame.read(slot)
	if data.is_empty():
		hud.hint.text = tr("Dieser Spielstand lässt sich nicht laden.")
		return
	var level: int = data["head"]["level"]
	if level != Levels.current:
		SaveGame.pending = data["body"]
		Levels.current = level
		_travel()
		return
	start()
	_apply(data["body"])


func _apply(body: Dictionary) -> void:
	hud.title.hide()
	hud.choice.hide()
	hud.forge.hide()
	SaveGame.apply(self, body)
	battle._look()
	sight.reset(battle, mission)
	Squad.tell_time(fmod(weather.clock, 3600.0))
	paused = true
	hud.hint.text = tr("Spielstand geladen. Mit „Weiter“ geht es los.")
	if manual:
		return
	# Ein offenes Gespraech oder eine offene Belohnung wieder zeigen
	if mission.phase == "parley":
		mission.parley.emit(mission.topic if mission.topic != "" else "pikk")
	elif mission.phase == "boon":
		mission.reward.emit(mission.offered)


func _ask_leave() -> void:
	if _can_save():
		hud.saves.ask_leave()
	else:
		_to_title()


func _to_title() -> void:
	hud.title.open()


func _find_captain() -> void:
	var c := mission.captain()
	if c == null:
		return
	cam.look_to(c.pos)
	if c.inside:
		_open_camp(c.inside)
	else:
		_choose([c])


## Der Anfuehrer verlaesst das offene Dorf und ist danach ausgewaehlt.
func _leave() -> void:
	if camp == null or camp.leader == null:
		return
	var s := mission.leave(camp)
	camp = null
	_choose([s])
	hud.hint.text = tr("%s: Tippe auf den Boden zum Marschieren oder auf Feinde zum Angreifen.") % tr(s.stats["name"])


func _recruit(kind: String) -> void:
	if camp == null:
		return
	if mission.recruit(camp, kind):
		hud.hint.text = tr("%s: in Ausbildung, fertig in %d Sekunden.") % [tr(Squad.KINDS[kind]["name"]), int(Mission.TRAIN[kind])]


## Wen der Knopf "Alle" gerade meint. In der Burg gilt er fuer die ganze Besatzung.
func _everyone() -> Array:
	return battle.squads.filter(_mine if mission.level["kind"] == "waves" else _in_view)


## Hebt "Alle" die Auswahl auf? Ja, wenn sie von ihm stammt und gerade niemand Neues dazukaeme.
func undoes() -> bool:
	return _by_all and not chosen.is_empty() and _everyone().all(func(s: Squad) -> bool: return s in chosen or s.inside != null)


func _choose(list: Array) -> void:
	_by_all = false
	for s in chosen:
		s.selected = false
	chosen.assign(list.filter(func(s: Squad) -> bool: return s.inside == null))
	if not chosen.is_empty():
		Sound.troop("wahl", chosen)
		if hud.hint.text == tr(mission.level["hint"]):
			hud.hint.text = "" # der lange Starthinweis verdeckt sonst die Faehigkeiten
		camp = null # entweder ein Dorf oder Trupps
	for s in chosen:
		s.selected = true
		s.wake()
		if paused:
			s._place(0.0) # Auswahlringe sofort zeigen


## Waehlt "Alle" diesen Trupp in der Burg mit aus? Wer im Dorf sitzt, bleibt dort.
## Anfuehrer, die in ein eigenes Dorf unterwegs sind, gehen ungestoert weiter.
func _mine(s: Squad) -> bool:
	if s.side != Squad.GOOD or s.kind == "wagon" or s.ally or s.dead or s.inside:
		return false
	if s.leads() and not s.path.is_empty():
		for v in mission.villages:
			if v.side == Squad.GOOD and s.path[-1].distance_to(v.at) < v.yard:
				return false
	return true


## Im Feldzug waehlt "Alle" nur, wen man gerade sieht.
func _in_view(s: Squad) -> bool:
	if not _mine(s):
		return false
	var screen := get_viewport().get_visible_rect()
	for m in s._men:
		var w := Vector3(m.x, terrain.height(m.x, m.y) + (s.post.lift if s.post else 0.0) + 0.9, m.y)
		if not cam.is_position_behind(w) and screen.has_point(cam.unproject_position(w)):
			return true
	return false


func _use_skill(kind: String) -> void:
	if kind == "engineer":
		builder.toggle()
		return
	var able := chosen.filter(func(s: Squad) -> bool: return s.kind == kind)
	# Haltungen gelten bis auf Weiteres, nochmal druecken loest sie bei allen
	var active := able.filter(func(s: Squad) -> bool: return s.skill_t > 0.0)
	if Squad.SKILLS[kind].has("stay") and not active.is_empty():
		for s: Squad in active:
			s.end_skill()
		hud.hint.text = tr("%s beendet.") % tr(Squad.SKILLS[kind]["name"])
		return
	for s: Squad in able:
		if battle.refusal(s) != "":
			hud.hint.text = battle.refusal(s)
		if battle.use_skill(s):
			hud.hint.text = tr(Squad.SKILLS[kind]["text"])


## Angreifen und Patrouille warten auf ein Ziel, Halten gilt sofort. Nochmal druecken hebt es auf.
func _order_mode(what: String) -> void:
	if chosen.is_empty():
		return
	if what == "firm":
		aiming = ""
		var on := not chosen.all(func(s: Squad) -> bool: return s.firm)
		for s in chosen:
			if on:
				s.stand()
			else:
				s.firm = false
		hud.hint.text = tr("Der Trupp bleibt hier stehen. Er wehrt sich, läuft aber niemandem nach.") if on else ""
		return
	if aiming == what:
		aiming = ""
		hud.hint.text = ""
		return
	if what == "patrol" and chosen.all(func(s: Squad) -> bool: return not s.beat.is_empty()):
		for s in chosen:
			s.stand()
			s.firm = false
		hud.hint.text = tr("Patrouille beendet.")
		return
	aiming = what
	_set_multi(false)
	if what == "ward":
		hud.hint.text = tr("Tippe an, was beschützt werden soll: ein Trupp, ein Dorfturm, eine Brücke oder ein Ort.")
		return
	hud.hint.text = tr("Tippe auf das Ziel. Der Trupp rückt dorthin vor und greift unterwegs alle Feinde an.") if what == "strike" else tr("Tippe auf das andere Ende der Strecke. Der Trupp geht zwischen hier und dort hin und her.")


## Bild in der Leiste: nur diesen Trupp auswaehlen, ein zweites Mal zeigt ihn auf der Karte.
func _card(s: Squad) -> void:
	if multi:
		_choose(chosen.filter(func(o: Squad) -> bool: return o != s))
	elif chosen.size() == 1:
		cam.look_to(s.pos)
	else:
		_choose([s])


func _set_multi(on: bool) -> void:
	multi = on
	hud.multi_button.set_pressed_no_signal(on)
	hud.multi_button.queue_redraw()
	hud.hint.text = tr("Tippe nacheinander auf die Trupps. Nochmal tippen nimmt einen wieder heraus.") if on else ""


## Kurz: gemerkte Gruppe auswaehlen oder eine leere belegen. Lang: neu belegen oder leeren.
func _group(index: int, keep: bool) -> void:
	var g: Array = groups[index]
	if not keep and not g.is_empty():
		if g == chosen:
			cam.look_to(g[0].pos)
		_set_multi(false)
		_choose(g.duplicate())
		return
	groups[index] = chosen.duplicate()
	if not chosen.is_empty():
		_set_multi(false)
		hud.hint.text = tr("Gruppe %d gemerkt. Lange drücken belegt sie neu.") % (index + 1)
	else:
		hud.hint.text = tr("Gruppe geleert.") if keep and not g.is_empty() else tr("Wähle erst Trupps aus und tippe dann auf eine Ziffer, um sie als Gruppe zu merken.")


func _aim(kind: String) -> void:
	var again := false # der Fuchs ist schon draussen und bekommt ein neues Ziel
	if kind in Critter.KINDS:
		var pets: Array[Critter] = []
		for s in chosen:
			if kind in s.pets and not s.dead:
				pets.append(battle.critter(s, kind))
		if not pets.is_empty() and not pets.any(func(c: Critter) -> bool: return c.ready_to_go()):
			again = pets.any(func(c: Critter) -> bool: return c.can_turn())
			if aiming == kind or not again:
				for c in pets: # niemand mehr da zum Losschicken: heimrufen
					if c.state == Critter.OUT or c.state == Critter.WAIT:
						c.turn_back()
				if aiming == kind:
					aiming = ""
					hud.hint.text = ""
				return
	aiming = "" if aiming == kind else kind
	if aiming == "fox" and again:
		hud.hint.text = tr("Tippe auf das neue Ziel für den Fuchs. Noch einmal auf sein Zeichen ruft ihn zurück.")
	elif aiming == "fox":
		hud.hint.text = tr("Tippe auf den Ort, den der Fuchs durchsuchen soll. Er wittert auch Versteckte und bleibt dort, bis du ihn weiterschickst oder zurückrufst.")
	elif aiming == "owl":
		hud.hint.text = tr("Tippe auf den Ort, den der Kauz überfliegen soll. Er kreist dreimal und kommt zurück. Unter Bäume und in Nebel sieht er nicht.")
	else:
		hud.hint.text = ""


## Katapulte wechseln zwischen Einzelschuss und Streuschuss.
func _throw_mode() -> void:
	var list := chosen.filter(func(s: Squad) -> bool: return s.kind == "catapult")
	var on := not list.all(func(s: Squad) -> bool: return s.scatter)
	for s: Squad in list:
		if s.scatter != on:
			s.volley_t = maxf(s.volley_t, 3.0) # umladen
		s.scatter = on
	hud.hint.text = tr("Streuschuss: Viele kleine Steine treffen ganze Truppen, gegen Gebautes sind sie schwach.") if on else tr("Einzelschuss: Ein schwerer Felsen, langsamer, aber stark gegen Türme und Kriegsgerät.")


## Hasen erkunden auf eigene Faust, bis ein Befehl kommt.
func _roam() -> void:
	var hares := chosen.filter(func(s: Squad) -> bool: return s.kind == "hare")
	var on := not hares.all(func(s: Squad) -> bool: return s.scouting)
	for s: Squad in hares:
		if on:
			s.order(s.pos)
		else:
			s.path.clear()
			s.marching = false
			s.home = s.pos
		s.scouting = on
	hud.hint.text = tr("Auf Erkundung: Hasen-Späher ziehen allein umher und machen einen Bogen um Feinde. Jeder Befehl beendet das.") if on else tr("Die Erkundung ist beendet.")


## Doppelt getippt: Die ausgewaehlten Trupps rennen zum Ziel des ersten Tippens.
func _dash() -> bool:
	var fast := chosen.filter(func(s: Squad) -> bool: return s.dash())
	if fast.is_empty():
		return false
	hud.hint.text = tr("Im Laufschritt! Der Balken unter dem Trupp zeigt, wie lange die Puste reicht.")
	Sound.troop("angriff", fast)
	return true


## Trupp in Bildschirmnaehe des Fingers, er hat Vorrang vor dem Boden.
func _finger(at: Vector2, wrong: Callable) -> Squad:
	var best: Squad = null
	var reach := 42.0
	for s in battle.squads:
		if not s.visible or wrong.call(s):
			continue
		for m in s._men:
			var d := cam.unproject_position(Vector3(m.x, terrain.height(m.x, m.y) + (s.post.lift if s.post else 0.0) + 0.9, m.y)).distance_to(at)
			if d < reach:
				reach = d
				best = s
	return best


## Verteidigen: Die ausgewaehlten Trupps bleiben stehen und eilen erst zum Angetippten, wenn dort Gefahr droht.
func _protect(at: Vector2) -> void:
	var wrong := func(s: Squad) -> bool: return s.side != Squad.GOOD or s in chosen or s.inside != null
	var who := hud.bars.pick(at)
	if who == null or wrong.call(who):
		who = _finger(at, wrong)
	var spot := Vector2.INF
	var name := ""
	if who:
		spot = who.pos
		name = tr(who.stats["name"])
	else:
		var hit := terrain.hit(cam.project_ray_origin(at), cam.project_ray_normal(at))
		if hit == Vector3.INF:
			return
		var q := Vector2(hit.x, hit.z)
		spot = q
		for v in mission.villages:
			if v.side == Squad.GOOD and (q.distance_to(v.at) < v.yard - 4.0 or q.distance_to(v.post) < 5.0):
				spot = v.post if v.towered else v.at
				name = tr(v.title)
		for o in battle.outposts:
			if q.distance_to(o.at) < 5.0:
				spot = o.at
				name = tr("Schützenturm")
		for b in terrain.bridges:
			var d := q - b.at
			if absf(d.dot(b.along)) < Bridge.LONG + 3.0 and absf(d.dot(b.along.orthogonal())) < Bridge.WIDE + 1.5:
				spot = b.at
				name = tr("Brücke")
		var g: Gate = terrain.castle.gate_at(q) if terrain.castle else (terrain.rampart.gate_at(q) if terrain.rampart else null)
		if g:
			spot = g.at
			name = tr(g.title)
	for s in chosen:
		s.protect(who, spot)
	Sound.troop("befehl", chosen)
	_mark(spot, Color("7fc4ff"))
	hud.hint.text = tr("Beschützt jetzt: %s. Der Trupp wartet hier und eilt hin, sobald Gefahr droht.") % name if name != "" else tr("Beschützt jetzt diesen Ort. Der Trupp wartet hier und eilt hin, sobald Gefahr droht.")


func _on_tap(at: Vector2) -> void:
	if builder.placing():
		var here := terrain.hit(cam.project_ray_origin(at), cam.project_ray_normal(at))
		if here != Vector3.INF:
			builder.place(Vector2(here.x, here.z))
		return
	if aiming == "" and hud.bars.beacon.has_point(at):
		cam.look_to(mission.relief.beacon().get("at", mission.terrain.start))
		return
	var now := Time.get_ticks_msec()
	var twice := now - _tap_ms < TWICE and at.distance_to(_tap_at) < 60.0
	_tap_ms = -1000 if twice else now
	_tap_at = at
	if twice and aiming == "" and _dash():
		return
	var mode := aiming if aiming in ORDERS else ""
	if mode != "":
		aiming = ""
	if aiming != "":
		var to := terrain.hit(cam.project_ray_origin(at), cam.project_ray_normal(at))
		if to == Vector3.INF:
			return
		if aiming == "rally":
			aiming = ""
			mission.set_rally(camp, Vector2(to.x, to.z))
			hud.hint.text = tr("Neue Trupps aus %s warten vor dem Tor.") % tr(camp.title) if camp.rally == Vector2.INF else tr("Neue Trupps aus %s gehen jetzt zur Fahne.") % tr(camp.title)
			_mark(mission.gather(camp), Color("ffd45c"))
			return
		var pets: Array[Critter] = []
		for s in chosen:
			if aiming in s.pets and not s.dead:
				pets.append(battle.critter(s, aiming))
		var fresh := pets.filter(func(c: Critter) -> bool: return c.ready_to_go()) # wer zu Hause wartet, geht zuerst
		for c: Critter in fresh if not fresh.is_empty() else pets:
			if c.send(Vector2(to.x, to.z)):
				_mark(Vector2(to.x, to.z), Color("ffb14a"))
				break
		aiming = ""
		hud.hint.text = ""
		return
	if mode == "ward":
		_protect(at)
		return
	var wrong := func(s: Squad) -> bool: return s.kind == "wagon" or (s.side == Squad.EVIL and chosen.is_empty()) or (s.side == Squad.GOOD and mode != "")
	var tag := hud.bars.pick(at)
	if tag and wrong.call(tag):
		tag = null
	var best := tag if tag else _finger(at, wrong)
	# Tipp in den Zaun meint das Dorf, auch wenn Trupps dicht daneben stehen
	if best and best.side == Squad.GOOD and not multi and tag == null:
		var on := terrain.hit(cam.project_ray_origin(at), cam.project_ray_normal(at))
		for v in mission.villages:
			if on != Vector3.INF and Vector2(on.x, on.z).distance_to(v.at) < v.yard - 5.0 and not (best.leads() and best.pos.distance_to(v.at) < v.yard):
				_tap_village(v)
				return
	if best and best.side == Squad.EVIL:
		for s in chosen:
			s.attack(best)
		Sound.troop("angriff", chosen)
		_mark(best.pos, Color("ff6a4a"))
		hud.hint.text = tr("Angriff!")
		return
	if best and best.vigil and mission.reclaim and mission.reclaim.plight.pinned(best):
		hud.hint.text = tr("%s sind umzingelt. Vertreibt zuerst die Goblins rundherum, dann können sie mitkommen.") % tr(best.stats["name"])
		return
	if best and best.vigil:
		hud.hint.text = tr("%s bewachen diesen Weg. Schick Tarin, einen Unterhauptmann oder den Boten zu ihnen, dann folgen sie dir.") % tr(best.stats["name"])
		return
	if best and best.ally and mission.reclaim and mission.reclaim.plight.leads(best):
		hud.hint.text = tr("%s kämpfen noch für sich. Besiege die Goblins, dann schließen sie sich dir an.") % tr(best.stats["name"])
		return
	if best and best.ally:
		hud.hint.text = tr("%s kämpfen für sich. Sie folgen Tarin und helfen, wo Feinde sind.") % tr(best.stats["name"])
		return
	if best and multi:
		var list := chosen.duplicate()
		if best in list:
			list.erase(best)
		else:
			list.append(best)
		_choose(list)
		hud.hint.text = tr("%d Trupps ausgewählt. Tippe auf den Boden oder merke sie mit 1, 2 oder 3.") % list.size()
		return
	if best:
		_choose([] if chosen.size() == 1 and chosen[0] == best else [best])
		hud.hint.text = tr("%s: Tippe auf den Boden zum Marschieren oder auf Feinde zum Angreifen.") % tr(best.stats["name"]) if best.selected else ""
		return
	var p := terrain.hit(cam.project_ray_origin(at), cam.project_ray_normal(at))
	if p == Vector3.INF:
		return
	var q := Vector2(p.x, p.z)
	if mode != "":
		for v in mission.villages:
			if mode == "strike" and v.side == Squad.EVIL and (q.distance_to(v.at) < v.yard - 4.0 or q.distance_to(v.post) < 5.0):
				_tap_village(v)
				return
		_send(q, NAN, mode)
		return
	camp = null
	builder.close()
	for v in mission.villages:
		if q.distance_to(v.at) < v.yard - 4.0 or (v.towered and v.side != Squad.GOOD and q.distance_to(v.post) < 5.0):
			_tap_village(v)
			return
	if terrain.castle:
		var site := terrain.castle.works.site_at(q)
		var hands := chosen.filter(func(s: Squad) -> bool: return s.kind == "engineer")
		if site and (chosen.is_empty() or not hands.is_empty()):
			# Ausgewaehlte Pioniere gehen gleich hin
			for s: Squad in hands.slice(0, 1):
				s.order(_free_place(q.move_toward(Vector2.ZERO, 5.5), q.move_toward(Vector2.ZERO, 5.5), []))
			builder.visit(site)
			hud.hint.text = ""
			return
	if terrain.rampart and _tap_nest(at):
		return
	if terrain.rampart and _tap_door(terrain.rampart.gate_at(q)):
		return
	if terrain.castle and _tap_gate(terrain.castle.gate_at(q)):
		return
	if _tap_bowl(q):
		return
	if _tap_sluice(q):
		return
	if _tap_wreck(terrain.wreck_at(q)):
		return
	for o in battle.outposts:
		if q.distance_to(o.at) < 5.0 and not chosen.is_empty():
			_man_tower(o)
			return
	if not chosen.is_empty():
		_send(q)


## Ein Tor antippen: Pioniere gehen reparieren, ohne Auswahl der naechste freie Trupp.
func _tap_gate(g: Gate) -> bool:
	if g == null:
		return false
	var hands := chosen.filter(func(s: Squad) -> bool: return s.kind == "engineer")
	if not chosen.is_empty() and hands.is_empty():
		return false
	var state := tr("%s: %d %%") % [tr(g.title), ceili(100.0 * g.hp / g.full)]
	var crew: Squad = hands[0] if not hands.is_empty() else (terrain.castle.crew(battle, g.at) if terrain.castle else terrain.rampart.crew(battle, g.at))
	if crew == null:
		hud.hint.text = state + " · " + tr("Bilde Pioniere aus, um Tore zu reparieren.")
	elif g.hp < g.full or not hands.is_empty():
		crew.order(_free_place(g.bench(), g.bench(), []))
		_mark(g.bench(), Color("ffd45c"))
		hud.hint.text = state + " · " + (tr("Pioniere sind unterwegs, um es zu reparieren.") if g.hp < g.full else tr("Pioniere halten sich hier bereit."))
	else:
		hud.hint.text = state + " · " + tr("Das Tor öffnet sich von selbst, wenn du Trupps nach draußen schickst.")
	return true


## Turm im Zaun antippen: Schuetzen steigen hinauf und bleiben oben. Weitere Trupps nehmen die naechsten freien Tuerme.
func _tap_nest(finger: Vector2) -> bool:
	var n := terrain.rampart.nest_under(cam, finger)
	var bows := chosen.filter(func(s: Squad) -> bool: return s.kind in Outpost.SHOOTERS and not s.ally)
	if n == null or (bows.is_empty() and not chosen.is_empty()):
		return false
	if n.fort.side != Squad.GOOD:
		if chosen.is_empty():
			hud.hint.text = tr("Zaunturm der Horde. Er lässt sich nicht einreißen. Gehört das Lager euch, gehört euch auch der Turm.")
		return chosen.is_empty()
	if bows.is_empty():
		hud.hint.text = tr("Zaunturm: Ein Trupp Schützen kann hinauf. Wähle ihn aus und tippe dann auf den Turm.")
		return true
	var free := terrain.rampart.free_from(n)
	if free.is_empty():
		hud.hint.text = tr("Alle Türme im Zaun sind schon besetzt.")
		return true
	for i in mini(bows.size(), free.size()):
		bows[i].order(free[i].foot)
		bows[i].goal = free[i]
	Sound.troop("befehl", bows)
	_mark(free[0].foot, Color("ffd45c"))
	hud.hint.text = tr("Die Schützen besetzen den Turm und bleiben oben. Ein Marschbefehl holt sie wieder herunter.")
	return true


## Tor eines Aussenpostens: Das eigene reparieren Pioniere, auf ein fremdes schlagen die Trupps ein.
func _tap_door(g: Gate) -> bool:
	if g == null:
		return false
	if g.side == Squad.GOOD:
		return _tap_gate(g)
	if chosen.is_empty():
		hud.hint.text = tr("%s: %d %%") % [tr(g.title), ceili(100.0 * g.hp / g.full)] + " · " + tr("Ein Rammbock bricht es am schnellsten auf. Pioniere können einen bauen.")
		return true
	terrain.rampart.aimed = g # nicht ueber einen Belagerungsturm, sondern wirklich an dieses Tor
	_send(g.at - g.out * 14.0)
	terrain.rampart.aimed = null
	if not g.broken:
		hud.hint.text = tr("Angriff auf das %s! Ein Rammbock ist dabei viel schneller als Schwerter.") % tr(g.title)
	return true


## Eine Feuerschale antippen: Die ausgewaehlten Trupps stellen sich daneben und zuenden sie an.
func _tap_bowl(q: Vector2) -> bool:
	for b in battle.fires:
		if q.distance_to(b.at) > 4.0:
			continue
		if chosen.is_empty():
			hud.hint.text = tr("%s: Das Feuer brennt. Hier bleibt nichts versteckt.") % tr(b.title) if b.lit else tr("%s: Schicke einen Trupp hierher, er zündet die Schale in ein paar Sekunden an. Tarin schafft es sofort.") % tr(b.title)
			return true
		_send(b.beside(terrain, chosen[0].pos))
		if not b.lit:
			hud.hint.text = tr("Unterwegs zur Feuerschale. Solange Feinde in der Nähe sind, lässt sie sich nicht anzünden.")
		return true
	return false


## Eine Schleuse antippen: Der naechste ausgewaehlte Trupp dreht das Rad, die anderen warten daneben.
func _tap_sluice(q: Vector2) -> bool:
	if terrain.lava == null:
		return false
	for i in terrain.lava.sluices.size():
		var gate := terrain.lava.sluices[i]
		if q.distance_to(gate.at) > 5.5:
			continue
		if chosen.is_empty():
			hud.hint.text = tr("%s: Schicke einen Trupp hin, er lenkt die Lava in den anderen Arm. Tarin und Odrun sind dabei am schnellsten.") % tr(gate.title)
			return true
		var spot := gate.bench(chosen[0].pos)
		if spot == Vector2.INF:
			hud.hint.text = tr("Von hier kommt der Trupp nicht an die Schleuse. Dazwischen fließt Lava.")
			return true
		_send(spot)
		for s in chosen:
			s.crank = i
		hud.hint.text = tr("Unterwegs zur Schleuse. Solange Feinde in der Nähe sind, lässt sie sich nicht umlegen.")
		return true
	return false


## Eine eingestuerzte Bruecke antippen: Pioniere gehen hin und bauen sie wieder auf.
func _tap_wreck(b: Bridge) -> bool:
	if b == null:
		return false
	var hands := chosen.filter(func(s: Squad) -> bool: return s.kind == "engineer")
	if not chosen.is_empty() and hands.is_empty():
		hud.hint.text = tr("Die Brücke ist eingestürzt. Nur Pioniere können sie wieder aufbauen.")
		return true
	if hands.is_empty():
		hands = battle.squads.filter(func(s: Squad) -> bool: return s.kind == "engineer" and s.side == Squad.GOOD and not s.dead and s.combat_t <= 0.0 and s.craft.is_empty() and s.skill_t <= 0.0)
		hands.sort_custom(func(x: Squad, y: Squad) -> bool: return x.pos.distance_to(b.at) < y.pos.distance_to(b.at))
	if hands.is_empty():
		hud.hint.text = tr("Die Brücke ist eingestürzt. Bilde Pioniere aus, um sie wieder aufzubauen.")
		return true
	var to := b.bench(hands[0].pos)
	hands[0].order(_free_place(to, to, []))
	_mark(to, Color("ffd45c"))
	hud.hint.text = tr("Pioniere sind unterwegs, um die Brücke wieder aufzubauen.")
	return true


## Schickt den ersten Schuetzentrupp auf den Turm, alle anderen daneben.
func _man_tower(o: Outpost) -> void:
	var list := chosen.filter(func(s: Squad) -> bool: return o.fits(s))
	_send(o.at)
	if list.is_empty():
		hud.hint.text = tr("Auf den Turm passt ein Trupp Bogenschützen.")
		return
	list[0].order(o.at)
	list[0].goal = o
	hud.hint.text = tr("Die Bogenschützen steigen auf den Turm. Ein Marschbefehl holt sie wieder herunter.")


## Waehlt das Dorf aus wie einen Trupp. Vorher ausgewaehlte Trupps sind es dann nicht mehr,
## ein Tipp auf die Karte schickt also niemanden los.
func _open_camp(v: Village) -> void:
	_choose([])
	_set_multi(false)
	builder.close()
	camp = v
	Sound.play("auf")
	hud.hint.text = ""


## Ein eigenes Dorf oeffnet sein Menue. Ist ein Anfuehrer ausgewaehlt und dort noch keiner, geht er hinein.
## Hordendoerfer: Mit Anfuehrer wird eingenommen, ohne ihn zerstoert.
func _tap_village(v: Village) -> void:
	var led := chosen.any(func(s: Squad) -> bool: return s.leads())
	var crew := chosen.any(func(s: Squad) -> bool: return s.kind == "engineer")
	if v.side == Squad.GOOD and (v.leader or not led):
		_open_camp(v)
		return
	var foreign := v.known == Squad.EVIL
	if chosen.is_empty():
		hud.hint.text = (tr("%s: Reiße zuerst den Turm der Horde vor dem Dorf ein, dann bauen Pioniere euren eigenen.") if foreign else tr("%s: Schicke Pioniere hin. Sie bauen vor dem Dorf euren Flaggenturm.")) % tr(v.title)
		return
	if v.side == Squad.GOOD:
		_send(v.at)
		return
	if v == mission.fort() and mission.level["kind"] == "parley":
		_send(v.at)
		return
	_send(v.post)
	for s in chosen:
		if s.kind != "wagon" and not s.stats.has("shy"):
			s.raze = v
	if foreign:
		hud.hint.text = tr("Angriff auf den Turm von %s! Rechne mit einem Ausfall aus dem Dorf.") % tr(v.title)
	elif crew:
		hud.hint.text = tr("Die Pioniere bauen dort euren Turm, sobald keine Feinde mehr in der Nähe sind.")
	else:
		hud.hint.text = tr("Ein neuer Flaggenturm braucht Pioniere. Schicke sie hin, sobald die Feinde weg sind.")


## Ziel halten und ziehen: Der Trupp marschiert dorthin und schaut in die gezogene Richtung.
## Beginnt der Finger auf dem ausgewaehlten Trupp, dreht er sich auf der Stelle.
func _on_aim(from: Vector2, to: Vector2, done: bool) -> void:
	if builder.placing():
		_on_tap(to) # der Vorbau folgt dem Finger
		return
	var a := terrain.hit(cam.project_ray_origin(from), cam.project_ray_normal(from))
	var b := cam._on_plane(to)
	if a == Vector3.INF:
		return
	var spot := Vector2(a.x, a.z)
	var way := Vector2(b.x, b.z) - Vector2(cam._on_plane(from).x, cam._on_plane(from).z)
	var turning := chosen.size() == 1 and chosen[0].pos.distance_to(spot) < 5.0
	if turning:
		spot = chosen[0].pos
	var clear := from.distance_to(to) > CameraRig.TAP_SLOP * 1.5
	_arrow.visible = not done and clear
	_arrow.position = Vector3(spot.x, terrain.height(spot.x, spot.y) + 0.5, spot.y)
	_arrow.rotation.y = atan2(way.x, way.y)
	if not done:
		hud.hint.text = tr("Ziehe in die Richtung, in die der Trupp schauen soll.")
		return
	hud.hint.text = ""
	if not clear:
		_on_tap(from)
	elif turning:
		chosen[0].turn_to(_arrow.rotation.y)
	else:
		var mode := aiming if aiming in ORDERS else ""
		if mode != "":
			aiming = ""
		if mode == "ward":
			_protect(from)
			return
		_send(spot, _arrow.rotation.y, mode)


## Reihe eines Trupps in der Armee: vorn die Schilde, dann Nahkampf, hinten Schuetzen und Helfer.
const RANKS := {"guard": 0, "spear": 0, "hunter": 2, "dwarf": 0, "rider": 0, "wolf": 1, "cat": 1, "hare": 1, "captain": 1, "officer": 1, "archer": 2, "healer": 2, "reviver": 2, "engineer": 2, "ram": 1, "belfry": 1, "catapult": 2, "herald": 2, "sileth": 2, "odrun": 1, "rauna": 1}


const ABREAST := 4 # so viele Trupps stehen hoechstens nebeneinander, dann passt die Armee ins Bild


## Wer in der Mitte der Armee geht und genau am Ziel ankommt.
func _head(list: Array[Squad]) -> Squad:
	var c := mission.captain()
	if c in list:
		return c
	for s in list:
		if s.leads():
			return s
	return null


## Plaetze einer Armee am Ziel: Trupp -> Versatz (quer, nach vorn).
func _lineup(list: Array[Squad], mid: Vector2, across: Vector2) -> Dictionary:
	var kinds: Array = [[], [], []]
	for s in list:
		kinds[RANKS.get(s.kind, 1)].append(s)
	var c := _head(list)
	var rows: Array = []
	for all: Array in kinds:
		if all.is_empty():
			continue
		all.sort_custom(func(a: Squad, b: Squad) -> bool: return (a.pos - mid).dot(across) < (b.pos - mid).dot(across))
		var part: Array = []
		for i in ceili(all.size() / float(ABREAST)):
			part.append([])
		# Der Hauptmann kommt in die vorderste Reihe seiner Art. Reiter werden zuerst verteilt, damit sie vorn die Flanken decken
		if c in all:
			part[0].append(c)
		var riders := all.filter(func(s: Squad) -> bool: return s != c and s.kind == "rider")
		var others := all.filter(func(s: Squad) -> bool: return s != c and s.kind != "rider")
		var room := ceili(all.size() / float(part.size()))
		var flanks: Array = []
		for r: Array in part:
			var two := riders.slice(0, mini(2, room - r.size()))
			riders = riders.slice(two.size())
			flanks.append(two)
		var k := 0
		for s: Squad in others + riders:
			# Reihum, so bleibt links, wer links steht
			while part[k % part.size()].size() + flanks[k % part.size()].size() >= room:
				k += 1
			part[k % part.size()].append(s)
			k += 1
		for r in part.size():
			for n: int in flanks[r].size():
				if n % 2:
					part[r].push_front(flanks[r][n])
				else:
					part[r].push_back(flanks[r][n])
		rows.append_array(part)
	var home_row := rows.size() / 2
	for i in rows.size():
		if c in rows[i]:
			home_row = i
	var spots := {}
	for i in rows.size():
		var row: Array = rows[i]
		var middle := (row.size() - 1) / 2.0
		if c in row:
			# Der Hauptmann geht genau ans Ziel, damit er das Dorf einnehmen kann
			row.erase(c)
			row.insert(row.size() / 2, c)
			middle = row.find(c)
		for n in row.size():
			spots[row[n]] = Vector2((n - middle) * 10.5, (home_row - i) * 7.0)
	return spots


## Der gewuenschte Platz oder der naechste begehbare daneben, auf dem noch niemand steht.
func _free_place(want: Vector2, target: Vector2, taken: Array[Vector2]) -> Vector2:
	for i in 80:
		var p := want + Vector2.from_angle(i * 2.4) * sqrt(i) * 1.8
		if terrain.open(p) and terrain.fits(p, target) and not taken.any(func(q: Vector2) -> bool: return q.distance_to(p) < 5.5):
			return p
	return target


## Ein Belagerungsturm vor einem fremden Zaun faehrt an den naechsten freien Platz und klappt dort seine Bruecke aus.
func _roll_up(s: Squad, target: Vector2) -> bool:
	if s.kind != "belfry" or terrain.rampart == null or terrain.rampart.side == s.side:
		return false
	var spot := terrain.rampart.berth(target)
	if spot.is_empty():
		if terrain.rampart.inside(target):
			hud.hint.text = tr("Hier passt der Belagerungsturm nicht an den Zaun. Tippe auf ein gerades Stück ohne Tor und ohne Bäume davor.")
			return true
		return false
	if s.moor(spot[0], spot[1]):
		Sound.troop("befehl", [s])
	_mark(spot[0], Color("ffd45c"))
	hud.hint.text = tr("Der Belagerungsturm fährt an den Zaun und klappt dort seine Brücke herunter.")
	return true


## Mehrere Trupps marschieren als Armee und stellen sich am Ziel in Reihen auf.
func _send(target: Vector2, facing := NAN, mode := "") -> void:
	var band: Array[Squad] = chosen.filter(func(s: Squad) -> bool: return not _roll_up(s, target))
	if band.is_empty():
		return
	if terrain.castle:
		target = terrain.castle.clear_way(target)
	if terrain.rampart:
		target = terrain.rampart.settle(target)
	var above := terrain.rampart != null and terrain.rampart.on_walk(target)
	var mid := Vector2.ZERO
	for s in band:
		mid += s.pos / band.size()
	_set_multi(false)
	var ahead := (target - mid).normalized() if is_nan(facing) else Vector2(sin(facing), cos(facing))
	if ahead == Vector2.ZERO:
		ahead = Vector2.DOWN
	var across := ahead.orthogonal()
	var field := terrain.outside(target, mid) # in ein Dorf geht nur der Anfuehrer, die anderen warten davor
	var spots := _lineup(band, mid, across)
	var slowest := INF
	for s in band:
		slowest = minf(slowest, s._speed)
	var any := false
	var taken: Array[Vector2] = []
	var head := _head(band)
	if head:
		taken.append(target)
	for s in band:
		var spot: Vector2 = target
		if band.size() > 1 and s != head:
			spot = _free_place(field if above else field + across * spots[s].x + ahead * spots[s].y, field, taken)
			taken.append(spot)
		if s.bulky():
			spot = terrain.halt(s.pos, spot)
		var from := s.pos
		if mode == "":
			any = s.order(spot) or any
		else:
			any = s.charge_on(spot) or any
			if mode == "patrol" and s.home.distance_to(from) > 6.0:
				s.beat = PackedVector2Array([from, s.home])
		if band.size() > 1:
			s.limit = slowest * 1.1
		if above and is_nan(facing):
			s.turn_to(terrain.rampart.outlook(spot))
		elif band.size() > 1:
			s.turn_to(atan2(ahead.x, ahead.y))
		elif not is_nan(facing):
			s.turn_to(facing)
	if not any:
		return
	Sound.troop("angriff" if mode == "strike" else "befehl", band)
	_mark(target, Color("ffd45c") if mode == "" else (Color("ff8a4a") if mode == "strike" else Color("8fe07a")))
	if mode != "":
		hud.hint.text = tr("Vorrücken! Unterwegs wird alles angegriffen.") if mode == "strike" else tr("Der Trupp geht Patrouille, bis ein neuer Befehl kommt.")
		return
	if terrain.in_forest(target) and band.any(func(s: Squad) -> bool: return s.mounted()):
		hud.hint.text = tr("Reiter kommen nicht in den Wald. Sie halten davor.")
	elif terrain.in_forest(target):
		hud.hint.text = tr("Im Wald ist der Trupp langsamer, aber versteckt. Rot heißt: Der Feind sieht ihn nicht.")
	elif above:
		hud.hint.text = tr("Auf den Laufgang! Von oben schießen Schützen weiter, und die Pfähle halten die Hälfte der Pfeile ab.")
	elif terrain.height(target.x, target.y) > 4.5:
		hud.hint.text = tr("Von oben siehst und schießt du weiter. Von unten kann man dich nur am Rand sehen und treffen.")
	elif band.size() == 1 and band[0].home.distance_to(target if band[0].leads() else field) > 2.0:
		hud.hint.text = tr("Dort kommt der Trupp nicht hin. Er geht so nah wie möglich heran.")
	elif band.any(func(s: Squad) -> bool: return s.wind > 3.0 and s.pos.distance_to(target) > 30.0):
		hud.hint.text = tr("Tippe doppelt auf das Ziel, dann rennt der Trupp.")
	else:
		hud.hint.text = ""


func _mark(p: Vector2, color: Color) -> void:
	_marker.position = Vector3(p.x, terrain.height(p.x, p.y) + 0.2, p.y)
	(_marker.mesh.surface_get_material(0) as StandardMaterial3D).albedo_color = color
	Looks.dye(_marker, color)
	_marker_t = 0.8


const TWICE := 380 # Millisekunden zwischen zwei Tippern
var _tap_ms := -1000
var _tap_at := Vector2.ZERO


func advance(delta: float) -> void:
	battle.eye = cam.global_position
	battle.step(delta)
	mission.step(delta)
	Sound.field(delta, battle, mission)
	weather.step(delta, squads)
	sight.step(delta, battle, mission)
	if mission.thunder:
		daylight.flash = mission.thunder.flash
	daylight.step(delta)
	_note_t -= delta
	if _note_t <= 0.0:
		_note_t = 1.0
		Wiki.note(squads)
	Squad.tell_time(fmod(weather.clock, 3600.0))
	for s in squads:
		if not s.dead and s.inside == null:
			s.step(delta)
	if squads.any(func(s: Squad) -> bool: return s.dead):
		# Wer erst nach dem Schritt der Schlacht fiel (Blitz, Kaelte), steht dort noch in der Liste. Bliebe er
		# drin, griffe das naechste Bild auf einen geloeschten Trupp zu, und das Spiel stuerzte ab.
		battle._bury()
		for s in squads:
			if s.dead:
				chosen.erase(s)
				for g: Array in groups:
					g.erase(s)
				s.queue_free()
		squads = squads.filter(func(s: Squad) -> bool: return not s.dead)


## Welche Musik und welches Wetter gerade zu hoeren sind.
func _listen(running: bool) -> void:
	var out: bool = hud.title.visible or prologue.visible
	var maps: bool = hud.choice.visible or hud.forge.visible
	Sound.loop("regen", 0.8 if terrain.rain and not out and not maps else 0.0)
	Sound.loop("wind", ((0.6 if terrain.snow else 0.12) + 0.42 * weather.gust) if not terrain.rain and not out and not maps else 0.0)
	if not running:
		Sound.heat(0.0)
		Sound.loop("feuer", prologue.film.fire if prologue.film else prologue.paint.sound("feuer"))
	if prologue.visible:
		Sound.loop("wind", prologue.film.wind if prologue.film else prologue.paint.sound("wind"))
	if prologue.visible:
		Sound.music("prolog")
	elif out:
		Sound.music("titel")
	elif maps:
		Sound.music("karte")
	elif not mission.over:
		Sound.music("burg" if mission.level["kind"] == "waves" else "mission")


var _crown_t := 0.0


func _process(delta: float) -> void:
	# Die Schatten reichen immer bis zum oberen Bildrand, in groben Stufen, damit sie beim Zoomen ruhig bleiben
	sun.directional_shadow_max_distance = ceilf((cam.dist * 1.62 + 14.0) / 40.0) * 40.0
	pixels.asleep = prologue.visible or hud.choice.visible or hud.title.visible
	var running := not intro.visible and not prologue.visible and not hud.forge.visible and not hud.choice.visible and not hud.title.visible and not hud.story.visible and not hud.boons.visible and not hud.saves.visible and not paused
	if not manual:
		pilot.tick(self, delta * Autoplay.pace(), running)
	_listen(running)
	if intro.visible:
		sight.step(delta, battle, mission)
	weather.follow(cam.target, running)
	terrain.see_from(cam.dist)
	Squad.see_from(cam.dist, get_tree())
	pixels.busy = running and "--test" not in OS.get_cmdline_user_args()
	pixels.still = paused and not pixels.asleep
	_crown_t -= delta
	if _crown_t <= 0.0:
		_crown_t = 0.08
		var spots: Array[Vector2] = []
		for s in squads:
			if not s.dead and (s.side == Squad.GOOD or (s.seen and not s.faint)):
				spots.append(s.pos)
		if intro.visible:
			terrain.clear_view(Vector2(cam.position.x, cam.position.z), Vector2(cam.target.x, cam.target.z))
		else:
			terrain.thin_crowns(spots)
	daylight.follow(cam.target, running, not intro.visible)
	if not manual and running:
		# Schneller Automodus: mehrere Schritte je Bild, keiner laenger als bei 30 Bildern
		var span := delta * Autoplay.pace()
		var cuts := maxi(1, ceili(minf(span, 0.2) / 0.034)) if Autoplay.pace() > 1 else 1
		for i in cuts:
			if not mission.over or cuts == 1:
				advance(span / cuts)
		# Nach dem Ende kurz das Schlachtfeld zeigen, dann die Auswahl
		if _result_t > 0.0:
			_result_t -= delta
			if _result_t <= 0.0:
				if mission.lesson:
					_campaign() # vor dem ersten Kapitel kommt noch der Prolog
				else:
					_open_menu()
	var men := 0
	for s in squads:
		men += s.men if s.side == Squad.GOOD and not s.ally and s.kind != "wagon" else 0
	hud.tick(delta, mission.squads_of(Squad.GOOD), men)
	hud.bars.squads = battle.squads
	hud.map.squads = battle.squads
	if camp and camp.side != Squad.GOOD:
		camp = null
	if camp == null and aiming == "rally":
		aiming = ""
	hud.show_camp(camp if aiming != "rally" else null, mission)
	_flag.visible = camp != null
	if camp:
		var spot := mission.gather(camp)
		_flag.position = Vector3(spot.x, terrain.height(spot.x, spot.y), spot.y)
	hud.show_skills(chosen)
	ring.show_for(chosen, delta)
	builder.tick()
	hud.board.visible = mission.lesson == null
	if mission.lesson and hud._box.visible and hud.visible and not mission.over and not hud.title.visible:
		var win := hud._box
		hud.lesson.tick(delta, Vector2(win.get_theme_constant("margin_left"), win.get_theme_constant("margin_top")), hud.slim)
	else:
		hud.lesson.visible = false
	hud.show_goals(mission, camp != null or builder.menu.visible)
	if aiming in ORDERS and chosen.is_empty():
		aiming = ""
	hud.show_orders(chosen, aiming)
	hud.pause_menu.show_for(paused and not prologue.visible and not mission.over and not intro.visible and not hud.title.visible and not hud.choice.visible and not hud.story.visible and not hud.boons.visible, mission)
	hud._box.visible = not hud.pause_menu.visible
	hud.bars.visible = hud._box.visible
	hud.save_button.disabled = not _can_save()
	hud.show_groups(groups, chosen)
	if aiming != "" and aiming != "rally" and aiming not in ORDERS and not chosen.any(func(s: Squad) -> bool: return aiming in s.pets):
		aiming = ""
	hud.show_scouts(chosen, battle, aiming)
	hud.fit_skills()
	hud.bars.critters = battle.critters
	hud.bars.bridges = terrain.bridges
	hud.bars.fords = terrain.fords
	hud.map.fords = terrain.fords
	hud.map.bridges = terrain.bridges
	if terrain.castle:
		hud.bars.gates = terrain.castle.gates
		hud.bars.sites = terrain.castle.works.sites
		hud.map.doors = terrain.castle.gates
	if terrain.rampart:
		hud.bars.gates = terrain.rampart.gates
		hud.map.doors = terrain.rampart.gates
		hud.bars.nests = terrain.rampart.nests
	hud.bars.worn = terrain.rampart != null
	hud.bars.fires = battle.fires
	hud.map.fires = battle.fires
	hud.bars.hunt = mission.hunt
	hud.bars.tally = mission.tally
	hud.bars.duel = mission.duel
	hud.map.duel = mission.duel
	hud.bars.moor = mission.moor
	hud.map.moor = mission.moor
	hud.bars.relief = mission.relief
	hud.map.relief = mission.relief
	hud.map.reclaim = mission.reclaim
	hud.bars.reclaim = mission.reclaim
	hud._most = mission.most()
	weather.howl = 1.0 if mission.relief and mission.relief.blowing() else 0.0
	hud.map.tally = mission.tally
	hud.map.hunt = mission.hunt
	hud.bars.outposts = battle.outposts
	hud.bars.mission_fort = mission.fort() if mission.level["kind"] == "parley" else null
	hud.map.critters = battle.critters
	for c in battle.critters:
		if c.told != "":
			hud.hint.text = tr(c.told)
			c.told = ""
	hud.horn.visible = mission.phase == "build"
	if Engine.get_process_frames() % 10 == 0: # jedes Bild waere verschwendet
		hud.all_button.caption = "Abwählen" if undoes() else "Alle"
	hud.fire.visible = mission.reclaim != null and not mission.over and mission.reclaim.ready_to_light()
	hud.light.visible = mission.phase == "fight" and Forge.level("light") > 0
	hud.light.disabled = not mission.lit
	hud.map.alarms = mission.gates if mission.phase == "build" else mission.pleas()
	_marker_t -= delta
	_marker.visible = _marker_t > 0.0
	_marker.scale = Vector3.ONE * (0.6 + maxf(_marker_t, 0.0))
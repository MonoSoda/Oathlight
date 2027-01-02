class_name Title
extends Control
## Deckblatt und Hauptmenue. Das Spiel steht, solange es offen ist.

signal campaign
signal folded # Optionen zu
signal waves
signal lesson # Uebung
signal language
signal fetch # Spielstand laden
signal shadows(on: bool)
signal pixels(on: bool)
signal finer(level: int)
signal richer(level: int)
signal faster # Bildrate geaendert
signal dressed(what: int) # anderes Aussehen

var start_button := TitleButton.new("Kampagne", 23, "red", "camp")
var wave_button := TitleButton.new("Wellenmodus", 23, "violet", "swords")
var lesson_button := TitleButton.new("Übung", 23, "amber", "horn")
var load_button := TitleButton.new("Laden", 23, "blue", "book")
var options_button := TitleButton.new("Optionen", 23, "green", "gear")
var exit_button := TitleButton.new("Beenden", 23, "grey", "door")
var back_button := TitleButton.new("Zurück", 20, "grey", "door")
var tongue := TitleButton.new()
var shade := TitleButton.new()
var look := TitleButton.new()
var outfit := TitleButton.new() # Aussehen: Original und die Pakete
var models := TitleButton.new() # neue oder klassische Figuren
var speed := TitleButton.new() # hoechste Bildrate
var unlock := TitleButton.new()
var meter := TitleButton.new() # Bildrate in der Schlacht anzeigen
var pace := TitleButton.new() # Textgeschwindigkeit
var robot := TitleButton.new() # der Computer spielt, nur fuer Testfassungen
const TABS := [["Bild", "eye"], ["Ton", "horn"], ["Spiel", "gear"], ["Wiki", "book"]]
var tabs: Array[TitleButton] = [] # Reiter der Optionen
var tab := 0
var wiki := Wiki.new()
var _pictures := GridContainer.new()
var _plays := GridContainer.new()
var _room := MarginContainer.new() # darin liegen die Seiten, immer gleich hoch
var license_button := TitleButton.new("Lizenzen", 20, "blue")
var page: LicensePage = null
var sounds := SoundMenu.new()
var grade := HSlider.new() # wie fein die Pixel sind
var quality := HSlider.new() # Grafikstufe
var options := VBoxContainer.new()
var _grade_box := PanelContainer.new()
var _grade_note := Label.new()
var _quality_box := PanelContainer.new()
var _quality_note := Label.new()
var _main := VBoxContainer.new()
var _rest := GridContainer.new() # die vier kleineren Knoepfe
var fine := 2 # Stufe des Reglers
var scene := TitleScene.new()
var _dark := ColorRect.new() # Nachtblau, bis die Szene steht
var _live := ColorRect.new() # die lebendige Szene, blendet sich aus dem Dunkeln ein
var _want := -1
var _rich := -1 # Grafikstufe, mit der die Szene gebaut ist
var _note := Label.new()
var _shadow_on := true
var _pixel_on := true
var _edge := MarginContainer.new() # Name und Knoepfe
var _sky := Control.new() # der Anfang: Name am Himmel
var _big := TitleName.new()
var _name := TitleName.new() # der kleinere ueber den Knoepfen
var _motto := Label.new()
var _touch := Label.new()
var _t := 0.0
var _guard := Control.new() # faengt den zweiten Finger ab, solange die Knoepfe erst erscheinen
var _down := false # die Kamera schwenkt hinunter
var _shown := 9.0 # Sekunden, seit das Menue erscheint

const SINK := 5.0 # so lange dauert der Schwenk
static var greeted := false # nur einmal je Spielstart


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_dark.color = ProjectSettings.get_setting("application/boot_splash/bg_color")
	_dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dark)
	add_child(scene)
	var show := ShaderMaterial.new()
	show.shader = load("res://scripts/title_glow.gdshader")
	show.set_shader_parameter("view", scene.get_texture())
	_live.material = show
	_live.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_live.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_live.modulate.a = 0.0
	add_child(_live)
	visibility_changed.connect(_wake)
	var edge := _edge
	edge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: String in ["left", "right"]:
		edge.add_theme_constant_override("margin_" + side, 44)
	for side: String in ["top", "bottom"]:
		edge.add_theme_constant_override("margin_" + side, 12)
	add_child(edge)
	_make_sky()
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 4)
	edge.add_child(col)
	col.add_child(_name)
	# aufgeklappt: Name oben, Knoepfe unten, das Bild steht frei dazwischen
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(gap)
	var fold := func() -> void:
		gap.visible = size.x < size.y * 1.8
		var low := size.y < 430.0 # zugeklappt: drei Spalten, sonst ragt das Menue unten hinaus
		options.custom_minimum_size.x = minf(size.x - 88.0, 850.0)
		_room.custom_minimum_size.y = 276.0 if low else 326.0
		# Kampagne und Wellenmodus gross untereinander, darunter vier kleine: immer ein Viereck
		for b: Control in [start_button, wave_button]:
			b.custom_minimum_size.y = 50 if low else 62
		for b: Control in _rest.get_children():
			b.custom_minimum_size.y = 44 if low else 52
		for box: Container in [_main, _rest]:
			box.add_theme_constant_override("v_separation" if box is GridContainer else "separation", 5 if low else 7)
		_note.visible = not options.visible # laege auf dem Rand der Tafel
		_name.visible = not (low and options.visible) # flach brauchen die Optionen den ganzen Platz
	resized.connect(fold)
	options.visibility_changed.connect(fold)
	fold.call_deferred()
	options.add_theme_constant_override("separation", 10)
	_main.add_theme_constant_override("separation", 7)
	_rest.columns = 2
	for side: String in ["h", "v"]:
		_rest.add_theme_constant_override(side + "_separation", 7)
	sounds.setup(self)
	for box: Container in [_main, options]:
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		col.add_child(box)
	start_button.custom_minimum_size = Vector2(335, 62)
	start_button.add_theme_font_size_override("font_size", 30)
	start_button.star = true
	_main.add_child(start_button)
	wave_button.custom_minimum_size = Vector2(335, 62)
	wave_button.add_theme_font_size_override("font_size", 30)
	_main.add_child(wave_button)
	_rest.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_main.add_child(_rest)
	for b: TitleButton in [lesson_button, load_button, options_button, exit_button]:
		b.custom_minimum_size = Vector2(164, 52)
		b.add_theme_font_size_override("font_size", 19)
		_rest.add_child(b)
	_make_slider(_quality_box, _quality_note, quality, Gfx.LIST.size(), Gfx.stored())
	quality.value_changed.connect(func(value: float) -> void:
		Lang._store("grafik", int(value))
		richer.emit(int(value))
		_label())
	_make_slider(_grade_box, _grade_note, grade, PixelView.FINE.size(), Lang.read("feinheit", 2))
	grade.value_changed.connect(func(value: float) -> void:
		Lang._store("feinheit", int(value))
		fine = int(value)
		finer.emit(int(value))
		_label())
	_make_pages()
	Hud.style(_note, 13)
	_note.text = "Version " + str(ProjectSettings.get_setting("application/config/version", ""))
	_note.size_flags_horizontal = Control.SIZE_SHRINK_END
	_note.size_flags_vertical = Control.SIZE_SHRINK_END
	edge.add_child(_note)
	start_button.pressed.connect(func() -> void: campaign.emit())
	lesson_button.pressed.connect(func() -> void: lesson.emit())
	wave_button.pressed.connect(func() -> void: waves.emit())
	load_button.pressed.connect(func() -> void: fetch.emit())
	options_button.pressed.connect(_show.bind(true))
	back_button.pressed.connect(_show.bind(false))
	license_button.pressed.connect(func() -> void:
		if page == null:
			page = LicensePage.new()
			page.closed.connect(func() -> void: page = null)
			get_tree().root.add_child(page))
	exit_button.pressed.connect(func() -> void: get_tree().quit())
	tongue.pressed.connect(func() -> void:
		language.emit()
		_label())
	shade.pressed.connect(func() -> void:
		_shadow_on = not _shadow_on
		Lang._store("schatten", _shadow_on)
		shadows.emit(_shadow_on)
		_label())
	models.pressed.connect(func() -> void:
		KGame.classic = not KGame.classic
		Lang._store("figuren_alt", KGame.classic)
		richer.emit(int(quality.value))
		scene.level = -1 # auch das Titelbild neu bauen
		_rich = -1
		_label())
	speed.pressed.connect(func() -> void:
		Lang._store("bildrate", 60 if Gfx.rate() == 120 else 120)
		faster.emit()
		_label())
	speed.visible = OS.has_feature("mobile") or "--test" in OS.get_cmdline_user_args() # am PC regelt es der Bildschirm
	outfit.pressed.connect(func() -> void:
		var next := Looks.OFFER[(Looks.OFFER.find(Looks.now) + 1) % Looks.OFFER.size()]
		Lang._store("aussehen", next)
		dressed.emit(next)
		scene.level = -1 # auch das Titelbild neu bauen
		_rich = -1
		_label())
	look.pressed.connect(func() -> void:
		_pixel_on = not _pixel_on
		Lang._store("pixel", _pixel_on)
		pixels.emit(_pixel_on)
		_label())
	unlock.pressed.connect(func() -> void:
		Lang._store("alles_offen", not Lang.read("alles_offen", false))
		_label())
	meter.pressed.connect(func() -> void:
		Hud.metered = not Hud.metered
		Lang._store("fps", Hud.metered)
		_label())
	pace.pressed.connect(func() -> void:
		Sound.set_speed(Sound.speed_step() + 1)
		Sound.voice("tarin", tr("Zündet die Warnfeuer an! Kein Tor fällt, solange wir dahinter stehen!"), "ruft")
		_label())
	robot.pressed.connect(func() -> void:
		Autoplay.on = not Autoplay.on
		Lang._store("automodus", Autoplay.on)
		_label())
	Autoplay.on = Lang.read("automodus", false)
	Hud.metered = Lang.read("fps", true)
	_shadow_on = Lang.read("schatten", true)
	_pixel_on = Lang.read("pixel", true)
	fine = Lang.read("feinheit", 2)
	visible = false


const BOARD := 16.0 # so weit steht die Tafel hinter den Optionen ueber


## Optionen: oben Zurueck und vier Reiter, darunter die gewaehlte Seite, alles auf einer durchscheinenden Tafel.
func _make_pages() -> void:
	var board := TitleButton.stone(options, "Optionen", BOARD)
	for what: Array in [["bare", 1.0], ["still", 1.0], ["glass", 0.30], ["cut", 24.0], ["hue", Vector3(0.24, 0.17, 0.42)]]:
		board.set_shader_parameter(what[0], what[1])
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 7)
	options.add_child(top)
	for i in TABS.size():
		var b := TitleButton.new(TABS[i][0], 20, "blue", TABS[i][1])
		b.pressed.connect(turn.bind(i))
		tabs.append(b)
	for b: TitleButton in [back_button] + tabs:
		b.custom_minimum_size = Vector2(0, 46)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top.add_child(b)
	_room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	options.add_child(_room)
	for grid: GridContainer in [_pictures, _plays, sounds]:
		grid.columns = 2
		grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
		grid.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		for side: String in ["h", "v"]:
			grid.add_theme_constant_override(side + "_separation", 8)
	for page: Control in [_pictures, sounds, _plays, wiki]:
		_room.add_child(page)
	for b: Control in [_quality_box, _grade_box, outfit, look, shade, models, speed, meter]:
		_pictures.add_child(b)
	for b: Control in [tongue, pace, robot, unlock, license_button]:
		_plays.add_child(b)
	for b: Control in _pictures.get_children() + _plays.get_children():
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if b is TitleButton:
			b.calm = true


func turn(to: int) -> void:
	tab = to
	for i in tabs.size():
		tabs[i].hue = "amber" if i == to else "blue"
		tabs[i].star = i == to
	var pages: Array[Control] = [_pictures, sounds, _plays, wiki]
	for i in pages.size():
		pages[i].visible = i == to
	if to == 1:
		sounds.label()
	elif to == 3:
		wiki.turn(wiki.chapter)


func _make_slider(box: PanelContainer, note: Label, bar: HSlider, steps: int, now: int) -> void:
	var room := StyleBoxEmpty.new()
	room.set_content_margin_all(6)
	room.set_content_margin(SIDE_LEFT, 18)
	room.set_content_margin(SIDE_RIGHT, 18)
	box.add_theme_stylebox_override("panel", room)
	var stone := TitleButton.stone(box, note.text)
	stone.set_shader_parameter("bare", 1.0)
	stone.set_shader_parameter("still", 1.0)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	Hud.style(note, 18)
	note.custom_minimum_size.x = 158
	row.add_child(note)
	bar.max_value = steps - 1
	bar.step = 1
	bar.tick_count = steps
	bar.focus_mode = Control.FOCUS_NONE
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.custom_minimum_size.y = 34
	var groove := StyleBoxFlat.new()
	groove.bg_color = Color("0c0716")
	groove.border_color = Color("c98a34")
	groove.set_border_width_all(1)
	groove.set_corner_radius_all(4)
	groove.corner_detail = 1 # abgeschraegt wie die Knoepfe
	groove.content_margin_top = 6
	groove.content_margin_bottom = 6
	var full := groove.duplicate()
	full.bg_color = Color("38b89a")
	bar.add_theme_stylebox_override("slider", groove)
	for part: String in ["grabber_area", "grabber_area_highlight"]:
		bar.add_theme_stylebox_override(part, full)
	var knob := _knob()
	for part: String in ["grabber", "grabber_highlight", "grabber_disabled"]:
		bar.add_theme_icon_override(part, knob)
	bar.set_value_no_signal(now)
	row.add_child(bar)


## Geschliffener Stein in Goldfassung
func _knob() -> ImageTexture:
	var n := 34
	var img := Image.create_empty(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var p := Vector2(x + 0.5, y + 0.5) - Vector2(n, n) / 2.0
			var r := absf(p.x) + absf(p.y)
			var c := Color("171022")
			if r < 11.5:
				c = Color("f0a030") * (1.25 if p.y < -absf(p.x) else (0.6 if p.y > absf(p.x) else (1.0 if p.x < 0.0 else 0.8)))
			elif r < 15.0:
				c = Color("fff0b0").lerp(Color("a86420"), clampf(0.5 + (p.x + p.y) / 22.0, 0.0, 1.0))
			c.a = clampf(n / 2.0 - r, 0.0, 1.0)
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


func open() -> void:
	visible = true
	_show(false)
	if not greeted and "--test" not in OS.get_cmdline_user_args():
		greet()


func _make_sky() -> void:
	_sky.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sky.visible = false
	_sky.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed:
			_go())
	add_child(_sky)
	_guard.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_guard.visible = false
	add_child(_guard)
	Hud.style(_motto, 21)
	Hud.style(_touch, 19)
	_touch.add_theme_color_override("font_color", Medal.SHINE)
	for l: Label in [_motto, _touch]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_sky.add_child(l)
	_sky.add_child(_big)


## Der Anfang: nur Himmel, der Name erscheint, ein Tipp fuehrt hinunter zum Menue.
func greet() -> void:
	greeted = true
	_t = 0.0
	_down = false
	_sky.visible = true
	_edge.visible = false
	_motto.text = tr("Als die Eidfeuer erloschen, blieb nur ein Schwur.")
	_touch.text = tr("Zum Starten tippen") if OS.has_feature("mobile") else tr("Zum Starten klicken")
	scene.lift = 1.0
	scene._ride = 0.0
	_arrange()


## Ein Tipp startet den Schwenk, ein zweiter kuerzt ihn ab.
func _go() -> void:
	if _down:
		_land()
	elif _t < 1.6:
		_t = 1.6 # der Name steht sofort da
	elif scene.stage >= 0:
		_down = true
		_t = 0.0


func _land() -> void:
	_sky.visible = false
	_edge.visible = true
	scene.lift = 0.0
	_shown = 0.0
	_guard.visible = true
	_appear(0.0)


func _unhandled_key_input(e: InputEvent) -> void:
	if is_visible_in_tree() and _sky.visible and e.is_pressed() and not e.is_echo() and e is InputEventKey and e.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
		_go()
		get_viewport().set_input_as_handled()


func _arrange() -> void:
	var art := _big.custom_minimum_size
	var grow := maxf(1.0, floorf(minf(size.x * 0.66 / art.x, size.y * 0.46 / art.y) * 2.0) / 2.0)
	var gone := (1.0 - scene.lift) * TitleScene.RISE * size.y # der Name haengt am Himmel und bleibt oben zurueck
	var fade := smoothstep(0.35, 0.85, scene.lift)
	_big.size = art
	_big.scale = Vector2.ONE * grow
	_big.position = Vector2((size.x - art.x * grow) / 2.0, size.y * 0.40 - art.y * grow / 2.0 - gone).round()
	_big.modulate.a = fade if _down else smoothstep(0.5, 1.6, _t)
	var under := size.y * 0.40 + art.y * grow / 2.0
	_motto.size = Vector2(size.x - 80.0, 0.0)
	_motto.position = Vector2(40.0, under + 12.0 - gone)
	_motto.modulate.a = fade if _down else smoothstep(1.7, 2.6, _t)
	_touch.size = _motto.size
	_touch.position = Vector2(40.0, size.y * 0.84)
	_touch.modulate.a = clampf(1.0 - _t * 3.0, 0.0, 1.0) if _down else smoothstep(2.8, 3.4, _t) * (0.84 + 0.16 * cos(maxf(_t - 3.4, 0.0) * 3.2))


## Name und Knoepfe kommen kurz nacheinander.
func _appear(delta: float) -> void:
	_shown += delta
	if _shown > 0.45:
		_guard.visible = false
	var list: Array = [_name, start_button, wave_button]
	list.append_array(_rest.get_children())
	for i in list.size():
		list[i].modulate.a = clampf((_shown - i * 0.10) / 0.35, 0.0, 1.0)


## Das Bild zeigt den Stand des Feldzugs, breit oder hoch je nach Bildschirm.
## Die Szene rechnet nur, solange man sie sieht.
func _wake() -> void:
	var on := is_visible_in_tree() and (scene.stage >= 0 or _live.modulate.a == 0.0)
	scene.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	if _sky.visible:
		_t += minf(delta, 0.05)
		if _down:
			scene.lift = 1.0 - smoothstep(0.0, 1.0, _t / SINK)
			if _t >= SINK:
				_land()
		_arrange()
	elif _shown < 3.0:
		_appear(delta)
	var g := Story.stage()
	if _want != g or _rich != int(quality.value):
		_want = g
		_rich = int(quality.value)
		if g != scene.stage:
			_live.modulate.a = 0.0
		scene.unseen = _live.modulate.a == 0.0
		scene.show_stage(g, _rich)
	# Beim Umbau auf eine andere Grafikstufe bleibt das letzte Bild stehen, bis das neue fertig ist
	_wake()
	if scene.stage != g and _live.modulate.a > 0.0:
		return
	var win := get_window().size
	# Das Titelbild zeigt immer Stil und Feinheit wie im Spiel
	var dotted := _pixel_on
	var grain := 1.0 if _rich > 0 else 1.4
	if dotted:
		grain = maxf(1.0, mini(win.x, win.y) / (300.0 * (PixelView.FINE[fine] if Looks.now != Looks.WILDS else 1.9 * PixelView.WILD_FINE[fine])))
	if scene.crisp == dotted:
		scene.crisp = not dotted
	scene.shade(_shadow_on)
	# Sehr feine Bildschirme brauchen nicht jeden Punkt
	grain = maxf(grain, sqrt(win.x * win.y / TitleScene.DOTS[maxi(_rich, 0)]))
	var want := Vector2i((Vector2(win) / grain).ceil())
	if scene.size != want:
		scene.size = want
	(_live.material as ShaderMaterial).set_shader_parameter("dots", float(dotted))
	scene.step(delta)
	scene.unseen = _live.modulate.a == 0.0
	scene.dress_show(_live.material)
	if scene.stage == g and scene.warm == 0:
		_live.modulate.a = move_toward(_live.modulate.a, 1.0, minf(delta, 0.05) * 2.5)


## Zurueck-Taste. Liefert false, wenn es nichts mehr zu schliessen gibt.
func back() -> bool:
	if page:
		page.close()
		return true
	if not options.visible:
		return false
	_show(false)
	return true


func _show(more: bool) -> void:
	options.visible = more
	if more:
		turn(0)
	_main.visible = not more
	load_button.disabled = not SaveGame.any()
	_label()
	if not more:
		folded.emit()


func _label() -> void:
	_fill(tongue, "Sprache: %s", ("English" if Lang.english() else "Deutsch"))
	_fill(shade, "Schatten: %s", (tr("an") if _shadow_on else tr("aus")))
	_fill(models, "Figuren: %s", (tr("klassisch") if KGame.classic else tr("neu")))
	_fill(speed, "Bildrate: %s", (tr("bis 120") if Gfx.rate() == 120 else "60"))
	_quality_note.text = tr("Grafik: %s") % tr(Gfx.NAMES[int(quality.value)])
	_fill(outfit, "Aussehen: %s", tr(Looks.NAMES[Looks.now]))
	_fill(look, "Stil: %s", (tr("Pixel") if _pixel_on else tr("glatt")))
	_grade_note.text = tr("Pixel fein: %d") % (int(grade.value) + 1)
	_grade_box.modulate.a = 1.0 if _pixel_on else 0.45
	grade.editable = _pixel_on
	_fill(meter, "FPS-Anzeige: %s", (tr("an") if Hud.metered else tr("aus")))
	_fill(pace, "Text: %s", tr(Sound.SPEED_NAMES[Sound.speed_step()]))
	_fill(robot, "Automodus: %s", (tr("an") if Autoplay.on else tr("aus")))
	_fill(unlock, "Alle Kapitel offen: %s", (tr("an") if Lang.read("alles_offen", false) else tr("aus")))


## Links der Name, rechts golden der jetzige Stand.
func _fill(b: TitleButton, text: String, now: String) -> void:
	b.text = tr(text).get_slice(":", 0)
	b.value = now

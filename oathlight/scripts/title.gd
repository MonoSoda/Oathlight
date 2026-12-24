class_name Title
extends Control
## Deckblatt und Hauptmenue. Das Spiel steht, solange es offen ist.

signal campaign
signal waves
signal language
signal fetch # Spielstand laden
signal shadows(on: bool)
signal pixels(on: bool)
signal finer(level: int)
signal richer(level: int)

var start_button := Plank.new("Kampagne", 23, "red", "camp")
var wave_button := Plank.new("Wellenmodus", 23, "violet", "swords")
var load_button := Plank.new("Laden", 23, "blue", "save")
var options_button := Plank.new("Optionen", 23, "green", "gear")
var exit_button := Plank.new("Beenden", 23, "grey", "door")
var back_button := Plank.new("Zurück", 20, "grey")
var tongue := Plank.new()
var shade := Plank.new()
var look := Plank.new()
var unlock := Plank.new()
var sound_button := Plank.new("Sound", 20, "violet")
var sounds := SoundMenu.new()
var grade := HSlider.new() # wie fein die Pixel sind
var quality := HSlider.new() # Grafikstufe
var peek := false: set = _set_peek # zeigt beim Verstellen das Spiel im Hintergrund
var options := GridContainer.new()
var _grade_box := PanelContainer.new()
var _grade_note := Label.new()
var _quality_box := PanelContainer.new()
var _quality_note := Label.new()
var _main := VBoxContainer.new()
var fine := 2 # Stufe des Reglers
var scene := TitleScene.new()
var _dark := ColorRect.new() # Nachtblau, bis die Szene steht
var _live := ColorRect.new() # die lebendige Szene, blendet sich aus dem Dunkeln ein
var _want := -1
var _note := Label.new()
var _shadow_on := true
var _pixel_on := true


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_dark.color = ProjectSettings.get_setting("application/boot_splash/bg_color")
	_dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dark)
	add_child(scene)
	var show := ShaderMaterial.new()
	show.shader = load("res://scripts/title_show.gdshader")
	show.set_shader_parameter("view", scene.get_texture())
	_live.material = show
	_live.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_live.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_live.modulate.a = 0.0
	add_child(_live)
	visibility_changed.connect(_wake)
	var edge := MarginContainer.new()
	edge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: String in ["left", "right"]:
		edge.add_theme_constant_override("margin_" + side, 44)
	for side: String in ["top", "bottom"]:
		edge.add_theme_constant_override("margin_" + side, 12)
	add_child(edge)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 4)
	edge.add_child(col)
	var name := TextureRect.new()
	name.texture = load("res://art/logo.png")
	name.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	name.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	name.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	name.custom_minimum_size = Vector2(326, 84)
	name.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(name)
	options.columns = 2
	for side: String in ["h", "v"]:
		options.add_theme_constant_override(side + "_separation", 7)
	_main.add_theme_constant_override("separation", 5)
	sounds.setup(self)
	for box: Container in [_main, options, sounds]:
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		col.add_child(box)
	for b: Plank in [start_button, load_button, wave_button, options_button, exit_button]:
		b.custom_minimum_size = Vector2(310, 46)
		_main.add_child(b)
	_make_slider(_quality_box, _quality_note, quality, Gfx.LIST.size(), Gfx.stored())
	quality.value_changed.connect(func(value: float) -> void:
		Lang._store("grafik", int(value))
		peek = true
		richer.emit(int(value))
		_label())
	_make_slider(_grade_box, _grade_note, grade, PixelView.FINE.size(), Lang.read("feinheit", 2))
	grade.value_changed.connect(func(value: float) -> void:
		Lang._store("feinheit", int(value))
		fine = int(value)
		peek = true
		finer.emit(int(value))
		_label())
	for b: Control in [_quality_box, _grade_box, look, shade, tongue, unlock, sound_button, back_button]:
		b.custom_minimum_size.x = 340
		options.add_child(b)
	Hud.style(_note, 13)
	_note.text = "Version " + str(ProjectSettings.get_setting("application/config/version", ""))
	_note.size_flags_horizontal = Control.SIZE_SHRINK_END
	_note.size_flags_vertical = Control.SIZE_SHRINK_END
	edge.add_child(_note)
	start_button.pressed.connect(func() -> void: campaign.emit())
	wave_button.pressed.connect(func() -> void: waves.emit())
	load_button.pressed.connect(func() -> void: fetch.emit())
	options_button.pressed.connect(_show.bind(true))
	back_button.pressed.connect(_show.bind(false))
	sounds.closed.connect(_show.bind(true))
	sound_button.pressed.connect(func() -> void:
		options.visible = false
		sounds.label()
		sounds.visible = true)
	exit_button.pressed.connect(func() -> void: get_tree().quit())
	tongue.pressed.connect(func() -> void:
		language.emit()
		_label())
	shade.pressed.connect(func() -> void:
		_shadow_on = not _shadow_on
		Lang._store("schatten", _shadow_on)
		shadows.emit(_shadow_on)
		_label())
	look.pressed.connect(func() -> void:
		_pixel_on = not _pixel_on
		Lang._store("pixel", _pixel_on)
		pixels.emit(_pixel_on)
		_label())
	unlock.pressed.connect(func() -> void:
		Lang._store("alles_offen", not Lang.read("alles_offen", false))
		_label())
	_shadow_on = Lang.read("schatten", true)
	_pixel_on = Lang.read("pixel", true)
	fine = Lang.read("feinheit", 2)
	visible = false


func _make_slider(box: PanelContainer, note: Label, bar: HSlider, steps: int, now: int) -> void:
	var slab := Slab.panel()
	slab.set_content_margin(SIDE_TOP, 5)
	slab.set_content_margin(SIDE_BOTTOM, 8)
	box.add_theme_stylebox_override("panel", slab)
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
	groove.bg_color = Color("171022")
	groove.set_corner_radius_all(6)
	groove.content_margin_top = 6
	groove.content_margin_bottom = 6
	var full := groove.duplicate()
	full.bg_color = Color("4fb07c")
	bar.add_theme_stylebox_override("slider", groove)
	for part: String in ["grabber_area", "grabber_area_highlight"]:
		bar.add_theme_stylebox_override(part, full)
	var knob := _knob()
	for part: String in ["grabber", "grabber_highlight", "grabber_disabled"]:
		bar.add_theme_icon_override(part, knob)
	bar.set_value_no_signal(now)
	row.add_child(bar)


func _knob() -> ImageTexture:
	var n := 30
	var img := Image.create_empty(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var r := Vector2(x + 0.5, y + 0.5).distance_to(Vector2(n, n) / 2.0)
			var c := Color("171022") if r > 12.0 else (Color("ffe09a") if r > 9.5 else Color("eaa844"))
			c.a = clampf(n / 2.0 - r, 0.0, 1.0)
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


## Blendet Titelbild und Bedienung aus, damit man die Wirkung am Spiel sieht.
func _set_peek(on: bool) -> void:
	if peek == on:
		return
	peek = on
	_dark.visible = not on
	_live.visible = not on
	_wake()
	for c in get_parent().get_children():
		if c is CanvasItem and c != self:
			c.modulate.a = 0.0 if on else 1.0


func open() -> void:
	visible = true
	_show(false)


## Das Bild zeigt den Stand des Feldzugs, breit oder hoch je nach Bildschirm.
## Die Szene rechnet nur, solange man sie sieht.
func _wake() -> void:
	var on := is_visible_in_tree() and not peek
	scene.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED


func _process(delta: float) -> void:
	if not is_visible_in_tree() or peek:
		return
	var g := Story.stage()
	if _want != g:
		_want = g
		_live.modulate.a = 0.0
		scene.show_stage(g)
	var win := get_window().size
	var grain := maxf(1.0, mini(win.x, win.y) / (264.0 * PixelView.FINE[fine] * (1.0 if win.x > win.y * 1.8 else 1.55))) if _pixel_on else 1.0
	var want := Vector2i((Vector2(win) / grain).ceil())
	if scene.size != want:
		scene.size = want
	(_live.material as ShaderMaterial).set_shader_parameter("dots", 1.0 if _pixel_on else 0.0)
	scene.step(delta)
	if scene.stage == g:
		_live.modulate.a = move_toward(_live.modulate.a, 1.0, minf(delta, 0.05) * 2.5)


## Zurueck-Taste. Liefert false, wenn es nichts mehr zu schliessen gibt.
func back() -> bool:
	if sounds.visible:
		_show(true)
		return true
	if not options.visible:
		return false
	_show(false)
	return true


func _show(more: bool) -> void:
	peek = false
	options.visible = more
	sounds.visible = false
	_main.visible = not more
	load_button.disabled = not SaveGame.any()
	_label()


func _label() -> void:
	tongue.text = tr("Sprache: %s") % ("English" if Lang.english() else "Deutsch")
	shade.text = tr("Schatten: %s") % (tr("an") if _shadow_on else tr("aus"))
	_quality_note.text = tr("Grafik: %s") % tr(Gfx.NAMES[int(quality.value)])
	look.text = tr("Stil: %s") % (tr("Pixel") if _pixel_on else tr("glatt"))
	_grade_note.text = tr("Pixel fein: %d") % (int(grade.value) + 1)
	_grade_box.modulate.a = 1.0 if _pixel_on else 0.45
	grade.editable = _pixel_on
	unlock.text = tr("Alle Missionen offen: %s") % (tr("an") if Lang.read("alles_offen", false) else tr("aus"))

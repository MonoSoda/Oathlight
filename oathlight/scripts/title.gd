class_name Title
extends Control
## Deckblatt und Hauptmenue. Das Spiel steht, solange es offen ist.

signal campaign
signal waves
signal language
signal shadows(on: bool)
signal pixels(on: bool)

var start_button := Plank.new("Kampagne", 25, "red", "camp")
var wave_button := Plank.new("Wellenmodus", 25, "violet", "swords")
var options_button := Plank.new("Optionen", 25, "green", "gear")
var exit_button := Plank.new("Beenden", 25, "grey", "door")
var back_button := Plank.new("Zurück", 20, "grey")
var tongue := Plank.new()
var shade := Plank.new()
var look := Plank.new()
var unlock := Plank.new()
var options := GridContainer.new()
var _main := VBoxContainer.new()
var _art := TextureRect.new()
var _note := Label.new()
var _shadow_on := true
var _pixel_on := true


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var art := _art
	art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(art)
	resized.connect(_paint)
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
	name.custom_minimum_size = Vector2(349, 90)
	name.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(name)
	options.columns = 2
	for side: String in ["h", "v"]:
		options.add_theme_constant_override(side + "_separation", 7)
	_main.add_theme_constant_override("separation", 7)
	for box: Container in [_main, options]:
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		col.add_child(box)
	for b: Plank in [start_button, wave_button, options_button, exit_button]:
		b.custom_minimum_size = Vector2(310, 52)
		_main.add_child(b)
	for b: Plank in [tongue, look, shade, unlock, back_button]:
		b.custom_minimum_size.x = 340
		options.add_child(b)
	Hud.style(_note, 13)
	_note.text = "Version " + str(ProjectSettings.get_setting("application/config/version", ""))
	_note.size_flags_horizontal = Control.SIZE_SHRINK_END
	_note.size_flags_vertical = Control.SIZE_SHRINK_END
	edge.add_child(_note)
	start_button.pressed.connect(func() -> void: campaign.emit())
	wave_button.pressed.connect(func() -> void: waves.emit())
	options_button.pressed.connect(_show.bind(true))
	back_button.pressed.connect(_show.bind(false))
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
	visible = false


func open() -> void:
	visible = true
	_paint()
	_show(false)


## Das Bild zeigt den Stand des Feldzugs, breit oder hoch je nach Bildschirm.
func _paint() -> void:
	if visible:
		_art.texture = load("res://art/title_%s%d.png" % ["w" if size.x > size.y * 1.8 else "h", Story.stage()])


## Zurueck-Taste. Liefert false, wenn es nichts mehr zu schliessen gibt.
func back() -> bool:
	if not options.visible:
		return false
	_show(false)
	return true


func _show(more: bool) -> void:
	options.visible = more
	_main.visible = not more
	_label()


func _label() -> void:
	tongue.text = tr("Sprache: %s") % ("English" if Lang.english() else "Deutsch")
	shade.text = tr("Schatten: %s") % (tr("an") if _shadow_on else tr("aus"))
	look.text = tr("Grafik: %s") % (tr("Pixel") if _pixel_on else tr("glatt"))
	unlock.text = tr("Alle Missionen offen: %s") % (tr("an") if Lang.read("alles_offen", false) else tr("aus"))

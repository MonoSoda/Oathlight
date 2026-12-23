class_name Title
extends Control
## Deckblatt und Hauptmenue. Das Spiel steht, solange es offen ist.

signal campaign
signal waves
signal language
signal shadows(on: bool)
signal pixels(on: bool)

var start_button := Plank.new("Kampagne", 22)
var wave_button := Plank.new("Wellenmodus", 22)
var options_button := Plank.new("Optionen", 22)
var exit_button := Plank.new("Beenden", 22)
var back_button := Plank.new("Zurück")
var tongue := Plank.new()
var shade := Plank.new()
var look := Plank.new()
var unlock := Plank.new()
var options := GridContainer.new()
var _main := VBoxContainer.new()
var _note := Label.new()
var _shadow_on := true
var _pixel_on := true


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var art := TextureRect.new()
	art.texture = load("res://art/title.jpg")
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(art)
	var edge := MarginContainer.new()
	edge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: String in ["left", "right"]:
		edge.add_theme_constant_override("margin_" + side, 44)
	for side: String in ["top", "bottom"]:
		edge.add_theme_constant_override("margin_" + side, 16)
	add_child(edge)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 10)
	edge.add_child(col)
	var name := Label.new()
	name.text = "Oathlight"
	var face := FontVariation.new()
	face.base_font = load("res://fonts/Grenze.ttf")
	face.variation_opentype = {"wght": 650}
	name.add_theme_font_override("font", face)
	name.add_theme_font_size_override("font_size", 74)
	name.add_theme_color_override("font_color", Color("ffe3a0"))
	name.add_theme_color_override("font_outline_color", Color("1b1430"))
	name.add_theme_constant_override("outline_size", 12)
	name.add_theme_constant_override("line_spacing", 0)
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
		b.custom_minimum_size.x = 260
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
	_show(false)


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

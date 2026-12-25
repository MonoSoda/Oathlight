class_name StoryCard
extends Control
## Gespraech mit Bild und einer oder zwei Antworten. Das Spiel steht, solange es offen ist.

signal picked(answer: String)

var answers: Array[Plank] = []
var _face := TextureRect.new()
var _name := Label.new()
var _text := Label.new()
var _col := VBoxContainer.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.05, 0.1, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	var mid := CenterContainer.new()
	mid.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(mid)
	var board := PanelContainer.new()
	board.add_theme_stylebox_override("panel", Slab.panel(0.94))
	mid.add_child(board)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	board.add_child(row)
	_face.custom_minimum_size = Vector2(190, 190)
	_face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_face.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(_face)
	_col.custom_minimum_size.x = 480
	_col.add_theme_constant_override("separation", 8)
	row.add_child(_col)
	Hud.style(_name, 20)
	_name.add_theme_color_override("font_color", Medal.SHINE)
	_col.add_child(_name)
	Hud.style(_text, 16)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	_col.add_child(_text)
	visible = false


## Der Text laeuft mit der Stimme ein, ein Tipp zeigt ihn ganz.
func _process(_delta: float) -> void:
	if visible:
		_text.visible_ratio = Sound.shown()


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		Sound.hush()


## options: Antwortkennung -> Beschriftung
func open(face: String, speaker: String, text: String, options: Dictionary) -> void:
	_face.texture = load(face)
	_name.text = tr(speaker)
	_text.text = tr(text)
	for b in answers:
		b.queue_free()
	answers.clear()
	for id: String in options:
		var b := TitleButton.new(tr(options[id]), 16)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size = Vector2(470, 50)
		b.set_meta("id", id)
		b.pressed.connect(func() -> void:
			hide()
			picked.emit(id))
		_col.add_child(b)
		answers.append(b)
	visible = true

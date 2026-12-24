class_name BuildMenu
extends PanelContainer
## Bauauswahl: Bild antippen, Beschreibung lesen, bauen. Fuer Pioniertrupps und Bauplaetze.

signal build(kind: String)
signal clear
signal close

var pick := ""
var medals := {}
var go := TitleButton.new("Bauen", 15, "green", "hammer")
var raze := TitleButton.new("Abreißen", 15, "amber")
var shut := TitleButton.new("Schließen", 15, "grey", "cross")
var _title := Label.new()
var _text := Label.new()
var _row := HFlowContainer.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	custom_minimum_size.x = 420
	size_flags_vertical = Control.SIZE_SHRINK_END
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var box := Slab.panel(0.9)
	for side in [SIDE_LEFT, SIDE_RIGHT]:
		box.set_content_margin(side, 9)
	add_theme_stylebox_override("panel", box)
	var col := VBoxContainer.new()
	add_child(col)
	Hud.style(_title, 16)
	Hud.style(_text, 14)
	for l: Label in [_title, _text]:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size.y = 54
	_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	col.add_child(_title)
	_row.add_theme_constant_override("h_separation", 0)
	_row.add_theme_constant_override("v_separation", 0)
	col.add_child(_row)
	col.add_child(_text)
	var moves := HBoxContainer.new()
	col.add_child(moves)
	for b: Plank in [go, raze, shut]:
		b.custom_minimum_size = Vector2(0, 34)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		moves.add_child(b)
	go.pressed.connect(func() -> void: build.emit(pick))
	raze.pressed.connect(func() -> void: clear.emit())
	shut.pressed.connect(func() -> void: close.emit())


## items: Tabelle mit name, icon und text je Eintrag. why nennt den Grund, warum etwas nicht geht.
func offer(title: String, items: Dictionary, cost: Callable, why: Callable) -> void:
	visible = true
	_title.text = title
	_row.visible = true
	go.visible = true
	raze.visible = false
	if medals.keys() != items.keys():
		medals.clear()
		for old in _row.get_children():
			_row.remove_child(old)
			old.queue_free()
		for kind: String in items:
			var b := Medal.new("fort", items[kind].get("short", items[kind]["name"]))
			b.hue = "blue"
			b.toggle_mode = true
			b.custom_minimum_size = Vector2(396.0 / items.size(), 78)
			var file := "res://icons/%s.png" % items[kind]["icon"]
			b.picture = load(file) if ResourceLoader.exists(file) else null
			b.pressed.connect(func() -> void: pick = kind)
			_row.add_child(b)
			medals[kind] = b
	if pick not in items:
		pick = items.keys()[0]
	for kind: String in medals:
		var n: int = cost.call(kind)
		medals[kind].badge = str(n) if n > 0 else ""
		medals[kind].set_pressed_no_signal(kind == pick)
		medals[kind].queue_redraw()
	var no: String = why.call(pick)
	_text.text = tr(items[pick]["text"]) if no == "" else no
	_text.add_theme_color_override("font_color", Color("fff6dc") if no == "" else Color("ffb0a0"))
	go.disabled = no != ""


## Nur Beschreibung, etwa fuer einen fertigen Bau.
func tell(title: String, text: String) -> void:
	visible = true
	_title.text = title
	_text.text = text
	_text.add_theme_color_override("font_color", Color("fff6dc"))
	_row.visible = false
	go.visible = false
	raze.visible = true

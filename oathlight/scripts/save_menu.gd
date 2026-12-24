class_name SaveMenu
extends Control
## Liste der Spielstaende zum Speichern oder Laden und die Frage vor dem Verlassen.

signal save(slot: String, leaving: bool)
signal load_from(slot: String)
signal leave

var rows: Array[Plank] = []
var back := TitleButton.new("Abbrechen", 18, "grey", "door")
var _head := Label.new()
var _col := VBoxContainer.new()
var _sure := "" # belegter Platz, der beim naechsten Tippen ueberschrieben wird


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
	board.add_theme_stylebox_override("panel", Slab.panel(0.96))
	mid.add_child(board)
	_col.add_theme_constant_override("separation", 7)
	board.add_child(_col)
	Hud.style(_head, 21)
	_head.add_theme_color_override("font_color", Medal.SHINE)
	_head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_col.add_child(_head)
	back.pressed.connect(hide)
	visible = false


func _clear(title: String) -> void:
	_head.text = tr(title)
	for b in rows:
		b.queue_free()
	rows.clear()
	if back.get_parent():
		_col.remove_child(back)
	_sure = ""
	visible = true


func _row(text: String, hue: String, what: Callable) -> Plank:
	var b := TitleButton.new(text, 17, hue)
	b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	b.custom_minimum_size = Vector2(500, 48)
	if what.is_valid():
		b.pressed.connect(what)
	_col.add_child(b)
	rows.append(b)
	return b


func _exit_tree() -> void:
	if back.get_parent() == null:
		back.queue_free()


## Welche Mission, wie weit und wann gespeichert
func _describe(slot: String, h: Dictionary) -> String:
	var first := tr("Automatisch") if slot == SaveGame.AUTO else slot
	if h.is_empty():
		return "%s  ·  %s" % [first, tr("leer")]
	var far: String = tr("Welle %d") % (h["wave"] + 1) if h["level"] == Story.WAVES else "%d:%02d" % [int(h["clock"]) / 60, int(h["clock"]) % 60]
	var zone: int = Time.get_time_zone_from_system()["bias"]
	var t := Time.get_datetime_dict_from_unix_time(int(h["when"]) + zone * 60)
	return "%s  ·  %s  ·  %s  ·  %02d.%02d. %02d:%02d" % [first, Story.named(int(h["level"])), far, t["day"], t["month"], t["hour"], t["minute"]]


func open_save(leaving := false) -> void:
	_clear("Spiel speichern")
	for slot in SaveGame.SLOTS:
		var h := SaveGame.head(slot)
		var b := _row(_describe(slot, h), "blue" if h.is_empty() else "green", Callable())
		b.pressed.connect(func() -> void:
			if not h.is_empty() and _sure != slot:
				open_save(leaving) # setzt eine fruehere Rueckfrage zurueck
				_sure = slot
				var again := rows[SaveGame.SLOTS.find(slot)]
				again.hue = "amber"
				again.text = tr("Platz %s überschreiben? Noch einmal tippen") % slot
				return
			hide()
			save.emit(slot, leaving))
	_col.add_child(back)


func open_load() -> void:
	_clear("Spiel laden")
	for slot: String in [SaveGame.AUTO] + SaveGame.SLOTS:
		var h := SaveGame.head(slot)
		var b := _row(_describe(slot, h), "green", func() -> void:
			hide()
			load_from.emit(slot))
		b.disabled = h.is_empty()
	_col.add_child(back)


func ask_leave() -> void:
	_clear("Vor dem Verlassen speichern?")
	_row(tr("Speichern und verlassen"), "green", open_save.bind(true))
	_row(tr("Ohne Speichern verlassen"), "red", func() -> void:
		hide()
		leave.emit())
	_col.add_child(back)

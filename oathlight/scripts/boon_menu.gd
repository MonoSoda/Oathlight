class_name BoonMenu
extends Control
## Auswahl nach jeder Welle. Das Spiel steht so lange.

signal picked(id: String)
signal finished

var picks: Array[Medal] = []
var _head := Label.new()
var _have := Label.new()
var _row := HBoxContainer.new()
var _stop := Medal.new("close", "Runde beenden")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.09, 0.06, 0.04, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	var mid := CenterContainer.new()
	mid.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(mid)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	mid.add_child(col)
	Hud.style(_head, 19)
	Hud.style(_have, 13)
	for l: Label in [_head, _have]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_head)
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_row.add_theme_constant_override("separation", 10)
	col.add_child(_row)
	col.add_child(_have)
	_stop.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_stop.custom_minimum_size.x = 110
	_stop.pressed.connect(func() -> void:
		hide()
		finished.emit())
	col.add_child(_stop)
	visible = false


func open(head: String, ids: Array[String], have: Dictionary, can_stop: bool) -> void:
	_head.text = head
	_stop.visible = can_stop
	picks.clear()
	for old in _row.get_children():
		old.queue_free()
	for id in ids:
		var info: Dictionary = Boons.LIST[id]
		var level: int = have.get(id, 0)
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", Medal.plate(0.92))
		card.custom_minimum_size = Vector2(232, 186)
		_row.add_child(card)
		var box := VBoxContainer.new()
		card.add_child(box)
		var take := Medal.new(info["symbol"], "Wählen")
		take.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		take.pressed.connect(func() -> void:
			hide()
			picked.emit(id))
		box.add_child(take)
		picks.append(take)
		for line: Array in [[tr(info["title"]) + (" II" if level == 1 else ""), 16, Medal.SHINE], [tr(info["text"]), 13, Medal.PALE]]:
			var l := Label.new()
			Hud.style(l, line[1])
			l.text = line[0]
			l.add_theme_color_override("font_color", line[2])
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.custom_minimum_size.x = 208
			box.add_child(l)
	_have.text = ""
	if not have.is_empty():
		var names := PackedStringArray()
		for id: String in have:
			names.append(tr(Boons.LIST[id]["title"]) + (" II" if have[id] > 1 else ""))
		_have.text = tr("Bisher: %s") % ", ".join(names)
	visible = true

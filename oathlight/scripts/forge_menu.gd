class_name ForgeMenu
extends Control
## Die Eidschmiede vor jeder Runde im Wellenmodus: Eidfunken gegen dauerhafte Verbesserungen.

signal begin
signal home

var medals := {}
var pick := "troops"
var buy := TitleButton.new("Kaufen", 18, "green", "anvil")
var go := TitleButton.new("Runde beginnen", 18, "violet", "swords")
var out := TitleButton.new("Zurück", 18, "grey", "door")
var head := Label.new()
var _pips := {}
var _result := Label.new()
var _name := Label.new()
var _text := Label.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var back := ColorRect.new()
	back.color = Color("1b2248")
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(back)
	var mid := MarginContainer.new()
	mid.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right"]:
		mid.add_theme_constant_override("margin_" + side, 30)
	for side: String in ["top", "bottom"]:
		mid.add_theme_constant_override("margin_" + side, 10)
	add_child(mid)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 5)
	mid.add_child(col)
	Hud.style(head, 22)
	head.add_theme_color_override("font_color", Medal.SHINE)
	Hud.style(_result, 14)
	Hud.style(_name, 17)
	Hud.style(_text, 15)
	for l: Label in [head, _result, _name, _text]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(head)
	col.add_child(_result)
	var row := HFlowContainer.new()
	row.alignment = FlowContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("h_separation", 0)
	row.add_theme_constant_override("v_separation", 8)
	col.add_child(row)
	for id: String in Forge.LIST:
		var cell := VBoxContainer.new()
		cell.add_theme_constant_override("separation", 1)
		row.add_child(cell)
		var b := Medal.new(Forge.LIST[id]["symbol"], Forge.LIST[id]["name"])
		b.custom_minimum_size = Vector2(95, 80)
		b.toggle_mode = true
		b.pressed.connect(func() -> void:
			pick = id
			refresh())
		cell.add_child(b)
		medals[id] = b
		var dots := HBoxContainer.new()
		dots.alignment = BoxContainer.ALIGNMENT_CENTER
		dots.add_theme_constant_override("separation", 4)
		cell.add_child(dots)
		_pips[id] = []
		for i in Forge.LIST[id]["cost"].size():
			var dot := ColorRect.new()
			dot.custom_minimum_size = Vector2(16, 6)
			dots.add_child(dot)
			_pips[id].append(dot)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", Slab.panel(1.0))
	card.custom_minimum_size = Vector2(620, 0)
	card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(card)
	var box := VBoxContainer.new()
	card.add_child(box)
	box.add_child(_name)
	_text.custom_minimum_size.y = 44
	box.add_child(_text)
	var moves := HBoxContainer.new()
	moves.alignment = BoxContainer.ALIGNMENT_CENTER
	moves.add_theme_constant_override("separation", 10)
	col.add_child(moves)
	for b: Plank in [out, buy, go]:
		b.custom_minimum_size = Vector2(236, 46)
		moves.add_child(b)
	buy.pressed.connect(func() -> void:
		Forge.buy(pick)
		refresh())
	go.pressed.connect(func() -> void: begin.emit())
	out.pressed.connect(func() -> void:
		hide()
		home.emit())
	visible = false


func open(result := "") -> void:
	_result.text = result
	_result.visible = result != ""
	visible = true
	refresh()


func refresh() -> void:
	head.text = tr("Eidschmiede · %d Eidfunken") % Forge.sparks()
	for id: String in medals:
		var cost := Forge.price(id)
		var b: Medal = medals[id]
		b.custom_minimum_size.x = 95.0 if size.x > 915.0 else 140.0 # eine Reihe oder fuenf und vier
		b.badge = str(cost) if cost > 0 else ""
		b.hue = "grey" if cost > Forge.sparks() else ("amber" if cost > 0 else "green")
		b.set_pressed_no_signal(id == pick)
		b.queue_redraw()
		for i in _pips[id].size():
			_pips[id][i].color = Medal.SHINE if i < Forge.level(id) else Color("4a5690")
	var info: Dictionary = Forge.LIST[pick]
	var have := Forge.level(pick)
	var most: int = info["cost"].size()
	_name.text = tr(info["name"]) + " · " + tr("Stufe %d von %d") % [have, most]
	_text.text = tr(info["text"][mini(have, most - 1)])
	var cost := Forge.price(pick)
	buy.disabled = cost == 0 or Forge.sparks() < cost
	buy.text = tr("Voll ausgebaut") if cost == 0 else tr("Kaufen für %d") % cost

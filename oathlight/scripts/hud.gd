class_name Hud
extends CanvasLayer
## Anzeige und Knoepfe.

signal find_captain
signal missions
signal recruit(kind: String)
signal reset
signal next_wave
signal use_skill
signal all_squads
signal hold_toggled

var stats := Label.new()
var hint := Label.new()
var goal := Label.new()
var hold_button: Button
var menu_button: Medal
var menu := HFlowContainer.new() # die einklappbaren Befehle
var bars := Bars.new()
var choice := MissionMenu.new()
var boons := BoonMenu.new()
var horn: Medal
var skill: Medal # Faehigkeit der ausgewaehlten Trupps
var map := Minimap.new()
var camp := PanelContainer.new()
var camp_title := Label.new()
var camp_buttons := {}
var _box := MarginContainer.new()
var _worst := 0.0
var _clock := 0.0


func _ready() -> void:
	bars.set_anchors_preset(Control.PRESET_FULL_RECT)
	bars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bars)
	_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_box)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(col)
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(top)
	var info := VBoxContainer.new()
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var board := PanelContainer.new()
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board.add_theme_stylebox_override("panel", Medal.plate(0.55))
	board.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	board.add_child(info)
	top.add_child(board)
	var gap := Control.new()
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(gap)
	map.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	top.add_child(map)
	style(goal, 17)
	info.add_child(goal)
	style(stats, 13)
	stats.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	info.add_child(stats)
	var space := Control.new()
	space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(space)
	camp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	camp.visible = false
	camp.custom_minimum_size.x = 230
	camp.add_theme_stylebox_override("panel", Medal.plate())
	var sheet := VBoxContainer.new()
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	camp.add_child(sheet)
	camp.size_flags_vertical = Control.SIZE_SHRINK_END
	style(camp_title, 16)
	camp_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sheet.add_child(camp_title)
	var trades := HFlowContainer.new()
	trades.mouse_filter = Control.MOUSE_FILTER_IGNORE
	trades.add_theme_constant_override("h_separation", 4)
	trades.add_theme_constant_override("v_separation", 8)
	sheet.add_child(trades)
	for kind: String in ["guard", "hare", "wolf", "cat", "archer", "captain"]:
		var b := _button(trades, kind, Squad.KINDS[kind]["name"])
		b.custom_minimum_size.x = 96
		b.badge = str(Mission.COST[kind])
		b.pressed.connect(func() -> void: recruit.emit(kind))
		camp_buttons[kind] = b
	style(hint, 16)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(hint)
	# Querformat: Dorf unten links, Befehle unten rechts, die Mitte bleibt frei
	var bottom := HBoxContainer.new()
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(bottom)
	bottom.add_child(camp)
	var row := menu
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.size_flags_vertical = Control.SIZE_SHRINK_END
	row.alignment = FlowContainer.ALIGNMENT_END
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("h_separation", 4)
	row.add_theme_constant_override("v_separation", 8)
	bottom.add_child(row)
	_button(row, "all", "Alle").pressed.connect(func() -> void: all_squads.emit())
	hold_button = _button(row, "hold", "Lauern")
	hold_button.toggle_mode = true
	hold_button.pressed.connect(func() -> void: hold_toggled.emit())
	_button(row, "captain", "Hauptmann").pressed.connect(func() -> void: find_captain.emit())
	_button(row, "map", "Missionen").pressed.connect(func() -> void: missions.emit())
	_button(row, "again", "Neustart").pressed.connect(func() -> void: reset.emit())
	skill = _button(bottom, "claw", "Fähigkeit")
	skill.custom_minimum_size.x = 100
	skill.size_flags_vertical = Control.SIZE_SHRINK_END
	skill.visible = false
	skill.pressed.connect(func() -> void: use_skill.emit())
	# Steht ausserhalb des Menues, damit es auch eingeklappt erreichbar bleibt
	horn = _button(bottom, "horn", "Nächste Welle")
	horn.custom_minimum_size.x = 92
	horn.size_flags_vertical = Control.SIZE_SHRINK_END
	horn.visible = false
	horn.pressed.connect(func() -> void: next_wave.emit())
	menu_button = _button(bottom, "close", "Einklappen")
	menu_button.size_flags_vertical = Control.SIZE_SHRINK_END
	menu_button.pressed.connect(_fold)
	boons.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(boons)
	choice.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(choice)
	get_window().size_changed.connect(_fit)
	_fit()


## Eingeklappt bleibt nur der Menueknopf stehen. Die Dorfleiste erscheint weiter bei Bedarf.
func _fold() -> void:
	# Unsichtbar statt entfernt, damit der Knopf an seinem Platz bleibt
	for b: Button in menu.get_children():
		b.visible = not b.visible
	var open := (menu.get_child(0) as Button).visible
	menu_button.symbol = "close" if open else "open"
	menu_button.caption = "Einklappen" if open else "Menü"


static func style(l: Label, size: int) -> void:
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Color("fff6dc"))
	l.add_theme_color_override("font_outline_color", Color("20281a"))
	l.add_theme_constant_override("outline_size", 6)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _button(row: Control, symbol: String, text: String) -> Medal:
	var b := Medal.new(symbol, text)
	row.add_child(b)
	return b


## Groesse an die Pixeldichte anpassen und Kamera-Aussparungen freihalten.
func _fit() -> void:
	var win := get_window()
	var f := 1.0
	var pad := [12.0, 12.0, 12.0, 12.0]
	if OS.has_feature("mobile"):
		f = clampf(DisplayServer.screen_get_dpi() / 160.0, 1.0, 4.0)
		var safe := DisplayServer.get_display_safe_area()
		pad = [maxf(12, safe.position.x / f), maxf(12, safe.position.y / f), maxf(12, (win.size.x - safe.end.x) / f), maxf(12, (win.size.y - safe.end.y) / f)]
	if not is_equal_approx(win.content_scale_factor, f):
		win.content_scale_factor = f
	var sides := ["left", "top", "right", "bottom"]
	for i in 4:
		_box.add_theme_constant_override("margin_" + sides[i], int(pad[i]))


func tick(delta: float, squads: int, men: int) -> void:
	_worst = maxf(_worst, delta)
	_clock += delta
	if _clock < 0.5:
		return
	stats.text = tr("%d FPS  ·  längstes Bild %.0f ms\n%d von %d Trupps, %d Soldaten") % [Engine.get_frames_per_second(), _worst * 1000.0, squads, Mission.MAX_OWN, men]
	_clock = 0.0
	_worst = 0.0


## Zeigt den Knopf nur, wenn ein ausgewaehlter Trupp eine Faehigkeit hat.
func show_skill(list: Array[Squad]) -> void:
	var able := list.filter(func(s: Squad) -> bool: return s.kind in Squad.SKILLS and not s.dead)
	skill.visible = not able.is_empty()
	if able.is_empty():
		return
	var same := able.all(func(s: Squad) -> bool: return s.kind == able[0].kind)
	var wait := INF
	for s: Squad in able:
		wait = minf(wait, s.skill_wait)
	skill.caption = Squad.SKILLS[able[0].kind]["name"] if same else "Fähigkeit"
	skill.badge = str(ceili(wait)) if wait > 0.0 else ""
	skill.disabled = wait > 0.0
	skill.queue_redraw()


func show_camp(v: Village, m: Mission) -> void:
	camp.visible = v != null
	if v == null:
		return
	var here := m.has_captain(v)
	camp_title.text = tr("%s · %d Bewohner") % [tr(v.title), int(v.folk)]
	if not here and m.captain():
		camp_title.text += "\n" + tr("Zum Ausheben den Hauptmann herschicken")
	for kind: String in camp_buttons:
		camp_buttons[kind].visible = kind in v.troops() and (kind != "captain" or m.captain() == null)
		camp_buttons[kind].badge = str(m.cost(kind))
		if kind == "guard":
			camp_buttons[kind].caption = Squad.KINDS[v.fighters()]["name"]
		camp_buttons[kind].queue_redraw()
		camp_buttons[kind].disabled = m.refusal(v, kind) != ""

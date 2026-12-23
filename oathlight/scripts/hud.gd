class_name Hud
extends CanvasLayer
## Anzeige und Knoepfe.

signal find_captain
signal missions
signal recruit(kind: String)
signal reset
signal next_wave
signal use_skill(kind: String)
signal multi_toggled
signal group(index: int, keep: bool) # keep: lange gedrueckt, Auswahl merken
signal pause
signal scout(kind: String)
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
var pause_button: Medal
var scouts := {} # Knoepfe fuer Fuchs und Kauz
const SIGNS := {"guard": "wall", "dwarf": "anvil", "archer": "volley", "captain": "banner", "wolf": "claw", "cat": "paw"}
var skills := {} # Truppenart -> Knopf ihrer Faehigkeit
var skill_row := HFlowContainer.new() # ausklappbares Faehigkeitenmenue
var skill_button: Medal
var skills_open := true
var multi_button: Medal
var groups: Array[Medal] = []
var _pressed_at := 0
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
	# Oben neben der Karte: immer erreichbar, auch bei eingeklapptem Menue
	var corner := VBoxContainer.new()
	corner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	corner.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	top.add_child(corner)
	pause_button = _button(corner, "pause", "Pause")
	pause_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	pause_button.pressed.connect(func() -> void: pause.emit())
	map.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	top.add_child(map)
	var trio := HBoxContainer.new()
	trio.add_theme_constant_override("separation", 0)
	corner.add_child(trio)
	for i in 3:
		var g := Medal.new(str(i + 1))
		g.tiny = true
		g.custom_minimum_size = Vector2(44, 44)
		g.button_down.connect(func() -> void: _pressed_at = Time.get_ticks_msec())
		g.pressed.connect(func() -> void: group.emit(i, Time.get_ticks_msec() - _pressed_at > 700))
		trio.add_child(g)
		groups.append(g)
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
	for kind: String in ["guard", "dwarf", "hare", "wolf", "cat", "archer", "captain"]:
		var b := _button(trades, kind, Squad.KINDS[kind]["name"])
		b.custom_minimum_size.x = 96
		b.picture = load("res://icons/%s.png" % kind)
		b.badge = str(Mission.COST[kind])
		b.pressed.connect(func() -> void: recruit.emit(kind))
		camp_buttons[kind] = b
	style(hint, 16)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# Querformat: Dorf unten links, Befehle unten rechts, die Mitte bleibt frei
	var bottom := HBoxContainer.new()
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(bottom)
	bottom.add_child(camp)
	var side := VBoxContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.size_flags_vertical = Control.SIZE_SHRINK_END
	side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.add_child(side)
	skill_row.alignment = FlowContainer.ALIGNMENT_END
	skill_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	side.add_child(hint)
	side.add_child(skill_row)
	bottom = HBoxContainer.new()
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	side.add_child(bottom)
	var row := menu
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.size_flags_vertical = Control.SIZE_SHRINK_END
	row.alignment = FlowContainer.ALIGNMENT_END
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("h_separation", 4)
	row.add_theme_constant_override("v_separation", 8)
	bottom.add_child(row)
	_button(row, "all", "Alle").pressed.connect(func() -> void: all_squads.emit())
	multi_button = _button(row, "multi", "Mehrere")
	multi_button.toggle_mode = true
	multi_button.pressed.connect(func() -> void: multi_toggled.emit())
	hold_button = _button(row, "hold", "Lauern")
	hold_button.toggle_mode = true
	hold_button.pressed.connect(func() -> void: hold_toggled.emit())
	_button(row, "captain", "Hauptmann").pressed.connect(func() -> void: find_captain.emit())
	_button(row, "map", "Missionen").pressed.connect(func() -> void: missions.emit())
	_button(row, "again", "Neustart").pressed.connect(func() -> void: reset.emit())
	for kind: String in SIGNS:
		var b := _button(skill_row, SIGNS[kind], Squad.SKILLS[kind]["name"])
		b.custom_minimum_size.x = 96
		b.toggle_mode = true
		b.visible = false
		b.pressed.connect(func() -> void: use_skill.emit(kind))
		skills[kind] = b
	for kind: String in Critter.KINDS:
		var b := _button(skill_row, kind, Critter.KINDS[kind]["name"])
		b.toggle_mode = true
		b.visible = false
		b.pressed.connect(func() -> void: scout.emit(kind))
		scouts[kind] = b
	skill_button = _button(bottom, "spark", "Fähigkeiten")
	skill_button.size_flags_vertical = Control.SIZE_SHRINK_END
	skill_button.toggle_mode = true
	skill_button.set_pressed_no_signal(true)
	skill_button.toggled.connect(func(on: bool) -> void: skills_open = on)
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


## Ein Knopf je Truppenart in der Auswahl.
func show_skills(list: Array[Squad]) -> void:
	for kind: String in skills:
		var b: Medal = skills[kind]
		var able := list.filter(func(s: Squad) -> bool: return s.kind == kind and not s.dead)
		b.visible = skills_open and not able.is_empty()
		if able.is_empty():
			continue
		var wait := INF
		for s: Squad in able:
			wait = minf(wait, s.skill_wait)
		b.badge = str(ceili(wait)) if wait > 0.0 else ""
		b.disabled = wait > 0.0
		b.set_pressed_no_signal(able.any(func(s: Squad) -> bool: return s.skill_t > 0.0))
		b.queue_redraw()


func show_groups(sets: Array, chosen: Array[Squad]) -> void:
	for i in groups.size():
		groups[i].badge = str(sets[i].size()) if not sets[i].is_empty() else ""
		groups[i].set_pressed_no_signal(not sets[i].is_empty() and sets[i] == chosen)
		groups[i].toggle_mode = true
		groups[i].queue_redraw()


## Knoepfe fuer Fuchs und Kauz, sobald Hasenvolk ausgewaehlt ist.
func show_scouts(list: Array[Squad], battle: Battle, aiming: String) -> void:
	var hares := list.filter(func(s: Squad) -> bool: return s.kind == "hare" and not s.dead)
	for kind: String in scouts:
		var b: Medal = scouts[kind]
		b.visible = skills_open and not hares.is_empty()
		if hares.is_empty():
			continue
		var wait := INF
		var away := true
		for s: Squad in hares:
			var c := battle.critter(s, kind)
			if c.state == Critter.HOME:
				away = false
				wait = minf(wait, c.wait_left())
		b.caption = "unterwegs" if away else Critter.KINDS[kind]["name"]
		b.badge = str(ceili(wait)) if not away and wait > 0.0 else ""
		b.disabled = away or wait > 0.0
		b.set_pressed_no_signal(aiming == kind)
		b.queue_redraw()


func show_pause(on: bool) -> void:
	bars.paused = on
	pause_button.symbol = "play" if on else "pause"
	pause_button.caption = "Weiter" if on else "Pause"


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
		camp_buttons[kind].queue_redraw()
		camp_buttons[kind].disabled = m.refusal(v, kind) != ""

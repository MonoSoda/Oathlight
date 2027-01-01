class_name Hud
extends CanvasLayer
## Anzeige und Knoepfe.

signal find_captain
signal leave
signal rally
signal roam
signal throw_mode # Katapult: Einzelschuss oder Streuschuss
signal close_camp
signal keep # Spielstand sichern
signal fetch # Spielstand laden
signal quit_mission
signal recruit(kind: String)
signal reset
signal next_wave
signal use_skill(kind: String)
signal multi_toggled
signal group(index: int, keep: bool) # keep: lange gedrueckt, Auswahl merken
signal pause
signal scout(kind: String)
signal all_squads
signal order_mode(what: String) # strike, firm oder patrol
signal card(s: Squad)

var stats := Label.new()
static var metered := true # Bildrate mit anzeigen
var hint := Label.new()
var goal := Label.new()
var orders := {} # Angreifen, Halten, Patrouille
var cards := HFlowContainer.new() # Bilder der ausgewaehlten Trupps
var tray := PanelContainer.new()
var tasks := VBoxContainer.new() # Zielliste
var menu_button: Medal
var menu := GridContainer.new() # die einklappbaren Befehle
var bars := Bars.new()
var choice := MissionMenu.new()
var boons := BoonMenu.new()
var title := Title.new()
var story := StoryCard.new()
var saves := SaveMenu.new()
var pause_menu := PauseMenu.new()
var save_button: Plank
var horn: Medal
var fire: Medal # Kapitel 1: Aldwins Feuer
var pause_button: Medal
var pace_button: Medal # Tempo im Automodus
var scouts := {} # Knoepfe fuer Fuchs und Kauz
const SIGNS := {"guard": "wall", "spear": "wall", "hunter": "volley", "dwarf": "anvil", "archer": "volley", "rider": "volley", "healer": "cross", "reviver": "life", "engineer": "fort", "captain": "banner", "sileth": "spark", "odrun": "flame", "wolf": "claw", "rauna": "claw", "cat": "paw"}
var unfolded := true
var slim := false # Handy im Querformat: niedriger Bildschirm, nur das Noetigste bleibt stehen
var goals_open := false # in der Handy-Ansicht die ganze Zielliste, sonst nur eine Zeile
var _picked := 0 # ausgewaehlte Trupps
var _kinds := 0 # davon verschiedene Arten
var _in_camp := false
var _side := BoxContainer.new()
var _trio := HBoxContainer.new()
var skills := {} # Truppenart -> Knopf ihrer Faehigkeit
var skill_row := HFlowContainer.new() # ausklappbares Faehigkeitenmenue
var light: Medal # Eidlicht im Wellenmodus
var forge := ForgeMenu.new()
var roster := RosterMenu.new()
var skill_button: Medal
var captain_button: Medal
var skills_open := true
var multi_button: Medal
var all_button: Medal
var groups: Array[Medal] = []
var _pressed_at := 0
var _pressed_frame := 0 # ruckelt das Bild, zaehlt ein kurzes Tippen nicht als langes Druecken
var map := Minimap.new()
var camp := PanelContainer.new()
var camp_title := Label.new()
var leave_button: Plank
var rally_button: Plank
var roam_button: Medal
var throw_button: Medal
var close_button: Plank
var camp_buttons := {}
var _beside := Control.new() # haelt rechts neben der Dorfleiste Platz
var _aside := Control.new() # dasselbe neben dem Hinweis
var _box := MarginContainer.new()
var _worst := 0.0
var _most := Mission.MAX_OWN
var _clock := 0.0


var board := PanelContainer.new() # Auftrag oben links
var offer := StoryCard.new() # Falks Frage vor dem ersten Feldzug
var lesson := LessonView.new() # Falks Tafel, nur in der Uebung


func _ready() -> void:
	bars.set_anchors_preset(Control.PRESET_FULL_RECT)
	bars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bars)
	_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_box)
	lesson.visible = false
	add_child(lesson)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(col)
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(top)
	var info := VBoxContainer.new()
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board.gui_input.connect(_tap_goals)
	board.add_theme_stylebox_override("panel", Slab.panel(0.55))
	board.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	board.add_child(info)
	var left := VBoxContainer.new() # Auftrag oben, Dorfleiste unten, unabhaengig von der rechten Seite
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_box.add_child(left)
	board.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	left.add_child(board)
	var air := Control.new()
	air.mouse_filter = Control.MOUSE_FILTER_IGNORE
	air.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(air)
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
	var trio := _trio
	trio.add_theme_constant_override("separation", 0)
	corner.add_child(trio)
	for i in 3:
		var g := Medal.new(str(i + 1))
		g.tiny = true
		g.custom_minimum_size = Vector2(44, 44)
		g.button_down.connect(func() -> void:
			_pressed_at = Time.get_ticks_msec()
			_pressed_frame = Engine.get_process_frames())
		g.pressed.connect(func() -> void: group.emit(i, Time.get_ticks_msec() - _pressed_at > 700 and Engine.get_process_frames() - _pressed_frame > 7))
		trio.add_child(g)
		groups.append(g)
	pace_button = Medal.new("1×")
	pace_button.tiny = true
	pace_button.custom_minimum_size = Vector2(66, 44)
	pace_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	pace_button.visible = false
	pace_button.pressed.connect(func() -> void:
		Autoplay.faster()
		pace_button.symbol = "%d×" % Autoplay.fast)
	corner.add_child(pace_button)
	style(goal, 17)
	info.add_child(goal)
	tasks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tasks.add_theme_constant_override("separation", 1)
	info.add_child(tasks)
	style(stats, 13)
	stats.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	info.add_child(stats)
	camp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	camp.visible = false
	camp.custom_minimum_size.x = 548
	var sheet_box := Slab.panel(0.9)
	for side in [SIDE_LEFT, SIDE_RIGHT]:
		sheet_box.set_content_margin(side, 9)
	camp.add_theme_stylebox_override("panel", sheet_box)
	var sheet := VBoxContainer.new()
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	camp.add_child(sheet)
	camp.size_flags_vertical = Control.SIZE_SHRINK_END
	style(camp_title, 16)
	camp_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sheet.add_child(camp_title)
	var moves := HBoxContainer.new()
	moves.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet.add_child(moves)
	leave_button = _plank(moves, "Dorf verlassen", "amber")
	leave_button.pressed.connect(func() -> void: leave.emit())
	rally_button = _plank(moves, "Sammelpunkt", "blue")
	rally_button.pressed.connect(func() -> void: rally.emit())
	close_button = _plank(moves, "Schließen", "grey")
	close_button.pressed.connect(func() -> void: close_camp.emit())
	var trades := HFlowContainer.new()
	trades.mouse_filter = Control.MOUSE_FILTER_IGNORE
	trades.add_theme_constant_override("h_separation", 4)
	trades.add_theme_constant_override("v_separation", 2)
	sheet.add_child(trades)
	for kind: String in ["guard", "spear", "hunter", "dwarf", "archer", "rider", "wolf", "cat", "healer", "reviver", "engineer", "hare", "officer"]:
		var b := _button(trades, kind, "Unter-Hauptmann" if kind == "officer" else Squad.KINDS[kind]["name"])
		b.custom_minimum_size = Vector2(84, 86)
		b.split = true
		b.picture = _icon(kind)
		b.badge = str(Mission.COST[kind])
		b.pressed.connect(func() -> void: recruit.emit(kind))
		camp_buttons[kind] = b
	style(hint, 16)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# Querformat: Dorf unten links, Befehle unten rechts, die Mitte bleibt frei
	var low := VBoxContainer.new()
	low.mouse_filter = Control.MOUSE_FILTER_IGNORE
	low.alignment = BoxContainer.ALIGNMENT_END
	_box.add_child(low)
	var word := HBoxContainer.new()
	word.mouse_filter = Control.MOUSE_FILTER_IGNORE
	low.add_child(word)
	_aside.mouse_filter = Control.MOUSE_FILTER_IGNORE
	word.add_child(_aside)
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	word.add_child(hint)
	_shade_hint()
	var bottom := HBoxContainer.new()
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	low.add_child(bottom)
	left.add_child(camp)
	_beside.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.add_child(_beside)
	var side := _side
	side.vertical = true
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.size_flags_vertical = Control.SIZE_SHRINK_END
	side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.add_child(side)
	skill_row.alignment = FlowContainer.ALIGNMENT_END
	skill_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	side.add_child(skill_row)
	var box := Slab.panel(0.7)
	for edge in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
		box.set_content_margin(edge, 7)
	tray.add_theme_stylebox_override("panel", box)
	tray.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tray.visible = false
	cards.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cards.add_theme_constant_override("h_separation", 4)
	cards.add_theme_constant_override("v_separation", 4)
	tray.add_child(cards)
	side.add_child(tray)
	# Feste Plaetze: oben die Befehle, darunter die Auswahl
	var row := menu
	row.columns = 4
	row.size_flags_vertical = Control.SIZE_SHRINK_END
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("h_separation", 0)
	row.add_theme_constant_override("v_separation", 2)
	for a: Array in [["strike", "Angreifen"], ["firm", "Halten"], ["ward", "Verteidigen"], ["patrol", "Patrouille"]]:
		var b := _button(row, a[0], a[1])
		b.toggle_mode = true
		b.pressed.connect(func() -> void: order_mode.emit(a[0]))
		orders[a[0]] = b
	all_button = _button(row, "all", "Alle")
	all_button.pressed.connect(func() -> void: all_squads.emit())
	multi_button = _button(row, "multi", "Mehrere")
	multi_button.toggle_mode = true
	multi_button.pressed.connect(func() -> void: multi_toggled.emit())
	captain_button = _button(row, "captain", "Tarin")
	captain_button.pressed.connect(func() -> void: find_captain.emit())
	for kind: String in SIGNS:
		var b := _button(skill_row, SIGNS[kind], "Bauen" if kind == "engineer" else Squad.SKILLS[kind]["name"])
		b.custom_minimum_size = Vector2(92, 90)
		b.picture = _icon(kind)
		b.who = Squad.KINDS[kind]["name"]
		b.toggle_mode = true
		b.visible = false
		b.pressed.connect(func() -> void: use_skill.emit(kind))
		skills[kind] = b
	roam_button = _button(skill_row, "map", "Erkunden")
	roam_button.custom_minimum_size = Vector2(80, 90)
	roam_button.who = Squad.KINDS["hare"]["name"]
	roam_button.toggle_mode = true
	roam_button.visible = false
	roam_button.pressed.connect(func() -> void: roam.emit())
	throw_button = _button(skill_row, "volley", "Einzelschuss")
	throw_button.custom_minimum_size = Vector2(92, 90)
	throw_button.picture = _icon("catapult")
	throw_button.who = Squad.KINDS["catapult"]["name"]
	throw_button.visible = false
	throw_button.pressed.connect(func() -> void: throw_mode.emit())
	for kind: String in Critter.KINDS:
		var b := _button(skill_row, kind, Critter.KINDS[kind]["name"])
		b.custom_minimum_size = Vector2(80, 90)
		b.who = Squad.KINDS["hare"]["name"]
		b.toggle_mode = true
		b.visible = false
		b.pressed.connect(func() -> void: scout.emit(kind))
		scouts[kind] = b
	skill_button = _button(row, "spark", "Fähigkeiten")
	skill_button.toggle_mode = true
	skill_button.set_pressed_no_signal(true)
	skill_button.toggled.connect(func(on: bool) -> void: skills_open = on)
	# Steht ausserhalb des Menues, damit es auch eingeklappt erreichbar bleibt
	horn = _button(bottom, "horn", "Nächste Welle")
	horn.custom_minimum_size.x = 92
	horn.size_flags_vertical = Control.SIZE_SHRINK_END
	horn.visible = false
	horn.pressed.connect(func() -> void: next_wave.emit())
	fire = _button(bottom, "flame", "Feuer entzünden")
	fire.hue = "amber"
	fire.custom_minimum_size.x = 120
	fire.size_flags_vertical = Control.SIZE_SHRINK_END
	fire.visible = false
	light = _button(bottom, "flame", "Eidlicht")
	light.hue = "amber"
	light.size_flags_vertical = Control.SIZE_SHRINK_END
	light.visible = false
	bottom.add_child(row)
	menu_button = _button(bottom, "close", "Einklappen")
	menu_button.size_flags_vertical = Control.SIZE_SHRINK_END
	menu_button.pressed.connect(_fold)
	boons.set_anchors_preset(Control.PRESET_FULL_RECT)
	_make_pause_menu()
	add_child(boons)
	choice.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(choice)
	roster.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(roster)
	add_child(story)
	add_child(title)
	add_child(offer)
	forge.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(forge)
	add_child(saves)
	for b: Medal in menu.get_children():
		b.pressed.connect(_used)
	_arrange()
	get_window().size_changed.connect(_fit)
	_fit()


## Eingeklappt bleibt nur der Menueknopf stehen. Die Dorfleiste erscheint weiter bei Bedarf.
func _fold() -> void:
	# Unsichtbar statt entfernt, damit der Knopf an seinem Platz bleibt
	unfolded = not unfolded
	_arrange()


func _arrange() -> void:
	menu_button.symbol = "close" if unfolded else "open"
	menu_button.caption = "Einklappen" if unfolded else "Menü"
	var few := slim and not unfolded
	var row: Array = menu.get_children()
	if few:
		# Eingeklappt bleibt auf dem Handy eine Zeile mit dem, was gerade Sinn hat
		row = [orders["strike"], orders["firm"], orders["ward"], skill_button] if _picked > 0 else [multi_button, captain_button]
		row.append(all_button)
		row.append_array([multi_button, orders["patrol"]].filter(func(b: Medal) -> bool: return b.button_pressed))
		if _kinds < 2:
			row.erase(skill_button) # eine einzelne Faehigkeit steht ohnehin da
	elif not unfolded:
		row = []
	if _in_camp:
		# Ein Dorf ist allein ausgewaehlt, Knoepfe fuer Trupps waeren dann ohne Wirkung
		for b: Medal in [multi_button, skill_button] + orders.values():
			row.erase(b)
		if horn.visible:
			row.erase(captain_button) # neben der Dorftafel ist es eng
	for b: Medal in menu.get_children():
		b.visible = b in row
		b.bare = few
	menu.columns = maxi(row.size(), 1) if few else 4
	for b: Medal in [menu_button, pause_button, horn, light, fire]:
		b.bare = slim
	menu_button.bare = few
	_trio.visible = not slim or unfolded or multi_button.button_pressed or groups.any(func(g: Medal) -> bool: return g.badge != "")


## Auf dem Handy klappt das grosse Menue nach einem Befehl wieder zu.
func _used() -> void:
	if slim and unfolded:
		unfolded = false


func _tap_goals(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and slim:
		goals_open = not goals_open


func _make_pause_menu() -> void:
	add_child(pause_menu)
	save_button = pause_menu.save_button
	pause_menu.go_on.connect(func() -> void: pause.emit())
	pause_menu.keep.connect(func() -> void: keep.emit())
	pause_menu.fetch.connect(func() -> void: fetch.emit())
	pause_menu.reset.connect(func() -> void: reset.emit())
	pause_menu.title = title
	pause_menu.quit.connect(func() -> void: quit_mission.emit())


func _icon(kind: String) -> Texture2D:
	var file := "res://icons/%s.png" % kind
	return load(file) if ResourceLoader.exists(file) else null


static func style(l: Label, size: int) -> void:
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Color("fff6dc"))
	l.add_theme_color_override("font_outline_color", Color("20281a"))
	l.add_theme_constant_override("outline_size", 6)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _plank(row: Control, text: String, hue: String) -> Plank:
	var b := TitleButton.new(text, 15)
	b.hue = hue
	b.custom_minimum_size = Vector2(0, 32)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(b)
	return b


func _button(row: Control, symbol: String, text: String) -> Medal:
	var b := Medal.new(symbol, text)
	row.add_child(b)
	return b


## So gross wird die Bedienung gezeichnet: nach Pixeldichte, am PC nach dem Fenster.
static func zoom(win: Window) -> float:
	if OS.has_feature("mobile"):
		return clampf(DisplayServer.screen_get_dpi() / 160.0, 1.0, 4.0)
	if OS.has_feature("windows"):
		return clampf(win.size.y / 720.0, 1.0, 3.0)
	return 1.0


## Groesse an die Pixeldichte anpassen und Kamera-Aussparungen freihalten.
func _fit() -> void:
	var win := get_window()
	var f := zoom(win)
	var pad := [12.0, 12.0, 12.0, 12.0]
	if OS.has_feature("mobile"):
		var safe := DisplayServer.get_display_safe_area()
		pad = [maxf(12, safe.position.x / f), maxf(12, safe.position.y / f), maxf(12, (win.size.x - safe.end.x) / f), maxf(12, (win.size.y - safe.end.y) / f)]
	if not is_equal_approx(win.content_scale_factor, f):
		win.content_scale_factor = f
	var low := win.size.y / f < 480.0
	if low != slim:
		slim = low
		unfolded = not low
		goals_open = false
		skills_open = not low
		skill_button.set_pressed_no_signal(skills_open)
		_arrange()
	map.custom_minimum_size = Vector2.ONE * (100.0 if slim else 132.0)
	var sides := ["left", "top", "right", "bottom"]
	for i in 4:
		_box.add_theme_constant_override("margin_" + sides[i], int(pad[i]))


func tick(delta: float, squads: int, men: int) -> void:
	pace_button.visible = Autoplay.on
	if Autoplay.on and pace_button.symbol != "%d×" % Autoplay.fast:
		pace_button.symbol = "%d×" % Autoplay.fast
	_worst = maxf(_worst, delta)
	_clock += delta
	if _clock < 0.5:
		return
	if metered:
		stats.text = tr("%d FPS · %.0f ms · %d von %d Trupps, %d Soldaten") % [Engine.get_frames_per_second(), _worst * 1000.0, squads, _most, men]
	else:
		stats.text = tr("%d von %d Trupps, %d Soldaten") % [squads, _most, men]
	_clock = 0.0
	_worst = 0.0


## Ein Knopf je Truppenart in der Auswahl.
func show_skills(list: Array[Squad]) -> void:
	var sorts := {}
	for s in list:
		sorts[s.kind] = true
	_picked = list.size()
	_kinds = sorts.size()
	for kind: String in skills:
		var b: Medal = skills[kind]
		var able := list.filter(func(s: Squad) -> bool: return s.kind == kind and not s.dead)
		b.visible = _skills_on() and not able.is_empty() and (kind != "reviver" or Squad.rebirth)
		if able.is_empty():
			continue
		var wait := INF
		for s: Squad in able:
			wait = minf(wait, s.skill_wait)
		if kind == "engineer":
			wait = 0.0 # die Bauauswahl geht immer auf
		b.badge = str(ceili(wait)) if wait > 0.0 else ""
		b.disabled = wait > 0.0
		b.set_pressed_no_signal(able.any(func(s: Squad) -> bool: return s.skill_t > 0.0 or not s.craft.is_empty()))
		b.queue_redraw()


	var slings := list.filter(func(s: Squad) -> bool: return s.kind == "catapult" and not s.dead)
	throw_button.visible = _skills_on() and not slings.is_empty()
	var hail := not slings.is_empty() and slings.all(func(s: Squad) -> bool: return s.scatter)
	throw_button.caption = "Streuschuss" if hail else "Einzelschuss"
	throw_button.hue = "green" if hail else "red"


## Auf dem Handy stehen Faehigkeiten von selbst nur da, wenn eine einzige Truppenart gewaehlt ist.
func _skills_on() -> bool:
	return skills_open or (slim and _kinds == 1)


## Auftrag mit Zielliste. Neben einer offenen Tafel nur das Hauptziel, dort ist wenig Platz.
func show_goals(m: Mission, short: bool) -> void:
	goal.text = tr(m.level["title"])
	if m.status() != "":
		goal.text += "\n" + m.status()
	var list := m.goals()
	var brief := slim and not goals_open
	goal.visible = not brief or m.status() != ""
	if brief:
		goal.text = m.status()
		if m.status() != "":
			list = []
	if short or brief:
		list = list.filter(func(g: Array) -> bool: return not g[1]).slice(0, 1)
	while tasks.get_child_count() < list.size():
		tasks.add_child(TaskLine.new())
	for i in tasks.get_child_count():
		var line: TaskLine = tasks.get_child(i)
		line.visible = i < list.size()
		if line.visible:
			line.tell(list[i][0], list[i][1])


## Viele Faehigkeiten auf einmal ruecken enger zusammen, damit eine Reihe reicht.
func fit_skills() -> void:
	var shown := skill_row.get_children().filter(func(b: Control) -> bool: return b.visible)
	var tight := shown.size() > 5 or slim
	for b: Medal in shown:
		if b.small == tight and b.has_meta("wide"):
			continue
		if not b.has_meta("wide"):
			b.set_meta("wide", b.custom_minimum_size)
		b.small = tight
		b.custom_minimum_size = Vector2(60, 74) if tight else b.get_meta("wide")
		b.queue_redraw()
	skill_row.add_theme_constant_override("h_separation", 0 if tight else 4)


## Bilder der ausgewaehlten Trupps und Zustand der Befehlsknoepfe.
func show_orders(list: Array[Squad], aiming: String) -> void:
	var now := cards.get_children().filter(func(c: Node) -> bool: return not c.is_queued_for_deletion())
	if now.size() != list.size() or range(list.size()).any(func(i: int) -> bool: return now[i].squad != list[i]):
		for c: Node in now:
			cards.remove_child(c)
			c.queue_free()
		for s in list:
			var c := UnitCard.new(s, _icon(s.kind))
			c.slim = slim
			c.pressed.connect(func() -> void: card_tapped(c))
			cards.add_child(c)
	for c: UnitCard in cards.get_children():
		if c.slim != slim:
			c.slim = slim
		c.queue_redraw()
	tray.visible = not list.is_empty()
	# So breit wie noetig, hoechstens der freie Platz
	# Auf dem Handy stehen wenige Faehigkeiten neben den Bildern statt darueber
	var shown := skill_row.get_children().filter(func(b: Control) -> bool: return b.visible).size()
	var flat := slim and shown <= 3
	if _side.vertical == flat:
		_side.vertical = not flat
		_side.move_child(tray, 0 if flat else 1)
		skill_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tray.size_flags_vertical = Control.SIZE_SHRINK_END
	skill_row.size_flags_vertical = Control.SIZE_SHRINK_END
	var room := _side.size.x - (shown * 60.0 + 8.0 if flat else 0.0)
	var each := UnitCard.box(slim).x + 4.0
	tray.custom_minimum_size.x = minf(list.size() * each + 14.0, maxf(floorf((room - 14.0) / each), 1.0) * each + 14.0)
	tray.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	for what: String in orders:
		orders[what].disabled = list.is_empty()
	var all := func(is_on: Callable) -> bool: return not list.is_empty() and list.all(is_on)
	orders["strike"].set_pressed_no_signal(aiming == "strike" or (aiming == "" and all.call(func(s: Squad) -> bool: return s.advance and s.beat.is_empty())))
	orders["patrol"].set_pressed_no_signal(aiming == "patrol" or (aiming == "" and all.call(func(s: Squad) -> bool: return not s.beat.is_empty())))
	orders["ward"].set_pressed_no_signal(aiming == "ward" or (aiming == "" and all.call(func(s: Squad) -> bool: return s.warding())))
	orders["firm"].set_pressed_no_signal(all.call(func(s: Squad) -> bool: return s.firm))
	for what: String in orders:
		orders[what].queue_redraw()


func card_tapped(c: UnitCard) -> void:
	if is_instance_valid(c.squad):
		card.emit(c.squad)


func show_groups(sets: Array, chosen: Array[Squad]) -> void:
	for i in groups.size():
		groups[i].badge = str(sets[i].size()) if not sets[i].is_empty() else ""
		groups[i].set_pressed_no_signal(not sets[i].is_empty() and sets[i] == chosen)
		groups[i].toggle_mode = true
		groups[i].queue_redraw()


## Knoepfe fuer Fuchs und Kauz, sobald Hasenvolk ausgewaehlt ist.
func show_scouts(list: Array[Squad], battle: Battle, aiming: String) -> void:
	var hares := list.filter(func(s: Squad) -> bool: return s.kind == "hare" and not s.dead)
	roam_button.visible = _skills_on() and not hares.is_empty()
	roam_button.set_pressed_no_signal(not hares.is_empty() and hares.all(func(s: Squad) -> bool: return s.scouting))
	roam_button.queue_redraw()
	for kind: String in scouts:
		var b: Medal = scouts[kind]
		var owners := hares.filter(func(s: Squad) -> bool: return kind in s.pets)
		b.visible = _skills_on() and not owners.is_empty()
		if owners.is_empty():
			continue
		var wait := INF
		var away := true
		var out := false
		var turn := false
		for s: Squad in owners:
			var c := battle.critter(s, kind)
			turn = turn or c.can_turn()
			if c.state == Critter.HOME:
				away = false
				wait = minf(wait, c.wait_left())
			else:
				out = out or c.state != Critter.BACK
		out = out and (away or wait > 0.0)
		b.caption = (("Neues Ziel" if turn and aiming != kind else "Zurückrufen") if out else "kommt zurück") if away else Critter.KINDS[kind]["name"]
		b.badge = str(ceili(wait)) if not away and wait > 0.0 else ""
		b.disabled = (away or wait > 0.0) and not out
		b.set_pressed_no_signal(aiming == kind)
		b.queue_redraw()


func show_pause(on: bool) -> void:
	pause_menu.fresh()
	bars.paused = on
	_arrange()
	pause_button.symbol = "play" if on else "pause"
	pause_button.caption = "Weiter" if on else "Pause"


func show_camp(v: Village, m: Mission) -> void:
	_in_camp = v != null
	_arrange()
	camp.visible = v != null
	stats.visible = v == null and (not slim or goals_open) # schafft auf schmalen Displays Platz
	hint.add_theme_font_size_override("font_size", 14 if v else 16)
	_beside.custom_minimum_size.x = camp.custom_minimum_size.x if v else 0.0
	_aside.custom_minimum_size.x = _beside.custom_minimum_size.x
	if v == null:
		return
	leave_button.visible = v.leader != null
	camp_title.text = tr("%s · %d Bewohner") % [tr(v.title), int(v.folk)]
	if v.leader:
		camp_title.text += " · " + tr(v.leader.stats["name"])
	if not v.queue.is_empty():
		var names := PackedStringArray()
		for q in v.queue:
			names.append(Medal.trade(tr(Squad.KINDS[q["kind"]]["name"])))
		camp_title.text += "\n" + tr("Ausbildung: %s · %d s") % [", ".join(names), ceili(v.queue[0]["left"])]
	elif v.leader == null:
		camp_title.text += "\n" + tr("Zum Ausbilden muss ein Anführer im Dorf sein")
	for kind: String in camp_buttons:
		camp_buttons[kind].visible = m.offers(kind)
		camp_buttons[kind].badge = str(m.cost(kind))
		camp_buttons[kind].progress = 0.0
		camp_buttons[kind].queue_redraw()
		camp_buttons[kind].disabled = m.refusal(v, kind) != ""
	if not v.queue.is_empty():
		camp_buttons[v.queue[0]["kind"]].progress = 1.0 - v.queue[0]["left"] / v.queue[0]["time"]


## Dunkler Untergrund hinter dem Hinweis, genau so breit wie der Text, damit man ihn ueberall lesen kann.
func _shade_hint() -> void:
	var back := Control.new()
	back.show_behind_parent = true
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	hint.add_child(back)
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.09, 0.07, 0.14, 0.62)
	box.set_corner_radius_all(7)
	hint.draw.connect(back.queue_redraw)
	back.draw.connect(func() -> void:
		if hint.text == "":
			return
		var large := hint.get_theme_font_size("font_size")
		var wide := hint.get_theme_font("font").get_multiline_string_size(hint.text, HORIZONTAL_ALIGNMENT_CENTER, hint.size.x, large).x
		var tall := hint.get_line_count() * float(hint.get_line_height() + hint.get_theme_constant("line_spacing")) + 2.0
		var top := (hint.size.y - tall) / 2.0 if hint.size.y > tall else 0.0
		if hint.vertical_alignment == VERTICAL_ALIGNMENT_TOP:
			top = -1.0
		back.draw_style_box(box, Rect2((hint.size.x - wide) / 2.0 - 9.0, top - 1.0, wide + 18.0, tall + 2.0)))

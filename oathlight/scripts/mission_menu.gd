class_name MissionMenu
extends Control
## Feldzugskarte: die drehbare Welt. Wischen dreht sie, Antippen waehlt einen Wachturm.

signal chosen(index: int)
signal home
signal kindled(i: int) # ein Turm brennt zum ersten Mal: erst die Szene, dann die Karte
signal tale # Vorgeschichte noch einmal ansehen

const SLOP := 14.0

var wait := false # davor laeuft noch die Szene am Turm
var close_button := TitleButton.new("Weiterspielen", 17, "green", "play")
var home_button := TitleButton.new("Hauptmenü", 17, "grey", "door")
var tale_button := TitleButton.new("Prolog", 17, "violet", "book")
var play := TitleButton.new("Spielen", 22, "red", "swords")
var back := Medal.new("open")
var next := Medal.new("close")
var step := 0
var fine := 2 # Stufe des Reglers
var pixel := true # Pixel-Stil wie im Spiel
var world := WorldMap.new()
var _picture := TextureRect.new()
var _look := ShaderMaterial.new() # harte Pixel und abgestufte Farben
var _tags := Control.new()
var _head := Label.new()
var _title := Label.new()
var _brief := Label.new()
var _sky := Label.new()
var _card := PanelContainer.new()
var _tip := Label.new()
var _from := Vector2.INF # Beginn einer Wischgeste
var _at_from := 0.0
var _dragged := false
const PULL := 0.3 # dieser Anteil der Breite dreht die Welt um einen Turm
var _tour := -1.0 # Feuer entzuenden und zum naechsten Turm ziehen
var _tour_at := 0
var _ready_at: Array[bool] = [] # spielbare Tuerme, sonst laese jedes Bild die Datei


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(world)
	_picture.texture = world.get_texture()
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_look.shader = load("res://scripts/world_show.gdshader")
	_tags.draw.connect(_draw_tags)
	for c: Control in [_picture, _tags]:
		c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(c)
	var edge := MarginContainer.new()
	edge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: String in ["left", "right"]:
		edge.add_theme_constant_override("margin_" + side, 36)
	for side: String in ["top", "bottom"]:
		edge.add_theme_constant_override("margin_" + side, 14)
	add_child(edge)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	top.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	top.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	edge.add_child(top)
	for b: Plank in [home_button, tale_button, close_button]:
		b.custom_minimum_size = Vector2(150, 44)
		top.add_child(b)
	tale_button.pressed.connect(func() -> void: tale.emit())
	Hud.style(_tip, 15)
	_tip.text = "Wische, um die Welt zu drehen"
	var corner := VBoxContainer.new()
	corner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	corner.size_flags_vertical = Control.SIZE_SHRINK_END
	corner.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	edge.add_child(corner)
	corner.add_child(_tip)
	var turn := HBoxContainer.new()
	turn.mouse_filter = Control.MOUSE_FILTER_IGNORE
	turn.add_theme_constant_override("separation", 8)
	corner.add_child(turn)
	for b: Medal in [back, next]:
		b.hue = "blue"
		b.custom_minimum_size = Medal.FACE
		turn.add_child(b)
	back.pressed.connect(func() -> void: _go(step - 1))
	next.pressed.connect(func() -> void: _go(step + 1))
	_card.custom_minimum_size.x = 330
	_card.size_flags_horizontal = Control.SIZE_SHRINK_END
	_card.size_flags_vertical = Control.SIZE_SHRINK_END
	_card.add_theme_stylebox_override("panel", Slab.panel(0.95))
	edge.add_child(_card)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 5)
	_card.add_child(col)
	Hud.style(_head, 16)
	_head.add_theme_color_override("font_color", Color("9df08a"))
	Hud.style(_title, 22)
	_title.add_theme_color_override("font_color", Medal.SHINE)
	Hud.style(_brief, 15)
	Hud.style(_sky, 15)
	_sky.add_theme_color_override("font_color", Color("a9d4ff"))
	for l: Label in [_head, _title, _brief, _sky]:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 300
		col.add_child(l)
	col.add_child(play)
	play.pressed.connect(_set_out)
	close_button.pressed.connect(hide)
	home_button.pressed.connect(func() -> void: home.emit())
	visibility_changed.connect(func() -> void:
		world.render_target_update_mode = SubViewport.UPDATE_ALWAYS if is_visible_in_tree() else SubViewport.UPDATE_DISABLED)
	visible = false


## result ist der Ausgang der letzten Mission oder leer.
func open(result: String, running: bool) -> void:
	world.build()
	world.dress()
	world.cheer = -1.0
	_card.visible = true
	_head.text = result
	_head.visible = result != ""
	close_button.visible = running
	var lit: Array[bool] = []
	var ready: Array[bool] = []
	var done := 0
	for i in Story.BEACONS:
		var there := i < Story.PATH.size()
		lit.append(there and Lang.won(Story.PATH[i]))
		ready.append(there and Story.open(i))
		if lit[i] and done == i:
			done = i + 1
	world.show_state(lit, ready)
	_ready_at = ready
	_from = Vector2.INF
	var here := Story.PATH.find(Levels.current)
	var seen: int = Lang.read("feuer_gesehen", 0)
	if done > seen:
		Lang._store("feuer_gesehen", done)
		celebrate(done - 1)
		kindled.emit(done - 1)
	else:
		_tour = -1.0
		world.hero(mini(done, Story.BEACONS - 1))
		pick(here if running and here >= 0 else Story.next_step())
		world.at = step
	visible = true
	_process(0.0)


## Das neue Feuer flammt auf, dann zieht der Hauptmann zum naechsten Turm.
func celebrate(i: int) -> void:
	_tour_at = i
	_tour = 0.0
	pick(i)
	world.at = i
	world.burn(i, 0.0)
	world.hero(i)


func pick(i: int) -> void:
	step = i
	world.mark(i)
	back.disabled = i == 0
	next.disabled = i == Story.BEACONS - 1
	var ready := i < Story.PATH.size()
	play.disabled = not ready or not Story.open(i)
	_sky.visible = ready
	if ready:
		var l := Levels.LIST[Story.PATH[i]]
		_title.text = tr("Kapitel %d: %s") % [i + 1, tr(l["title"])]
		_brief.text = tr(l["brief"]) if Story.open(i) else tr("Entzünde zuerst den Turm davor.")
		_sky.text = tr(l.get("sky", "Klarer Himmel"))
		play.text = tr("Noch einmal spielen") if Lang.won(Story.PATH[i]) else tr("Spielen")
	else:
		_title.text = "%d. ???" % (i + 1)
		_brief.text = tr("Diesen Teil des Eidlands gibt es noch nicht. Der Feldzug wird weitergebaut.")
		play.text = tr("Spielen")
	_card.reset_size()


## Erst jubelt der Hauptmann, dann geht es zur Truppenwahl. Antippen kuerzt das ab.
func _set_out() -> void:
	if _tour >= 0.0:
		_end_tour()
	world.rally(step)
	_card.visible = false
	Sound.play("mut")


func _depart() -> void:
	world.cheer = -1.0
	_card.visible = true
	chosen.emit(Story.PATH[step])


func _go(i: int) -> void:
	if world.cheer >= 0.0:
		return
	if _tour >= 0.0:
		_end_tour()
	pick(clampi(i, 0, Story.BEACONS - 1))


## Stelle eines Turms auf dem Bildschirm
func spot(i: int) -> Vector2:
	return world.seen(i) * size


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if world.cheer >= 0.0:
			if e.pressed:
				_depart()
		elif e.pressed:
			_from = e.position
			_at_from = world.at
			_dragged = false
			if _tour >= 0.0:
				_end_tour()
				_at_from = world.at
		elif _from != Vector2.INF:
			if _dragged:
				# Schon ein kurzer Wisch dreht einen Turm weiter
				var was := roundi(_at_from)
				var now := roundi(world.at)
				var way: float = e.position.x - _from.x
				if now == was and absf(way) > size.x * 0.05:
					now -= int(signf(way))
				_from = Vector2.INF
				pick(clampi(now, 0, Story.BEACONS - 1))
			else:
				_from = Vector2.INF
				_tap(e.position)
	elif e is InputEventMouseMotion and _from != Vector2.INF:
		var way: float = e.position.x - _from.x
		_dragged = _dragged or absf(way) > SLOP
		if _dragged:
			world.at = clampf(_at_from - way / (size.x * PULL), -0.4, Story.BEACONS - 1)


func _tap(at: Vector2) -> void:
	var best := -1
	var reach := 52.0
	for i in Story.BEACONS:
		var d := spot(i).distance_to(at)
		if d < reach and world.in_front(i):
			reach = d
			best = i
	if best >= 0:
		pick(best)


func _end_tour() -> void:
	_tour = -1.0
	world.burn(_tour_at, 1.0)
	world.hero(mini(_tour_at + 1, Story.BEACONS - 1))
	pick(mini(_tour_at + 1, Story.BEACONS - 1))
	world.at = step


func _process(delta: float) -> void:
	if not is_visible_in_tree() or wait:
		return
	var win := get_window().size
	var grain := maxi(1, roundi(mini(win.x, win.y) / (380.0 * PixelView.FINE[fine]))) if pixel else 1
	var want := Vector2i((Vector2(win) / grain).ceil())
	if world.size != want:
		world.size = want
	_picture.material = _look if pixel else null
	_picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if pixel else CanvasItem.TEXTURE_FILTER_LINEAR
	if _tour >= 0.0:
		_tour += delta
		world.burn(_tour_at, smoothstep(0.5, 1.2, _tour))
		var k := smoothstep(1.7, 3.9, _tour)
		world.hero(_tour_at, k)
		world.at = _tour_at + k
		if _tour > 4.0:
			_end_tour()
	elif _from == Vector2.INF:
		world.at = lerpf(world.at, step, 1.0 - exp(-6.0 * delta))
	world.step(delta)
	if world.cheer > WorldMap.CHEER:
		_depart()
	_tags.queue_redraw()


## Nummern an den Tuermen
func _draw_tags() -> void:
	var font := get_theme_default_font()
	for i in Story.BEACONS:
		if not world.in_front(i):
			continue
		var there := i < Story.PATH.size()
		var on := i == step
		var p := spot(i) + Vector2(0, 34.0 if on else 28.0)
		var r := 15.0 if on else 11.5
		var fill: Color = Medal.SHINE if on else (Medal.PALE if _ready_at[i] else Color("8f8ca6"))
		_tags.draw_circle(p, r, Medal.DARK, true, -1.0, true)
		_tags.draw_circle(p, r - 2.0, fill, true, -1.0, true)
		_tags.draw_string(font, p + Vector2(-20, r * 0.42), str(i + 1) if there else "?", HORIZONTAL_ALIGNMENT_CENTER, 40, int(r * 1.35), Medal.DARK)

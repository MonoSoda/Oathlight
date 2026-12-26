class_name Veil
extends CanvasLayer
## Ladebildschirm: Neun Eidfeuer gehen nacheinander an, darunter ein Hinweis.
## Haengt an der Wurzel und uebersteht so den Wechsel der Karte.

const FIRES := 9
const TIPS := [
	"Aus dem Wald heraus trifft der erste Schlag besonders hart. Lauert dem Feind dort auf.",
	"Im selben Wald seht ihr einander. Von draußen bleibt verborgen, wer darin wartet, bis ein Trupp hineingeht.",
	"Jedes eroberte Dorf gibt dir Platz für drei weitere Trupps.",
	"Erst wenn die Leiste rot ist, fallen Leute. Zieh den Trupp vorher zurück.",
	"Von einer Anhöhe sehen und schießen deine Truppen weiter.",
	"Speerträger sind stark gegen Oger und andere große Gegner.",
	"Mit einem Doppeltipp auf das Ziel rennt der Trupp dorthin.",
	"Kleine Steintürme abseits der Straßen verraten geheime Wege.",
	"Mit „Verteidigen“ bewachen deine Trupps ein Dorf, eine Brücke oder andere Trupps.",
	"Heiler versorgen Verletzte. Gefallene holt nur der Erwecker zurück.",
	"Wo Tarin kämpft, schlagen auch die Trupps in Tarins Nähe härter zu.",
]

static var _it: Veil

var part := 0.0 # so weit ist geladen
var _shown := 0.0
var _clock := 0.0
var _last := 0
var _going := -1.0
var _box := Control.new()
var _fires := Control.new()
var _name := Label.new()
var _tip := Label.new()


## In Testlaeufen stoert er nur, ausser mit --laden.
static func wanted(tree: SceneTree) -> bool:
	var args := OS.get_cmdline_user_args()
	return tree.get_script() == null and ("--test" not in args or "--laden" in args)


## Legt den Bildschirm ueber alles, oder nimmt den, der schon da ist.
static func over(tree: SceneTree, title := "") -> Veil:
	if not is_instance_valid(_it) or _it._going >= 0.0:
		if is_instance_valid(_it):
			_it.queue_free()
		_it = Veil.new()
		tree.root.add_child.call_deferred(_it)
	_it._name.text = title
	return _it


static func up() -> bool:
	return is_instance_valid(_it) and _it._going < 0.0


func _init() -> void:
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS
	var back := ColorRect.new()
	back.color = Color("150c2e")
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(back)
	_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_box.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_box)
	var land := Control.new()
	land.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	land.mouse_filter = Control.MOUSE_FILTER_IGNORE
	land.draw.connect(_draw_land.bind(land))
	_box.add_child(land)
	var art := _fires
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.draw.connect(_draw_fires.bind(art))
	_box.add_child(art)
	for l: Label in [_name, _tip]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		l.set_anchors_preset(Control.PRESET_FULL_RECT)
		_box.add_child(l)
	Hud.style(_name, 34)
	_name.add_theme_color_override("font_color", Color("ffdf8a"))
	_name.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_name.anchor_bottom = 0.34
	Hud.style(_tip, 20)
	_tip.anchor_top = 0.7
	_tip.anchor_left = 0.14
	_tip.anchor_right = 0.86
	_tip.text = TranslationServer.translate(TIPS.pick_random())
	_last = Time.get_ticks_msec()


func _enter_tree() -> void:
	get_window().content_scale_factor = Hud.zoom(get_window()) # beim Start gibt es noch keine Bedienung, die das tut


## Zwei gezeichnete Bilder, dann deckt er sicher alles zu.
func covered() -> void:
	if not is_inside_tree():
		await tree_entered
	for i in 3: # process_frame kommt vor dem Zeichnen
		await get_tree().process_frame


## Erst ein paar Bilder der neuen Karte darunter zeichnen lassen, dort baut die Grafik ihre Farben auf.
func lift() -> void:
	part = 1.0
	for i in 5:
		await get_tree().process_frame
	_going = 0.0
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	# Eigene Uhr: Nach einem Stocken soll nichts springen
	var now := Time.get_ticks_msec()
	var step := minf((now - _last) / 1000.0, 0.05)
	_last = now
	_clock += step
	_shown = move_toward(_shown, part, step * (6.0 if part >= 1.0 else 1.6))
	if _going >= 0.0:
		_going += step
		_box.modulate.a = 1.0 - smoothstep(0.0, 0.35, _going)
		if _going > 0.35:
			queue_free()
			return
	_fires.queue_redraw()


## Nachthimmel, Berge und der Kamm mit den neun Feuern. Wird nur einmal gezeichnet.
func _draw_land(on: Control) -> void:
	var w := on.size.x
	var t := on.size.y
	var low := t * 0.56 + 24.0
	var high := Color("120a2c")
	var glow := Color("5a2c6e")
	on.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(w, 0), Vector2(w, low), Vector2(0, low)]), PackedColorArray([high, high, glow, glow]))
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for i in 130:
		var at := Vector2(rng.randf() * w, pow(rng.randf(), 1.4) * low * 0.85).snapped(Vector2(2, 2))
		var big := 4.0 if rng.randf() < 0.08 else 2.0
		on.draw_rect(Rect2(at, Vector2(big, big)), Color(Color("fff0d0").lerp(Color("b8c8ff"), rng.randf()), rng.randf_range(0.25, 0.9)))
	# Zwei Reihen Berge, davor der Kamm im gleichen Bogen wie die Feuerschalen
	for row: Array in [[0.42, 0.10, 74.0, Color("3a2058")], [0.49, 0.07, 52.0, Color("2a1746")]]:
		var hills := PackedVector2Array([Vector2(0, low + 30)])
		var x := -20.0
		var up := true
		while x < w + 80.0:
			hills.append(Vector2(clampf(x, 0, w), t * (row[0] + row[1] * (rng.randf_range(-0.6, 0.0) if up else rng.randf_range(0.4, 0.8)))))
			up = not up
			x += rng.randf_range(0.6, 1.1) * row[2]
		hills.append(Vector2(w, low + 30))
		on.draw_colored_polygon(hills, row[3])
	var gap := minf(w * 0.075, 78.0)
	var ridge := PackedVector2Array([Vector2(0, t)])
	for i in 41:
		var x := w * i / 40.0
		var far := absf(x - w / 2.0) / gap
		ridge.append(Vector2(x, low - 2.0 - 10.0 * cos(minf(far, 5.0) * 0.36) + maxf(far - 5.0, 0.0) * 9.0 + rng.randf_range(0.0, 3.0)))
	ridge.append(Vector2(w, t))
	on.draw_colored_polygon(ridge, Color("150b2a"))


func _draw_fires(on: Control) -> void:
	var mid := on.size * Vector2(0.5, 0.56)
	var gap := minf(on.size.x * 0.075, 78.0)
	for i in FIRES:
		var at := mid + Vector2((i - (FIRES - 1) / 2.0) * gap, 0)
		at.y -= 10.0 * cos((i - 4) * 0.36) # leicht im Bogen
		var lit := clampf(_shown * FIRES - i, 0.0, 1.0)
		var s := gap / 78.0
		if lit > 0.0:
			for k in 4:
				on.draw_circle(at - Vector2(0, 22) * s, (44.0 - k * 9.0) * s * (0.6 + 0.4 * lit), Color(1.0, 0.5, 0.15, 0.05 * lit))
			for q: Array in [[1.0, Color("f0501c")], [0.68, Color("ff941c")], [0.36, Color("fff0a0")]]:
				_flame(on, at - Vector2(0, 3) * s, 52.0 * s * q[0] * (0.25 + 0.75 * lit), i * 1.7 + q[0], q[1])
		# Feuerschale
		var bowl := Color("8f6a2c").lerp(Color("f2b62c"), lit)
		on.draw_colored_polygon(PackedVector2Array([at + Vector2(-19, -4) * s, at + Vector2(19, -4) * s, at + Vector2(11, 9) * s, at + Vector2(-11, 9) * s]), bowl)
		on.draw_colored_polygon(PackedVector2Array([at + Vector2(-4, 9) * s, at + Vector2(4, 9) * s, at + Vector2(9, 24) * s, at + Vector2(-9, 24) * s]), bowl.darkened(0.35))


func _flame(on: Control, at: Vector2, tall: float, seed: float, col: Color) -> void:
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for n in 7:
		var t := n / 6.0
		var wide := tall * 0.3 * sin(PI * minf(t * 0.8 + 0.22, 1.0)) * (1.0 - t * 0.35)
		var sway := sin(_clock * 7.0 + seed * 3.0 - t * 4.0) * tall * 0.1 * t
		var p := at + Vector2(sway, -tall * t * (1.0 + 0.08 * sin(_clock * 11.0 + seed * 5.0)))
		if n == 6:
			left.append(p)
		else:
			left.append(p - Vector2(wide, 0))
			right.append(p + Vector2(wide, 0))
	right.reverse()
	left.append_array(right)
	on.draw_colored_polygon(left, col)

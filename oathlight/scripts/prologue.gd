class_name Prologue
extends CanvasLayer
## Vorgeschichte als Film in 3D (prologue_film.gd) mit Balken oben und unten. Laeuft beim ersten Start der Kampagne,
## spaeter ueber die Karte. Ein Tipp geht weiter, "Ueberspringen" beendet alles.

signal finished

const FADE := 0.55
const LOW := 88.0 # unterer Balken mit dem Text
const TOP := 40.0
const NAME_AT := 10.2 # in der letzten Szene erscheint der Name des Spiels
# secs: Die Schnitte passen zur Musik (audio/prolog_*.ogg), am Ende klingt sie aus
const SCENES := [
	{"secs": 9.5, "text": "Vor zweihundert Jahren schworen die Völker einander einen Eid. Neun Feuer sollten das Land beschützen."},
	{"secs": 7.5, "text": "Wer im Turm wacht, wird abgelöst. Von diesem Versprechen lebte jede Flamme."},
	{"secs": 7.0, "text": "Am Rand der Welt hielt einer die Wache, treuer als alle anderen. Im Tal unter ihm lebte seine Familie."},
	{"secs": 7.0, "text": "Dann kam ein Heer über das Eis. Er rief um Hilfe und blieb am Feuer, wie er es geschworen hatte."},
	{"secs": 7.5, "text": "Niemand kam. Eines Nachts löschte er sein Feuer selbst. Um den Turm wuchs eine Festung, und alle neun erloschen."},
	{"secs": 7.5, "text": "Er ging zu allen, die der Bund im Stich gelassen hatte. Sie nennen ihn Vharoth, und sie folgen ihm."},
	{"secs": 7.0, "text": "Nachbarn wurden zu Feinden. Dorf um Dorf ging in Flammen auf."},
	{"secs": 15.5, "text": "Doch Hauptmann Tarin stellte sich ihnen entgegen. Er hob die Fackel auf, und mit ihr den alten Eid."},
]
## Nach einem Sieg springt das Feuer dieses Kapitels an, siehe Kindling
const FIRES := [
	{"secs": 12.5, "text": "Das erste Feuer brennt wieder. Am Grauen Fluss sehen die Menschen zum ersten Mal seit Langem nach oben."},
	{"secs": 12.5, "text": "Das zweite Feuer brennt. Über Krummbach reißt der Regen auf, und in den Hütten wird es hell."},
	{"secs": 12.5, "text": "Das dritte Feuer brennt. Die Kristalle tragen sein Licht bis hinauf in die Berge."},
	{"secs": 12.5, "text": "Das vierte Feuer brennt. Selbst im ersten Frost bleibt die Wacht nicht länger dunkel."},
	{"secs": 12.5, "text": "Das fünfte Feuer brennt. Sein Schein fällt durch die Kronen, und der alte Wald atmet auf."},
	{"secs": 12.5, "text": "Das sechste Feuer brennt. Tief im Aschenhorn antworten ihm die Essen der Zwerge."},
	{"secs": 12.5, "text": "Das siebte Feuer brennt. Über das weiße Salz sieht man es zwei Tagesreisen weit."},
	{"secs": 12.5, "text": "Das achte Feuer brennt. Nun fehlt nur noch eines. Seines."},
	{"secs": 12.5, "text": "Das neunte Feuer brennt. Die Mauern sinken, und übrig bleibt, was hier immer stand: ein Turm mit einem Licht."},
]
const SWELL := 53.0 # ab hier traegt die Musik des Prologs die Szene

var step := 0
var scenes: Array = SCENES
var tower := -1 # Feuer, das gerade entzuendet wird, sonst -1: der ganze Prolog
var skip := TitleButton.new("Überspringen", 16, "grey")
var _t := 0.0
var _hold := 0.0
var _clock := 0.0
var _page := Control.new()
var _text := Label.new()
var _more := Label.new()
var film: PrologueFilm
var _screen := ColorRect.new()
var _show_mat := ShaderMaterial.new()
var _name := TitleName.new()
var _drawn := 0 # Bilder, die in dieser Szene schon gezeichnet sind
var _cut := 0.0 # die Musik beginnt erst, wenn das erste Bild steht


func _ready() -> void:
	layer = 6
	_page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_page.mouse_filter = Control.MOUSE_FILTER_STOP
	_page.gui_input.connect(_tapped)
	_page.draw.connect(_draw_page)
	add_child(_page)
	_show_mat.shader = load("res://scripts/title_glow.gdshader")
	_screen.material = _show_mat
	_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page.add_child(_screen)
	_page.add_child(_name)
	Hud.style(_text, 21)
	_text.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Hud.style(_more, 14)
	_more.text = "Tippen: weiter"
	_more.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	for l: Label in [_text, _more]:
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_page.add_child(l)
	skip.custom_minimum_size = Vector2(170, 44)
	skip.pressed.connect(finish)
	_page.add_child(skip)
	visible = false


## Beim allerersten Mal von selbst
static func due() -> bool:
	return not Lang.read("prolog", false) and not "--test" in OS.get_cmdline_user_args()


func play() -> void:
	Lang._store("prolog", true)
	tower = -1
	scenes = SCENES
	_begin()


## Kurze Szene nach dem Sieg: Feuer i brennt wieder
func kindle(i: int) -> void:
	tower = i
	scenes = [FIRES[i]]
	_begin()


func _begin() -> void:
	visible = true
	_clock = 0.0
	_shoot()
	_show(0)


## Baut den Film. Er besteht nur, solange der Prolog laeuft.
func _shoot() -> void:
	if film:
		film.queue_free()
	if tower < 0:
		film = PrologueFilm.new()
	else:
		film = Kindling.new()
		(film as Kindling).chapter = tower
	add_child(film)
	film.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_show_mat.set_shader_parameter("view", film.get_texture())
	film.make(Gfx.stored())


func finish() -> void:
	if not visible:
		return
	visible = false
	if film:
		film.queue_free()
		film = null
	Sound.hush()
	Sound.loop("feuer", 0.0)
	finished.emit()


func _show(i: int) -> void:
	if i >= scenes.size():
		finish()
		return
	step = i
	_t = 0.0
	_drawn = 0
	_text.text = tr(scenes[i]["text"])
	Sound.voice("chronik", _text.text)
	_hold = maxf(scenes[i]["secs"], Sound.left() + 0.5)
	_place()


func _tapped(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed and _t > 0.3:
		_show(step + 1)
		if visible:
			_tune()


func _tune() -> void:
	var at := 0.0 if tower < 0 else SWELL
	for i in step:
		at += scenes[i]["secs"]
	Sound.seek("prolog", at + _t)


func _process(delta: float) -> void:
	if not visible:
		return
	_clock += delta
	if not film.ready_for(step): # der Ort wird noch gebaut, solange bleibt es dunkel und der Text laeuft
		film.hurry = true
		film.render_target_update_mode = SubViewport.UPDATE_DISABLED
		_cut = 1.0
		_place()
		return
	if _drawn < 3: # die ersten Bilder zaehlen nicht, sie laden Farben und Netze
		delta = 0.0
		_drawn += 1
	elif _cut > 0.0:
		_cut = 0.0
		_tune()
	film.hurry = false
	_t += delta
	if _t > _hold:
		_show(step + 1)
		return
	film.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_place()
	film.roll(step, _t, clampf(_t / _hold, 0.0, 1.0), delta)
	film.dress_show(_show_mat)


## So fein wie das Titelbild: Pixel und Grafikstufe aus den Optionen
func _fit(room: Vector2) -> void:
	var dotted: bool = Lang.read("pixel", true)
	var win := Vector2(get_window().size)
	var grain := 1.0 if film.level > 0 else 1.4
	if dotted:
		var fine: int = Lang.read("feinheit", 2)
		grain = maxf(1.0, minf(win.x, win.y) / (300.0 * (PixelView.FINE[fine] if Looks.now != Looks.WILDS else 1.9 * PixelView.WILD_FINE[fine])))
	if film.crisp == dotted:
		film.crisp = not dotted
	film.shade(Lang.read("schatten", true))
	var part := win * room / _page.size
	grain = maxf(grain, sqrt(part.x * part.y / TitleScene.DOTS[film.level]))
	var want := Vector2i((part / grain).ceil()).max(Vector2i(8, 8))
	if film.size != want:
		film.size = want
	_show_mat.set_shader_parameter("dots", float(dotted))


func _place() -> void:
	var s := _page.size
	var wide := minf(s.x - 90.0, 820.0)
	_text.position = Vector2((s.x - wide) / 2.0, s.y - LOW + 14.0)
	_text.size = Vector2(wide, 58)
	_text.visible_ratio = Sound.shown()
	_more.size = Vector2(220, 20)
	_more.position = Vector2(s.x - 245.0, s.y - 22.0)
	skip.position = Vector2(s.x - skip.size.x - 24.0, 24.0)
	var room := Vector2(s.x, s.y - LOW - TOP)
	_screen.position = Vector2(0, TOP)
	_screen.size = room
	if film and s.x > 1.0:
		_fit(room)
	# Weich ein und aus, nach der letzten Szene ganz langsam
	var last := step == scenes.size() - 1
	var light := minf(_t / FADE, (_hold - _t) / (1.6 if last else FADE * 0.6))
	_screen.modulate = Color(1, 1, 1, clampf(light, 0.0, 1.0) if film and film.ready_for(step) and _drawn > 2 else 0.0)
	var grow := minf(room.x * 0.62 / _name.custom_minimum_size.x, room.y * 0.34 / _name.custom_minimum_size.y)
	_name.visible = last and tower < 0 and _t > NAME_AT
	_name.size = _name.custom_minimum_size
	_name.scale = Vector2.ONE * grow
	_name.position = Vector2((s.x - _name.size.x * grow) / 2.0, TOP + room.y * 0.10).round()
	_name.modulate.a = clampf(minf((_t - NAME_AT) / 1.4, (_hold - _t) / 1.2), 0.0, 1.0)
	_page.queue_redraw()


func _draw_page() -> void:
	_page.draw_rect(Rect2(Vector2.ZERO, _page.size), Color.BLACK)

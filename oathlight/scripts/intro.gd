class_name Intro
extends CanvasLayer
## Anfang einer Mission: schwarze Karte mit Kapitel und Ort, danach Szenen auf der echten Karte.
## Darsteller ziehen durchs Bild, die Kamera faehrt mit, Erzaehler und Figuren sprechen dazu.
## Ein Tipp geht weiter, "Ueberspringen" beendet alles. Zuletzt gleitet die Kamera ins Spiel.

signal finished
signal says(who: String, text: String, mood: String) # leerer Text: still sein

const CARD := 5.0 # Sekunden fuer die Kapitelkarte
const PACE := 15.0 # gelesene Zeichen je Sekunde
const FADE := 0.28 # Abblende vor und Aufblende nach einem Schnitt
const LEAVE := 1.5 # so lange gleitet die Kamera am Ende ins Spiel
const WHO := {
	"chronik": ["Aus der Eidchronik", ""],
	"tarin": ["Tarin Wehrfeld (Hauptmann)", "tarin"],
	"aldwin": ["Aldwin (Stimme im Feuer)", ""],
	"soldat": ["Bote des Bundes", "soldat"],
	"bote": ["Falk (Bote)", "falk"],
	"tier": ["Fennik Langspur (Späher)", "fennik"],
	"sileth": ["Sileth vom Haus Silberlaub", "sileth"],
	"ysmeth": ["Ysmeth Halblicht (Generalin)", "ysmeth"],
	"odrun": ["Odrun Kettengrund", "odrun"],
	"rauna": ["Rauna Grauwind", "rauna"],
	"urshka": ["Urshka Breitnarbe (Generalin)", "urshka"],
	"qarrith": ["Qarrith (Dämon)", "qarrith"],
	"vharoth": ["Vharoth (der letzte Wächter)", "vharoth"],
	"waechter": ["Vharoth", "vharoth_frei"],
	"merrowin": ["Merrowin der Zähler (General)", "merrowin"],
	"pikk": ["Pikk (Häuptling von Krummbach)", "pikk"],
	"zwerg": ["Dagna (Grubenmeisterin)", "dagna"],
}

## Kamerafahrt ueber die gemalten Bilder, wie in art/prolog/film.json
const PICTURES := {
	"das_auge": {"von": [300, 116], "bis": [300, 104], "fahrt": 7.0},
	"ausbruch": {"von": [300, 128], "bis": [300, 100], "fahrt": 4.0},
	"heimsuchung": {"von": [300, 100], "bis": [300, 110], "fahrt": 6.0},
	"opfer": {"von": [296, 110], "bis": [300, 98], "fahrt": 2.6},
	"gebannt": {"von": [300, 100], "bis": [300, 112], "fahrt": 6.0},
}
var cam: CameraRig
var terrain: Terrain
var sight: Sight
var skip := TitleButton.new("Überspringen", 16, "grey")
var daylight: Daylight
var scored := false # die Szene bringt ihre eigene Musik mit
var step := -2 # -1 ist die Kapitelkarte
var actors: Array[Squad] = [] # nur fuer die Szenen, gehoeren nicht zum Spiel
var _cast := {} # Szene -> Darsteller
var _card: Dictionary = {}
var _shots: Array = []
var _t := 0.0
var _hold := 0.0
var _clock := 0.0
var _leaving := false
var _from := Vector4.ZERO # Ort, Abstand, Schwenk
var _to := Vector4.ZERO
var _bars := Control.new()
var paint := Painting.new() # gemaltes Bild statt der Karte
var _text := Label.new()
var _who := Label.new()
var _more := Label.new()
var _face := TextureRect.new()
var _mark := Control.new()
var _title := Control.new()
var _open := 0.0
var _home := Vector4.ZERO # dorthin kehrt die Kamera zurueck


func _ready() -> void:
	layer = 5
	var all := Control.new()
	all.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	all.gui_input.connect(_tapped)
	add_child(all)
	paint.visible = false
	all.add_child(paint)
	for c: Control in [_mark, _title, _bars]:
		c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		all.add_child(c)
	_bars.draw.connect(_draw_bars)
	_mark.draw.connect(_draw_mark)
	_title.draw.connect(_draw_title)
	Hud.style(_who, 15)
	_who.add_theme_color_override("font_color", Medal.SHINE)
	Hud.style(_text, 20)
	_text.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING # Zeilen springen beim Einlaufen nicht
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	Hud.style(_more, 14)
	_more.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	Faces.frame(_face)
	_face.size = Vector2(78, 78)
	for l: Control in [_who, _text, _more, _face]:
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		all.add_child(l)
	skip.custom_minimum_size = Vector2(170, 44)
	skip.pressed.connect(finish)
	all.add_child(skip)
	visible = false


## Szenen aus Story.opening. from und to: Ort, Abstand, Schwenk. follow: Kamera haengt am ersten
## Darsteller. Ohne text laeuft der letzte Satz ueber den Schnitt weiter.
## Ohne Kapitelkarte ist es eine Szene mitten im Spiel, danach geht es an derselben Stelle weiter.
func play(card: Dictionary, shots: Array) -> void:
	_clear()
	scored = shots.any(func(s: Dictionary) -> bool: return s.has("song"))
	_home = Vector4(terrain.start.x, terrain.start.y, 50.0, 0.0) if not card.is_empty() else Vector4(cam.target.x, cam.target.z, cam.dist, 0.0)
	_card = card
	_shots = shots
	paint.open([], shots.filter(_painted).map(_picture)) # schon im Hintergrund laden
	step = -1
	_open = 0.0
	_t = 0.0
	_clock = 0.0
	_leaving = false
	_hold = CARD
	_text.text = ""
	visible = true
	_veil(shots)
	for i in shots.size():
		_cast[i] = []
		if not shots[i].get("follow", false):
			for spot: Vector4 in [shots[i]["from"], shots[i]["to"]]:
				sight.shown.append(Vector3(spot.x, spot.y, 64.0))
		for spot: Vector2 in shots[i].get("show", []):
			sight.shown.append(Vector3(spot.x, spot.y, 64.0))
		for c: Dictionary in shots[i].get("cast", []):
			var s := Squad.new()
			cam.get_parent().add_child(s)
			s.setup(terrain, c["kind"], c["at"], c.get("face", 0.0))
			if c.has("men"):
				s.men = c["men"]
				s.hp = s.cap()
				s.restored()
			if c.get("beast", false):
				s.skill_t = 99.0 # Rauna in Wolfsform
				s.restored()
			s.seen = true
			if s.halo:
				s.halo.visible = false # im Film stoert der Ring
			sight.shown.append(Vector3(s.pos.x, s.pos.y, 64.0))
			s.hidden = c.get("lurk", false)
			s.fighting = c.get("fight", false)
			s.pace = c.get("pace", 1.0)
			if c.get("lamp", false):
				s.add_child(_lamp())
			s.visible = false
			s.set_meta("stay", c.get("stay", false))
			if c.has("way"):
				s.path = PackedVector2Array(c["way"])
				sight.shown.append(Vector3(s.path[-1].x, s.path[-1].y, 64.0))
				if c.has("look"):
					var gaze: Vector2 = c["look"] - s.path[-1]
					s.stand_yaw = atan2(gaze.x, gaze.y)
			actors.append(s)
			_cast[i].append(s)
	_aim(0, 0.0)
	if card.is_empty():
		_next()
		_veil.call_deferred(shots) # der Kampf hat in diesem Bild noch alle gezeigt


## Wer in den Szenen mitspielt, darf nicht noch einmal als echter Trupp danebenstehen.
func _veil(shots: Array) -> void:
	for s: Node in get_tree().get_nodes_in_group("squads"):
		if s is not Squad or s in actors:
			continue
		if s.halo:
			s.halo.visible = false # im Film stoert der Ring
		if s.side == Squad.EVIL:
			s.visible = false # die echte Horde verraet sich noch nicht
		elif s.kind == "herald" or s.kind in Squad.PALS or s.kind in ["urshka", "captain", "hare"]:
			s.visible = s.inside == null and not shots.any(func(shot: Dictionary) -> bool: return shot.get("cast", []).any(func(c: Dictionary) -> bool: return c["kind"] == s.kind)) # sonst waere er doppelt da
		elif shots.any(func(shot: Dictionary) -> bool: return shot.get("solo", false)):
			s.visible = false


## Warmer Schein einer Laterne, die eine Figur bei sich hat
func _lamp() -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = Vector3(0.8, 2.2, 1.2)
	l.light_color = Color("ffc060")
	l.light_energy = 0.9
	l.omni_range = 10.0
	l.shadow_enabled = false
	return l


func _clear() -> void:
	for s in actors:
		if is_instance_valid(s):
			s.queue_free()
	actors.clear()
	_cast.clear()


func finish() -> void:
	if not visible:
		return
	visible = false
	paint.close()
	says.emit("", "", "")
	_clear()
	for s: Node in get_tree().get_nodes_in_group("squads"):
		if s is Squad:
			s.act(Squad.REST)
			s.show_yaw = NAN
		if s is Squad and s.halo:
			s.halo.visible = true
		if s is Squad and (s.kind == "herald" or s.kind in Squad.PALS or s.kind in ["urshka", "captain"]):
			s.visible = s.inside == null
		elif s is Squad and s.side == Squad.GOOD:
			s.visible = s.inside == null
	sight.shown.clear()
	cam.swing = 0.0
	cam.lean = 0.0
	cam.dist = _home.z
	cam.look_to(Vector2(_home.x, _home.y))
	finished.emit()


static func _painted(s: Dictionary) -> bool:
	return s.has("paint")


static func _picture(s: Dictionary) -> Dictionary:
	return {"bild": s["paint"], "ab": 0.0}.merged(PICTURES[s["paint"]])


func _next() -> void:
	step += 1
	if step >= _shots.size():
		_leave()
		return
	var s: Dictionary = _shots[step]
	_t = 0.0
	if _painted(s):
		paint.open([_picture(s)])
	if s.has("song"):
		Sound.music(s["song"])
	_veil(_shots)
	for i: int in _cast:
		for a: Squad in _cast[i]:
			if i < step and a.get_meta("stay") and not a.path.is_empty():
				_arrive(a) # wer weitertippt, soll nicht auf ihn warten muessen
			# Tritt dieselbe Figur spaeter neu auf, geht die alte, sonst stuenden zwei ineinander
			var anew := range(i + 1, step + 1).any(func(k: int) -> bool: return _cast[k].any(func(b: Squad) -> bool: return b.kind == a.kind))
			a.visible = i == step or (i < step and a.get_meta("stay") and not anew)
	if s.has("text"):
		_text.text = tr(s["text"])
		var who: Array = WHO[s.get("who", "chronik")]
		_who.text = tr(who[0])
		var mien: String = s.get("mien", Faces.BY_MOOD.get(s.get("mood", ""), ""))
		_face.texture = Faces.of(who[1], mien) if who[1] != "" else null
		_face.queue_redraw()
		_direct(s.get("who", "chronik"), mien, s)
		_hold = maxf(3.2, _text.text.length() / PACE + 1.4)
		# Geht der Satz ueber mehrere Bilder, teilen sie sich seine Zeit
		var parts := 1
		while step + parts < _shots.size() and not _shots[step + parts].has("text"):
			parts += 1
		_hold = maxf(_hold / parts, 3.2)
		says.emit(s.get("who", "chronik"), _text.text, s.get("mood", ""))
		_hold = maxf(_hold, (Sound.left() + 1.6) / parts) # erst ausreden lassen, dann noch Zeit zum Lesen
	_hold = maxf(_hold, s.get("secs", 0.0))
	_aim(step, 0.0)


const PLAYS := {"tarin": ["captain", "vorleser", "wache"], "waechter": ["vharoth_frei"], "pikk": ["haeuptling"]}
const BY_MIEN := {"": Squad.TALK, "froh": Squad.LAUGH, "zorn": Squad.RAGE, "trauer": Squad.GRIEF, "staunt": Squad.SHOCK, "denkt": Squad.THINK}
var _voice_of: Squad
var _still := false # der Sprecher ist fertig


## Hauptfiguren, die gerade im Bild stehen: Darsteller und echte Helden
func _stars() -> Array[Squad]:
	var out: Array[Squad] = []
	for s: Node in get_tree().get_nodes_in_group("squads"):
		if s is Squad and s.visible and s.star() >= 0:
			out.append(s)
	return out


## Regie: Der Sprecher bekommt eine Geste zur Miene, alle anderen schauen hin.
## does in einer Zeile gibt einzelnen Figuren eine eigene: {"captain": Squad.GRIEF}
func _direct(who: String, mien: String, s: Dictionary) -> void:
	var folk := _stars()
	var does: Dictionary = s.get("does", {})
	_voice_of = null
	_still = false
	for a in folk:
		if a.kind in PLAYS.get(who, [who]) and (_voice_of == null or a in actors):
			_voice_of = a
	for a in folk:
		# Wer im Heer steht, blickt zum Feind und spraeche sonst mit dem Ruecken zur Kamera
		a.show_yaw = s["from"].w * 0.5 + 0.3 if a == _voice_of and a not in actors and s.has("from") else NAN
		if a.kind in does:
			a.act(does[a.kind])
		elif a == _voice_of:
			var what: int = s.get("act", Squad.CALL if s.get("mood", "") == "ruft" else BY_MIEN[mien])
			a.act(what, 1.0, 1.6 if what in [Squad.LAUGH, Squad.SHOCK, Squad.BOW, Squad.CALL] else INF)
		elif _voice_of and a.pos.distance_to(_voice_of.pos) < 30.0:
			var to := _voice_of.pos - a.pos
			var off := angle_difference(a.yaw, atan2(to.x, to.y))
			a.act(Squad.HEED_LEFT if off > 0.0 else Squad.HEED_RIGHT, absf(off) / 1.1)
		else:
			a.act(Squad.REST)


## Nach dem Lachen oder Erschrecken wird weitergeredet, nach dem letzten Wort kommen die Haende zur Ruhe.
func _follow() -> void:
	if not is_instance_valid(_voice_of) or _still:
		return
	if Sound.shown() >= 1.0 and _t > 1.0:
		_still = true
		if _voice_of._act_next in [Squad.TALK, Squad.RAGE, Squad.REST]:
			_voice_of.act(Squad.REST)
	elif _voice_of._act_next == Squad.REST:
		_voice_of.act(Squad.TALK)


## Wer noch unterwegs ist, steht nach dem Schnitt an seinem Platz.
func _arrive(a: Squad) -> void:
	var last := a.path[-1] - (a.path[-2] if a.path.size() > 1 else a.pos)
	a.pos = a.path[-1]
	a.path.clear()
	a.marching = false
	a.yaw = a.stand_yaw if not is_nan(a.stand_yaw) else atan2(last.x, last.y)
	for i in a._men.size():
		a._men[i] = a._slot(i)
		a._yaws[i] = a.yaw
	a.restored()


## Letztes Bild vorbei: Balken weg, Kamera gleitet auf die eigene Truppe.
func _leave() -> void:
	_leaving = true
	step = _shots.size() - 1
	_from = Vector4(cam.target.x, cam.target.z, cam.dist, cam.swing)
	_to = _home
	_t = 0.0
	says.emit("", "", "")


func _tapped(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed and _t > 0.3 and not _leaving:
		# Ein Tipp springt zum naechsten Satz, nicht nur zum naechsten Bild
		while step + 1 < _shots.size() and step >= 0 and not _shots[step + 1].has("text"):
			step += 1
		_next()


func _aim(i: int, part: float) -> void:
	var s: Dictionary = _shots[i]
	if s.has("hour") and daylight: # Tageszeit von bis, 0 = Morgen, 0.6 = Abend, 0.8 = Nacht
		daylight.clock = lerpf(s["hour"][0], s["hour"][1], part) * Daylight.DAY
		daylight.step(0.0)
	var v: Vector4 = s["from"].lerp(s["to"], smoothstep(0.0, 1.0, part) * 0.5 + part * 0.5)
	if s.get("follow", false) and not _cast[i].is_empty():
		var lead: Squad = _cast[i][0]
		v.x += lead.pos.x
		v.y += lead.pos.y
	_put(v, 13.0, 1.0 if part == 0.0 else 0.0)


func _put(v: Vector4, lean: float, jump := 0.0) -> void:
	cam.swing = v.w
	cam.lean = lean
	cam.dist = v.z
	var h := maxf(terrain.height(v.x, v.y), 0.0)
	cam.target = Vector3(v.x, lerpf(cam.target.y, h, maxf(jump, 1.0 - exp(-3.0 * get_process_delta_time()))), v.y)
	cam.apply()


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	_clock += delta
	Squad.tell_time(_clock)
	for i: int in _cast:
		for a: Squad in _cast[i]:
			if a.visible:
				a._settled = a._settled and a.path.is_empty() and not a.fighting
				a.step(delta)
	for a in _stars():
		if a not in actors:
			a.pose(delta)
	_follow()
	if _leaving:
		var on := smoothstep(0.0, 1.0, _t / LEAVE)
		_open = 1.0 - on
		_put(_from.lerp(_to, on), 13.0 * (1.0 - on))
		if _t >= LEAVE:
			finish()
			return
	else:
		if step >= 0:
			_open = move_toward(_open, 0.0 if _shots[step].has("credits") else 1.0, delta * 1.8)
		if _t > _hold:
			_next()
		if step >= 0 and not _leaving:
			_aim(step, clampf(_t / _hold, 0.0001, 1.0))
	_arrange()


func _arrange() -> void:
	var size := _bars.size
	var low := _low()
	var face: bool = _face.texture != null and not _leaving and step >= 0 and not _shots[step].has("credits")
	var wide := minf(size.x - 90.0, 860.0) - (92.0 if face else 0.0)
	var left := (size.x - wide + (92.0 if face else 0.0)) / 2.0
	var talk: bool = step >= 0 and not _leaving and not _shots[step].has("credits")
	for l: Control in [_who, _text]:
		l.visible = talk
	_face.visible = face
	_face.position = Vector2(left - 92.0, size.y - low + 10.0)
	_who.position = Vector2(left, size.y - low + 8.0)
	_text.position = Vector2(left, size.y - low + 29.0)
	_text.size = Vector2(wide, 60)
	_text.visible_ratio = Sound.shown()
	_more.visible = not _leaving
	_more.text = tr("Tippen: weiter")
	_more.size = Vector2(220, 20)
	_more.position = Vector2(size.x - 245.0, size.y - 98.0 + 8.0)
	skip.visible = not _leaving
	skip.position = Vector2(size.x - skip.size.x - 24.0, 32.0)
	paint.visible = step >= 0 and step < _shots.size() and not _leaving and _painted(_shots[step])
	if paint.visible:
		paint.position = Vector2(0, 22.0 * _open)
		paint.size = Vector2(size.x, size.y - 22.0 * _open - low)
		paint.roll(_t)
	for c: Control in [_bars, _mark, _title]:
		c.queue_redraw()


func _low() -> float:
	return 98.0 * _open


func _draw_bars() -> void:
	if step < 0:
		return
	var s := _bars.size
	var dark := Color("141226")
	for bar: Rect2 in [Rect2(0, 0, s.x, 22.0 * _open), Rect2(0, s.y - _low(), s.x, _low())]:
		_bars.draw_rect(bar, dark)
	_bars.draw_rect(Rect2(0, 22.0 * _open, s.x, 3), Color(Color("c9973f"), _open))
	_bars.draw_rect(Rect2(0, s.y - _low() - 3.0, s.x, 3), Color(Color("c9973f"), _open))


## Kapitelkarte und die kurzen Abblenden zwischen den Bildern
func _draw_title() -> void:
	var s := _title.size
	if step >= 0:
		if _leaving:
			return
		var dim := 1.0 - _t / FADE
		if step < _shots.size() - 1:
			dim = maxf(dim, 1.0 - (_hold - _t) / FADE)
		if dim > 0.0:
			_title.draw_rect(Rect2(Vector2.ZERO, s), Color(Color("0b0914"), clampf(dim, 0.0, 1.0)))
		if _shots[step].has("credits"):
			_draw_credits(s, _shots[step]["credits"])
		return
	_title.draw_rect(Rect2(Vector2.ZERO, s), Color("0b0914"))
	var font := _title.get_theme_default_font()
	var out := clampf((CARD - _t) / 0.5, 0.0, 1.0)
	var row := func(y: float, text: String, px: int, color: Color, from: float) -> void:
		var on := clampf((_t - from) / 0.7, 0.0, 1.0) * out
		_title.draw_string(font, Vector2(0, y), tr(text), HORIZONTAL_ALIGNMENT_CENTER, s.x, px, Color(color, on))
	var y := s.y * 0.5 - 46.0
	row.call(y, _card["chapter"], 19, Color("c9973f"), 0.2)
	y += 44.0
	row.call(y, _card["title"], 38, Color("fff6dc"), 0.5)
	y += 22.0
	var line := 150.0 * clampf((_t - 1.0) / 0.8, 0.0, 1.0)
	_title.draw_rect(Rect2(s.x / 2.0 - line, y - 4.0, line * 2.0, 2.0), Color(Color("c9973f"), out))
	y += 28.0
	row.call(y, _card["place"], 18, Color("d4dcf4"), 1.5)
	y += 25.0
	row.call(y, _card["time"], 18, Color("a9b2d0"), 2.0)


## Abspann: laeuft von unten nach oben durchs Bild. Zeilen: [Text, Groesse, Farbe], leerer Text ist Abstand.
const ROLL := 40.0 # Bildpunkte je Sekunde


static func roll_time(rows: Array) -> float:
	return (_roll_high(rows) + 330.0) / ROLL + 3.5


static func _roll_high(rows: Array) -> float:
	var high := 0.0
	for r: Array in rows:
		high += r[1] * 1.55
	return high


func _draw_credits(s: Vector2, rows: Array) -> void:
	_title.draw_rect(Rect2(Vector2.ZERO, s), Color(Color("0b0914"), 0.72 * smoothstep(0.0, 2.0, _t)))
	var font := _title.get_theme_default_font()
	# Die letzte Zeile bleibt in der Mitte stehen
	var y := maxf(s.y * 0.95 - _t * ROLL * s.y / 430.0, s.y * 0.55 - _roll_high(rows))
	for r: Array in rows:
		y += r[1] * 1.55
		var on := smoothstep(20.0, 80.0, y) * (1.0 - smoothstep(s.y - 80.0, s.y - 20.0, y))
		if r[0] != "" and on > 0.0:
			_title.draw_string(font, Vector2(0, y), tr(r[0]), HORIZONTAL_ALIGNMENT_CENTER, s.x, r[1], Color(r[2], on))


## Name des gezeigten Ortes, bei Doerfern mit einem kleinen Ring um den Flaggenturm
func _draw_mark() -> void:
	var s: Dictionary = _shots[step] if step >= 0 and not _leaving else {}
	var on := smoothstep(0.6, 1.4, _t)
	if s.get("mark", "") == "" or on <= 0.0:
		return
	var at: Vector2 = s["name_at"]
	var mid := Vector3(at.x, terrain.height(at.x, at.y) + 13.0, at.y)
	if cam.is_position_behind(mid):
		return
	var color := Color("ff7a5a") if s.get("foe", false) else Color("ffd45c")
	if s.has("post"):
		var post: Vector2 = s["post"]
		var line := PackedVector2Array()
		for i in 49:
			line.append(cam.unproject_position(Vector3(post.x, terrain.height(post.x, post.y) + 0.5, post.y) + Vector3(cos(i * TAU / 48.0), 0, sin(i * TAU / 48.0)) * (5.7 + sin(_t * 3.0) * 0.3)))
		_mark.draw_polyline(line, Color(Medal.DARK, on * 0.7), 8.0, true)
		_mark.draw_polyline(line, Color(color, on), 4.0, true)
	var p := cam.unproject_position(mid)
	p.x = clampf(p.x, 160.0, _mark.size.x - 160.0)
	p.y = clampf(p.y, 118.0 if p.x > _mark.size.x - 380.0 else 70.0, _mark.size.y - 130.0)
	var font := _mark.get_theme_default_font()
	_mark.draw_string_outline(font, p - Vector2(200, 0), tr(s["mark"]), HORIZONTAL_ALIGNMENT_CENTER, 400, 28, 10, Color(Medal.DARK, on))
	_mark.draw_string(font, p - Vector2(200, 0), tr(s["mark"]), HORIZONTAL_ALIGNMENT_CENTER, 400, 28, Color(color, on))

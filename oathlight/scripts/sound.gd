class_name Sound
extends Node
## Aller Ton im Spiel: Stimmen zum Text, Musik, die sich der Lage anpasst, und Effekte.
## Nur die statischen Funktionen benutzen. Der Knoten haengt sich selbst unter die Wurzel und
## ueberlebt damit den Wechsel der Szene. Fehlt eine Datei, bleibt es einfach still.

const DIR := "res://audio/"
const BUSES := {"musik": "Musik", "effekte": "Effekte", "stimmen": "Stimmen"} # auch Schluessel der Lautstaerken
const USUAL := 8 # Lautstaerke 0 bis 10, solange nichts gewaehlt wurde
const TRACKS := { # ruhige und kaempferische Fassung laufen gleichzeitig
	"titel": ["titel"], "karte": ["karte_%d"], "mission": ["mission_%s", "mission_%s_kampf"], "burg": ["burg", "burg_kampf"],
	"sieg": ["sieg"], "niederlage": ["niederlage"],
}
const FADE := 1.4 # Sekunden zwischen zwei Stuecken
const POOL := 16
const SAME := 3 # so viele gleiche Effekte zugleich
# Stimmansaetze: Halbtonstufen ueber dem Grundton der Figur (alles liegt auf D F G A C), Mindestabstand
# der Laute in Sekunden und Zahl der Felder je Datei. "aus" schaltet die Stimmen ab.
const STYLES := {
	"summen": {"reach": 2, "gap": 0.27, "slots": 5, "mid": 2.5},
	"vokale": {"reach": 2, "gap": 0.21, "slots": 15, "mid": 2.5},
	"blips": {"reach": 4, "gap": 0.16, "slots": 5, "mid": 0.0},
	"marimba": {"reach": 5, "gap": 0.17, "slots": 5, "mid": 0.0},
	"instrument": {"reach": 4, "gap": 0.24, "slots": 5, "mid": 0.0},
	"ticken": {"reach": 0, "gap": 0.12, "slots": 5, "mid": 0.0},
	"aus": {"reach": 0, "gap": 1.0, "slots": 0, "mid": 0.0},
}
const STYLE := "summen" # solange nichts gewaehlt wurde
# Lesetempo in Zeichen je Sekunde, Ruhe (groesser heisst langsamer), Grundton als Stufe ab C
const WHO := {
	"horde": [14.0, 1.25, 2], "chronik": [15.5, 1.2, 5], "zwerg": [16.5, 1.05, 9], "tarin": [17.5, 1.0, 12],
	"soldat": [19.0, 0.92, 5], "elf": [17.0, 1.05, 9], "pikk": [21.0, 0.8, 12], "tier": [20.0, 0.78, 2],
}
const AS := {"catapult": "wagen", "ram": "wagen", "wagon": "wagen", "pikk": "engineer"}

static var _it: Sound

var _files := {} # Name -> Liste der Fassungen eines Effekts
var _pool: Array[AudioStreamPlayer] = []
var _last := {} # Name -> Zeit des letzten Starts in ms
var _loops := {} # Name -> [Spieler, gewuenschte Staerke]
var _song := ""
var _tracks := {}
var _deck: Array[AudioStreamPlayer] = [] # das laufende Stueck und das, das ausklingt
var _on := 0
var _heat := 0.0
var _want_heat := 0.0
var _duck := 0.0
var _taste := 0.0 # so lange laeuft noch die Kostprobe aus den Optionen
# Stimme
var _mouths: Array[AudioStreamPlayer] = []
var _slots := {}
var _plan: Array = []
var _times := PackedFloat32Array() # Zeitpunkt jedes Zeichens
var _speaker := ""
var _said := 0
var _t := 0.0
var _long := 0.0
# Schlachtfeld
var _tick := 0.0
var _next := {}
var _calm_t := 0.0
var _gates := {}


# --- Nach aussen

## Spricht den Text in Silben. secs: so lange laeuft der Text ein, 0 nimmt das Tempo der Figur.
static func voice(who: String, text: String, secs := 0.0) -> void:
	var me := _me()
	if me == null:
		return
	hush()
	if text == "":
		return
	if who not in WHO:
		who = "soldat"
	me._times = _clock(who, text, secs)
	me._plan = plan(who, text, secs)
	me._long = me._times[-1]
	me._speaker = who
	me._said = 0
	me._t = 0.0


static func hush() -> void:
	if is_instance_valid(_it):
		_it._plan = []
		_it._long = 0.0
		for m in _it._mouths:
			m.stop()


static func speaking() -> bool:
	return is_instance_valid(_it) and _it._t < _it._long


## Anteil des Textes, der schon gesprochen ist. Passt zu Label.visible_ratio.
static func shown() -> float:
	if not speaking():
		return 1.0
	return clampf(float(_it._times.bsearch(_it._t)) / maxf(_it._times.size() - 1, 1.0), 0.0, 1.0)


## Spielt einen Effekt. Mit at wird er leiser, je weiter weg von der Kamera er entsteht.
static func play(name: String, at := Vector2.INF, gain := 1.0) -> void:
	var me := _me()
	if me and me.is_inside_tree():
		me._effect(name, at, gain)


## Ruf eines Trupps. what: "wahl" oder "befehl". Bei mehreren spricht der Anfuehrer, sonst irgendeiner.
static func troop(what: String, list: Array) -> void:
	if list.is_empty():
		return
	var s: Squad = list.pick_random()
	for o: Squad in list:
		if o.leads():
			s = o
			break
	play(what + "_" + AS.get(s.kind, s.kind))


## Blendet zu einem Stueck aus TRACKS, leer heisst Stille.
static func music(name: String) -> void:
	var me := _me()
	if me and me._taste <= 0.0 and me._song != name:
		me._song = name
		if me.is_inside_tree():
			me._start_song()


## 0 friedlich bis 1 Kampf. Die Musik folgt weich.
static func heat(value: float) -> void:
	var me := _me()
	if me and me._taste <= 0.0:
		me._want_heat = clampf(value, 0.0, 1.0)


## Leise Dauerschleife wie Regen, Wind oder Feuer. 0 schaltet sie aus.
static func loop(name: String, strength: float) -> void:
	var me := _me()
	if me == null or not me.is_inside_tree() or (strength <= 0.0 and name not in me._loops):
		return
	if name not in me._loops:
		var s := _stream(name + ".ogg")
		if s == null:
			return
		s.loop = true
		var p := me._player("effekte")
		p.stream = s
		p.volume_db = -60.0
		me._loops[name] = [p, 0.0]
	me._loops[name][1] = strength


## kind: "musik", "effekte" oder "stimmen". Wert 0 bis 10.
static func loud(kind: String) -> int:
	return clampi(int(Lang.read("laut_" + kind, USUAL)), 0, 10)


static func set_loud(kind: String, value: int) -> void:
	Lang._store("laut_" + kind, value)
	if _me():
		_set_bus(kind, value)


## Stimmansatz aus STYLES, auch "aus"
static func set_style(name: String) -> void:
	Lang._store("stimmart", name if name in STYLES else STYLE)
	_style_now = ""
	if _me():
		_it._slots.clear()


static var _style_now := ""


static func style() -> String:
	if _style_now == "":
		_style_now = Lang.read("stimmart", STYLE)
		if _style_now not in STYLES:
			_style_now = STYLE
	return _style_now


static func tune() -> String:
	return "b" if Lang.read("musikart", "a") == "b" else "a"


## Ausbau der Kartenmusik: 0 am Anfang bis 4 kurz vor dem Ende. Zaehlt besiegte Generaele und,
## solange es die Missionen dazu noch nicht gibt, die gewonnenen Missionen des Feldzugs.
static func map_stage() -> int:
	var n := 0
	for i in Story.PATH:
		n += int(Lang.won(i))
	return clampi(maxi(Story.stage(), n * 4 / Story.PATH.size()), 0, 4)


## Fassung der Missionsmusik: "a" (Orchester) oder "b" (Chipmusik)
static func set_tune(which: String) -> void:
	Lang._store("musikart", which)
	if _me() and _it.is_inside_tree():
		_it._tracks.erase("mission")
		if _it._song == "mission":
			_it._start_song()


## Kostprobe der gewaehlten Kampfmusik, danach kommt das vorige Stueck von selbst zurueck.
static func taste(secs := 9.0) -> void:
	var me := _me()
	if me and me.is_inside_tree():
		me._taste = secs
		me._want_heat = 1.0
		me._song = "mission"
		me._start_song()


static func untaste() -> void:
	if is_instance_valid(_it):
		_it._taste = 0.0


## Einmal je Rechenschritt des Spiels: Marsch, Kampflaerm, Bauen, Tore, Feuer und die Hitze der Schlacht.
static func field(delta: float, battle: Battle, mission: Mission) -> void:
	var me := _me()
	if me == null or not me.is_inside_tree():
		return
	me._tick += delta
	if me._tick >= 0.1:
		me._listen(me._tick, battle, mission)
		me._tick = 0.0


# --- Knoten

static func _me() -> Sound:
	if not is_instance_valid(_it):
		var tree := Engine.get_main_loop() as SceneTree
		if tree == null:
			return null
		_it = Sound.new()
		_it.name = "Sound"
		_it.process_mode = Node.PROCESS_MODE_ALWAYS
		tree.root.add_child.call_deferred(_it)
	return _it


func _ready() -> void:
	for kind: String in BUSES:
		if AudioServer.get_bus_index(BUSES[kind]) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, BUSES[kind])
		_set_bus(kind, loud(kind))
	if AudioServer.get_bus_effect_count(0) == 0:
		AudioServer.add_bus_effect(0, AudioEffectHardLimiter.new())
	for i in POOL:
		_pool.append(_player("effekte"))
	for i in 2:
		_deck.append(_player("musik"))
	for i in 4:
		_mouths.append(_player("stimmen"))
	_start_song()


func _player(kind: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = BUSES[kind]
	add_child(p)
	return p


static func _set_bus(kind: String, value: int) -> void:
	var i := AudioServer.get_bus_index(BUSES[kind])
	if i >= 0:
		AudioServer.set_bus_mute(i, value <= 0)
		AudioServer.set_bus_volume_db(i, linear_to_db(pow(maxf(value, 0.5) / 10.0, 1.6)))


static func _stream(file: String) -> AudioStream:
	return load(DIR + file) if ResourceLoader.exists(DIR + file) else null


## Im Hintergrund ist das Spiel stumm.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED:
		AudioServer.set_bus_mute(0, true)
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		AudioServer.set_bus_mute(0, false)


func _exit_tree() -> void:
	for p: AudioStreamPlayer in find_children("*", "AudioStreamPlayer", true, false):
		p.stop()
		p.stream = null
	for held: Dictionary in [_files, _loops, _tracks, _slots, _gates]:
		held.clear()


func _process(delta: float) -> void:
	_talk(delta)
	_mix(delta)


# --- Musik

func _start_song() -> void:
	_on = 1 - _on
	_gates.clear()
	var p := _deck[_on]
	p.stop()
	if _song not in TRACKS:
		return
	var stage := map_stage()
	if _song == "karte" and _tracks.get("stage", -1) != stage:
		_tracks.erase("karte") # seit dem letzten Mal ist der Feldzug weiter
		_tracks["stage"] = stage
	if _song not in _tracks:
		var both := AudioStreamSynchronized.new()
		var n := 0
		for file: String in TRACKS[_song]:
			var s := _stream((file % (stage if _song == "karte" else tune()) if "%" in file else file) + ".ogg")
			if s == null:
				continue
			s.loop = _song not in ["sieg", "niederlage"]
			both.stream_count = n + 1
			both.set_sync_stream(n, s)
			n += 1
		_tracks[_song] = both
	if _tracks[_song].stream_count == 0:
		return
	p.stream = _tracks[_song]
	p.volume_db = -60.0
	p.play()
	_heat = _want_heat
	_blend()


func _blend() -> void:
	var s := _deck[_on].stream as AudioStreamSynchronized
	if s and s.stream_count > 1:
		s.set_sync_stream_volume(0, linear_to_db(maxf(cos(_heat * PI / 2.0), 0.001)))
		s.set_sync_stream_volume(1, linear_to_db(maxf(sin(_heat * PI / 2.0), 0.001)))


func _mix(delta: float) -> void:
	_taste -= delta
	if _heat != _want_heat:
		_heat = move_toward(_heat, _want_heat, delta / (1.2 if _want_heat > _heat else 3.5))
		_blend()
	_duck = move_toward(_duck, 1.0 if speaking() else 0.0, delta * 3.0)
	for i in 2:
		var p := _deck[i]
		if not p.playing:
			continue
		var now := db_to_linear(p.volume_db)
		var goal := db_to_linear(-6.0 * _duck) if i == _on and _song != "" else 0.0
		var quick := 0.08 if _song in ["sieg", "niederlage"] and i == _on else FADE
		now = move_toward(now, goal, delta / quick)
		p.volume_db = linear_to_db(maxf(now, 0.001))
		if now <= 0.001 and goal == 0.0:
			p.stop()
	for name: String in _loops:
		var p: AudioStreamPlayer = _loops[name][0]
		var to: float = _loops[name][1]
		var now := move_toward(db_to_linear(p.volume_db), to, delta * 0.7)
		p.volume_db = linear_to_db(maxf(now, 0.001))
		if to > 0.0 and not p.playing:
			p.play()
		elif to <= 0.0 and now <= 0.001 and p.playing:
			p.stop()


# --- Effekte

## Alle Fassungen eines Effekts: name oder name_1, name_2, ...
func _kinds(name: String) -> Array:
	if name not in _files:
		var list := []
		for stem: String in [name] + range(1, 9).map(func(i: int) -> String: return "%s_%d" % [name, i]):
			for end: String in [".wav", ".ogg"]:
				var s := _stream(stem + end)
				if s:
					list.append(s)
		_files[name] = list
	return _files[name]


func _effect(name: String, at: Vector2, gain: float) -> void:
	var list := _kinds(name)
	if list.is_empty():
		return
	if at != Vector2.INF:
		gain *= hearing(at)
	var now := Time.get_ticks_msec()
	if gain < 0.04 or now - int(_last.get(name, -1000)) < (45 if at != Vector2.INF else 90):
		return
	var same := 0
	var free: AudioStreamPlayer = null
	var faint: AudioStreamPlayer = null
	for p in _pool:
		if not p.playing:
			free = p
			continue
		same += int(p.get_meta("name", "") == name)
		if faint == null or p.volume_db < faint.volume_db:
			faint = p
	if same >= SAME:
		return
	if free == null:
		if db_to_linear(faint.volume_db) > gain:
			return
		free = faint
	_last[name] = now
	free.set_meta("name", name)
	free.stream = list.pick_random()
	free.volume_db = linear_to_db(gain)
	free.pitch_scale = randf_range(0.94, 1.06) if at != Vector2.INF else 1.0
	free.play()


## Wie gut man einen Ort hoert: ganz nah 1, ausserhalb des Bildes schnell nichts mehr.
func hearing(at: Vector2) -> float:
	var cam := get_viewport().get_camera_3d() as CameraRig
	if cam == null:
		return 1.0
	var d := at.distance_to(Vector2(cam.target.x, cam.target.z))
	var near := 1.0 - smoothstep(cam.dist * 0.3, cam.dist * 0.85 + 16.0, d)
	return near * remap(clampf(cam.dist, 30.0, 140.0), 30.0, 140.0, 1.0, 0.45)


## Zeit fuer den naechsten Laut dieser Art?
func _due(what: String, pause: float) -> bool:
	if _next.get(what, 0.0) > 0.0:
		return false
	_next[what] = pause
	return true


func _listen(delta: float, battle: Battle, mission: Mission) -> void:
	for k: String in _next:
		_next[k] -= delta
	var fights: Array[Squad] = []
	var closest := {} # Laut -> [Hoerbarkeit, Trupp]
	for s in battle.squads:
		if s.dead or not s.visible:
			continue
		var what := ""
		if s.fighting:
			fights.append(s)
			if s.kind == "ogre":
				what = "oger"
		elif s.work != "" or (s.kind == "engineer" and s.skill_t > 0.0) or not s.craft.is_empty() and s.path.is_empty():
			what = "bauen"
		elif not s.path.is_empty() and s.post == null:
			what = "hufe" if s.kind == "rider" else ("wahl_wagen" if AS.get(s.kind, "") == "wagen" else "marsch")
		for w: String in [what, "heilung" if s.mend_t > 0.0 else ""]:
			if w != "":
				var h := hearing(s.pos)
				if h > closest.get(w, [0.0])[0]:
					closest[w] = [h, s]
	const PAUSE := {"oger": 7.0, "bauen": 0.9, "hufe": 0.72, "marsch": 0.58, "heilung": 6.0, "wahl_wagen": 1.6}
	const FORCE := {"heilung": 0.45, "wahl_wagen": 0.3, "bauen": 0.8}
	for w: String in closest:
		if _due(w, PAUSE[w]):
			_effect(w, closest[w][1].pos, FORCE.get(w, 1.0))
	if not fights.is_empty() and _due("schwert", maxf(0.38 / sqrt(fights.size()), 0.13)):
		var s: Squad = fights.pick_random()
		_effect("schwert" if randf() < 0.68 else "treffer", s.pos, 1.0)
	# Hitze der Schlacht: schnell da, nach dem letzten Schlag noch eine Weile
	var hot := 0.0
	for s in battle.squads:
		if s.side == Squad.GOOD and not s.dead and s.combat_t > 0.0:
			hot += 0.34 if s.kind != "wagon" else 0.6
	if mission.phase == "fight":
		hot = maxf(hot, 0.55)
	if hot > 0.0:
		_calm_t = 5.0
		_want_heat = 1.0 # nie laenger zwischen beiden Fassungen, ihre Akkorde sind verschieden
	else:
		_calm_t -= delta
		if _calm_t <= 0.0:
			_want_heat = 0.0
	# Brennende Doerfer
	var fire := 0.0
	for v in mission.villages:
		if v.damage > 0.02 and not v.ruined():
			fire = maxf(fire, hearing(v.post if v.towered else v.at) * clampf(v.damage * 3.0, 0.3, 1.0))
	for g in battle.terrain.castle.gates if battle.terrain.castle else []:
		if g.pitch > 0.0:
			fire = maxf(fire, hearing(g.at))
		var was: Array = _gates.get(g, [g.open, g.hp, g.broken])
		if g.broken and not was[2]:
			_effect("tor_bricht", g.at, 1.3)
		elif g.hp < was[1] - 0.5 and _due("tor_treffer", 0.75):
			_effect("tor_treffer", g.at, 1.0 if g._shake > 0.6 else 0.6)
		if not g.broken and was[0] <= 0.0 and g.open > 0.0:
			_effect("tor_auf", g.at, 0.8)
		elif not g.broken and was[0] >= 1.0 and g.open < 1.0:
			_effect("tor_zu", g.at, 0.8)
		_gates[g] = [g.open, g.hp if absf(g.hp - was[1]) > 0.5 else was[1], g.broken]
	Sound.loop("feuer", fire)


# --- Stimme

func _talk(delta: float) -> void:
	if _t >= _long:
		return
	_t += delta
	var due: Array = []
	while _said < _plan.size() and _plan[_said][0] <= _t:
		due = _plan[_said] # nach einem Ruckler nur den juengsten Laut, nicht alle auf einmal
		_said += 1
	if due.is_empty():
		return
	var list := _voice_of(_speaker)
	if list.is_empty():
		return
	var m := _mouths[_said % _mouths.size()]
	m.stream = list[due[1]]
	m.pitch_scale = pow(2.0, (float(due[2]) - STYLES[style()]["mid"]) / 12.0)
	m.volume_db = linear_to_db(due[3])
	m.play()


## Eine Datei je Figur und Ansatz, darin gleich lange Laute: 5 Vokale, bei "vokale" mal 3 Anlaute.
func _voice_of(who: String) -> Array:
	if who not in _slots:
		var out := []
		var all := _stream("stimmen/%s_%s.wav" % [who, style()]) as AudioStreamWAV
		if all and all.format == AudioStreamWAV.FORMAT_16_BITS:
			var n: int = STYLES[style()]["slots"]
			var step := all.data.size() / (2 * n) * 2
			for i in n:
				var w := AudioStreamWAV.new()
				w.format = AudioStreamWAV.FORMAT_16_BITS
				w.mix_rate = all.mix_rate
				w.data = all.data.slice(i * step, (i + 1) * step)
				out.append(w)
		_slots[who] = out
	return _slots[who]


## Zeitpunkt jedes Zeichens. Satzzeichen geben Pausen.
static func _clock(who: String, text: String, secs: float) -> PackedFloat32Array:
	var out := PackedFloat32Array([0.0])
	var sum := 0.0
	for c in text:
		sum += 5.0 if c in ",;:" else (8.0 if c in ".!?…\n" else (4.0 if c in "–—" else (0.0 if c in "„“”\"»«" else 1.0)))
		out.append(sum)
	var pace: float = 1.0 / WHO[who][0] if secs <= 0.0 else secs / maxf(sum, 1.0)
	for i in out.size():
		out[i] *= pace
	return out


## Sprechplan: [Zeit, Feld, Halbtoene ueber dem Grundton, Staerke]
## Die Satzmelodie geht in kleinen Schritten auf einer Fuenftonleiter: Aussagen sinken zum Grundton,
## Fragen enden oben, Ausrufe beginnen hoeher.
static func plan(who: String, text: String, secs := 0.0, by := "") -> Array:
	var how: Dictionary = STYLES[by if by != "" else style()]
	if how["slots"] == 0:
		return []
	var times := _clock(who, text, secs)
	var gap: float = how["gap"] * WHO[who][1]
	var reach: int = how["reach"]
	var ladder := _ladder(WHO[who][2], reach)
	var out: Array = []
	var low := text.to_lower()
	var i := 0
	while i < text.length():
		var end := i
		while end < text.length() and text[end] not in ".!?…\n":
			end += 1
		var mark := text[end] if end < text.length() else "."
		if text.substr(end, 2).contains("?"):
			mark = "?"
		var first := out.size()
		var hums: Array[int] = []
		for k in range(i, end):
			var v := _vowel(low, k)
			if v >= 0 and _vowel(low, k - 1) < 0 and (out.is_empty() or times[k] - float(out[-1][0]) >= gap):
				var onset := _onset(low, k) if how["slots"] == 15 else 0
				out.append([times[k], onset * 5 + v, 0.0, 0.9])
				hums.append(low.unicode_at(k) + k)
			elif low[k] in ",;:–—" and out.size() > first:
				out[-1].append(true) # Komma: hier bleibt die Stimme oben
		var n := out.size() - first
		var at := mini(reach, 3 if mark == "!" else 2)
		var before := at
		for k in n:
			var s: Array = out[first + k]
			var goal := roundi(lerpf(at, 0.0, k / maxf(n - 1, 1.0)))
			if n > 3 and k > 0 and k < n - 2:
				goal += [0, 1, 0, -1, 1][hums[k] % 5]
			if s.size() > 4:
				goal = maxi(goal, 1)
				s.resize(4)
			if mark == "?" and k >= n - 2:
				goal = reach - (n - 1 - k)
			elif k == n - 1:
				goal = 0
			if k > 0 and mark != "?": # keine grossen Tonspruenge im Satz
				goal = clampi(goal, before - 1, before + 1)
			goal = clampi(goal, 0, reach)
			before = goal
			s[2] = float(ladder[goal])
			if mark == "!":
				s[3] = 1.0
			elif k == n - 1:
				s[3] = 0.78
		i = end + 1
	return out


## Stufen der Fuenftonleiter ueber dem Grundton der Figur, in Halbtoenen
static func _ladder(root: int, reach: int) -> Array[int]:
	var out: Array[int] = []
	for st in 25:
		if posmod(root + st, 12) in [0, 2, 5, 7, 9] and out.size() <= reach:
			out.append(st)
	return out


## Vokal an dieser Stelle als 0 bis 4, sonst -1
static func _vowel(low: String, k: int) -> int:
	if k < 0 or k >= low.length():
		return -1
	var c := low[k]
	if low.substr(k, 2) in ["ei", "ai", "ey", "ay"]:
		return 0
	if low.substr(k, 2) in ["eu", "äu"]:
		return 3
	if c in "0123456789":
		return 0
	var at := "aeiouäyyöü".find(c)
	if at < 0:
		return -1
	return at if at < 5 else [1, 2, 2, 3, 4][at - 5]


## Anlaut: 0 weich, 1 Nasal oder Gleitlaut, 2 Verschluss oder Zischlaut
static func _onset(low: String, k: int) -> int:
	if k == 0 or low[k - 1] in " h„“":
		return 0
	return 1 if low[k - 1] in "mnlrwj" else 2

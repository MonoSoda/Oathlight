class_name Sound
extends Node
## Aller Ton im Spiel: Stimmen zum Text, Musik, die sich der Lage anpasst, und Effekte.
## Nur die statischen Funktionen benutzen. Der Knoten haengt sich selbst unter die Wurzel und
## ueberlebt damit den Wechsel der Szene. Fehlt eine Datei, bleibt es einfach still.

const DIR := "res://audio/"
const BUSES := {"musik": "Musik", "effekte": "Effekte", "stimmen": "Stimmen"} # auch Schluessel der Lautstaerken
const USUAL := 8 # Lautstaerke 0 bis 10, solange nichts gewaehlt wurde
const TRACKS := { # Bei Titel und Prolog laufen Orchester und 8 Bit gleichzeitig, so geht der Wechsel ohne Sprung
	"titel": ["titel_a", "titel_b"], "prolog": ["prolog_a", "prolog_b"], "karte": ["karte_%d"], "mission": [], "burg": ["burg"],
	"sieg": ["sieg"], "niederlage": ["niederlage"], "ende": ["ende"],
}
## Schlachtmusik: Jedes Gefecht beginnt mit einer anderen Fassung von vorn. Ist es vorbei, klingt sie aus,
## ein kurzes Stueck ("ausklang") fuehrt zurueck in die friedliche Musik.
const WARS := {"mission": ["schlacht_1", "schlacht_2", "schlacht_3"], "burg": ["burg_kampf"]}
const RETRO := "_b" # Endung der 8-Bit-Fassung eines Stuecks
const FINAL := "schlacht_vharoth" # laeuft, sobald Vharoth sich stellt
## Friedliche Musik im Einsatz: nach jedem Gefecht und nach jedem Durchlauf das naechste Stueck
const CALM := ["friedlich_1", "friedlich_2", "friedlich_3"]
const TAIL := 3.0 # so viele Sekunden Nachklang haengen an jedem Stueck, dort setzt schon das naechste ein
const AFTER := 1.0 # so lange spielt die Schlachtmusik nach dem Kampf noch voll weiter
const EBB := 3.0 # Sekunden, bis die Schlacht verklungen ist
const HUSH := 2.5 # erst danach setzt die friedliche Musik wieder ein
const FADE := 1.4 # Sekunden zwischen zwei Stuecken
const POOL := 16
const SAME := 3 # so viele gleiche Effekte zugleich
# "wort" sind ganze gesprochene Saetze, deutsch oder englisch: audio/sprache/<Sprache>_<Zeile>.ogg, gebaut von
# entwurf/ton/sprache. Der Text laeuft genau mit, spoken.gd kennt die Zeitpunkte. Fehlt eine Aufnahme, spricht der Textton.
# Die uebrigen nach Art alter Abenteuerspiele: ein kurzer Ausruf am Anfang der Zeile, danach laeuft
# der Text mit einem leisen Ton ein. Die Fassungen unterscheiden sich nur in den Ausrufen,
# audio/stimmen/<wer>_<Fassung>_<Gefuehl>.ogg. "ton" hat keine Ausrufe, nur einen gleichbleibenden
# Ton je Figur (<wer>_text.wav). "aus" schaltet alles ab.
const STYLES := ["wort", "ton"] # die Aufnahmen von "acht" liegen noch da, sind aber nicht mehr waehlbar
const STYLE := "ton" # solange nichts gewaehlt wurde, auch fuer Namen aus frueheren Fassungen
# Gefuehl -> Laenge des Ausrufs in Sekunden
const MOODS := {"entschlossen": 0.36, "fragend": 0.42, "ueberrascht": 0.42, "lachend": 0.68, "seufzend": 0.68, "schrei": 0.62}
const LEAD := 0.2 # Sekunden, bevor der Text einlaeuft
const BEAT := 0.066 # Abstand der Textton-Pieps, gleichmaessig wie ein Uhrwerk
const EVERY := 3 # alle so viel Zeichen ein Textton
# Tempo in Zeichen je Sekunde. Der Erzaehler ruft nie, er hat nur den Textton.
const WHO := {
	"horde": 16.0, "chronik": 17.0, "zwerg": 18.5, "tarin": 19.0, "soldat": 21.0, "elf": 18.5, "sileth": 18.5, "ysmeth": 17.0, "odrun": 19.5, "merrowin": 15.0, "pikk": 22.0, "tier": 21.5, "rauna": 18.0, "urshka": 16.0, "qarrith": 20.0, "vharoth": 13.0, "waechter": 14.5,
}
# Trupps: Stimme und Tonhoehe. Woelfe, Raubkatzen und Wagen haben nur ihr Geraeusch.
const CALLS := {
	"guard": ["soldat", 1.0], "spear": ["soldat", 1.06], "hunter": ["soldat", 0.96], "rider": ["soldat", 1.04], "engineer": ["soldat", 1.08], "officer": ["soldat", 0.93], "herald": ["soldat", 1.04], "captain": ["tarin", 1.0],
	"rauna": ["tier", 0.85], "sileth": ["sileth", 1.0], "odrun": ["zwerg", 1.06], "dwarf": ["zwerg", 1.0], "archer": ["elf", 1.0], "healer": ["elf", 0.95], "reviver": ["elf", 1.05], "hare": ["tier", 1.0], "pikk": ["pikk", 1.0],
}
const LIKE := {"rauna": "tier", "urshka": "horde", "qarrith": "elf", "vharoth": "horde", "waechter": "tarin"} # leihen sich eine vorhandene Stimme
const ORDERS := {"wahl": "fragend", "befehl": "entschlossen", "angriff": "schrei"}
## Schritte und Waffen klingen je Truppentyp, nicht je Trupp. Wer hier fehlt: Ruestung und Schwert
const STEPS := {
	"orc": "marsch_schwer", "ogre": "marsch_schwer", "urshka": "marsch_schwer", "vharoth": "marsch_schwer", "merrowin": "marsch_schwer",
	"archer": "marsch_leicht", "hunter": "marsch_leicht", "darkelf": "marsch_leicht", "engineer": "marsch_leicht", "sapper": "marsch_leicht", "healer": "marsch_leicht", "reviver": "marsch_leicht", "sileth": "marsch_leicht", "ysmeth": "marsch_leicht", "goblin": "marsch_leicht", "pikk": "marsch_leicht",
	"wolf": "marsch_pfote", "cat": "marsch_pfote", "hare": "marsch_pfote", "rauna": "marsch_pfote", "imp": "marsch_pfote",
	"rider": "hufe", "herald": "hufe", "wagon": "ruf_wagen", "catapult": "ruf_wagen", "ram": "ruf_wagen", "hordram": "ruf_wagen", "hurler": "ruf_wagen",
}
const ARMS := {
	"dwarf": "axt", "orc": "axt", "ogre": "axt", "urshka": "axt", "vharoth": "axt", "odrun": "axt", "spear": "speer",
	"wolf": "kralle", "cat": "kralle", "hare": "kralle", "rauna": "kralle", "imp": "kralle",
}
const WALKS := 2 # so viele Arten von Schritten sind zugleich zu hoeren, die naechsten zuerst
const AS := {"catapult": "wagen", "ram": "wagen", "wagon": "wagen", "pikk": "engineer", "rauna": "wolf"}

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
var _war: AudioStreamPlayer
var _coda: AudioStreamPlayer # der Ausklang
var _gone: AudioStreamPlayer # verdraengte Schlachtmusik, verklingt rasch
var _final := false # Vharoth steht im Kampf
var _war_file := ""
var _war_now := -1 # Fassung, die gerade oder zuletzt lief
var _war_vol := 0.0
var _fighting := false
var _calm_now := -1 # friedliches Stueck, das gerade laeuft
var _still := 0.0 # Sekunden, bis die friedliche Musik zurueckkommt
# Stimme
var _mouths: Array[AudioStreamPlayer] = []
var _slots := {}
var _plan: Array = []
var _times := PackedFloat32Array() # Zeitpunkt jedes Zeichens
var _speaker := ""
var _said := 0
var _spoken := false # gerade laeuft eine Aufnahme, kein Textton
var _mouth := 0
var _caller: AudioStreamPlayer # Rufe der Trupps
var _called := -9999 # wann zuletzt einer sprach
var _t := 0.0
var _long := 0.0
# Schlachtfeld
var _tick := 0.0
var _next := {}
var _calm_t := 0.0
var _gates := {}


# --- Nach aussen

## Laesst den Text einlaufen: ein Ausruf mit dem Gefuehl mood aus MOODS, danach nur der Textton.
## Ohne mood entscheidet das erste Satzzeichen. Die Anzeige folgt ueber shown().
## secs: so lange laeuft der Text ein, 0 nimmt das Tempo der Figur.
static func voice(who: String, text: String, mood := "", secs := 0.0) -> void:
	var me := _me()
	if me == null:
		return
	hush()
	if text == "" or (speed() == 0.0 and secs <= 0.0 and style() != "wort"): # sofort: der Text steht gleich ganz da
		return
	if who not in WHO:
		who = "soldat"
	var tone := mood
	mood = _mood(who, text, mood)
	me._speaker = who
	me._said = 0
	me._t = 0.0
	if style() == "wort" and me._speak(text):
		return
	me._times = _clock(who, text, mood, secs)
	me._plan = plan(who, text, mood, secs)
	var cry := _stream("laute/%s_%s.ogg" % [who, tone]) if style() == "ton" else null
	if cry: # erst der Laut, der Text setzt ein, waehrend er verklingt
		var wait := minf(cry.get_length() * 0.7, 1.1) if secs <= 0.0 else 0.0
		for k in range(1, me._times.size()):
			me._times[k] += wait
		for due: Array in me._plan:
			due[0] += wait
		me._mouth = (me._mouth + 1) % me._mouths.size()
		me._mouths[me._mouth].stream = cry
		me._mouths[me._mouth].volume_db = 0.0
		me._mouths[me._mouth].play()
	me._long = me._times[-1]


static func hush() -> void:
	if is_instance_valid(_it):
		_it._plan = []
		_it._long = 0.0
		_it._spoken = false
		for m in _it._mouths:
			m.stop()


## Zeigt den Text sofort ganz. Eine Aufnahme spricht dabei zu Ende, der Textton hoert auf.
static func reveal() -> void:
	if is_instance_valid(_it) and _it._spoken and shown() < 1.0:
		_it._times.fill(0.0)
	else:
		hush()


static func speaking() -> bool:
	return is_instance_valid(_it) and _it._t < _it._long


## So lange laeuft der Text noch ein.
static func left() -> float:
	return maxf(_it._long - _it._t, 0.0) if is_instance_valid(_it) else 0.0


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


## Ruf eines Trupps. what: "wahl", "befehl" oder "angriff". Bei mehreren spricht der Anfuehrer, sonst irgendeiner.
static func troop(what: String, list: Array) -> void:
	var me := _me()
	if list.is_empty() or me == null or not me.is_inside_tree():
		return
	var s: Squad = list.pick_random()
	for o: Squad in list:
		if o.leads():
			s = o
			break
	me._effect("ruf_" + AS.get(s.kind, s.kind), Vector2.INF, 0.7)
	if style() == "ton" and what == "angriff" and s.kind in CALLS and not me._caller.playing and not speaking():
		me._caller.stream = _stream("laute/%s_angriff_%d.ogg" % [CALLS[s.kind][0], randi_range(1, 2)])
		if me._caller.stream:
			me._caller.pitch_scale = CALLS[s.kind][1] * randf_range(0.97, 1.03)
			me._caller.play()
	if s.kind not in CALLS or style() in ["ton", "aus"] or speaking() or (me._caller.playing and (style() == "wort" or me._caller.get_playback_position() < 0.3)):
		return
	var call: Array = CALLS[s.kind]
	if style() == "wort": # ganze Rufe, nicht bei jedem Tipp, sonst nervt es
		if what != "angriff" and Time.get_ticks_msec() - me._called < 4000:
			return
		me._called = Time.get_ticks_msec()
		var own := ResourceLoader.exists(DIR + "sprache/%s_%s_%s_1.ogg" % [tongue(), s.kind, what]) # Helden haben eigene Rufe
		var who: String = s.kind if own else ("tier" if call[0] == "pikk" else call[0])
		me._caller.stream = _stream("sprache/%s_%s_%s_%d.ogg" % [tongue(), who, what, randi_range(1, 2)])
	else:
		me._caller.stream = _cry(call[0], ORDERS[what])
	if me._caller.stream == null:
		return
	me._caller.pitch_scale = (1.0 if style() == "wort" and s.kind in ["rauna", "odrun", "sileth"] else call[1]) * randf_range(0.97, 1.03)
	me._caller.play()


## Springt im laufenden Stueck an eine Stelle, im Prolog beim Weitertippen.
static func seek(name: String, secs: float) -> void:
	var me := _me()
	if me and me._song == name and me._deck[me._on].playing:
		me._deck[me._on].seek(secs)


## Blendet zu einem Stueck aus TRACKS, leer heisst Stille.
static func music(name: String) -> void:
	var me := _me()
	if me and me._song != name:
		me._song = name
		if me.is_inside_tree():
			me._start_song()


## 0 friedlich bis 1 Kampf. Die Musik folgt weich.
static func heat(value: float) -> void:
	var me := _me()
	if me:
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
	_style_now = name if name in STYLES else STYLE
	Lang._store("stimmart", _style_now)
	if _me():
		_it._slots.clear()


## Wie schnell der Text einlaeuft, der Textton laeuft mit. 0 = sofort ganz da
const SPEEDS: Array[float] = [1.0, 1.6, 2.5, 0.0]
const SPEED_NAMES: Array[String] = ["normal", "schnell", "sehr schnell", "sofort"]
static var _speed_now := -1


static func speed_step() -> int:
	if _speed_now < 0:
		_speed_now = clampi(int(Lang.read("texttempo", 0)), 0, SPEEDS.size() - 1)
	return _speed_now


static func speed() -> float:
	return SPEEDS[speed_step()]


static func set_speed(step: int) -> void:
	_speed_now = posmod(step, SPEEDS.size())
	Lang._store("texttempo", _speed_now)


const VOICES := ["de", "en", "ton"] # so stehen die Stimmen in den Optionen


static var _tongue_now := ""


static func tongue() -> String:
	if _tongue_now == "":
		_tongue_now = Lang.read("stimmsprache", "text")
	var want := _tongue_now
	return want if want in ["en", "de"] else ("en" if Lang.english() else "de")


## Gewaehlte Stimme aus VOICES. Solange nichts gewaehlt wurde, spricht das Spiel wie der Text.
static func pick() -> String:
	return "ton" if style() == "ton" else tongue()


static func set_pick(name: String) -> void:
	if name != "ton":
		Lang._store("stimmsprache", name)
		_tongue_now = name
	set_style("ton" if name == "ton" else "wort")


static var _style_now := ""


static func style() -> String:
	if _style_now == "":
		_style_now = Lang.read("stimmart", STYLE)
		if _style_now not in STYLES:
			_style_now = STYLE
	return _style_now


static var _tune_now := ""


## Musikstil: "a" (Orchester) oder "b" (8 Bit, dieselben Stuecke mit der Endung _b)
static func tune() -> String:
	if _tune_now == "":
		_tune_now = "b" if Lang.read("musikart", "a") == "b" else "a"
	return _tune_now


## Ausbau der Kartenmusik: 0 am Anfang bis 4 kurz vor dem Ende. Zaehlt besiegte Generaele und,
## solange es die Missionen dazu noch nicht gibt, die gewonnenen Missionen des Feldzugs.
static func map_stage() -> int:
	var n := 0
	for i in Story.PATH:
		n += int(Lang.won(i))
	return clampi(maxi(Story.stage(), n * 4 / Story.PATH.size()), 0, 4)


## Gilt fuer Titel, Mission und Kampf. Der Titel wechselt an derselben Stelle weiter.
static func set_tune(which: String) -> void:
	Lang._store("musikart", which)
	_tune_now = ""
	if _me() and _it.is_inside_tree():
		_it._war.stop()
		_it._coda.stop()
		for name: String in _it._tracks.keys():
			if name not in ["titel", "prolog"]:
				_it._tracks.erase(name)
		if _it._song not in ["", "titel", "prolog"]:
			_it._start_song()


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
	_war = _player("musik")
	_gone = _player("musik")
	_coda = _player("musik")
	for i in 4:
		_mouths.append(_player("stimmen"))
	_caller = _player("stimmen")
	_caller.volume_db = -3.0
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


## Ein Musikstueck in der gewaehlten Fassung
static func _piece(file: String) -> AudioStream:
	var retro := _stream(file + RETRO + ".ogg") if tune() == "b" else null
	return retro if retro else _stream(file + ".ogg")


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
	var calm := _wanders()
	if calm:
		_calm_now = (_calm_now + 1) % CALM.size() if _calm_now >= 0 else randi() % CALM.size()
		_tracks.erase("mission")
	if _song not in _tracks:
		var both := AudioStreamSynchronized.new()
		var n := 0
		for file: String in ([CALM[_calm_now]] if calm else TRACKS[_song]):
			var name := file % stage if "%" in file else file
			var s := _stream(name + ".ogg") if _song in ["titel", "prolog"] else _piece(name)
			if s == null:
				continue
			s.loop = not calm and _song not in ["sieg", "niederlage", "prolog"]
			both.stream_count = n + 1
			both.set_sync_stream(n, s)
			n += 1
		_tracks[_song] = both
	if _tracks[_song].stream_count == 0:
		return
	p.stream = _tracks[_song]
	p.volume_db = -60.0
	p.play()
	_heat = _aim()
	_blend()


func _wanders() -> bool:
	return _song == "mission"


## Welche der beiden Fassungen klingen soll
func _aim() -> float:
	return float(tune() == "b") if _song in ["titel", "prolog"] else _want_heat


func _blend() -> void:
	var s := _deck[_on].stream as AudioStreamSynchronized
	if s and s.stream_count > 1:
		s.set_sync_stream_volume(0, linear_to_db(maxf(cos(_heat * PI / 2.0), 0.001)))
		s.set_sync_stream_volume(1, linear_to_db(maxf(sin(_heat * PI / 2.0), 0.001)))


## Schlachtmusik starten, aneinanderreihen und ausklingen lassen
func _march(delta: float) -> void:
	var list: Array = WARS.get(_song, [])
	var final := _final and _song == "mission"
	if _war.playing and final != (_war_file == FINAL) and _want_heat > 0.0 and not list.is_empty():
		var old := _gone
		_gone = _war
		_war = old
		_war.stop()
		_war_vol = 0.0
	if _gone.playing:
		_gone.volume_db = linear_to_db(maxf(db_to_linear(_gone.volume_db) - delta / 1.5, 0.001))
		if _gone.volume_db <= -59.0:
			_gone.stop()
	var on := _want_heat > 0.0 and not list.is_empty()
	if on and (not _fighting or not _war.playing):
		if not _war.playing:
			if not final:
				_war_now = (_war_now + 1 + (randi() % maxi(list.size() - 1, 1))) % list.size() if _war_now >= 0 else randi() % list.size()
			_war_file = FINAL if final else list[_war_now]
			_war.stream = _piece(_war_file)
			_war.volume_db = -60.0
			if _war.stream:
				_war.stream.loop = final or list.size() == 1
				_war.play()
		_fighting = true
	elif not on and _fighting:
		_fighting = false
		if not list.is_empty():
			_still = HUSH
			_coda.stream = _piece("ausklang")
			_coda.play()
	_still = maxf(_still - delta, 0.0)
	_war_vol = move_toward(_war_vol, 1.0 if on else 0.0, delta / (0.5 if on else (EBB if not list.is_empty() else FADE)))
	var low := db_to_linear((-13.0 if _spoken else -6.0) * _duck)
	if _war.playing:
		_war.volume_db = linear_to_db(maxf(_war_vol * _war_vol * low, 0.001))
		if _war_vol <= 0.0:
			_war.stop()
	if _coda.playing:
		# Er kommt, waehrend die Schlacht verklingt, und weicht einem neuen Gefecht
		var want := 0.0 if on or list.is_empty() else low
		_coda.volume_db = linear_to_db(maxf(move_toward(db_to_linear(_coda.volume_db), want, delta * 2.0), 0.001))
		if want == 0.0 and _coda.volume_db <= -59.0:
			_coda.stop()


func _mix(delta: float) -> void:
	_march(delta)
	var aim := _aim()
	if _heat != aim and _still <= 0.0:
		if _heat >= 1.0 and _song in WARS:
			# nach der Schlacht setzt die friedliche Musik sacht mit dem naechsten Stueck ein
			if _wanders():
				_start_song()
				_heat = 1.0
			else:
				_deck[_on].seek(0.0)
		_heat = move_toward(_heat, aim, delta / (0.3 if _song in ["titel", "prolog"] else (1.2 if aim > _heat else 3.0)))
		_blend()
	if _wanders() and _heat < 1.0 and _deck[_on].stream:
		var first := (_deck[_on].stream as AudioStreamSynchronized).get_sync_stream(0) if _tracks["mission"].stream_count > 0 else null
		if first and (not _deck[_on].playing or _deck[_on].get_playback_position() >= first.get_length() - TAIL):
			_start_song()
	_duck = move_toward(_duck, 1.0 if speaking() else 0.0, delta * 3.0)
	for i in 2:
		var p := _deck[i]
		if not p.playing:
			continue
		var now := db_to_linear(p.volume_db)
		var goal := db_to_linear((-13.0 if _spoken else -6.0) * _duck) * (cos(_heat * PI / 2.0) if _song in WARS else 1.0) if i == _on and _song != "" else 0.0
		var quick := 0.08 if _song in ["sieg", "niederlage"] and i == _on else FADE
		now = move_toward(now, goal, delta / quick)
		p.volume_db = linear_to_db(maxf(now, 0.001))
		if now <= 0.001 and goal == 0.0 and i != _on:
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
			what = STEPS.get(s.kind, "marsch")
		for w: String in [what, "heilung" if s.mend_t > 0.0 else ""]:
			if w != "":
				var h := hearing(s.pos)
				if h > closest.get(w, [0.0])[0]:
					closest[w] = [h, s]
	const PAUSE := {"oger": 7.0, "bauen": 0.9, "hufe": 0.72, "marsch": 0.58, "marsch_schwer": 0.7, "marsch_leicht": 0.5, "marsch_pfote": 0.44, "heilung": 6.0, "ruf_wagen": 1.6}
	const FORCE := {"heilung": 0.45, "ruf_wagen": 0.3, "bauen": 0.8}
	var walks := closest.keys().filter(func(w: String) -> bool: return w == "hufe" or w.begins_with("marsch"))
	walks.sort_custom(func(a: String, b: String) -> bool: return closest[a][0] > closest[b][0])
	for w: String in walks.slice(WALKS):
		closest.erase(w)
	for w: String in closest:
		if _due(w, PAUSE[w]):
			_effect(w, closest[w][1].pos, FORCE.get(w, 1.0))
	if not fights.is_empty() and _due("schwert", maxf(0.38 / sqrt(fights.size()), 0.13)):
		var s: Squad = fights.pick_random()
		_effect(ARMS.get(s.kind, "schwert") if randf() < 0.68 else "treffer", s.pos, 1.0)
	# Hitze der Schlacht: schnell da. Der Kampf ist vorbei, sobald niemand mehr einen Gegner hat
	var hot := 0.0
	for s in battle.squads:
		if s.side == Squad.GOOD and not s.dead and s.combat_t > 0.0 and (s.fighting or s.foe != null or s.combat_t > 2.4):
			hot += 0.34 if s.kind != "wagon" else 0.6
	if mission.phase == "fight":
		hot = maxf(hot, 0.55)
	_final = mission.relief != null and not mission.over and mission.relief.stage in [Relief.BOSS, Relief.LAST]
	if _final and mission.relief.stage == Relief.BOSS:
		hot = 1.0 # solange er steht, gibt es keine Ruhe
	if hot > 0.0:
		_calm_t = AFTER
		_want_heat = 1.0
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
	var sound: AudioStream = _cry(_speaker, due[1]) if due[1] is String else (_beep(_speaker) if style() in ["wort", "ton"] else _ton(_speaker, due[1]))
	if sound == null:
		return
	_mouth = (_mouth + 1) % _mouths.size()
	var m := _mouths[_mouth]
	m.stream = sound
	m.volume_db = linear_to_db(due[2])
	m.play()


## Spielt die Aufnahme zu diesem Text. false, wenn es keine gibt.
func _speak(text: String) -> bool:
	var line: String = Spoken.OF.get(text.md5_text().left(8), "")
	var file := tongue() + "_" + line
	var sound := _stream("sprache/%s.ogg" % file) if line != "" else null
	if sound == null or not Spoken.MARKS.has(file):
		return false
	var marks: Array = Spoken.MARKS[file] # Anteil des Textes und Zeitpunkt im Wechsel
	var quick := speed()
	var k := 0
	_plan = []
	_times = PackedFloat32Array()
	for i in text.length() + 1:
		var part := float(i) / text.length()
		while k + 3 < marks.size() - 2 and part > marks[k + 2]:
			k += 2
		var at := remap(part, marks[k], marks[k + 2], marks[k + 1], marks[k + 3]) if marks[k + 2] > marks[k] else float(marks[k + 3])
		_times.append(at / quick if quick > 0.0 else 0.0)
	_long = sound.get_length()
	_spoken = true
	_mouth = (_mouth + 1) % _mouths.size()
	_mouths[_mouth].stream = sound
	_mouths[_mouth].volume_db = 0.0
	_mouths[_mouth].play()
	return true


static func _cry(who: String, mood: String) -> AudioStream:
	return _stream("stimmen/%s_%s_%s.ogg" % [LIKE.get(who, who), style(), mood])


## Der Piep des Texttons, eine eigene Hoehe je Figur oder je Volk
static func _beep(who: String) -> AudioStream:
	var own := _stream("stimmen/%s_text.wav" % who)
	return own if own else _stream("stimmen/%s_text.wav" % LIKE.get(who, who))


## Eine Datei je Figur, darin drei gleich lange Felder: Ton, Nebenton, Satzende.
func _ton(who: String, field: int) -> AudioStream:
	if who not in _slots:
		var out := []
		var all := _stream("stimmen/%s_ton.wav" % LIKE.get(who, who)) as AudioStreamWAV
		if all and all.format == AudioStreamWAV.FORMAT_16_BITS:
			var step := all.data.size() / 6 * 2
			for i in 3:
				var w := AudioStreamWAV.new()
				w.format = AudioStreamWAV.FORMAT_16_BITS
				w.mix_rate = all.mix_rate
				w.data = all.data.slice(i * step, (i + 1) * step)
				out.append(w)
		_slots[who] = out
	return _slots[who][field] if _slots[who].size() > field else null


## Gefuehl der Zeile, leer heisst ohne Ausruf.
static func _mood(who: String, text: String, mood: String) -> String:
	if who == "chronik" or style() in ["wort", "ton", "aus"]:
		return ""
	if mood in MOODS:
		return mood
	for c in text:
		if c in ".!?…":
			return "fragend" if c == "?" else "entschlossen"
	return "entschlossen"


## Zeitpunkt jedes Zeichens. Satzzeichen geben danach eine Pause, der Ausruf bekommt Vorsprung.
static func _clock(who: String, text: String, mood: String, secs: float) -> PackedFloat32Array:
	var out := PackedFloat32Array([0.0])
	var sum := 0.0
	for c in text:
		sum += 5.0 if c in ",;:" else (8.0 if c in ".!?…\n" else (4.0 if c in "–—" else (0.0 if c in "„“”\"»«" else 1.0)))
		out.append(sum)
	var lead: float = LEAD + MOODS.get(mood, 0.0) * 0.5
	var pace: float = 1.0 / (WHO[who] * maxf(speed(), 1.0)) if secs <= 0.0 else maxf(secs - lead, 0.1) / maxf(sum, 1.0)
	for i in out.size():
		out[i] = out[i] * pace + lead
	out[0] = 0.0
	return out


## Sprechplan: [Zeit, Gefuehl als Name oder Feld des Texttons, Staerke]
static func plan(who: String, text: String, mood: String, secs := 0.0) -> Array:
	if style() == "aus":
		return []
	var times := _clock(who, text, mood, secs)
	var out: Array = []
	if style() in ["wort", "ton"]:
		var due := 0.0
		for k in text.length():
			if text[k] in ".,;:!?…\n–—„“”\"»«":
				continue # in den Pausen schweigt er
			due = maxf(due, times[k])
			while due < times[k + 1]:
				out.append([due, 0, 0.85])
				due += BEAT
		return out
	var from := 0.0
	if mood != "":
		out.append([0.05, mood, 1.0])
		from = 0.05 + MOODS[mood] * 0.9 # der Textton wartet den Ausruf ab
	var since := 0 # Zeichen seit Satzbeginn
	var word := 0
	for k in text.length():
		var c := text[k]
		if c in ".!?…\n":
			if since > 0 and times[k] >= from:
				out.append([times[k], 2, 0.9])
			since = 0
			continue
		if c in "„“”\"»«" or (c == " " and since == 0):
			continue
		word += int(c == " ")
		# Der letzte Ton vor dem Satzende faellt weg, sonst stolpert der Schluss
		if since % EVERY == 0 and times[k] >= from and (k + 1 >= text.length() or text[k + 1] not in ".!?…"):
			out.append([times[k], int(word % 3 == 1), 0.8])
		since += 1
	return out

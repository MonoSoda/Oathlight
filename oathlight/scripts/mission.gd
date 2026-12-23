class_name Mission
extends Node3D
## Regeln der Missionen: Doerfer einnehmen, Truppen ausheben, Angriffe der Horde
## und die drei Ziele erobern, halten und geleiten.

signal ended(won: bool, text: String)
signal news(text: String)
signal mustered(s: Squad) # Ausbildung beendet
signal reward(ids: Array[String]) # Welle geschafft, Spieler waehlt

const REACH := 9.0 # so nah muss der Hauptmann am Dorfplatz stehen
const GUARD := 15.0 # Feinde in diesem Umkreis verhindern die Einnahme
# Jeder Soldat ist ein Bewohner weniger. Der Hauptmann bringt sein Gefolge mit.
const COST := {"guard": 24, "dwarf": 20, "archer": 16, "rider": 14, "hare": 16, "wolf": 18, "cat": 16, "captain": 10}
const TRAIN := {"guard": 11.0, "dwarf": 12.0, "archer": 11.0, "rider": 15.0, "hare": 8.0, "wolf": 14.0, "cat": 10.0, "captain": 10.0} # Sekunden
const QUEUE := 3
const MAX_OWN := 12

var level := {}
var wagons: Array[Squad] = []
var terrain: Terrain
var battle: Battle
var spawn: Callable # (Art, Ort, Blickrichtung) -> Squad
var villages: Array[Village] = []
var over := false
var won := false
var clock := 0.0
var _raid_t := 0.0
var _raids := 0
var _plan_t := 0.0
var _convoy_t := 0.0
# Wellenmodus
var wave := 0 # ueberstandene Wellen
var phase := "" # build, fight oder boon
var timer := 0.0
var gates: Array[Dictionary] = [] # Angriffsrichtungen der naechsten Welle
var offered: Array[String] = []


func setup(t: Terrain, b: Battle, make: Callable) -> void:
	terrain = t
	battle = b
	spawn = make
	level = Levels.now()
	for title: String in level["places"]:
		var v := Village.new()
		add_child(v)
		v.setup(terrain, title, level["places"][title])
		villages.append(v)


func start() -> void:
	over = false
	won = false
	clock = 0.0
	_raid_t = level["raid"]["first"]
	_raids = 0
	for v in villages:
		v.side = level["places"][v.title]["side"]
		v.folk = level["places"][v.title]["folk"]
		v.progress = 0.0
		v.queue.clear()
	for g: Array in level["troops"]:
		var s: Squad = spawn.call(g[0], g[1], 0.0 if Squad.KINDS[g[0]]["side"] == Squad.EVIL else PI * 0.75)
		s.home = g[1]
	wave = 0
	phase = ""
	gates.clear()
	battle.camp = fort().at
	if level["kind"] == "waves":
		_prepare(40.0)
	wagons.clear()
	if level["kind"] == "escort":
		var road: Array = level["roads"][0]
		for i in 3:
			var at: Vector2 = road[0].lerp(road[1], 0.4 - i * 0.18)
			var w: Squad = spawn.call("wagon", at, atan2(road[1].x - road[0].x, road[1].y - road[0].y))
			w.set_meta("next", 1)
			wagons.append(w)


func fort() -> Village:
	for v in villages:
		if v.main:
			return v
	return villages[-1]


## Was unter dem Auftrag angezeigt wird.
func status() -> String:
	if level["kind"] == "hold":
		var left := maxi(0, ceili(level["time"] - clock))
		return tr("Noch %d:%02d") % [left / 60, left % 60]
	if level["kind"] == "waves":
		if phase == "fight":
			return tr("Welle %d: noch %d Trupps") % [wave + 1, squads_of(Squad.EVIL)]
		var names := PackedStringArray()
		for g in gates:
			names.append(tr(g["name"]))
		return tr("Welle %d in %d s aus: %s") % [wave + 1, ceili(timer), ", ".join(names)]
	if level["kind"] == "escort":
		return tr("Kristallwagen: %d von 3") % wagons.size()
	return ""


func captain() -> Squad:
	for s in battle.squads:
		if s.kind == "captain" and not s.dead:
			return s
	return null


func has_captain(v: Village) -> bool:
	var c := captain()
	return c != null and c.pos.distance_to(v.at) < REACH


func squads_of(side: int) -> int:
	return battle.squads.filter(func(s: Squad) -> bool: return s.side == side and s.kind != "wagon").size()


## Leer, wenn das Ausheben moeglich ist, sonst der Grund.
func refusal(v: Village, kind: String) -> String:
	if over or v.side != Squad.GOOD:
		return tr("Das Dorf gehört dir nicht.")
	if kind == "captain":
		if captain() or villages.any(func(w: Village) -> bool: return w.queue.any(func(q: Dictionary) -> bool: return q["kind"] == "captain")):
			return tr("Du hast schon einen Hauptmann.")
	elif not has_captain(v):
		return tr("Nur der Hauptmann kann hier Truppen ausheben.")
	if v.folk < cost(kind):
		return tr("Zu wenige Bewohner.")
	if v.queue.size() >= QUEUE:
		return tr("Hier werden schon drei Trupps ausgebildet.")
	if squads_of(Squad.GOOD) + in_training() >= MAX_OWN:
		return tr("Mehr als %d Trupps kannst du nicht führen.") % MAX_OWN
	return ""


func in_training() -> int:
	var n := 0
	for v in villages:
		n += v.queue.size()
	return n


func cost(kind: String) -> int:
	return COST[kind] + 3 * battle.boon("last")


## Schickt Bewohner in die Ausbildung. Sie laufen nacheinander, hoechstens drei je Dorf.
func recruit(v: Village, kind: String) -> bool:
	var why := refusal(v, kind)
	if why != "":
		news.emit(why)
		return false
	v.folk -= cost(kind)
	v.queue.append({"kind": kind, "left": TRAIN[kind], "time": TRAIN[kind]})
	return true


func _train(v: Village, delta: float) -> void:
	if v.queue.is_empty():
		return
	v.queue[0]["left"] -= delta
	if v.queue[0]["left"] <= 0.0:
		var kind: String = v.queue.pop_front()["kind"]
		mustered.emit(spawn.call(kind, _free_spot(v), PI / 2.0))


func _free_spot(v: Village) -> Vector2:
	for r: float in [5.0, 7.5, 18.0, 24.0]:
		for i in 8:
			var p := v.at + Vector2.from_angle(PI / 2.0 + i * TAU / 8.0) * r
			if terrain.walkable(p) and not battle.squads.any(func(s: Squad) -> bool: return s.pos.distance_to(p) < 5.0):
				return p
	return v.at


func step(delta: float) -> void:
	if over:
		return
	clock += delta
	if level["kind"] == "waves":
		_waves(delta)
		if over or phase == "boon":
			return
	for v in villages:
		if v.side == Squad.GOOD and battle.boon("folk") > 0:
			v.folk += Village.GROWTH * 0.45 * battle.boon("folk") * delta
		v.folk = minf(v.folk + Village.GROWTH * (level["raid"].get("growth", 1.0) if v.side == Squad.EVIL else 1.0) * delta, Village.MAX_FOLK - 16.0 * battle.boon("oath"))
		_occupy(v, delta)
		_train(v, delta)
	battle.posts.assign(villages.filter(func(v: Village) -> bool: return v.side == Squad.GOOD).map(func(v: Village) -> Vector2: return v.at))
	if level["kind"] == "escort":
		_convoy(delta)
	_plan_t -= delta
	if _plan_t <= 0.0:
		_plan_t = 1.5
		_lead_waves()
	_raid_t -= delta
	if _raid_t <= 0.0:
		_raid_t = level["raid"]["every"]
		_raise_wave()
	var c := captain()
	if c and c.combat_t <= 0.0 and villages.any(func(v: Village) -> bool: return v.side == Squad.GOOD and has_captain(v)):
		c.hp = minf(c.hp + 6.0 * delta, c.stats["hp"])
	if not over:
		_judge(c)


func _judge(c: Squad) -> void:
	if level["kind"] == "hold":
		if clock >= level["time"]:
			_end(true, tr("Sieg! Der Bund ist da, die Wacht ist gerettet."))
		return
	if level["kind"] in ["escort", "waves"]:
		return
	var home := villages.any(func(v: Village) -> bool: return v.side == Squad.GOOD)
	if c == null and not home:
		_end(false, tr("Niederlage. Ohne Hauptmann und ohne Dorf ist das Tal verloren."))


func _occupy(v: Village, delta: float) -> void:
	var ours := battle.nearby(v.at, GUARD, Squad.GOOD) > 0
	var theirs := battle.nearby(v.at, GUARD, Squad.EVIL) > 0
	var by := Village.NONE
	if has_captain(v) and not theirs and v.side != Squad.GOOD:
		by = Squad.GOOD
	elif theirs and not ours and v.side == Squad.GOOD:
		by = Squad.EVIL
	if by == Village.NONE:
		v.progress = maxf(v.progress - delta * 0.3, 0.0)
		return
	if by != v.taker:
		v.progress = 0.0
	v.taker = by
	v.progress += delta / (6.0 if by == Squad.GOOD else 10.0)
	if v.progress < 1.0:
		return
	v.progress = 0.0
	v.side = by
	if v == fort() and level["kind"] in ["hold", "waves"] and by == Squad.EVIL:
		if level["kind"] == "waves":
			finish()
		else:
			_end(false, tr("Niederlage. Das Lager ist gefallen."))
	elif level["kind"] == "hold" and not villages.any(func(w: Village) -> bool: return w.side == Squad.EVIL):
		_end(true, tr("Sieg! Kein Hordenlager bedroht die Wacht mehr."))
	elif v == fort() and level["kind"] == "capture" and by == Squad.GOOD:
		_end(true, tr("Sieg! Die Schartenburg ist gefallen, das Tal ist wieder frei."))
	elif by == Squad.GOOD:
		news.emit(tr("%s gehört jetzt dir. Der Hauptmann kann hier Truppen ausheben.") % tr(v.title))
	else:
		news.emit(tr("Die Horde hat %s zurückerobert!") % tr(v.title))


## Legt fest, woher die naechste Welle kommt, und gibt Zeit zum Aufstellen.
func _prepare(seconds: float) -> void:
	phase = "build"
	timer = seconds
	var all: Array = level["gates"].duplicate()
	all.shuffle()
	var ways := 1 if wave < 3 else (2 if wave < 7 else 3)
	gates.assign(all.slice(0, ways))


## Der Spieler ruft die Welle vorzeitig.
func call_wave() -> void:
	if phase == "build":
		timer = 0.0


func _waves(delta: float) -> void:
	timer -= delta
	if phase == "build":
		if timer <= 0.0:
			_launch()
		return
	if phase != "fight":
		return
	for s in battle.squads:
		# Feldscher
		if s.side == Squad.GOOD and battle.boon("medic") > 0 and s.combat_t <= 0.0 and s.pos.distance_to(fort().at) < 24.0:
			s.heal(3.0 * battle.boon("medic") * delta)
	if squads_of(Squad.EVIL) > 0:
		return
	wave += 1
	Lang.mark_wave(wave)
	if wave == level["waves"]:
		won = true
		Lang.mark_won(Levels.current)
	phase = "boon"
	offered = Boons.offer(battle.boons, squads_of(Squad.GOOD) < MAX_OWN)
	reward.emit(offered)


## Jeder dritte Trupp schiesst. Bei den uebrigen kommt mit jeder Welle ab der dritten
## ein weiteres Volk dazu, bis das bunte Heer des Daemonenfuersten beisammen ist.
static func horde_kind(i: int, age: int) -> String:
	if i % 3 == 2:
		return "darkelf"
	var folk: Array[String] = ["goblin", "orc", "imp", "undead"]
	return folk[(i - i / 3 + age) % clampi(age, 1, folk.size())]


func _launch() -> void:
	phase = "fight"
	var n := mini(2 + wave / 2 + int(wave >= 7), 11)
	var tough := 1.0 + 0.05 * wave + (0.1 * (wave - 9) if wave > 9 else 0.0)
	var kinds: Array[String] = []
	for i in n:
		kinds.append(horde_kind(i, wave))
	var boss := (wave + 1) % 5 == 0
	if boss:
		kinds.append("ogre")
	for i in kinds.size():
		var g: Dictionary = gates[i % gates.size()]
		var to_camp: Vector2 = (fort().at - g["at"]).normalized()
		var lane := i / gates.size()
		var at: Vector2 = g["at"] + to_camp.orthogonal() * ((lane % 3) - 1) * 9.0 - to_camp * (lane / 3) * 8.0
		if not terrain.walkable(at):
			at = g["at"]
		var s: Squad = spawn.call(kinds[i], at, atan2(to_camp.x, to_camp.y))
		s.wave = true
		s.toughen(tough)
		if kinds[i] == "ogre":
			s.trait_name = "iron" if (wave + 1) % 10 == 5 else "roar"
	if boss:
		news.emit(tr("Ein steinhäutiger Oger führt sie an. Pfeile richten bei ihm wenig aus.") if (wave + 1) % 10 == 5 else tr("Ein brüllender Oger treibt sie an. Feinde in seiner Nähe schlagen härter zu."))
	else:
		news.emit(tr("Die Horde greift an!"))


func pick(id: String) -> void:
	if phase != "boon" or id not in offered:
		return
	if id == "cohort":
		spawn.call("dwarf", _free_spot(fort()), PI)
	else:
		battle.boons[id] = battle.boon(id) + 1
	_prepare(30.0)
	news.emit(tr("Stelle deine Truppen auf. Das Horn ruft die nächste Welle früher."))


## Ende der Runde: Lager gefallen oder nach Welle zehn freiwillig aufgehoert.
func finish() -> void:
	var text := tr("Sieg! %d Wellen überstanden. Bestwert: %d") if won else tr("Das Lager ist gefallen. %d Wellen überstanden. Bestwert: %d")
	_end(won, text % [wave, maxi(wave, Lang.best_wave())])


## Die Wagen folgen der Strasse, halten Abstand und warten, solange Feinde nahe sind.
func _convoy(delta: float) -> void:
	_convoy_t -= delta
	if _convoy_t > 0.0:
		return
	_convoy_t = 0.4
	wagons = wagons.filter(func(w: Squad) -> bool: return is_instance_valid(w) and not w.dead)
	if wagons.size() < 2:
		_end(false, tr("Niederlage. Zu viele Kristallwagen sind verloren."))
		return
	var road: Array = level["roads"][0]
	var arrived := 0
	for i in wagons.size():
		var w := wagons[i]
		var next: int = w.get_meta("next")
		if next < road.size() and w.pos.distance_to(road[next]) < 4.0 + (i * 5.0 if next == road.size() - 1 else 0.0):
			next += 1
			w.set_meta("next", next)
			w.path.clear()
		# Wer hinter einem geparkten Wagen ansteht, ist ebenfalls am Ziel
		if next == road.size() - 1 and i > 0 and wagons[i - 1].get_meta("next") >= road.size() and wagons[i - 1].pos.distance_to(w.pos) < 9.0:
			next += 1
			w.set_meta("next", next)
		if next >= road.size():
			arrived += 1
			w.path.clear()
			continue
		var danger := battle.squads.any(func(s: Squad) -> bool: return s.side == Squad.EVIL and s.seen and s.pos.distance_to(w.pos) < 27.0)
		var crowded := i > 0 and wagons[i - 1].pos.distance_to(w.pos) < 7.5
		if clock < 20.0 or danger or crowded:
			w.path.clear()
		elif w.path.is_empty():
			w.go(road[next])
	if arrived == wagons.size():
		_end(true, tr("Sieg! Die Kristalle sind da, der Wachturm leuchtet wieder."))


func _raise_wave() -> void:
	var fresh := 0
	var want: int = 1 if _raids < 1 else level["raid"]["squads"] + int(_raids >= 6)
	for v in villages:
		if v.side != Squad.EVIL or fresh >= want or squads_of(Squad.EVIL) >= level["raid"]["cap"]:
			continue
		var kind := horde_kind(_raids + fresh, _raids)
		if v.folk < 24.0:
			continue
		v.folk -= 24.0
		var s: Squad = spawn.call(kind, _free_spot(v), -PI / 2.0)
		s.wave = true
		fresh += 1
	_raids += 1


func _lead_waves() -> void:
	for s in battle.squads:
		if not s.wave or s.dead or s.foe or s.chasing or s.combat_t > 0.0:
			continue
		var best := Vector2.INF
		for v in villages:
			if v.side == Squad.GOOD and (best == Vector2.INF or s.pos.distance_to(v.at) < s.pos.distance_to(best)):
				best = v.at
		# Der Tross ist die lohnendere Beute
		for w in wagons:
			if s.pos.distance_to(w.pos) < 90.0 or best == Vector2.INF:
				best = w.pos
				break
		if best != Vector2.INF and s.home.distance_to(best) > 1.0:
			s.pace = 0.75
			s.go(best)


func _end(win: bool, text: String) -> void:
	over = true
	won = win
	ended.emit(win, text)

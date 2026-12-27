class_name Crafts
extends Node3D
## Freies Bauen der Pioniere beider Seiten: Aus Leuten des Trupps wird Belagerungsgeraet,
## das als eigener Trupp zieht.

signal told(text: String)
signal hit(at: Vector2, force: float) # eigener Felsen, trifft auch Gebaeude

# run: Funktion, die am Ende (oder sofort) ausgefuehrt wird.
const LIST := {
	"tower": {"name": "Schützenturm", "short": "Turm", "icon": "tower", "crew": 0, "time": 12.0, "run": "_tower", "text": "Ein Trupp Bogenschützen kann hinauf und sieht und schießt weiter. Tippe auf die Karte, um den Platz zu wählen."},
	"catapult": {"name": "Katapult", "icon": "catapult", "crew": 6, "time": 16.0, "run": "_muster", "text": "6 Pioniere bemannen ein Katapult. Es fährt als eigener Trupp und wirft einzelne Felsen oder viele kleine Steine."},
	"ram": {"name": "Rammbock", "icon": "ram", "crew": 5, "time": 13.0, "run": "_muster", "text": "5 Pioniere schieben einen Rammbock. Er zertrümmert Dörfer der Horde und ihr Kriegsgerät, gegen Fußtruppen ist er schwach."},
	"belfry": {"name": "Belagerungsturm", "short": "Rollturm", "icon": "belfry", "crew": 6, "time": 22.0, "run": "_muster", "text": "6 Pioniere schieben einen Turm an den Zaun. Dort klappt eine Brücke herunter, und Fußtruppen kommen ohne Tor auf den Laufgang."},
}
## Nur zu haben, solange eine heile Bruecke in der Naehe steht
const RAZE := {"raze": {"name": "Brücke einreißen", "short": "Einreißen", "icon": "raze", "crew": 0, "time": 999.0, "run": "", "text": "Die Pioniere reißen die Brücke ein. Dann kommt auch die Horde nicht mehr herüber. Aufbauen könnt ihr sie später wieder."}}
const HAND := 90.0 # so weit gehen Pioniere dafuer
const HORDE := {"ram": "hordram", "catapult": "hurler"} # Bauten der Schanzgoblins
const LEAST := 4 # bleiben weniger uebrig, gehen alle zum neuen Trupp
const REACH := 46.0 # Wurfweite der Katapulte
const SINGLE := [4.0, 46.0, 170.0, 110.0] # ein Felsen: Umkreis, Leute, Kriegsgeraet, Gebaeude
const SPREAD := [4.2, 11.0, 9.0, 4.0] # dasselbe fuer jeden der kleinen Steine
const HAIL := 6 # so viele kleine Steine
const STONES := 12 # so viele Felsen hat ein Katapult der Horde, dann stuermt die Mannschaft
const YARD := 46.0 # so weit vor dem Tor baut die Horde, ausser Reichweite der Schuetzen

var battle: Battle
var spawn: Callable # wie in Mission
var shots := Shots.new()
var _plans := {} # Trupp -> Vorbau, solange er noch hingeht
var _yards := {} # Trupp -> Baustelle, wird aus dem Stand der Trupps abgeleitet


func setup(b: Battle) -> void:
	battle = b
	shots.terrain = b.terrain
	add_child(shots)


func clear() -> void:
	for y: Rise in _yards.values():
		y.queue_free()
	_yards.clear()
	for p: Blueprint in _plans.values():
		p.queue_free()
	_plans.clear()
	shots.clear()


static func builds(s: Squad) -> bool:
	return s.kind in ["engineer", "sapper"]


## Warum dieser Trupp das (hier) nicht bauen kann, sonst leer.
func refusal(s: Squad, what: String, at := Vector2.INF) -> String:
	if what == "tower":
		if s.skill_wait > 0.0:
			return tr("Die Pioniere müssen sich noch %d s ausruhen.") % ceili(s.skill_wait)
		if at == Vector2.INF:
			return battle.refusal(s)
		if battle.outposts.size() >= Outpost.MOST:
			return tr("Mehr als drei Schützentürme könnt ihr nicht halten.")
	if s.combat_t > 0.0:
		return tr("Unter Angriff können Pioniere nicht bauen.")
	if what == "raze":
		return "" if span(s) else tr("Hier steht keine Brücke.")
	if s.men < LIST[what]["crew"]:
		return tr("Dafür sind es zu wenige Pioniere.")
	return battle.spot(what, at) if at != Vector2.INF else ""


## Naechste heile Bruecke, die diese Pioniere einreissen koennen, oder null.
func span(s: Squad) -> Bridge:
	var best: Bridge = null
	for b in battle.terrain.bridges:
		if b.whole() and b.at.distance_to(s.pos) < HAND and (best == null or b.at.distance_to(s.pos) < best.at.distance_to(s.pos)):
			best = b
	return best


## Was dieser Trupp gerade bauen kann
func offers(s: Squad) -> Dictionary:
	var out := LIST.merged(RAZE) if span(s) else LIST.duplicate()
	if not battle.terrain.level.get("belfry", false):
		out.erase("belfry") # nur dort, wo es einen Zaun zu erstuermen gibt
	return out


## Beginnt den Bau dort, wo der Trupp steht, oder schickt ihn erst zum gewaehlten Ort.
## Leute werden erst abgezogen, wenn er fertig ist.
func start(s: Squad, what: String, at := Vector2.INF) -> bool:
	if refusal(s, what, at) != "":
		return false
	if what == "raze":
		var to := span(s).bench(s.pos)
		if s.pos.distance_to(to) > 3.0 and not s.order(to):
			return false
		s.craft = {"what": "raze", "left": 999.0, "time": 999.0, "at": to, "walk": true}
		return true
	if at == Vector2.INF:
		if what == "tower":
			return battle.use_skill(s)
		at = s.pos
	if s.pos.distance_to(at) < 1.5:
		return _begin(s, what, at)
	var way := (at - s.pos).angle()
	if not s.order(at):
		return false
	s.craft = {"what": what, "left": LIST[what]["time"], "time": LIST[what]["time"], "at": at, "yaw": PI / 2.0 - way, "walk": true}
	return true


func _begin(s: Squad, what: String, at: Vector2) -> bool:
	var yaw: float = s.craft.get("yaw", s.yaw)
	s.craft = {}
	s.path.clear()
	s.marching = false
	s.foe = null
	s.chasing = false
	s.home = s.pos
	if what == "tower":
		return battle.use_skill(s, at)
	s.craft = {"what": what, "left": LIST[what]["time"], "time": LIST[what]["time"], "at": at, "yaw": yaw}
	return true


func step(delta: float) -> void:
	shots.step(delta)
	for s in battle.squads.duplicate():
		if s.dead or s.craft.is_empty():
			continue
		var c: Dictionary = s.craft
		if s.combat_t > 0.0:
			s.craft = {}
			if s.side == Squad.GOOD:
				told.emit(tr("Der Bau ist abgebrochen, die Pioniere werden angegriffen!"))
			continue
		if not s.path.is_empty():
			continue
		if c["what"] == "raze":
			# Die Arbeit selbst zaehlt die Bruecke, hier endet nur der Auftrag
			c["walk"] = false
			if span(s) == null or span(s).bench(s.pos).distance_to(s.pos) > Bridge.NEAR:
				s.craft = {}
			continue
		if c.get("walk", false):
			var no := tr("Dort kommen die Pioniere nicht hin.") if s.pos.distance_to(c["at"]) > 3.0 else refusal(s, c["what"], c["at"])
			if no == "" and not _begin(s, c["what"], c["at"]):
				no = battle.refusal(s)
			if no != "":
				s.craft = {}
				told.emit(no)
			continue
		s.work = "baut"
		s.ring = c.get("at", s.pos)
		if s.side == Squad.EVIL:
			# Das Haemmern verraet sie
			s.seen = true
			s.visible = true
		c["left"] -= delta * battle.haste() if s.side == Squad.GOOD else delta
		if c["left"] <= 0.0:
			s.craft = {}
			s.ring = Vector2.INF
			call(LIST[c["what"]]["run"], s, c)
	_show_yards()
	for br in battle.terrain.bridges:
		if br.step(delta, battle):
			Sound.play("bruecke")
			told.emit(tr("Die Brücke steht wieder! Jetzt führt ein neuer Weg über den Fluss."))


## Platz neben der Baustelle, auf den die Pioniere danach treten.
func aside(s: Squad) -> Vector2:
	for i in 8:
		var a := s.yaw + PI / 2.0 + (i + 1) / 2 * (PI / 4.0 if i % 2 else -PI / 4.0)
		var p := s.pos + Vector2(sin(a), cos(a)) * 6.5
		if battle.terrain.open(p) and battle.terrain.linked(s.pos, p) and not battle._fenced(s, p) and not battle.outposts.any(func(o: Outpost) -> bool: return o.at.distance_to(p) < 5.0):
			return p
	return s.pos


## Zeigt, wie weit jeder Bau ist. Bricht ein Trupp ab, verschwindet die Baustelle.
## Solange die Pioniere noch unterwegs sind, steht dort der durchsichtige Vorbau.
func _show_yards() -> void:
	for s: Variant in _yards.keys():
		if not is_instance_valid(s) or s.dead or _share(s) < 0.0:
			_yards[s].queue_free()
			_yards.erase(s)
	for s: Variant in _plans.keys():
		if not is_instance_valid(s) or s.dead or not s.craft.get("walk", false):
			_plans[s].queue_free()
			_plans.erase(s)
	for s in battle.squads:
		if s.craft.get("what", "") == "raze":
			continue
		if not s.dead and s.craft.get("walk", false) and s not in _plans:
			_plans[s] = Blueprint.new()
			add_child(_plans[s])
			_plans[s].put(s.craft["what"], battle.terrain, s.craft["at"], s.craft["yaw"], true)
		var share := _share(s)
		if share < 0.0 or s.dead:
			continue
		if s not in _yards:
			var what: String = s.craft.get("what", "tower")
			var at: Vector2 = s.craft.get("at", s.pos) if what != "tower" else s.get_meta("site")
			var y := Rise.new()
			add_child(y)
			y.position = Vector3(at.x, battle.terrain.height(at.x, at.y), at.y)
			y.rotation.y = s.craft.get("yaw", s.yaw) if what != "tower" else 0.0
			var kit := TowerLook.watch() if what == "tower" else Machines.engine(what, s.side == Squad.EVIL)
			y.setup(kit)
			_yards[s] = y
		_yards[s].show_share(share)
		_yards[s].visible = s.visible


## Fortschritt des Baus oder -1, wenn der Trupp nichts baut.
func _share(s: Squad) -> float:
	if s.craft.get("walk", false):
		return -1.0
	if s.craft.get("what", "") == "raze":
		return -1.0
	if not s.craft.is_empty():
		return 1.0 - float(s.craft["left"]) / float(s.craft["time"])
	if s.kind == "engineer" and s.skill_t > 0.0 and s.has_meta("site") and s.get_meta("site") != Vector2.INF:
		return 1.0 - s.skill_t / float(Squad.SKILLS["engineer"]["time"])
	return -1.0


## Aus einem Teil der Leute wird ein neuer Trupp, genau dort, wo er gebaut wurde. Er zaehlt nicht zur Obergrenze.
func _muster(s: Squad, c: Dictionary) -> void:
	var crew: int = LIST[c["what"]]["crew"]
	var rest := s.men - crew
	var n: Squad = spawn.call(HORDE[c["what"]] if s.side == Squad.EVIL else c["what"], c.get("at", s.pos), c.get("yaw", s.yaw))
	n.band = s.band
	n.wave = s.wave
	if s.side == Squad.EVIL:
		n.toughen(float(s.stats["hp"]) / float(Squad.KINDS[s.kind]["hp"]))
	if s.has_meta("gate"):
		n.set_meta("gate", s.get_meta("gate"))
	if rest < LEAST:
		s.hurt(s.hp + 1.0)
	else:
		s.detach(crew)
		s.go(aside(s))
		s.marching = s.side == Squad.GOOD and not s.path.is_empty() # sonst schieben sich beide gegenseitig weg
	if s.side == Squad.GOOD:
		Sound.play("fertig")
		told.emit(tr("%s ist bereit und hört auf deine Befehle.") % tr(n.stats["name"]) + (" " + tr("Alle Pioniere fahren mit.") if rest < LEAST else ""))


func drag(s: Squad) -> float:
	return 0.5 if s.side == Squad.EVIL and battle.terrain.castle and battle.terrain.castle.works.slows(s.pos) else 1.0


## Geraet ist im Nahkampf leicht zu zerlegen, am besten von Reitern. Der eigene Rammbock zerdrueckt es.
static func versus(a: Squad, b: Squad) -> float:
	if not b.stats.has("machine"):
		return 1.0
	return {"rider": 6.5, "ram": 6.0}.get(a.kind, 2.4)


## Geraet denkt anders als ein Trupp. Liefert true, wenn hier alles getan ist.
func drive(s: Squad, delta: float) -> bool:
	if s.kind == "ram":
		return false
	s.fighting = false
	if s.kind == "belfry":
		s.foe = null # sonst dreht er sich unter Beschuss nicht zum Zaun
		return true # das Andocken regelt Rampart
	if s.kind == "hordram":
		if s.path.is_empty() and s.repath_t <= 0.0 and s.pos.distance_to(s.home) > 5.0:
			s.repath_t = 1.0
			s.pace = 1.0
			s.go(s.home)
		return true
	s.fling_t -= delta
	s.volley_t -= delta
	if s.foe and (s.foe.dead or not s.foe.seen):
		s.foe = null
	if s.side == Squad.GOOD and s.foe and s.pos.distance_to(s.foe.pos) > REACH and not battle._walled(s, s.foe):
		if s.repath_t <= 0.0:
			s.repath_t = 0.5
			s.path = battle.terrain.find_path(s.pos, s.foe.pos, false)
			s.chasing = true
		return true
	if s.chasing:
		s.chasing = false
		s.path.clear()
	if s.raze and s.raze.side == Squad.EVIL and s.pos.distance_to(s.raze.post) < REACH - 4.0:
		s.path.clear() # nah genug, um den Turm zu treffen
		s.marching = false
		s.home = s.pos
	if not s.path.is_empty():
		return true
	var to := aim(s)
	if to == Vector2.INF:
		return true
	s.face(to, delta)
	if s.volley_t <= 0.0:
		s.fling_t = 0.7
		s.shots += 1
		var from := Vector3(s.pos.x, battle.ground(s) + 4.0, s.pos.y)
		if s.side == Squad.EVIL:
			s.volley_t = 8.0
			shots.launch(from, to, true, func(p: Vector2) -> void: smash(p, Squad.EVIL))
		elif s.scatter:
			s.volley_t = 6.5
			for i in HAIL:
				var off := Vector2.from_angle(i * TAU / (HAIL - 1) + s.shots) * 3.8 if i > 0 else Vector2.ZERO
				shots.launch(from, to + off, true, func(p: Vector2) -> void: smash(p, Squad.GOOD, 1.0, SPREAD, off == Vector2.ZERO), null, 0.45, i == 0)
		else:
			s.volley_t = 10.0
			shots.launch(from, to, true, func(p: Vector2) -> void: smash(p, Squad.GOOD, 1.0, SINGLE), null, 1.25)
	return true


## Lohnendstes Ziel eines Katapults oder INF.
func aim(s: Squad) -> Vector2:
	if s.foe and s.pos.distance_to(s.foe.pos) <= REACH:
		return s.foe.pos
	if s.raze and s.raze.side == Squad.EVIL and s.pos.distance_to(s.raze.post) < REACH:
		return s.raze.post
	var best := Vector2.INF
	var score := 0.0
	for t in battle.squads:
		var d := s.pos.distance_to(t.pos)
		if t.side == s.side or t.dead or not t.seen or d > REACH or d < 11.0:
			continue
		var v := 1.0 + battle.nearby(t.pos, 7.0, t.side) * (2.0 if s.scatter else 1.0) + (3.0 if t.stats.has("machine") and s.side == Squad.GOOD and not s.scatter else 0.0) + (2.5 if float(t.stats["range"]) > 0.0 or t.stats.has("machine") else 0.0) + (2.0 if battle.ground(t) > battle.ground(s) + Battle.UP else 0.0)
		if v > score:
			score = v
			best = t.pos
	if s.side == Squad.EVIL and battle.terrain.castle:
		for w in battle.terrain.castle.works.sites:
			var v := 2.6 if w.kind in ["catapult", "ballista"] else (1.0 if w.kind != "" else 0.0)
			if v > score and s.pos.distance_to(w.at) < REACH:
				score = v
				best = w.at
	if best == Vector2.INF and s.side == Squad.GOOD:
		for p in battle.targets:
			if s.pos.distance_to(p) < REACH and s.pos.distance_to(p) > 11.0:
				return p
	if best == Vector2.INF and s.side == Squad.EVIL and battle.terrain.castle:
		var g := near_gate(s.pos)
		if not g.broken and s.pos.distance_to(g.at) < REACH:
			return g.at
	return best


## Einschlag eines Felsens. blow: Umkreis, Schaden an Leuten, Kriegsgeraet und Gebaeuden.
func smash(p: Vector2, by: int, power := 1.0, blow: Array = [], loud := true) -> void:
	if loud:
		Sound.play("fels", p)
	if blow.is_empty():
		blow = [6.0, 34.0 if by == Squad.GOOD else 22.0, 90.0, 0.0]
	for t in battle.squads:
		if t.side != by and not t.dead and t.pos.distance_to(p) < blow[0]:
			battle._wound(t, (blow[2] if t.stats.has("machine") else blow[1]) * power)
	if by == Squad.GOOD and blow[3] > 0.0:
		hit.emit(p, blow[3])
	if by == Squad.EVIL and battle.terrain.castle:
		battle.terrain.castle.shake(p)


func near_gate(p: Vector2) -> Gate:
	return battle.terrain.castle.near(p)


## Was die Horde an diesem Tor vor sich hat.
func survey(g: Gate) -> Dictionary:
	var out := {"barred": g.shut(), "worn": g.hp < g.full * 0.25, "rams": 0, "throwers": 0, "high": 0, "crowd": 0, "works": battle.terrain.castle.built(g)}
	for s in battle.squads:
		if s.dead:
			continue
		if s.side == Squad.EVIL:
			if near_gate(s.pos) != g:
				continue
			var plan: String = s.craft.get("what", "")
			out["rams"] += int(s.kind == "hordram" or plan == "ram")
			out["throwers"] += int(s.kind == "hurler" or plan == "catapult")
		elif s.pos.distance_to(g.at) < 42.0:
			out["high"] += int(float(s.stats["range"]) > 0.0 and battle.ground(s) > Castle.GROUND + Battle.UP)
			out["crowd"] = maxi(out["crowd"], battle.nearby(s.pos, 9.0, Squad.GOOD))
	return out


## Die Horde baut, was gerade hilft: Rammbock gegen ein zues Tor, Katapult gegen Schuetzen
## oben, dichte Haufen und Bauten, nichts mehr, sobald der Weg frei ist.
static func choose(v: Dictionary) -> String:
	if not v["barred"]:
		return ""
	var ram: float = 0.0 if v["rams"] > 0 else (1.0 if v["worn"] else 3.0)
	var stone: float = 0.0 if v["throwers"] > 0 else v["high"] * 1.3 + (1.5 if v["crowd"] >= 3 else 0.0) + v["works"] * 0.8
	if maxf(ram, stone) < 1.0:
		return ""
	return "ram" if ram >= stone else "catapult"


## Zuege der Schanzgoblins und ihrer Katapulte. Liefert false, wenn sie einfach mitstuermen sollen.
func lead(s: Squad) -> bool:
	if s.kind not in ["sapper", "hurler"] or battle.terrain.castle == null:
		return false
	if s.combat_t > 0.0 or not s.craft.is_empty():
		return true
	if s.kind == "hurler" and s.shots >= STONES:
		var men: Squad = spawn.call("goblin", s.pos, s.yaw)
		men.detach(men.men - LIST["catapult"]["crew"])
		men.wave = true
		s.hurt(s.hp + 1.0)
		return true
	if not s.has_meta("gate"):
		s.set_meta("gate", near_gate(s.pos))
	var g: Gate = s.get_meta("gate")
	var plan := ""
	if s.kind == "sapper":
		plan = choose(survey(g))
		if plan == "" or s.men < LIST[plan]["crew"]:
			return false
	elif not g.shut() and aim(s) == Vector2.INF:
		return false
	var spot := _yard(s, g, YARD if s.kind == "sapper" else REACH - 9.0)
	if s.pos.distance_to(spot) > 5.0 and g.depth(s.pos) > 0.0:
		if s.home.distance_to(spot) > 1.0 or s.path.is_empty():
			s.pace = 0.85
			s.go(spot)
	elif s.kind == "sapper":
		s.path.clear()
		s.home = s.pos
		if start(s, plan):
			told.emit(tr("Goblin-Schanzer bauen vor dem %s: %s! Ein Ausfall kann sie aufhalten.") % [tr(g.title), tr(Squad.KINDS[HORDE[plan]]["name"])])
	return true


## Punkt auf dem Anmarsch, so weit vor dem Tor.
func _yard(s: Squad, g: Gate, far: float) -> Vector2:
	var key := "yard%d" % int(far)
	if not s.has_meta(key):
		var end := g.at + g.out * 6.0
		var way := PackedVector2Array([s.pos])
		way.append_array(battle.terrain.find_path(s.pos, end, false))
		var spot := s.pos
		for i in range(way.size() - 1, 0, -1):
			if way[i - 1].distance_to(g.at) >= far:
				var a := way[i]
				var b := way[i - 1]
				for k in 21:
					spot = a.lerp(b, k / 20.0)
					if spot.distance_to(g.at) >= far:
						break
				break
		s.set_meta(key, spot if battle.terrain.walkable(spot) else s.pos)
	return s.get_meta(key)

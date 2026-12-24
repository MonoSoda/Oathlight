class_name Crafts
extends Node3D
## Freies Bauen der Pioniere beider Seiten: Aus Leuten des Trupps wird Belagerungsgeraet,
## das als eigener Trupp zieht, oder eine Falle auf dem Feld.

signal told(text: String)

# run: Funktion, die am Ende (oder sofort) ausgefuehrt wird. ground: Der Spieler tippt den Ort an.
const LIST := {
	"tower": {"name": "Schützenturm", "short": "Turm", "icon": "tower", "crew": 0, "time": 12.0, "ground": false, "run": "_tower", "text": "Ein Trupp Bogenschützen kann hinauf und sieht und schießt weiter. Er entsteht direkt vor den Pionieren."},
	"catapult": {"name": "Katapult", "icon": "catapult", "crew": 6, "time": 16.0, "ground": false, "run": "_muster", "text": "6 Pioniere bemannen ein Katapult. Es fährt als eigener Trupp und wirft Felsen auf Feindgruppen."},
	"ram": {"name": "Rammbock", "icon": "ram", "crew": 5, "time": 13.0, "ground": false, "run": "_muster", "text": "5 Pioniere schieben einen Rammbock. Er zertrümmert Dörfer der Horde und ihr Kriegsgerät, gegen Fußtruppen ist er schwach."},
	"spikes": {"name": "Stachelfeld", "short": "Stacheln", "icon": "spikes", "crew": 1, "time": 7.0, "ground": true, "run": "_lay", "text": "Bremst und verletzt Feinde, bis es niedergetrampelt ist. Kostet 1 Pionier."},
	"barricade": {"name": "Barrikade", "icon": "barricade", "crew": 2, "time": 9.0, "ground": true, "run": "_lay", "text": "Hält Feinde auf, bis sie zerschlagen ist. Eigene Trupps kommen durch. Kostet 2 Pioniere."},
	"pit": {"name": "Fallgrube", "icon": "pit", "crew": 2, "time": 10.0, "ground": true, "run": "_lay", "text": "Der erste Feindtrupp stürzt hinein: viel Schaden, dann sitzt er kurz fest. Kostet 2 Pioniere."},
}
const HORDE := {"ram": "hordram", "catapult": "hurler"} # Bauten der Schanzgoblins
const LEAST := 4 # bleiben weniger uebrig, gehen alle zum neuen Trupp
const REACH := 46.0 # Wurfweite der Katapulte
const STONES := 12 # so viele Felsen hat ein Katapult der Horde, dann stuermt die Mannschaft
const YARD := 46.0 # so weit vor dem Tor baut die Horde, ausser Reichweite der Schuetzen

var battle: Battle
var spawn: Callable # wie in Mission
var traps: Array[Trap] = []
var shots := Shots.new()


func setup(b: Battle) -> void:
	battle = b
	shots.terrain = b.terrain
	add_child(shots)


func clear() -> void:
	for t in traps:
		t.queue_free()
	traps.clear()
	battle.terrain.hurdles = traps
	shots.clear()


static func builds(s: Squad) -> bool:
	return s.kind in ["engineer", "sapper"]


## Warum dieser Trupp das nicht bauen kann, sonst leer.
func refusal(s: Squad, what: String, at := Vector2.INF) -> String:
	if what == "tower":
		if s.skill_wait > 0.0:
			return tr("Die Pioniere müssen sich noch %d s ausruhen.") % ceili(s.skill_wait)
		return battle.refusal(s)
	var info: Dictionary = LIST[what]
	if s.combat_t > 0.0:
		return tr("Unter Angriff können Pioniere nicht bauen.")
	if s.men < info["crew"] + (3 if info["ground"] else 0):
		return tr("Dafür sind es zu wenige Pioniere.") + (" " + tr("Für Fallen müssen drei übrig bleiben.") if info["ground"] else "")
	if info["ground"]:
		if traps.size() + _planned(s) >= Trap.MOST:
			return tr("Mehr als %d Fallen zugleich gehen nicht.") % Trap.MOST
		if at != Vector2.INF and not _room(at):
			return tr("Hier ist kein Platz für eine Falle.")
	return ""


## Fallen, zu denen andere Trupps gerade unterwegs sind.
func _planned(but: Squad) -> int:
	return battle.squads.filter(func(s: Squad) -> bool: return s != but and not s.craft.is_empty() and LIST[s.craft["what"]]["ground"]).size()


func _room(p: Vector2) -> bool:
	var t := battle.terrain
	for i in 8:
		if not t.walkable(p + Vector2.from_angle(i * TAU / 8.0) * 2.6):
			return false
	if t.in_forest(p) or (t.castle and t.castle.gate_at(p, 5.5)):
		return false
	return t.height(p.x, p.y) > Terrain.WATER + 0.3 and not t.places.any(func(v: Vector2) -> bool: return v.distance_to(p) < 22.0) and not traps.any(func(o: Trap) -> bool: return o.at.distance_to(p) < 9.0)


## Beginnt den Bau. Leute werden erst abgezogen, wenn er fertig ist.
func start(s: Squad, what: String, at := Vector2.INF) -> bool:
	if refusal(s, what, at) != "":
		return false
	var info: Dictionary = LIST[what]
	if info["run"] == "_tower":
		return battle.use_skill(s)
	if info["ground"]:
		if s.pos.distance_to(at) > 2.0 and not s.order(at):
			return false
	else:
		s.path.clear()
		s.marching = false
		s.foe = null
		s.chasing = false
		s.home = s.pos
	s.craft = {"what": what, "left": info["time"], "time": info["time"], "at": at}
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
		if c["at"] != Vector2.INF and s.pos.distance_to(c["at"]) > 5.0:
			s.craft = {}
			told.emit(tr("Die Pioniere kommen dort nicht hin."))
			continue
		s.work = "baut"
		if s.side == Squad.EVIL:
			# Das Haemmern verraet sie
			s.seen = true
			s.visible = true
		c["left"] -= delta * (1.0 + 0.4 * battle.boon("crew")) if s.side == Squad.GOOD else delta
		if c["left"] <= 0.0:
			s.craft = {}
			call(LIST[c["what"]]["run"], s, c)
	for t in traps:
		if not t.step(delta, battle):
			t.queue_free()
	traps.assign(traps.filter(func(t: Trap) -> bool: return not t.is_queued_for_deletion()))
	battle.terrain.hurdles = traps


## Aus einem Teil der Leute wird ein neuer Trupp. Er zaehlt nicht zur Obergrenze.
func _muster(s: Squad, c: Dictionary) -> void:
	var crew: int = LIST[c["what"]]["crew"]
	var rest := s.men - crew
	var side := s.pos + Vector2(cos(s.yaw), -sin(s.yaw)) * 6.0
	var n: Squad = spawn.call(HORDE[c["what"]] if s.side == Squad.EVIL else c["what"], side if battle.terrain.walkable(side) else s.pos, s.yaw)
	n.band = s.band
	n.wave = s.wave
	n.toughen(float(s.stats["hp"]) / float(Squad.KINDS[s.kind]["hp"]))
	if s.has_meta("gate"):
		n.set_meta("gate", s.get_meta("gate"))
	if rest < LEAST:
		s.hurt(s.hp + 1.0)
	else:
		s.detach(crew)
	if s.side == Squad.GOOD:
		told.emit(tr("%s ist bereit und hört auf deine Befehle.") % tr(n.stats["name"]) + (" " + tr("Alle Pioniere fahren mit.") if rest < LEAST else ""))


func _lay(s: Squad, c: Dictionary) -> void:
	if not _room(c["at"]):
		return
	# Front dorthin, wo es vom Lager weggeht, sonst in Blickrichtung
	var dir: Vector2 = c["at"] - battle.camp if battle.terrain.castle else Vector2(sin(s.yaw), cos(s.yaw))
	if battle.terrain.castle:
		var g := near_gate(c["at"])
		if g.aside(c["at"]) < 16.0:
			dir = g.out
	place(c["what"], c["at"], dir.normalized())
	s.detach(LIST[c["what"]]["crew"])
	told.emit(tr("%s fertig.") % tr(LIST[c["what"]]["name"]))


func place(what: String, at: Vector2, dir: Vector2) -> Trap:
	var t := Trap.new()
	add_child(t)
	t.setup(battle.terrain, what, at, dir)
	traps.append(t)
	battle.terrain.hurdles = traps
	return t


func drag(s: Squad) -> float:
	if s.stuck_t > 0.0:
		return 0.0
	if s.side == Squad.GOOD:
		return 1.0
	return 0.5 if traps.any(func(t: Trap) -> bool: return t.slows(s.pos)) or (battle.terrain.castle and battle.terrain.castle.works.slows(s.pos)) else 1.0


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
			s.path = battle.terrain.find_path(s.pos, s.foe.pos)
			s.chasing = true
		return true
	if s.chasing:
		s.chasing = false
		s.path.clear()
	if not s.path.is_empty():
		return true
	var to := aim(s)
	if to == Vector2.INF:
		return true
	s.face(to, delta)
	if s.volley_t <= 0.0:
		s.volley_t = 8.0
		s.fling_t = 0.7
		var mine := s.side
		s.shots += 1
		shots.launch(Vector3(s.pos.x, battle.ground(s) + 4.0, s.pos.y), to, true, func(p: Vector2) -> void: smash(p, mine))
	return true


## Lohnendstes Ziel eines Katapults oder INF.
func aim(s: Squad) -> Vector2:
	if s.foe and s.pos.distance_to(s.foe.pos) <= REACH:
		return s.foe.pos
	var best := Vector2.INF
	var score := 0.0
	for t in battle.squads:
		var d := s.pos.distance_to(t.pos)
		if t.side == s.side or t.dead or not t.seen or d > REACH or d < 11.0:
			continue
		var v := 1.0 + battle.nearby(t.pos, 7.0, t.side) + (2.5 if float(t.stats["range"]) > 0.0 or t.stats.has("machine") else 0.0) + (2.0 if battle.ground(t) > battle.ground(s) + Battle.UP else 0.0)
		if v > score:
			score = v
			best = t.pos
	if s.side == Squad.EVIL and battle.terrain.castle:
		for w in battle.terrain.castle.works.sites:
			var v := 2.6 if w.kind in ["catapult", "ballista"] else (1.0 if w.kind != "" else 0.0)
			if v > score and s.pos.distance_to(w.at) < REACH:
				score = v
				best = w.at
	if best == Vector2.INF and s.side == Squad.EVIL and battle.terrain.castle:
		var g := near_gate(s.pos)
		if not g.broken and s.pos.distance_to(g.at) < REACH:
			return g.at
	return best


## Einschlag eines Felsens.
func smash(p: Vector2, by: int, power := 1.0) -> void:
	for t in battle.squads:
		if t.side != by and not t.dead and t.pos.distance_to(p) < 6.0:
			battle._wound(t, (90.0 if t.stats.has("machine") else (34.0 if by == Squad.GOOD else 22.0)) * power)
	if by == Squad.EVIL and battle.terrain.castle:
		battle.terrain.castle.shake(p)


func near_gate(p: Vector2) -> Gate:
	var best: Gate = null
	for g in battle.terrain.castle.gates:
		if best == null or g.at.distance_to(p) < best.at.distance_to(p):
			best = g
	return best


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
		way.append_array(battle.terrain.find_path(s.pos, end))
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

class_name Reclaim
extends Node3D
## Kapitel 1: Aldwins Turm steht in der Schartenburg. Erobern, in Ruhe aufstellen, das Feuer entzuenden und damit den
## Gegenangriff rufen. Bachweiler schickt der Burg Hilfe und Schuetzen, solange es der Horde gehoert, und mit der
## Steinkuppe auf deiner Seite kommt der Gegenangriff nur von Sueden.

enum {TAKE, LIGHT, MEND, GUARD}

const NEAR := 9.0 # so nah muss Tarin am Turm stehen
const FREE := 16.0 # Feinde so nah verhindern das Anzuenden
const SIZE := 0.8 # Groesse des Turms
const HELPERS := 3 # mehr Trupps aus Bachweiler sind nie zugleich unterwegs
const REST := 80.0 # Pause dazwischen
const THREAT := 75.0 # so nah an der Burg gilt ein Kampf als Angriff auf sie

var mission: Mission
var at := Vector2.ZERO
var stage := TAKE
var lit := false
var left := 0.0 # Sekunden bis zum Gegenangriff
var helps := 0
var help_t := 0.0
var told := false # der Hinweis auf den Knopf kam schon
var gone := false # die Schuetzen aus Bachweiler sind abgezogen
var lurk := Lurk.new()
var plight := Plight.new()
var _flame: Flame
var _grown := 0.0


func setup(of: Mission) -> void:
	mission = of
	at = mission.level["beacon"]
	var t := mission.terrain
	position = Vector3(at.x, t.height(at.x, at.y), at.y)
	var stone := MeshKit.new()
	OathTower.build(stone, null, Vector3.ZERO, SIZE, Color("8f8a9c"))
	var body := MeshInstance3D.new()
	body.mesh = stone.build(MeshKit.paint_material())
	add_child(body)
	_flame = Flame.fire(Vector3.ZERO, 2.6, 4.2, "oath")
	_flame.position.y = OathTower.FIRE * SIZE
	add_child(_flame)
	t.block(at, 3.6)
	t._fell(at + Vector2(0, 4), 11.0) # kein Baum vor dem Turm
	_clear_ways()
	lurk.setup(mission)
	lurk.top_level = true
	add_child(lurk)
	plight.setup(mission)
	plight.top_level = true
	add_child(plight)


## Einzelne Baeume, die Rammbock und Belagerungsturm den Weg zur Burg versperren, weichen.
func _clear_ways() -> void:
	var t := mission.terrain
	var r := t.rampart
	for turn in 3:
		var tight := 0
		for goal: Vector2 in [r.gates[0].at + Vector2(0, 14), r.gates[1].at + Vector2(-14, 0), r.at + Vector2(3, -62)]:
			var from := t.start
			for p in t.find_path(t.start, t.clearing(goal), false, false, true):
				var steps := maxi(1, int(from.distance_to(p)))
				for i in steps:
					var q := from.lerp(p, float(i) / steps)
					if not t.roomy(q):
						t._fell(q, 6.5)
						tight += 1
				from = p
		if tight == 0:
			break
		t._widen()


func start() -> void:
	stage = TAKE
	lit = false
	left = 0.0
	helps = 0
	help_t = 0.0
	told = false
	gone = false
	lurk.start()
	plight.start()
	var stroll: Dictionary = mission.level.get("stroll", {})
	if not stroll.is_empty():
		var t := mission.terrain
		var ends := PackedVector2Array([t.clearing(stroll["from"]), t.clearing(stroll["to"])])
		var guard: Squad = mission.spawn.call(stroll["kind"], ends[0], 0.0)
		guard.set_meta("stroll", true)
		guard.charge_on(ends[1], ends)
	# Schuetzen aus Bachweiler auf freien Zauntuermen, am liebsten ueber den Toren
	var r := mission.terrain.rampart
	var free := r.nests.filter(func(n: Outpost) -> bool: return n.crew == null and not mission.battle.squads.any(func(s: Squad) -> bool: return s.pos.distance_to(n.at) < 9.0))
	free.sort_custom(func(a: Outpost, b: Outpost) -> bool: return r.gates.map(func(g: Gate) -> float: return g.at.distance_to(a.at)).min() < r.gates.map(func(g: Gate) -> float: return g.at.distance_to(b.at)).min())
	for n: Outpost in free.slice(0, mission.level.get("lent", 0)):
		var s: Squad = mission.spawn.call("slinger", n.foot, 0.0)
		s.home = n.foot
		s.goal = n
		s.set_meta("lent", true)
	restored()


func restored() -> void:
	_grown = 2.0
	_flame.visible = lit
	_flame.scale = Vector3.ONE


func keep() -> Village:
	return mission.fort()


func _process(delta: float) -> void:
	if lit and _grown < 2.0:
		# Frisch entzuendet lodert es auf und beruhigt sich dann
		_grown = minf(_grown + delta, 2.0)
		_flame.scale = Vector3.ONE * maxf(smoothstep(0.0, 0.5, _grown) * (1.0 + 0.7 * sin(_grown / 2.0 * PI)), 0.01)


func step(delta: float) -> void:
	lurk.step(delta)
	plight.step(delta)
	help_t = maxf(help_t - delta, 0.0)
	_lend()
	if stage in [TAKE, LIGHT]:
		_jump()
	match stage:
		TAKE:
			if keep().side == Squad.GOOD:
				_taken()
			else:
				_backup()
		LIGHT:
			# So viel Zeit, wie der Spieler will. Erst das Feuer ruft die Horde
			if not told and ready_to_light():
				told = true
				mission.news.emit(tr("Seid ihr bereit? Dann tippe auf „Feuer entzünden“. Das Licht ruft die Horde."))
		MEND:
			left -= delta
			if left <= 0.0:
				_storm()
		GUARD:
			if mission._storm_left() == 0:
				mission._end(true, tr("Sieg! Aldwins Feuer brennt wieder, und das Flusstal ist frei."))


## Das Lager ist erobert. Auf der Flucht reissen die Goblins ein Tor ein, wenn noch alle heil sind.
func _taken() -> void:
	stage = LIGHT
	mission._raid_t = INF # ab jetzt sammelt sich die Horde fuer den Gegenangriff
	var r := mission.terrain.rampart
	if not r.breached():
		r.gates[0].hit(INF, true)
		Sound.play("turm_faellt")
		mission.news.emit(tr("Auf der Flucht reißen die Goblins das Südtor ein! Repariert es, bildet Truppen aus und führt Tarin zu Aldwins Turm."))
	else:
		mission.news.emit(tr("Die Schartenburg gehört euch! Repariert die Tore, bildet Truppen aus und führt Tarin zu Aldwins Turm."))


## Ist der Hof verloren, springen die letzten Schuetzen von den Zauntuermen und greifen an. Oben kaeme kein Nahkaempfer an sie heran.
func _jump() -> void:
	var r := mission.terrain.rampart
	var last: Array[Squad] = []
	var ours := 0
	for s in mission.battle.squads:
		if s.dead or not r.inside(s.post.foot if s.post and s.post.fixed else s.pos):
			continue
		if s.side == Squad.GOOD:
			ours += int(not s.leads())
		elif s.kind in Outpost.SHOOTERS and not s.has_meta("lent"):
			last.append(s)
		elif stage == TAKE and not s.has_meta("lent") and not s.stats.has("machine"):
			return # unten wird noch gekaempft
	if ours < 2 and stage == TAKE:
		return
	for s in last:
		if s.has_meta("jumped"):
			continue
		var prey := _closest(s.pos)
		if prey == null:
			return
		if s.post:
			s.climb_down()
		s.goal = null
		s.set_meta("jumped", true)
		s.charge_on(prey.pos)


## Steht Tarin am Turm, gehoert die Burg ihm und ist kein Feind in der Naehe?
func ready_to_light() -> bool:
	var c := mission.captain()
	return stage == LIGHT and c != null and c.inside == null and c.pos.distance_to(at) <= NEAR and mission.battle.nearby(at, FREE, Squad.EVIL) == 0


## Der Knopf des Spielers
func kindle() -> bool:
	if not ready_to_light():
		return false
	lit = true
	_grown = 0.0
	_flame.visible = true
	stage = MEND
	left = mission.level["pause"]
	Sound.play("eidlicht")
	mission.scene.emit("aldwin")
	mission.news.emit(tr("Die Horde hat das Licht gesehen! Alle an die Tore, Schützen in die Zauntürme!"))
	return true


func _storm() -> void:
	stage = GUARD
	var storm: Dictionary = mission.level["storm"]
	var south: Vector2 = storm["from"][0]
	var west: Vector2 = storm["from"][1]
	if allied():
		# Die Steinkuppe sperrt den Westen, nur ein paar schlagen sich nach Sueden durch
		mission._storm(storm["kinds"] + storm["west"].slice(0, 2), [south])
		mission.news.emit(tr("Steinkuppe hält den Westen! Die Horde greift nur das Südtor an."))
	else:
		mission._storm(storm["kinds"], [south])
		mission._storm(storm["west"], [west])
		mission.news.emit(tr("Die Horde greift von zwei Seiten an! Haltet die Tore und den Turm."))


func allied() -> bool:
	return _owner(mission.level["ally"]) == Squad.GOOD


func _owner(title: String) -> int:
	for v in mission.villages:
		if v.title == title:
			return v.side
	return Village.NONE


## Schuetzen aus Bachweiler stehen auf den Zauntuermen, solange das Dorf der Horde gehoert. Danach verlassen sie die Burg.
func _lend() -> void:
	if _owner(mission.level["helper"]) == Squad.EVIL and stage == TAKE:
		return
	for s in mission.battle.squads:
		if s.dead or not s.has_meta("lent"):
			continue
		if not s.has_meta("leaving"):
			s.set_meta("leaving", mission.clock)
			s.order(keep().post)
			if not gone:
				gone = true
				mission.news.emit(tr("Die Schützen aus %s verlassen den Zaun der Schartenburg!") % tr(mission.level["helper"]))
		elif not s.fighting and (s.path.is_empty() or not s.seen and mission.clock - float(s.get_meta("leaving")) > 3.0):
			s.dead = true # er ist ueber alle Berge


## Bachweiler hilft der Burg, solange es der Horde gehoert: immer wieder, wenn sie angegriffen wird.
func _backup() -> void:
	if help_t > 0.0 or mission.battle.squads.filter(func(s: Squad) -> bool: return s.has_meta("help") and not s.dead).size() >= HELPERS:
		return
	var from: Village = null
	for v in mission.villages:
		if v.title == mission.level["helper"] and v.side == Squad.EVIL:
			from = v
	if from == null:
		return
	var r := mission.terrain.rampart
	var prey: Squad = null
	for s in mission.battle.squads:
		if s.side == Squad.GOOD and not s.dead and s.fighting and s.pos.distance_to(r.at) < THREAT:
			prey = s
	for g in r.gates:
		if prey == null and g.harried > 0.0:
			prey = _closest(g.at)
	if prey == null:
		return
	helps += 1
	help_t = REST
	Sound.play("horde_ruf", from.at, 1.3)
	for kind: String in ["goblin", "orc"] if helps % 2 == 1 else ["toad", "goblin"]:
		var s: Squad = mission.spawn.call(kind, mission._free_spot(from), 0.0)
		s.set_meta("help", true)
		s.home = s.pos
		s.charge_on(prey.pos)
	mission.news.emit(tr("Aus %s kommt der Burg Hilfe! Solange das Dorf der Horde gehört, hört das nicht auf.") % tr(from.title))


func _closest(p: Vector2) -> Squad:
	var best: Squad = null
	for s in mission.battle.squads:
		if s.side == Squad.GOOD and not s.dead and (best == null or s.pos.distance_to(p) < best.pos.distance_to(p)):
			best = s
	return best


func aim() -> String:
	if stage == TAKE:
		return tr(mission.level["goal"])
	if not lit:
		return tr("Macht euch bereit, dann entzündet Tarin Aldwins Feuer")
	return tr("Alle an die Tore") if stage == MEND else tr("Haltet die Schartenburg")


func status() -> String:
	match stage:
		MEND:
			return tr("Gegenangriff in %d s") % ceili(left)
		GUARD:
			return tr("Noch %d Angreifer") % mission._storm_left()
	return ""

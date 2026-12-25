class_name Tally
extends Node3D
## Kapitel 6: Merrowin der Zaehler fuehrt Buch. Er schickt seine Trupps dorthin, wo eure Linie am duennsten
## ist, und erweckt fuer je DEBT Gefallene neue Untote. Odrun sitzt im Kerker, bis ein Trupp sie befreit.

const DEBT := 100 # so viele Tote ergeben einen neuen Trupp Untote
const COUNT := 45.0 # so weit um einen Ort zaehlt er eure Leute
const CREW := 140.0 # so lange nach eurem Umlegen laesst die Horde euch Zeit, dann schickt sie jemanden
const GUARD := ["undead", "orc", "darkelf"]

var mission: Mission
var cage: Cage
var boss: Squad
var freed := false
var met := false
var shut := false # Merrowin hat die Lava hinter euch geschlossen
var raised := 0 # so viele Trupps hat das Buch schon gebracht
var eyed := "" # Dorf, auf das er gerade sieht
var turns := 0 # so oft habt ihr eine Schleuse umgelegt
var _crew_t := CREW


func setup(of: Mission) -> void:
	mission = of
	cage = Cage.new()
	mission.add_child(cage)
	cage.setup(mission.terrain, mission.level["cage"])
	_build_forge(mission.level["forge"] + Vector2(0, -11))
	for s in lava().sluices:
		mission.terrain._fell(s.at, 13.0)


func start() -> void:
	freed = false
	met = false
	shut = false
	raised = 0
	eyed = ""
	turns = 0
	_crew_t = CREW
	mission.battle.fallen = 0
	cage.open = false
	cage.work = 0.0
	# Ysmeth lief frei: Einer ihrer Pfeile steckt schon im Schloss
	cage.time = 4.0 if Story.choice("ysmeth") == "frei" else 8.0
	cage.look()
	for s in lava().sluices:
		lava().turn(s, s.first, true)
	boss = mission.spawn.call("merrowin", mission.level["forge"], PI)
	boss.home = boss.pos
	boss.floor_hp = float(boss.stats["hp"]) * 0.5
	for i in GUARD.size():
		var s: Squad = mission.spawn.call(GUARD[i], mission._free_near(boss.pos + Vector2.from_angle(PI / 2.0 + (i - 1.5) * 0.9) * 10.0), PI)
		s.home = s.pos


## Die Grosse Esse: ein Schmiedeofen, hoch wie ein Haus, mit kaltem Maul und zwei Schloten.
func _build_forge(at: Vector2) -> void:
	var t := mission.terrain
	t._fell(at + Vector2(0, 8), 19.0)
	for x: float in [-5.0, 0.0, 5.0]:
		t.block(at + Vector2(x, 0), 3.4)
	var stone := Color("7a7286")
	var iron := Color("454055")
	var gold := Color("d9a544")
	var k := MeshKit.new()
	k.box(Vector3(0, 0.6, 0), Vector3(17, 1.4, 9), stone.darkened(0.25))
	k.box(Vector3(0, 4.4, -0.8), Vector3(12, 6.6, 6), stone)
	k.box(Vector3(0, 7.9, -0.8), Vector3(13, 0.8, 7), iron)
	k.box(Vector3(0, 9.6, -1.0), Vector3(8, 2.8, 4.6), stone.lightened(0.05))
	k.box(Vector3(0, 11.2, -1.0), Vector3(8.8, 0.6, 5.4), gold)
	for x: float in [-1.0, 1.0]:
		k.cone(Vector3(x * 7.0, 5.6, -1.2), 1.7, 1.3, 10.4, 8, stone.darkened(0.1))
		k.cone(Vector3(x * 7.0, 11.0, -1.2), 1.7, 1.7, 0.7, 8, iron)
		k.cone(Vector3(x * 7.0, 3.0, -1.2), 1.95, 1.95, 0.6, 8, gold)
		k.box(Vector3(x * 3.4, 3.3, 2.5), Vector3(1.1, 4.4, 0.9), iron)
	k.box(Vector3(0, 5.8, 2.5), Vector3(7.9, 1.0, 1.0), iron)
	k.box(Vector3(0, 3.2, 2.25), Vector3(5.8, 4.2, 0.2), Color("120e16")) # das kalte Maul
	for i in 5:
		k.box(Vector3(-2.0 + i, 2.6, 2.5), Vector3(0.18, 3.0, 0.18), iron.lightened(0.1))
	k.box(Vector3(0, 9.6, 1.4), Vector3(1.6, 1.6, 0.3), gold) # Zeichen von Kettengrund: Amboss
	k.box(Vector3(0, 9.9, 1.6), Vector3(1.1, 0.3, 0.2), iron)
	k.box(Vector3(0, 9.4, 1.6), Vector3(0.4, 0.8, 0.2), iron)
	# Amboss vor dem Ofen
	k.box(Vector3(6.4, 1.8, 3.0), Vector3(1.0, 1.4, 1.0), iron)
	k.box(Vector3(6.4, 2.8, 3.0), Vector3(2.6, 0.8, 1.3), iron.lightened(0.12))
	var body := MeshInstance3D.new()
	body.mesh = k.build(MeshKit.paint_material())
	body.position = Vector3(at.x, t.height(at.x, at.y), at.y)
	add_child(body)


func lava() -> Lava:
	return mission.terrain.lava


## Was noch im Buch fehlt, bis die naechsten Untoten aufstehen.
func debt() -> int:
	return mission.battle.fallen - raised * DEBT


func step(delta: float) -> void:
	var squads := mission.battle.squads
	lava().step(delta, squads)
	for i in lava().sluices.size():
		var gate := lava().sluices[i]
		var crew := gate.step(delta, squads, i)
		if crew:
			lava().turn(gate, 1 - gate.hot)
			lava().reroute(squads)
			Sound.play("turm_faellt", gate.at, 0.7)
			if crew.side == Squad.GOOD:
				turns += 1
				_crew_t = CREW
				mission.news.emit(tr(gate.says[gate.hot]))
			else:
				mission.news.emit(tr("Die Horde hat die Lava umgelenkt: %s. Schickt einen Trupp hin und legt sie wieder um.") % tr(gate.title))
	_send_crews(delta)
	if not freed and cage.step(delta, squads):
		_free()
	if not is_instance_valid(boss) or boss.dead:
		return
	_ledger()
	if not met and boss.seen and not boss.faint:
		met = true
		mission.scene.emit("zaehler")
		mission.news.emit(tr("Ohne glühende Waffen trifft man Merrowin nur halb so hart. Bringt Odrun nach vorn!"))
	if boss.hp <= boss.floor_hp:
		if shut:
			boss.path.clear()
			boss.foe = null
			mission.topic = "merrowin"
			mission.phase = "parley"
			mission.parley.emit(mission.topic)
		else:
			_close()


func _free() -> void:
	freed = true
	Sound.play("eidlicht", cage.at)
	var o: Squad = mission.spawn.call("odrun", mission._free_near(cage.at + Vector2(0, 5.5)), 0.0)
	o.home = o.pos
	if o not in mission.battle.squads:
		mission.battle.squads.append(o)
	var pals: Squad = mission.spawn.call("dwarf", mission._free_near(cage.at + Vector2(-9, 7)), 0.0)
	pals.home = pals.pos
	pals.bonus = true
	mission.scene.emit("frei")
	mission.news.emit(tr("Odrun ist frei! Trupps in ihrer Nähe halten mehr aus. Beschützt sie und stellt gemeinsam Merrowin."))


## Halbe Kraft: Er lenkt die Lava um und ruft die letzten Zeilen seines Buchs.
func _close() -> void:
	shut = true
	boss.floor_hp = 1.0
	var gate := lava().sluices[1]
	if gate.hot != gate.first:
		lava().turn(gate, gate.first)
		lava().reroute(mission.battle.squads)
	_raise(2)
	Sound.play("horn_horde")
	mission.news.emit(tr("Merrowin schlägt das Buch zu! Hinter euch fließt wieder Lava, und seine Toten stehen auf."))


## Wer faellt, steht im Buch. Ist eine Seite voll, stehen Untote auf.
func _ledger() -> void:
	if debt() < DEBT:
		return
	raised += 1
	if mission.squads_of(Squad.EVIL) >= mission.level["raid"]["cap"] - 4:
		return
	_raise(1)
	mission.news.emit(tr("Eine Seite in Merrowins Buch ist voll. Bei der Großen Esse stehen neue Untote auf."))


func _raise(n: int) -> void:
	for i in n:
		var s: Squad = mission.spawn.call("undead", mission._free_near(boss.pos + Vector2(-9 + 18 * i, 9)), PI)
		s.home = s.pos
		Sound.play("erwecken", s.pos, 0.8)


## Der Ort, an dem am wenigsten von euch stehen und den dieser Trupp erreichen kann.
func thinnest(from: Vector2) -> Vector2:
	var best := Vector2.INF
	var least := INF
	var who := ""
	for v in mission.villages:
		if v.side != Squad.GOOD or not mission.terrain.linked(from, v.post):
			continue
		var force := 0.0
		for s in mission.battle.squads:
			if s.side == Squad.GOOD and not s.dead and s.pos.distance_to(v.post) < COUNT:
				force += s.hp
		force += from.distance_to(v.post) * 0.1 # bei Gleichstand das naehere
		if force < least:
			least = force
			best = v.post
			who = v.title
	if who != "" and who != eyed:
		eyed = who
		mission.news.emit(tr("Merrowin hat gezählt: Am dünnsten steht ihr bei %s. Dorthin schickt er seine Trupps.") % tr(who))
	return best


func eyed_at() -> Vector2:
	for v in mission.villages:
		if v.title == eyed and v.side == Squad.GOOD:
			return v.post
	return Vector2.INF


## Die Horde will die Lava so haben wie zu Beginn.
func _send_crews(delta: float) -> void:
	var gates := lava().sluices
	var busy := false
	for s in mission.battle.squads:
		if s.side != Squad.EVIL or s.crank < 0 or s.dead:
			continue
		var gate := gates[s.crank]
		if gate.hot == gate.first:
			s.crank = -1
			s.go(s.lair)
			continue
		busy = true
		if s.foe == null and s.combat_t <= 0.0 and s.path.is_empty() and s.pos.distance_to(gate.at) > Sluice.NEAR - 1.0:
			var spot := gate.bench(s.pos)
			if spot == Vector2.INF:
				s.crank = -1
			else:
				s.pace = 0.8
				s.go(spot)
	_crew_t -= delta
	if _crew_t > 0.0 or busy:
		return
	_crew_t = CREW
	for i in gates.size():
		var gate := gates[i]
		if gate.hot == gate.first or (i == 1 and shut):
			continue
		var best: Squad = null
		for s in mission.battle.squads:
			if s.side != Squad.EVIL or s.dead or s.wave or s.foe or s.combat_t > 0.0 or s.kind in ["merrowin", "darkelf"] or s.stats.has("machine") or s.pos.distance_to(boss.pos) < 20.0:
				continue
			var d := s.pos.distance_to(gate.at)
			if d < 170.0 and (best == null or d < best.pos.distance_to(gate.at)) and gate.bench(s.pos) != Vector2.INF:
				best = s
		if best:
			best.crank = i
			best.lair = best.home
			best.go(gate.bench(best.pos))
			mission.news.emit(tr("Ein Trupp der Horde läuft zur Schleuse: %s. Lasst eine Wache dort!") % tr(gate.title))
			return


func restored() -> void:
	cage.look()
	for s in lava().sluices:
		lava().turn(s, s.hot, true)

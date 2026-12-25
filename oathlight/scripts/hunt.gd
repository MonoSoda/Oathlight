class_name Hunt
extends Node3D
## Die Jagd auf Ysmeth Halblicht. Zweimal entkommt sie ins Halbdunkel und ruft Verstaerkung,
## beim dritten Mal ist sie gestellt. Verstecken kann sie sich nur dort, wo kein Feuer brennt.

const ROUNDS := 3
const GUARDS := ["darkelf", "orc", "darkelf", "goblin"]
const DOUSE := 70.0 # alle so viele Sekunden zieht ein Trupp los, um ein Feuer zu loeschen

var mission: Mission
var bowls: Array[Brazier] = []
var boss: Squad
var stage := 1 # welche der drei Begegnungen gerade laeuft
var den := 0 # ihr jetziges Versteck, Nummer aus level["dens"]
var used: Array[int] = []
var met := false # der Spieler hat sie schon gesehen
var lights := 0 # so oft wurde ein Feuer angezuendet
var _douse_t := DOUSE
var _puff := CPUParticles3D.new()


func setup(of: Mission) -> void:
	mission = of
	for name_: String in mission.level["bowls"]:
		var b := Brazier.new()
		mission.add_child(b)
		b.setup(mission.terrain, name_, mission.level["bowls"][name_])
		bowls.append(b)
	var dot := QuadMesh.new()
	dot.size = Vector2(0.55, 0.55)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.albedo_color = Color("cfe4ff")
	dot.material = mat
	_puff.mesh = dot
	_puff.amount = 40
	_puff.lifetime = 1.3
	_puff.one_shot = true
	_puff.explosiveness = 0.9
	_puff.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_puff.emission_sphere_radius = 1.6
	_puff.direction = Vector3.UP
	_puff.spread = 60.0
	_puff.gravity = Vector3(0, 1.5, 0)
	_puff.initial_velocity_min = 2.0
	_puff.initial_velocity_max = 5.0
	_puff.emitting = false
	add_child(_puff)


func start() -> void:
	for b in bowls:
		b.reset()
	stage = 1
	den = 0
	used = [0]
	met = false
	lights = 0
	_douse_t = DOUSE
	boss = mission.spawn.call("ysmeth", place(), PI)
	boss.home = boss.pos
	boss.floor_hp = _floor()
	_guard(3)


func place() -> Vector2:
	return mission.level["dens"][den]


## Name des Ortes, an dem sie sich versteckt. Er gehoert zur Feuerschale daneben.
func where() -> String:
	return bowls[den].title


func burning() -> int:
	return bowls.filter(func(b: Brazier) -> bool: return b.lit).size()


func _floor() -> float:
	return maxf(1.0, float(boss.stats["hp"]) * (1.0 - stage / float(ROUNDS)))


func _guard(n: int) -> void:
	for i in n:
		var spot := place() + Vector2.from_angle(PI / 2.0 + (i - (n - 1) / 2.0) * 1.5) * 8.5
		if not mission.terrain.walkable(spot):
			spot = mission._free_near(place())
		var s: Squad = mission.spawn.call(GUARDS[i % GUARDS.size()], spot, PI)
		s.home = s.pos


func step(delta: float) -> void:
	for b in bowls:
		var turn := b.step(delta, mission.battle.squads)
		if turn > 0:
			lights += 1
			Sound.play("eidlicht", b.at)
			mission.news.emit(tr("%s brennt! Im Feuerschein bleibt nichts versteckt, und Ysmeth kann sich hier nicht mehr verkriechen.") % tr(b.title) if lights == 1 else tr("%s brennt! (%d von %d Feuern)") % [tr(b.title), burning(), bowls.size()])
		elif turn < 0:
			mission.news.emit(tr("Die Horde hat das Feuer gelöscht: %s. Ein Trupp kann es wieder anzünden.") % tr(b.title))
	_send_dousers(delta)
	if not is_instance_valid(boss) or boss.dead:
		return
	if not met and boss.seen and not boss.faint:
		met = true
		mission.scene.emit("begegnung")
		mission.news.emit(tr("Ysmeth steht im Halbdunkel vor euch. Entzündet Feuer, damit ihr die Verstecke ausgehen!"))
	if boss.hp <= boss.floor_hp:
		if stage >= ROUNDS:
			_caught()
		else:
			_vanish()


## Verstecke, neben denen kein Feuer brennt und an denen sie noch nicht war. Zuerst das, was am weitesten von euch weg ist.
func dark_dens() -> Array[int]:
	var out: Array[int] = []
	for i in mission.level["dens"].size():
		if i not in used and not bowls[i].lit:
			out.append(i)
	var c := mission.captain()
	var from := c.pos if c else boss.pos
	out.sort_custom(func(a: int, b: int) -> bool: return mission.level["dens"][a].distance_to(from) > mission.level["dens"][b].distance_to(from))
	return out


func _vanish() -> void:
	var free := dark_dens()
	if free.is_empty():
		# Alle Verstecke liegen im Licht: Sie muss hier zu Ende kaempfen
		stage = ROUNDS
		boss.floor_hp = _floor()
		mission.news.emit(tr("Überall brennt Licht. Ysmeth hat kein Versteck mehr und muss kämpfen!"))
		return
	_puff.position = boss.position + Vector3(0, 1.5, 0)
	_puff.restart()
	Sound.play("erwecken", boss.pos, 1.4)
	for s in mission.battle.squads:
		if s.foe == boss:
			s.foe = null
			s.chasing = false
			s.path.clear()
	stage += 1
	den = free[0]
	used.append(den)
	boss.floor_hp = _floor()
	boss.pos = place()
	boss.home = boss.pos
	boss._men[0] = boss.pos
	boss.path.clear()
	boss.foe = null
	boss.chasing = false
	boss.fighting = false
	boss.combat_t = 0.0
	boss.spotted_t = 0.0
	boss.burn_t = 0.0
	boss.seen = false
	boss.visible = false
	boss._place(0.0)
	_guard(1 + stage)
	mission.news.emit((tr("Ysmeth löst sich im Halblicht auf. Zurück bleibt ein Brief mit dem Siegel von Silberlaub. Ihre Spur führt zu diesem Ort: %s.") if stage == 2 else tr("Wieder ist sie fort. In ihrem Lager liegt eine Karte eurer Wagenwege, in Sileths Handschrift. Letzte Spur: %s.")) % tr(where()))


func _caught() -> void:
	boss.path.clear()
	boss.foe = null
	mission.topic = "sileth"
	mission.phase = "parley"
	mission.parley.emit(mission.topic)


## Ab und zu geht ein Trupp der Horde los, um ein Feuer zu loeschen. Danach kehrt er zurueck.
func _send_dousers(delta: float) -> void:
	var busy := false
	for s in mission.battle.squads:
		if s.douse < 0 or s.dead:
			continue
		if not bowls[s.douse].lit:
			s.douse = -1
			s.go(s.lair)
			continue
		busy = true
		if s.foe == null and s.combat_t <= 0.0 and s.path.is_empty() and s.pos.distance_to(bowls[s.douse].at) > Brazier.NEAR - 2.0:
			s.pace = 0.8
			s.go(_beside(bowls[s.douse], s.pos))
	_douse_t -= delta
	if _douse_t > 0.0 or busy:
		return
	_douse_t = DOUSE
	var best: Squad = null
	var goal := -1
	for i in bowls.size():
		if not bowls[i].lit:
			continue
		for s in mission.battle.squads:
			if s.side != Squad.EVIL or s.dead or s.wave or s.foe or s.combat_t > 0.0 or s.kind in ["ysmeth", "darkelf"] or s.stats.has("machine") or not s.craft.is_empty() or s.pos.distance_to(boss.pos) < 25.0:
				continue
			var d := s.pos.distance_to(bowls[i].at)
			if d < 130.0 and (best == null or d < best.pos.distance_to(bowls[goal].at)):
				best = s
				goal = i
	if best == null:
		return
	best.douse = goal
	best.lair = best.home
	best.go(_beside(bowls[goal], best.pos))
	mission.news.emit(tr("Ein Trupp der Horde will das Feuer löschen: %s.") % tr(bowls[goal].title))


## Standplatz neben der Schale, auf der Seite, von der jemand kommt.
func _beside(b: Brazier, from: Vector2) -> Vector2:
	var way := (from - b.at).normalized() if from.distance_to(b.at) > 0.5 else Vector2.DOWN
	for turn: float in [0.0, 0.6, -0.6, 1.2, -1.2, 2.0, -2.0, PI]:
		var q := b.at + way.rotated(turn) * 5.0
		if mission.terrain.walkable(q):
			return q
	return b.at


func restored() -> void:
	for b in bowls:
		b.look()

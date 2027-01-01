class_name Plight
extends Node3D
## Verbuendete in Not. Im Startdorf halten sie sich gegen ein paar Goblins, bis Tarin da ist. Kommt er zu spaet,
## faellt das Dorf an die Horde, und sie weichen zurueck. Sind die Goblins besiegt, hoeren sie auf den Spieler.
## Anderswo steht ein Trupp umzingelt auf einem Huegel. Die Belagerer warten nur ringsum und wehren sich erst,
## wenn der Spieler naeher kommt. Wer alle besiegt, kann den Trupp abholen.

enum {FIGHT, FALLEN, DONE}

const NEAR := 42.0 # so nah gilt Hilfe als eingetroffen
const WAKE := 36.0 # so nah bemerkt ein Belagerer den Spieler, jeder Trupp fuer sich
const HELD := 0.3 # so viel Kraft bleibt den Verbuendeten am Ende
const FOES := 0.7 # so viel Kraft haben die Goblins mindestens noch, wenn Tarin kommt
const CAMP := 9.0 # so nah an der Kuppe stehen die Umzingelten

var mission: Mission
var stage := DONE
var left := 0.0 # so lange halten sie noch allein durch
var warned := false
var told := false # die Leute von nebenan haben vom umzingelten Trupp erzaehlt
var woken := false
var freed := false


func setup(of: Mission) -> void:
	mission = of


func start() -> void:
	stage = DONE
	warned = false
	told = false
	woken = false
	freed = false
	var l: Dictionary = mission.level
	if "plight" in l:
		stage = FIGHT
		left = l["plight"]["hold"]
		var v := home()
		var out := (v.post - v.at).normalized()
		for g: Array in l["plight"]["friends"]:
			var s: Squad = mission.spawn.call(g[0], _spot(v.post + _turn(g[1], out)), atan2(out.x, out.y))
			s.home = s.pos
			s.ally = true
			s.floor_hp = s.cap()
			s.set_meta("plight", "friend")
		for g: Array in l["plight"]["foes"]:
			var s: Squad = mission.spawn.call(g[0], _spot(v.post + _turn(g[1], out)), atan2(-out.x, -out.y))
			s.home = s.pos
			s.floor_hp = s.cap() * FOES
			s.set_meta("plight", "foe")
			s.charge_on(v.post)
	if "pinned" in l:
		var at: Vector2 = l["pinned"]["at"]
		for g: Array in l["pinned"]["foes"]:
			var p := _spot(at + g[1])
			var s: Squad = mission.spawn.call(g[0], p, atan2(at.x - p.x, at.y - p.y))
			s.home = s.pos
			s.truce = Squad.PEACE
			s.set_meta("plight", "siege")
		for s: Squad in mission.battle.squads:
			if s.vigil and s.pos.distance_to(at) < CAMP * 2.0:
				s.truce = Squad.PEACE
				s.set_meta("plight", "pinned")


func home() -> Village:
	return mission.villages.filter(func(v: Village) -> bool: return v.title == mission.level["plight"]["place"])[0]


## Versatz nach vorn und zur Seite, vom Dorf aus gesehen
func _turn(v: Vector2, out: Vector2) -> Vector2:
	return out * v.y + out.orthogonal() * v.x


func _spot(p: Vector2) -> Vector2:
	var t := mission.terrain
	for i in 200:
		var q := p + Vector2.from_angle(i * 2.4) * sqrt(i) * 1.2
		if t.walkable(q) and t.yard(q) == Vector3.ZERO and t.linked(q, t.start) and not mission.battle.squads.any(func(s: Squad) -> bool: return s.pos.distance_to(q) < 6.0):
			return q
	return p


func crew(part: String) -> Array:
	return mission.battle.squads.filter(func(s: Squad) -> bool: return not s.dead and s.get_meta("plight", "") == part)


## Diese Verbuendeten folgen noch niemandem.
func leads(s: Squad) -> bool:
	return s.get_meta("plight", "") == "friend"


## Umzingelt: Erst muessen die Belagerer weg.
func pinned(s: Squad) -> bool:
	return s.get_meta("plight", "") == "pinned" and not freed


## Ist ein Trupp des Spielers da, der kaempfen kann?
func _help(at: Vector2, far: float) -> bool:
	return mission.battle.squads.any(func(s: Squad) -> bool: return s.side == Squad.GOOD and not s.dead and not s.ally and s.inside == null and not s.stats.has("shy") and s.kind != "hare" and s.pos.distance_to(at) < far)


func step(delta: float) -> void:
	if stage != DONE:
		_defend(delta)
	if "pinned" in mission.level and not freed:
		_siege()


func _defend(delta: float) -> void:
	var v := home()
	var foes := crew("foe")
	if foes.is_empty():
		_join(v)
		return
	if stage == FALLEN:
		return
	var near := foes.any(func(s: Squad) -> bool: return _help(s.pos, NEAR * 0.7)) or _help(v.post, NEAR)
	if near:
		for s: Squad in foes:
			s.floor_hp = 0.0
		return
	left -= delta
	# Sie werden gleichmaessig schwaecher: Wer schnell hilft, bekommt vollere Trupps
	var share := lerpf(HELD, 1.0, maxf(left, 0.0) / float(mission.level["plight"]["hold"]))
	for s: Squad in crew("friend"):
		s.floor_hp = s._full * float(s.stats["hp"]) * share
	if not warned and left < float(mission.level["plight"]["hold"]) * 0.4:
		warned = true
		Sound.play("alarm")
		mission.news.emit(tr("Die Verbündeten in %s halten nicht mehr lange durch!") % tr(v.title))
	if left <= 0.0:
		_fall(v, foes)


## Zu spaet: Das Dorf gehoert der Horde, die Verbuendeten weichen Tarin entgegen.
func _fall(v: Village, foes: Array) -> void:
	stage = FALLEN
	v.lost = false
	v.damage = 0.0
	v.progress = 0.0
	v.side = Squad.EVIL
	v.look()
	for s: Squad in foes:
		s.floor_hp = 0.0
		s.foe = null
		s.home = s.pos
	var back := mission.terrain.start.lerp(v.at, 0.25)
	for s: Squad in crew("friend"):
		s.truce = Squad.PEACE
		s.foe = null
		s.order(_spot(back))
	Sound.play("verloren")
	mission.news.emit(tr("%s ist gefallen, deine Verbündeten ziehen sich zurück. Besiege die Goblins dort, dann schließen sie sich dir an.") % tr(v.title))


func _join(v: Village) -> void:
	var late := stage == FALLEN
	stage = DONE
	for s: Squad in crew("friend"):
		s.ally = false
		s.truce = Squad.NONE
		s.floor_hp = 0.0
		s.foe = null
		s.home = s.pos if s.path.is_empty() else s.home
		s.remove_meta("plight")
	Sound.play("horn", v.post)
	if late:
		mission.news.emit(tr("Die Goblins sind besiegt, und der Rest eurer Verbündeten schließt sich dir an. Reißt jetzt den Turm der Horde in %s ein.") % tr(v.title))
	else:
		mission.news.emit(tr("%s ist gerettet! Speerträger und Pioniere schließen sich dir an und bauen jetzt euren Flaggenturm.") % tr(v.title))


func _siege() -> void:
	var data: Dictionary = mission.level["pinned"]
	var ring := crew("siege")
	if not told:
		for v in mission.villages:
			if v.title == data["teller"] and v.side == Squad.GOOD:
				told = true
				if not woken:
					mission.news.emit(tr("Die Leute von %s erzählen: Auf dem Hügel in der Ecke hinter dem Dorf harren Zwerge aus. Die Horde hat sie umzingelt!") % tr(v.title))
	for s: Squad in ring:
		if s.truce == Squad.PEACE and (s.combat_t > 0.0 or _help(s.pos, WAKE)):
			s.truce = Squad.NONE
			if not woken:
				woken = true
				told = true
				Sound.play("horde_ruf", s.pos)
				mission.news.emit(tr("Dort oben stehen die Zwerge! Besiegt die Horde rund um den Hügel, dann kommen sie frei."))
	if ring.is_empty():
		freed = true
		for s: Squad in crew("pinned"):
			s.truce = Squad.NONE
			s.floor_hp = 0.0
			s.foe = null
			s.path.clear()
			s.home = s.pos # hier warten sie, sonst laeuft ihnen der Bote ins Lager hinterher
			s.spot = s.pos
			if not mission.battle.squads.any(func(a: Squad) -> bool: return a.side == Squad.GOOD and a.calls() and not a.dead and a.pos.distance_to(s.pos) < Mission.HAIL):
				mission.news.emit(tr("Die Zwerge sind frei! Schick Falk, Tarin oder einen Unterhauptmann zu ihnen, dann kommen sie mit."))


## Wer gerade Hilfe braucht, fuer die Uebersichtskarte
func pleas() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if stage != DONE:
		out.append({"at": home().post, "name": home().title})
	if told and "pinned" in mission.level:
		for s: Squad in crew("pinned"):
			if s.vigil:
				out.append({"at": s.pos, "name": s.stats["name"]})
	return out


func aim() -> String:
	return tr("Hilf den Verbündeten in %s") % tr(home().title) if stage == FIGHT else tr("Hol %s von den Goblins zurück") % tr(home().title)

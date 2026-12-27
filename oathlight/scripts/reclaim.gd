class_name Reclaim
extends Node3D
## Kapitel 1: Aldwins Turm steht in der Schartenburg. Erobern, das Feuer entzuenden, das Tor flicken und den
## Gegenangriff von zwei Seiten abwehren. Solange Bachweiler der Horde gehoert, faellt es Angreifern in den Ruecken.

enum {TAKE, LIGHT, MEND, GUARD}

const NEAR := 9.0 # so nah muss Tarin am Turm stehen
const FREE := 16.0 # Feinde so nah verhindern das Anzuenden
const SIZE := 0.8 # Groesse des Turms
const PATIENCE := 100.0 # so lange wartet die Horde, wenn niemand das Feuer entzuendet
const HELPS := 2 # so oft schickt Bachweiler Hilfe
const REST := 75.0 # Pause dazwischen
const THREAT := 75.0 # so nah an der Burg gilt ein Kampf als Angriff auf sie

var mission: Mission
var at := Vector2.ZERO
var stage := TAKE
var lit := false
var left := 0.0 # Sekunden bis zum Gegenangriff
var helps := 0
var help_t := 0.0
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


func start() -> void:
	stage = TAKE
	lit = false
	left = 0.0
	helps = 0
	help_t = 0.0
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
	help_t = maxf(help_t - delta, 0.0)
	match stage:
		TAKE:
			if keep().side == Squad.GOOD:
				_taken()
			else:
				_backup()
		LIGHT:
			left -= delta
			if left <= 0.0:
				mission.news.emit(tr("Hörner in der Ferne! Die Horde sammelt sich. Repariert das Tor und entzündet das Feuer."))
				_alarm()
		MEND:
			left -= delta
			if left <= 0.0:
				stage = GUARD
				mission._storm(mission.level["storm"]["kinds"], mission.level["storm"]["from"])
				mission.news.emit(tr("Die Horde greift von zwei Seiten an! Haltet die Tore und den Turm."))
		GUARD:
			if lit and mission._storm_left() == 0:
				mission._end(true, tr("Sieg! Aldwins Feuer brennt wieder, und das Flusstal ist frei."))
	if not lit and stage != TAKE:
		_kindle()


## Das Lager ist erobert. Auf der Flucht reissen die Goblins ein Tor ein, wenn noch alle heil sind.
func _taken() -> void:
	stage = LIGHT
	left = PATIENCE
	mission._raid_t = INF # ab jetzt sammelt sich die Horde fuer den Gegenangriff
	var r := mission.terrain.rampart
	if not r.breached():
		r.gates[0].hit(INF, true)
		Sound.play("turm_faellt")
		mission.news.emit(tr("Auf der Flucht reißen die Goblins das Südtor ein! Führe Tarin jetzt zu Aldwins Turm."))
	else:
		mission.news.emit(tr("Die Schartenburg gehört euch! Führe Tarin jetzt zu Aldwins Turm."))


func _alarm() -> void:
	stage = MEND
	left = mission.level["pause"]


func _kindle() -> void:
	var c := mission.captain()
	if c == null or c.inside or c.pos.distance_to(at) > NEAR or mission.battle.nearby(at, FREE, Squad.EVIL) > 0:
		return
	lit = true
	_grown = 0.0
	_flame.visible = true
	Sound.play("eidlicht")
	if stage == LIGHT:
		_alarm()
		mission.scene.emit("aldwin")
		mission.news.emit(tr("Gleich kommt der Gegenangriff: Pioniere ans Tor, Schützen in die Zauntürme!"))
	else:
		mission.news.emit(tr("Aldwins Feuer brennt wieder!"))


## Bachweiler hilft der Burg, solange es der Horde gehoert.
func _backup() -> void:
	if helps >= HELPS or help_t > 0.0:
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
	for kind: String in ["goblin", "orc"]:
		var s: Squad = mission.spawn.call(kind, mission._free_spot(from), 0.0)
		s.home = s.pos
		s.charge_on(prey.pos)
	mission.news.emit(tr("Aus %s kommt der Burg ein Trupp zu Hilfe! Er fällt euch in den Rücken.") % tr(from.title))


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
		return tr("Führe Tarin zu Aldwins Turm und entzünde das Feuer")
	return tr("Repariert das Tor und besetzt den Zaun") if stage == MEND else tr("Haltet die Schartenburg")


func status() -> String:
	match stage:
		MEND:
			return tr("Gegenangriff in %d s") % ceili(left)
		GUARD:
			return tr("Noch %d Angreifer") % mission._storm_left()
	return ""

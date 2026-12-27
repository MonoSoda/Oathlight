class_name Wits
extends RefCounted
## Wie die Horde auf Beschuss antwortet: Kommt sie an die Schuetzen heran, stuermt sie los.
## Nur wer sie gar nicht erreichen kann, geht aus der Schussbahn. Aus einem Kampf flieht niemand,
## er endet erst, wenn eine Seite gefallen ist.

const EVERY := 0.5
const ROUND := 14.0 # so nahe Kameraden stuermen mit

var battle: Battle
var _t := 0.0


func step(delta: float) -> void:
	_t -= delta
	if _t > 0.0:
		return
	_t = EVERY
	for s in battle.squads:
		if s.side != Squad.EVIL or s.dead or s.stats.has("machine"):
			continue
		s.react_t -= EVERY
		if s.rout_t > 0.0:
			_run(s)


## Steckt der Trupp im Nahkampf? Dann kommt er nicht mehr weg.
func _locked(s: Squad) -> bool:
	return battle.squads.any(func(b: Squad) -> bool: return b.side == Squad.GOOD and not b.dead and b.fighting and b.pos.distance_to(s.pos) < Battle.CONTACT + 0.8)


## Begehbarer Ort in Gegenrichtung, am liebsten im Wald oder bei Freunden.
func _away(s: Squad, from: Vector2, far: float) -> Vector2:
	var out := (s.pos - from).normalized()
	if out == Vector2.ZERO:
		out = Vector2.UP
	var best := Vector2.INF
	var score := -INF
	for turn: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.5, -1.5]:
		for part: float in [1.0, 0.6]:
			var p := s.pos + out.rotated(turn) * far * part
			if not battle.terrain.open(p) or absf(p.x) > Terrain.HALF - 8.0 or absf(p.y) > Terrain.HALF - 8.0:
				continue
			var way := battle.terrain.find_path(s.pos, p, false)
			if way.is_empty() or way[-1].distance_to(p) > 4.0:
				continue
			var v := p.distance_to(from) + (12.0 if battle.terrain.in_forest(p) else 0.0) - 14.0 * battle.nearby(p, 14.0, Squad.GOOD) + 5.0 * mini(battle.nearby(p, 14.0, Squad.EVIL), 2)
			if v > score:
				score = v
				best = p
	return best


func _leave(s: Squad, to: Vector2, time: float) -> void:
	s.foe = null
	s.chasing = false
	s.fighting = false
	s.rout_t = time
	s.flee_t = time
	s.pace = 1.15
	s.go(to)


func _run(s: Squad) -> void:
	s.rout_t -= EVERY
	if _locked(s):
		# Eingeholt: umdrehen und kaempfen
		s.rout_t = 0.0
		s.flee_t = 0.0
		s.pace = 1.0
		s.path.clear()
		s.home = s.pos
		return
	if s.path.is_empty() or s.rout_t <= 0.0:
		s.rout_t = 0.0
		s.flee_t = 0.0
		s.path.clear()
		s.home = s.pos
		s.pace = 1.0


## Pfeile treffen den Trupp s, geschossen hat by.
func under_fire(s: Squad, by: Squad) -> void:
	if s.dead or s.side != Squad.EVIL or s.react_t > 0.0 or s.rout_t > 0.0 or s.fighting or s.foe == by or s.stats.has("machine") or s.kind == "sapper":
		return
	if by.post and by.post.fixed and float(s.stats["range"]) <= 0.0:
		return # an den Torturm kommt er nicht heran, der Sturm geht vor
	if (battle.terrain.castle or battle.terrain.rampart) and by.within != s.within and not (s.within and battle.reaches(s, by) and s.pos.distance_to(by.pos) <= float(s.stats["range"])):
		return # die Mauer steht dazwischen, der Sturm auf das Tor geht vor
	s.react_t = 2.5
	var d := s.pos.distance_to(by.pos)
	var ranged: float = s.stats["range"]
	if ranged > 0.0 and d <= ranged and battle.reaches(s, by):
		s.foe = by
		return
	var way := battle.terrain.find_path(s.pos, by.pos, false)
	var far := s.pos.distance_to(way[0]) if not way.is_empty() else INF
	for i in range(1, way.size()):
		far += way[i - 1].distance_to(way[i])
	var there := not way.is_empty() and way[-1].distance_to(by.pos) < Battle.CONTACT
	if there and far < maxf(75.0, d * 2.2):
		_charge(s, by)
		for b in battle.squads:
			if b != s and b.side == Squad.EVIL and not b.dead and b.foe == null and not b.hold and b.rout_t <= 0.0 and b.combat_t <= 0.0 and float(b.stats["range"]) <= 0.0 and not b.stats.has("machine") and b.kind != "sapper" and b.pos.distance_to(s.pos) < ROUND:
				_charge(b, by)
		return
	# Nicht zu erreichen: aus der Schussweite
	var to := _away(s, by.pos, maxf(20.0, 44.0 - d))
	if to != Vector2.INF:
		_leave(s, to, 8.0)
		s.react_t = 12.0


func _charge(s: Squad, by: Squad) -> void:
	s.react_t = 4.0
	s.foe = by
	s.repath_t = 0.0

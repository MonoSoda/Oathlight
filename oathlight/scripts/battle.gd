class_name Battle
extends Node3D
## Kampfregeln: Sicht, Verstecke, Nahkampf, Pfeile und Anhoehen.
## Wer oben steht, sieht und schiesst weiter. Von unten trifft man nur, wer nah an der Kante steht.

const GLIMPSE := 15.0 # so weit leuchtet fuer den Spieler ein verbuendeter Posten
const CONTACT := 4.6
const RING_PACE := 2.6 # so schnell verteilen sich Trupps um einen gemeinsamen Gegner
const SIGHT := 30.0
const FAR_EYES := {"hare": 42.0} # Spaeher sehen von Natur aus weiter
const HIGH := 4.5 # ab hier gilt der Boden als Anhoehe
const SPOT_HIDDEN := 7.5 # so nah muss man an einen versteckten Trupp heran
const DARK := 0.66 # Anteil der Sicht, der nachts ohne Feuer bleibt
const PROWL := 1.2 # so viel haerter schlaegt die Horde im Dunkeln zu
const MIST := 17.0 # Sicht, sobald einer von beiden im Nebel steht
const PACE := 0.8
const UP := 2.0 # ab diesem Unterschied schiesst man von oben weiter
const KNEEL := 1.33 # so viel weiter schiessen kniende Schuetzen
const RISE := 3.0 # so viel hoeher ist von unten nicht mehr zu sehen und zu treffen
const EDGE := 5.0 # so nah an der Kante sieht man jemanden doch
const ARROWS := 160
const BODIES := 160

const BLAZE := 9.0 # so weit greift die Eidflamme auf Feinde ueber
const MEND := 15.0 # Reichweite der Heiler
const SEEK := 62.0 # so weit gehen sie von selbst zu Verwundeten
var targets: Array[Vector2] = [] # Tuerme der Horde, auf die Katapulte von selbst werfen duerfen
var crafts := Crafts.new() # freies Bauen der Pioniere
var outposts: Array[Outpost] = []
var terrain: Terrain
var squads: Array[Squad] = []
var ambushes := 0
var critters: Array[Critter] = [] # Spaehtiere des Hasenvolks
var boons := {} # nur im Wellenmodus gefuellt
var posts: Array[Vector2] = [] # eigene Doerfer halten Ausschau
var lairs: Array[Vector2] = [] # Tuerme der Hordendoerfer, dorthin fliehen ihre Trupps
var eye := Vector3.INF # Kamera, um verdeckte Trupps anzudeuten
var _officers: Array[Squad] = [] # draussen auf dem Feld, jedes Bild neu
var chief: Squad # der Hauptmann, auch wenn er in einem Dorf ist
var roam := Roam.new() # Hasen auf eigene Faust
const GEAR_AT := 26.0 # so weit sieht sich die Horde nach Rammboecken, Tuermen und Katapulten um
const HOP_AT := 28.0 # so weit sehen sich Kroetenreiter nach Beute um
var wits := Wits.new() # Selbsterhaltung der Horde
var camp := Vector2.INF # Lager, auf das sich Boons beziehen
var fires: Array[Brazier] = [] # Feuerschalen
var fallen := 0 # alle Gefallenen ausser Untoten, fuer Merrowins Buch
var smith: Squad # Odrun: Trupps in ihrer Naehe halten mehr aus
var guide: Squad # Rauna: Trupps in ihrer Naehe laufen schneller
var flare := false # ein Blitz zeigt gerade alle Feinde
var muse: Squad # Sileth: Schuetzen in ihrer Naehe treffen haerter
var dark := false # Nacht mit Wirkung
var ward := 34.0 # so weit reicht der Dornenverhau
const TOP_FACTOR := 5.0 # mehr Schaden geben alle Vorteile zusammen nie

var _look_t := 0.0
var _arrows: Array[Dictionary] = []
var _arrow_mm := MultiMesh.new()
var _stone_mm := MultiMesh.new() # Steine der Schleuderer
var _hot: MultiMeshInstance3D # Flammen an Brandpfeilen
const SPARKS := 40
var _bodies: Array[Dictionary] = []
var _body_mm := MultiMesh.new()


func setup(t: Terrain) -> void:
	terrain = t
	add_child(crafts)
	crafts.setup(self)
	_make_multi(_arrow_mm, _streak(), ARROWS)
	var rock := MeshKit.new()
	var pebble := SphereMesh.new()
	pebble.radius = 0.17
	pebble.height = 0.3
	pebble.radial_segments = 6
	pebble.rings = 2
	rock.add(pebble, Transform3D(), Color("c9c5d8"))
	_make_multi(_stone_mm, rock.build(MeshKit.paint_material()), ARROWS)
	_hot = Flame.crowd(SPARKS, 0.7, 1.0)
	_hot.custom_aabb = AABB(Vector3(-210, -20, -210), Vector3(420, 90, 420))
	_hot.multimesh.visible_instance_count = 0
	add_child(_hot)
	var k := MeshKit.new()
	k.box(Vector3(0, 0.16, 0), Vector3(0.52, 0.26, 0.95), Color.WHITE)
	k.box(Vector3(0, 0.16, 0.65), Vector3(0.26, 0.24, 0.27), Color("d3a077"))
	k.box(Vector3(0.13, 0.1, -0.8), Vector3(0.17, 0.17, 0.7), Color("b08a68"))
	k.box(Vector3(-0.16, 0.1, -0.78), Vector3(0.17, 0.17, 0.7), Color("b08a68"))
	_body_mm.use_colors = true
	_make_multi(_body_mm, k.build(MeshKit.paint_material()), BODIES)


## Ein Pfeil mit hellem Schweif, damit man eine Salve auch von weit oben fliegen sieht.
static func _streak() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tip := Color("fffaf0")
	var tail := Color(1.0, 0.95, 0.8, 0.0)
	for up: Vector3 in [Vector3.UP, Vector3.RIGHT]:
		var w := up * 0.1
		for v: Array in [[Vector3(0, 0, -0.9), tip], [w, tip], [-w, tip]]:
			st.set_color(v[1])
			st.add_vertex(v[0])
		for v: Array in [[w, tip], [Vector3(0, 0, 3.2), tail], [-w, tip]]:
			st.set_color(v[1])
			st.add_vertex(v[0])
	var pale := StandardMaterial3D.new()
	pale.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pale.vertex_color_use_as_albedo = true
	pale.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pale.cull_mode = BaseMaterial3D.CULL_DISABLED
	st.set_material(pale)
	return st.commit()


func _make_multi(mm: MultiMesh, mesh: Mesh, amount: int) -> void:
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = amount
	mm.visible_instance_count = 0
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.custom_aabb = AABB(Vector3(-Terrain.HALF, -4, -Terrain.HALF), Vector3(Terrain.SIZE, 40, Terrain.SIZE))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


## Warum eine Faehigkeit gerade nicht geht, sonst leer.
func refusal(s: Squad) -> String:
	if s.kind == "rauna" and s.secret:
		return tr("Rauna: „Lasst das meine Sorge sein. Ich kämpfe mit den Klauen, die ihr seht.“")
	if s.kind == "reviver":
		if not Squad.rebirth or s.skill_wait > 0.0:
			return tr("Der Erwecker muss sich noch ausruhen.")
		return "" if _fallen_near(s) else tr("Hier braucht niemand den Erwecker. Geh mit ihm zu einem Trupp, der Leute verloren hat und nicht kämpft.")
	if s.kind != "engineer" or s.skill_wait > 0.0:
		return ""
	if outposts.size() >= Outpost.MOST:
		return tr("Mehr als drei Schützentürme könnt ihr nicht halten.")
	if s.combat_t > 0.0 or not s.path.is_empty():
		return tr("Zum Bauen müssen die Pioniere stehen und Ruhe haben.")
	if _crowds(s.pos):
		return tr("Zu nah am Dorf. Geht mit den Pionieren ein Stück weiter weg.")
	if _site(s) == Vector2.INF:
		return tr("Hier ist kein Platz für einen Schützenturm.")
	return ""


## Der Trupp in Reichweite, dem am meisten Leute fehlen und der gerade nicht kaempft.
func _fallen_near(s: Squad) -> Squad:
	var best: Squad = null
	for b in squads:
		if b == s or b.side != s.side or b.dead or b.men >= b._full or b.combat_t > 0.0 or b.kind == "wagon" or b.stats.has("machine") or b.pos.distance_to(s.pos) > MEND:
			continue
		if best == null or float(b.men) / b._full < float(best.men) / best._full:
			best = b
	return best


## Schuetzentuerme stehen abseits der Doerfer.
func _crowds(p: Vector2) -> bool:
	return terrain.yards.any(func(y: Vector3) -> bool: return p.distance_to(Vector2(y.x, y.y)) < y.z + 9.0)


## Bauplatz dort, wo der Trupp steht, sonst gleich daneben.
func _site(s: Squad) -> Vector2:
	if spot("tower", s.pos) == "":
		return s.pos
	for i in 8:
		var p := s.pos + Vector2(sin(s.yaw + i * PI / 4.0), cos(s.yaw + i * PI / 4.0)) * 5.0
		if spot("tower", p) == "":
			return p
	return Vector2.INF


## Warum an diesem Ort nicht gebaut werden kann, sonst leer.
func spot(what: String, p: Vector2) -> String:
	if not terrain.walkable(p) or terrain.height(p.x, p.y) <= Terrain.WATER:
		return tr("Hier ist kein Platz zum Bauen.")
	if what == "belfry" and not terrain.roomy(p):
		return tr("Hier stehen Bäume im Weg. Der Belagerungsturm braucht freies Feld.")
	if what != "tower":
		if not terrain.open(p) or range(6).any(func(i: int) -> bool: return not terrain.open(p + Vector2.from_angle(i * TAU / 6.0) * 2.5)):
			return tr("Hier ist es zu eng.")
		return tr("Zu nah an einem Schützenturm.") if outposts.any(func(o: Outpost) -> bool: return o.at.distance_to(p) < 6.0) else ""
	if _crowds(p):
		return tr("Zu nah am Dorf.")
	if terrain.in_forest(p):
		return tr("Im Wald ist kein Platz für einen Turm.")
	if terrain.near_cliff(p):
		return tr("Zu nah am Hang.")
	if terrain.road_dist(p) <= 3.5:
		return tr("Der Weg muss frei bleiben.")
	return tr("Zu nah an einem Schützenturm.") if outposts.any(func(o: Outpost) -> bool: return o.at.distance_to(p) < 14.0) else ""


func _raise(s: Squad) -> void:
	var p: Vector2 = s.get_meta("site", _site(s))
	if p == Vector2.INF:
		return
	var o := Outpost.new()
	add_child(o)
	o.setup(terrain, p)
	outposts.append(o)
	s.go(crafts.aside(s)) # macht dem fertigen Turm Platz
	Sound.play("turm_fertig", p, 1.2)


func _step_outposts(delta: float) -> void:
	for s in squads:
		if s.goal and (not is_instance_valid(s.goal) or not s.goal.fits(s)):
			s.goal = null
		elif s.goal and s.pos.distance_to(s.goal.stair()) < 3.5:
			s.goal.climb(s)
	for o in outposts:
		if o.crew and o.crew.dead:
			o.crew = null
		if o.crew:
			# Eine Besatzung haelt den Turm, bis Feinde ihn niederbrennen
			if nearby(o.at, 9.0, Squad.EVIL) == 0 and _tended(o):
				o.strength = minf(o.strength + delta / 40.0, 1.0)
		elif nearby(o.at, 7.0, Squad.EVIL) > 0 and nearby(o.at, 10.0, Squad.GOOD) == 0:
			o.strength -= delta / 7.0
		elif _tended(o):
			o.strength = minf(o.strength + delta / 20.0, 1.0)
		o.step(delta)
		if o.strength <= 0.0:
			if o.crew:
				_bail_out(o)
			o.queue_free()
	outposts = outposts.filter(func(o: Outpost) -> bool: return o.strength > 0.0)


## Wo es Aussenposten gibt, flicken nur Pioniere. Auf den alten Karten heilt alles von selbst.
func _tended(o: Outpost) -> bool:
	if terrain.rampart == null:
		return true
	for s in squads:
		if s.kind == "engineer" and not s.dead and s.path.is_empty() and s.combat_t <= 0.0 and s.craft.is_empty() and s.pos.distance_to(o.at) < 9.0:
			if o.strength < 1.0:
				s.work = "repariert"
			return true
	return false


## Trennt die Burgmauer die beiden? Dann laeuft niemand von selbst hinaus.
func _walled(s: Squad, b: Squad) -> bool:
	if terrain.lava and s.pos.distance_to(b.pos) > CONTACT and not terrain.linked(s.pos, b.pos):
		return true # dazwischen fliesst Lava
	if s.within == b.within or s.pos.distance_to(b.pos) <= CONTACT + 0.4:
		return false
	if terrain.rampart:
		# Die Besatzung bleibt drin, Angreifer kommen nur durch ein zerschlagenes Tor oder ueber einen Belagerungsturm
		if s.side == terrain.rampart.side:
			return s.within and not s.forced # wer draussen ist, darf durch das eigene Tor zurueck und Eindringlinge angreifen
		return not terrain.rampart.opened()
	return s.side == Squad.GOOD and not s.forced


## Der Turm brennt nieder: Die Schuetzen springen hinunter, sind ueberrumpelt und laufen davon.
func _bail_out(o: Outpost) -> void:
	var s := o.crew
	s.climb_down()
	var away := Vector2.ZERO
	for b in squads:
		if b.side != s.side and b.pos.distance_to(o.at) < 14.0:
			away += (o.at - b.pos).normalized()
	s.order(o.at + (away.normalized() if away.length() > 0.1 else Vector2.DOWN) * 14.0)
	s.shaken_t = 6.0
	s.flee_t = 3.0


## Heiler versorgen nach dem Kampf den schwaechsten Trupp, im Lichtkreis alle zugleich.
func _mend(s: Squad, delta: float) -> void:
	var weakest: Squad = null
	for b in squads:
		if b == s or b.side != s.side or b.dead or b.kind == "wagon" or b.truce == Squad.DUEL or b.pos.distance_to(s.pos) > MEND:
			continue
		if b.stats.has("machine") or b.hp >= b.cap() - 0.01:
			continue
		if s.skill_t > 0.0 and s.kind == "healer":
			b.heal(2.2 * delta)
			b.mend_t = 0.4
		elif s.combat_t <= 0.0 and (weakest == null or b.health() < weakest.health()):
			weakest = b
	if weakest:
		weakest.heal((2.0 if weakest.combat_t > 0.0 else 5.0) * (1.0 if s.path.is_empty() else 0.6) * delta) # im Gehen etwas langsamer
		weakest.mend_t = 0.4


## Der Erwecker holt Gefallene zurueck, solange der Trupp nicht kaempft und seine Kraft reicht.
func _rouse(s: Squad, delta: float) -> void:
	var mate: Squad = null
	if s.combat_t <= 0.0 and s.path.is_empty() and s.glow >= 1.0:
		for b in squads:
			if _hurts(s, b) and b.pos.distance_to(s.pos) < MEND and b.combat_t <= 0.0 and (mate == null or b.strength() < mate.strength()):
				mate = b
	if mate == null:
		s.glow = minf(s.glow + delta * (0.6 if posts.any(func(p: Vector2) -> bool: return p.distance_to(s.pos) < 40.0) else 0.2), Squad.GLOW)
		s.volley_t = 1.5
		return
	mate.mend_t = 0.4
	s.volley_t -= delta
	if s.volley_t <= 0.0:
		s.volley_t = 1.5
		s.glow -= 1.0
		mate.revive(1)
		Sound.play("erwecken", mate.pos, 0.5)


## Braucht b die Hilfe dieses Heilers oder Erweckers?
func _hurts(s: Squad, b: Squad) -> bool:
	if b == s or b.side != s.side or b.dead or b.kind == "wagon" or b.truce == Squad.DUEL or b.stats.has("machine"):
		return false
	return b.men < b._full if s.kind == "reviver" and not Squad.rebirth else b.health() < 0.95


## Heiler und Erwecker suchen sich in der Naehe selbst Verwundete und weichen Feinden aus.
## Befehle des Spielers gehen vor, und wer lauern soll, bleibt stehen. Wer beschuetzt, versorgt alle rund um seinen Schuetzling.
func _tend(s: Squad, delta: float) -> void:
	s.tend_t -= delta
	if s.tend_t > 0.0 or s.hold or s.firm or s.standing() or not (s.tending or s.path.is_empty()):
		return
	s.tend_t = 0.7
	var threat: Squad = null
	for b in squads:
		if b.side != s.side and b.seen and not b.dead and b.pos.distance_to(s.pos) < 11.0 and (threat == null or b.pos.distance_to(s.pos) < threat.pos.distance_to(s.pos)):
			threat = b
	if threat:
		var away := (s.pos - threat.pos).normalized()
		for turn: float in [0.0, 0.7, -0.7, 1.4, -1.4]:
			var to := s.pos + away.rotated(turn) * 13.0
			if terrain.open(to) and not _fenced(s, to):
				s.path = s.way(to)
				s.home = to
				s.tending = true
				s.pace = 1.0
				s.flee_t = 2.0
				return
	if s.kind == "reviver" and not Squad.rebirth and s.glow < 1.0:
		return
	var best: Squad = null
	var score := INF
	for b in squads:
		var d := b.pos.distance_to(s.pos)
		if d > SEEK or (s.warding() and b.pos.distance_to(s.ward_at) > SEEK * 0.5) or not _hurts(s, b) or not _reach(s, b.pos) or (s.kind == "reviver" and not Squad.rebirth and b.combat_t > 0.0):
			continue
		var rank := (b.strength() if s.kind == "reviver" and not Squad.rebirth else b.health()) + d / 60.0 + (0.4 if b.combat_t > 0.0 else 0.0)
		if rank < score:
			score = rank
			best = b
	if best == null:
		if s.path.is_empty():
			s.tending = false
		return
	var gap := 12.0 if best.combat_t > 0.0 else 7.0
	if s.pos.distance_to(best.pos) <= gap + 1.0 or (s.path.is_empty() and s.pos.distance_to(best.pos) < MEND - 0.5):
		s.path.clear()
		s.home = s.pos
		s.tending = false
		return
	var spot := best.pos + (s.pos - best.pos).normalized() * gap
	s.path = s.way(spot if terrain.open(spot) else best.pos)
	if not s.path.is_empty():
		s.home = s.path[-1]
		s.tending = true
		s.pace = 1.0


## Weg zu einem Ort, den ein Trupp von sich aus geht.
func trail(s: Squad, to: Vector2) -> PackedVector2Array:
	return terrain.rampart.route(s, to, false) if terrain.rampart else terrain.find_path(s.pos, to, false, s.mounted(), s.bulky())


## Durch ein offenes Tor gehen Heiler mit, aussen um den Zaun herum laufen sie nicht.
func _reach(s: Squad, p: Vector2) -> bool:
	if not _fenced(s, p):
		return true
	if terrain.rampart == null:
		return false
	var by := s.way(p)
	if by.is_empty() or by[-1].distance_to(p) > 6.0:
		return false
	if terrain.rampart.side != s.side and terrain.rampart.gates.any(func(g: Gate) -> bool: return not g.broken and g.crossed(s.pos, by)):
		return false # vor einem fremden, geschlossenen Tor
	var far := s.pos.distance_to(by[0])
	for i in range(1, by.size()):
		far += by[i - 1].distance_to(by[i])
	return far < SEEK * 1.5


## Liegt die Burgmauer dazwischen? Dann geht niemand von selbst hinaus.
func _fenced(s: Squad, p: Vector2) -> bool:
	return terrain.walled(p) != s.within


func add(s: Squad) -> void:
	squads.append(s)


## Wie schnell eigene Pioniere arbeiten.
func haste() -> float:
	return 1.0 + 0.4 * boon("crew") + (0.33 if terrain.castle and Forge.level("craft") > 0 else 0.0)


func boon(id: String) -> int:
	return boons.get(id, 0)


func clear() -> void:
	crafts.clear()
	for b in terrain.bridges:
		b.set_left(Bridge.TIME)
	boons.clear()
	chief = null
	muse = null
	guide = null
	flare = false
	for c in critters:
		c.queue_free()
	critters.clear()
	for o in outposts:
		o.queue_free()
	outposts.clear()
	squads.clear()
	_arrows.clear()
	_bodies.clear()
	_arrow_mm.visible_instance_count = 0
	_stone_mm.visible_instance_count = 0
	_hot.multimesh.visible_instance_count = 0
	_body_mm.visible_instance_count = 0
	ambushes = 0
	_look_t = 0.0
	roam.setup(self)
	wits.battle = self


func count(side: int) -> int:
	var n := 0
	for s in squads:
		n += s.men if s.side == side else 0
	return n


func step(delta: float) -> void:
	if squads.is_empty():
		return
	_step_critters(delta)
	_step_outposts(delta)
	_look_t -= delta
	if _look_t <= 0.0:
		_look_t = 0.2
		_look()
	_officers.clear()
	for s in squads:
		if s.kind == "officer" and not s.dead and s.inside == null:
			_officers.append(s)
		s.within = terrain.walled(s.post.foot if s.post and s.post.fixed else s.pos)
		s.work = ""
		s.ring = Vector2.INF
	for s in squads:
		if not s.dead:
			_think(s, delta)
	crafts.step(delta)
	roam.step(delta)
	wits.step(delta)
	_separate(delta)
	_fly(delta)
	_bury()


## Wie viele Trupps einer Seite im Umkreis stehen.
func nearby(at: Vector2, radius: float, side: int) -> int:
	var n := 0
	for s in squads:
		if s.side == side and not s.dead and s.pos.distance_to(at) < radius:
			n += 1
	return n


## Steht hier jemand im Schein einer brennenden Feuerschale?
func in_light(p: Vector2) -> bool:
	if is_instance_valid(muse) and not muse.dead and muse.skill_t > 0.0 and muse.pos.distance_to(p) < Squad.LEAD:
		return true
	return fires.any(func(b: Brazier) -> bool: return b.lit and b.at.distance_to(p) < Brazier.LIGHT)


## Steht dieser Schuetzentrupp bei Sileth?
func tuned(s: Squad) -> bool:
	return s.side == Squad.GOOD and s != muse and float(s.stats["range"]) > 0.0 and is_instance_valid(muse) and not muse.dead and muse.pos.distance_to(s.pos) < Squad.LEAD


## Dunkel ist es nachts ueberall, wo weder ein Feuer noch ein eigenes Dorf leuchtet.
func gloom(p: Vector2) -> bool:
	return dark and not in_light(p) and not posts.any(func(q: Vector2) -> bool: return q.distance_to(p) < Sight.POST)


## Sichtweite eines Trupps. Genau so weit ist auch die Karte um ihn herum hell.
func view(s: Squad) -> float:
	if s.misty:
		return MIST
	return (FAR_EYES.get(s.kind, SIGHT) + (10.0 if ground(s) > HIGH else 0.0)) * (DARK if gloom(s.pos) else 1.0)


## Schussweite auf gleicher Hoehe.
func range_of(s: Squad) -> float:
	var r: float = s.stats["range"]
	if r > 0.0 and s.side == Squad.GOOD:
		r += 4.0 * boon("reach")
	return r * KNEEL if s.kneeling() else r


## So viel weiter fliegen Pfeile von oben nach unten.
func downhill(s: Squad) -> float:
	return 1.3 + (0.15 * boon("reach") if s.side == Squad.GOOD else 0.0)


## Wer im selben Wald steht, sieht einander wie auf freiem Feld. Schattenpfote und Ysmeths Dunkel verbergen auch dort.
func _shares_wood(a: Squad, b: Squad) -> bool:
	var wood := terrain.wood_at(b.pos)
	return wood > 0 and terrain.wood_at(a.pos) == wood and not (b.kind == "cat" and b.skill_t > 0.0) and b.kind != "ysmeth"


## Wie weit a den Trupp b sehen kann.
## Fuchs und Kauz sehen fast so weit wie ein Spaeher, nachts wie er weniger.
func eyes(c: Critter) -> float:
	return Critter.KINDS[c.kind]["sight"] * (DARK if gloom(c.pos) else 1.0)


func _sight(a: Squad, b: Squad) -> float:
	if b.hidden and not _shares_wood(a, b):
		return SPOT_HIDDEN
	if b.combat_t <= 0.0 and not reaches(a, b):
		return SPOT_HIDDEN
	return minf(view(a), MIST) if b.misty else view(a)


func use_skill(s: Squad, at := Vector2.INF) -> bool:
	if refusal(s) != "":
		return false
	if s.kind == "engineer":
		s.set_meta("site", at if at != Vector2.INF else _site(s))
	if not s.use_skill():
		return false
	Sound.play({"captain": "mut", "odrun": "mut", "wolf": "raserei", "rauna": "raserei", "rider": "sturm", "hunter": "mut", "healer": "heilung"}.get(s.kind, "haltung"), s.pos)
	if s.kind == "reviver":
		var mate := _fallen_near(s)
		mate.revive(ceili(mate._full * Squad.RAISED))
		mate.mend_t = 2.5
		Sound.play("erwecken", mate.pos)
	if s.kind == "captain":
		for b in squads:
			var d := b.pos.distance_to(s.pos)
			if b.side == s.side and d < Squad.LEAD:
				b.shaken_t = 0.0
				b.haste_t = 8.0
			elif b.side != s.side and d < BLAZE:
				b.burn_t = maxf(b.burn_t, 5.0)
				b.burn = maxf(b.burn, 6.0)
				b.shaken_t = maxf(b.shaken_t, 2.0)
	return true


## Das Spaehtier eines Trupps, beim ersten Mal wird es gerufen.
func critter(s: Squad, kind: String) -> Critter:
	for c in critters:
		if c.keeper == s and c.kind == kind:
			return c
	var c := Critter.new()
	add_child(c)
	c.setup(kind, s)
	critters.append(c)
	return c


func _step_critters(delta: float) -> void:
	for s in squads:
		for pet in s.pets:
			critter(s, pet)
	for c in critters:
		if not is_instance_valid(c.keeper) or c.keeper.dead or c.kind not in c.keeper.pets:
			c.queue_free()
		else:
			c.step(delta, self)
	# Dieselbe Liste behalten: Karte und Leisten halten sie auch
	critters.assign(critters.filter(func(c: Critter) -> bool: return not c.is_queued_for_deletion()))


## Ein paar Pfeile, die nur zu sehen sind und niemanden verletzen.
func warn_shots(by: Squad, at: Vector3) -> void:
	for i in 6:
		var a := by._men[randi_range(0, by.men - 1)]
		_arrows.append({"a": Vector3(a.x, terrain.height(a.x, a.y) + 1.5 + (by.post.lift if by.post else 0.0), a.y), "b": at + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)), "t": -randf() * 0.2, "time": 0.7, "foe": null, "by": by, "dmg": 0.0})


func ground(s: Squad) -> float:
	return terrain.height(s.pos.x, s.pos.y) + (s.post.lift if s.post else 0.0)


## Kann a den Trupp b sehen und beschiessen? Weiter oben nur nah an der Kante, auf einer Rampe oder im Turm.
func reaches(a: Squad, b: Squad) -> bool:
	var high := ground(b)
	if b.post or high <= ground(a) + RISE:
		return true
	var p := b.pos + (a.pos - b.pos).limit_length(EDGE)
	return terrain.height(p.x, p.y) < high - 1.5


func _look() -> void:
	for s in squads:
		var wood := terrain.in_forest(s.pos)
		var shadow := s.kind == "cat" and s.skill_t > 0.0
		s.hidden = ((wood and not s.mounted()) or shadow or (s.kind == "ysmeth" and gloom(s.pos))) and s.combat_t <= 0.0 and not in_light(s.pos)
		s.behind = eye != Vector3.INF and s.visible and terrain.blocks_view(eye, Vector3(s.pos.x, ground(s) + 1.2, s.pos.y))
		s.seen = s.spotted_t > 0.0 # Schuesse verraten den Schuetzen
		s.misty = terrain.in_fog(s.pos)
		s.faint = false
	for a in squads:
		var most := maxf(view(a), SPOT_HIDDEN)
		for b in squads:
			if a.side == b.side or (b.seen and not b.faint):
				continue
			var far := a.pos.distance_to(b.pos)
			if far >= most and not (b.within and b.side == Squad.EVIL):
				continue
			if (b.within and b.side == Squad.EVIL and terrain.castle) or far < _sight(a, b):
				b.faint = a.vigil and not a.has_meta("plight") and far > GLIMPSE # der Posten kaempft, der Spieler sieht nur seinen Lichtkreis
				b.seen = true
				if b.hidden and _shares_wood(a, b):
					b.hidden = false # im selben Wald entdeckt
	for b in squads:
		if b.side == Squad.EVIL and (not b.seen or b.faint):
			var spotted: bool = critters.any(func(c: Critter) -> bool: return c.sees(b, eyes(c))) or in_light(b.pos) or (not b.hidden and not b.misty and (posts.any(func(p: Vector2) -> bool: return p.distance_to(b.pos) < Sight.POST) or outposts.any(func(o: Outpost) -> bool: return o.at.distance_to(b.pos) < Sight.POST)))
			b.seen = b.seen or spotted
			b.faint = b.faint and not spotted
	if flare:
		for b in squads:
			if b.side == Squad.EVIL:
				b.seen = true
				b.faint = false
	for s in squads:
		s.visible = s.side == Squad.GOOD or (s.seen and not s.faint)
		s.set_cover(terrain.in_forest(s.pos) or (s.kind == "cat" and s.skill_t > 0.0))


func _think(s: Squad, delta: float) -> void:
	s.led = s.side == Squad.GOOD and s.kind != "captain" and is_instance_valid(chief) and not chief.dead and chief.inside == null and chief.pos.distance_to(s.pos) < Squad.LEAD
	s.spurred = s.side == Squad.GOOD and s.kind != "officer" and not s.ally and _officers.any(func(o: Squad) -> bool: return o.pos.distance_to(s.pos) < Squad.LEAD)
	if s.kind in Squad.HEROES and s.combat_t <= 0.0:
		s.heal(1.5 * delta) # erholt sich nach dem Kampf langsam
	s.combat_t -= delta
	s.drag = 1.0 - 0.2 * boon("thorns") if s.side == Squad.EVIL and s.pos.distance_to(camp) < ward else 1.0
	s.drag *= crafts.drag(s)
	if s.side == Squad.GOOD and boon("bell") > 0 and s.within and not s.fighting:
		s.drag *= 1.0 + 0.25 * boon("bell")
	var building := s.kind == "engineer" and s.skill_t > 0.0
	if building and s.combat_t > 0.0:
		s.skill_t = 0.0
		s.skill_wait = 6.0
		building = false
	s.tick_skill(delta)
	if s.kind == "odrun" and s.skill_t > 0.0:
		for b in squads:
			if b.side == s.side and b.pos.distance_to(s.pos) < Squad.LEAD:
				b.ember_t = maxf(b.ember_t, 1.2)
	if building:
		s.drag = 0.0
		s.work = "baut"
		if s.has_meta("site"):
			s.ring = s.get_meta("site")
		if s.skill_t <= 0.0:
			_raise(s)
	if s.kind == "healer":
		_mend(s, delta)
		_tend(s, delta)
	elif s.kind == "reviver":
		if Squad.rebirth:
			_mend(s, delta)
		else:
			_rouse(s, delta)
		_tend(s, delta)
	if s.kind == "rauna":
		_leash(s)
	if s.side == Squad.GOOD and is_instance_valid(guide) and not guide.dead and s != guide and guide.pos.distance_to(s.pos) < Squad.LEAD:
		s.drag *= 1.18
	s.open_t = maxf(s.open_t - delta, 0.0)
	if s.cold_t > 0.0:
		s.cold_t -= delta
		s.drag *= 0.7
	if s.haste_t > 0.0:
		s.drag *= 1.2
	if s.kind == "cat" and s.skill_t > 0.0:
		s.drag *= 0.6
		if s.combat_t > 0.0:
			s.end_skill()
	if s.kind == "rider" and s.skill_t > 0.0:
		s.drag *= 1.5
	if s.beast():
		s.drag *= 1.25
		s.shaken_t = 0.0
	if s.burn_t > 0.0:
		s.burn_t -= delta
		_wound(s, s.burn * delta)
		if s.dead:
			return
	s.ember_t -= delta
	if s.ember_t > 0.0 and s.fighting and s.foe and not s.foe.dead:
		_scorch(s.foe)
	s.flee_t -= delta
	s.spotted_t -= delta
	s.ambush_t -= delta
	s.shaken_t -= delta
	s.repath_t -= delta
	s.snub_t -= delta
	s.hidden_t = maxf(s.hidden_t, 2.5) if s.hidden else s.hidden_t - delta
	s.fighting = false
	_stay_by(s)
	if s.kind == "wagon" or (s.stats.has("machine") and crafts.drive(s, delta)):
		return
	var ranged: float = s.stats["range"]
	var near: Squad = null
	var nd := INF
	var best := INF
	for b in squads:
		if b.side != s.side and b.seen and not b.dead and s.truce == b.truce and s.truce != Squad.PEACE:
			if ranged <= 0.0 and b.post and b.post.fixed:
				continue # an die Besatzung eines Torturms kommen nur Schuetzen heran
			var d := s.pos.distance_to(b.pos)
			if ranged > 0.0 and d > CONTACT and not reaches(s, b):
				continue
			# Kroetenreiter reiten lieber an den Schilden vorbei zu den Schuetzen
			var worth := d * 0.4 if s.kind == "toad" and float(b.stats["range"]) > 0.0 and d > CONTACT and d < HOP_AT else d
			# Belagerungsgeraet in der Naehe ist der Horde das liebste Ziel
			if s.side == Squad.EVIL and d < GEAR_AT and b.stats.has("machine"):
				worth = d * 0.3
			if worth < best and (ranged > 0.0 or not _walled(s, b)):
				best = worth
				nd = d
				near = b
	if s.foe and (s.foe.dead or not s.foe.seen or (ranged <= 0.0 and (_walled(s, s.foe) or (s.foe.post and s.foe.post.fixed)))):
		s.foe = null
	var t := s.foe
	ranged = range_of(s)
	if near and ranged > 0.0 and ground(s) > ground(near) + UP:
		ranged *= downhill(s)
	if near and s.flee_t <= 0.0:
		var reach := 11.0
		if s.raging():
			reach = 26.0 if s.kind == "wolf" else 45.0
		elif s.standing():
			reach = maxf(ranged, CONTACT)
		elif s.warding():
			reach = maxf(ranged, CONTACT)
		elif s.firm:
			reach = 5.5 if s.hold else maxf(ranged, CONTACT)
		elif s.advance and not s.stats.has("shy"):
			reach = CONTACT if s.snub_t > 0.0 else maxf(ranged, 22.0 if s.side == Squad.EVIL and not s.beat.is_empty() else 14.0) # Streifen der Horde passen auf wie alle anderen
		elif s.marching and s.side == Squad.GOOD:
			reach = CONTACT
		elif s.stats.has("shy"):
			reach = CONTACT
		elif s.hold:
			reach = 5.5
		elif s.ally:
			reach = 22.0
		elif s.side == Squad.EVIL:
			# In der Burg nicht zwischen Verfolgen und Weiterziehen schwanken
			reach = 28.0 if s.chasing and terrain.castle else 22.0
		elif ranged > 0.0:
			reach = ranged
		if s.kind == "toad" and not s.standing() and not s.hold:
			reach = maxf(reach, HOP_AT)
		if s.side == Squad.EVIL and near.stats.has("machine") and ranged <= 0.0 and not s.standing() and not s.hold:
			reach = maxf(reach, GEAR_AT)
		if t == null and nd < reach:
			t = near
		elif nd < CONTACT:
			t = near
	if t == null and s.warding() and s.flee_t <= 0.0 and not s.stats.has("shy"):
		t = _threat(s)
		s.foe = t # merken, sonst ruft ihn sein Platz gleich wieder zurueck
		if t and s.pos.distance_to(t.pos) > 16.0:
			s.dash()
	if t == null:
		if s.chasing:
			s.chasing = false
			s.path.clear()
			if s.side == Squad.GOOD and s.pos.distance_to(s.home) > 1.5:
				var facing := s.stand_yaw
				if s.warding():
					s.go(s.home)
				elif s.advance:
					s.charge_on(s.home, s.beat.duplicate())
				else:
					s.order(s.home)
				s.stand_yaw = facing
		if s.advance and s.path.is_empty():
			s.carry_on(delta)
		if s.side == Squad.EVIL and s.path.is_empty() and s.rout_t <= 0.0 and s.repath_t <= 0.0 and s.crank < 0 and s.pos.distance_to(s.home) > 5.0 and terrain.linked(s.pos, s.home):
			s.repath_t = 1.0
			s.pace = 0.7
			s.go(s.home)
		return
	var d := s.pos.distance_to(t.pos)
	s.pace = 1.0
	s.limit = INF
	s.chasing = true
	if t.post and d <= CONTACT and s.post == null and float(s.stats["range"]) <= 0.0:
		# Schuetzen im Turm erreicht man nicht, aber der Turm brennt
		s.path.clear()
		s.fighting = true
		s.face(t.pos, delta)
		s.combat_t = 3.0
		t.post.strength -= s.men * float(s.stats["atk"]) * PACE * delta / Outpost.HP
		return
	# Ueber eine Felskante hinweg kann niemand zuschlagen
	if d <= CONTACT and s.post == null and absf(ground(s) - ground(t)) < 3.0:
		s.path.clear()
		s.marching = false
		s.fighting = true
		if s.kind == "rider" and s.skill_t > 0.0:
			s.skill_t = 0.0
			s.charge_t = 3.0
			t.shaken_t = maxf(t.shaken_t, 2.0)
		s.face(t.pos, delta)
		_surprise(s, t)
		_wound(t, s.men * float(s.stats["atk"]) * PACE * _factor(s, t) * delta)
		s.combat_t = 3.0
	elif ranged > 0.0 and d <= ranged and reaches(s, t):
		s.path.clear()
		s.face(t.pos, delta)
		s.volley_t -= delta
		if s.volley_t <= 0.0:
			s.volley_t = float(s.stats.get("load", 2.2))
			_surprise(s, t)
			_shoot(s, t)
			s.combat_t = 2.5
	elif s.standing() or s.firm:
		s.chasing = false
		s.foe = null
	elif _walled(s, t):
		s.foe = null # der Schuetze bleibt oben, statt hinterherzulaufen
	elif s.repath_t <= 0.0:
		s.repath_t = 0.5
		s.path = trail(s, t.pos)
		if s.advance and (s.path.is_empty() or s.path[-1].distance_to(t.pos) > CONTACT + 2.0):
			# Kommt dort nicht hin, etwa auf einen Felsen: weiter zum Ziel
			s.snub_t = 4.0
			s.foe = null
			s.path.clear()


## Wer aus dem Versteck zuschlaegt, trifft sechs Sekunden lang viel haerter,
## und der ueberrumpelte Trupp wehrt sich in dieser Zeit kaum.
func _surprise(s: Squad, t: Squad) -> void:
	if s.hidden_t > 0.0:
		s.hidden_t = 0.0
		s.hidden = false
		s.ambush_t = 6.0
		t.shaken_t = 6.0
		ambushes += 1


func _factor(a: Squad, b: Squad) -> float:
	var f := 2.5 if a.ambush_t > 0.0 else 1.0
	if a.shaken_t > 0.0:
		f *= 0.35
	if a.charge_t > 0.0:
		f *= 2.0
	if a.kind == "spear":
		if a.skill_t > 0.0:
			f *= 1.5
		if b.kind == "toad":
			f *= 1.5
		elif b.stats["men"] == 1 and not b.stats.has("machine"):
			f *= 2.0
	elif a.kind == "toad" and b.kind == "spear":
		f *= 0.8
	return minf(f * _spirit(a), TOP_FACTOR) * Crafts.versus(a, b) * _ledger(a, b)


## Boons und Oger, die einen Trupp haerter zuschlagen lassen.
func _spirit(s: Squad) -> float:
	var f := 1.0
	if s.side == Squad.EVIL:
		if squads.any(func(c: Squad) -> bool: return c.trait_name == "roar" and not c.dead and c != s and c.pos.distance_to(s.pos) < 18.0):
			f = 1.3
		return f * PROWL if gloom(s.pos) else f
	if s.kind in ["guard", "dwarf"]:
		f += 0.25 * boon("oath")
	if boon("last") > 0 and s.strength() < 0.5:
		f += 0.3 * boon("last")
	if s.led:
		f += 0.15
	if tuned(s):
		f += 0.2
	if s.ember_t > 0.0:
		f += 0.25
	if s.kind == "captain" and s.skill_t > 0.0:
		f *= 2.0
	if s.beast():
		f *= 1.6 if s.kind == "wolf" else 2.6
	elif s.tired_t > 0.0:
		f *= 0.7
	return f


const WARD := 17.0 # so nah darf ein Feind dem Schuetzling nicht kommen


## Wer weiter weg wartet, bricht frueher auf, sonst kaeme er zu spaet.
func _alarm(s: Squad) -> float:
	return WARD + clampf((s.ward_stay.distance_to(s.ward_at) - 10.0) * 0.4, 0.0, 12.0)


## Wer beschuetzt, wartet an seinem Platz, eilt bei Gefahr hin und kehrt danach dorthin zurueck.
func _stay_by(s: Squad) -> void:
	if not s.warding() or s.post or s.raging():
		return
	if s.ward:
		s.ward_at = s.ward.pos
	if s.kind in ["healer", "reviver"] and (s.tending or squads.any(func(b: Squad) -> bool: return _hurts(s, b) and b.combat_t <= 0.0 and b.pos.distance_to(s.pos) < MEND)):
		return # erst die Verwundeten, dann zurueck auf seinen Platz
	if s.foe and not s.foe.dead:
		if s.foe.pos.distance_to(s.ward_at) < _alarm(s) + 7.0 or (s.ward and s.foe.foe == s.ward) or s.pos.distance_to(s.foe.pos) < maxf(range_of(s), CONTACT):
			return
		# Weglocken laesst er sich nicht
		s.foe = null
		s.chasing = false
		s.path.clear()
		s.repath_t = 0.0
	if s.repath_t > 0.0 or s.fighting:
		return
	var to := s.ward_stay
	if s.pos.distance_to(to) < 2.0 or (not s.path.is_empty() and s.path[-1].distance_to(to) < 3.0):
		return
	s.repath_t = 0.6
	s.pace = 1.0
	s.go(to)
	if s.path.is_empty() or s.path[-1].distance_to(s.pos) < 1.5:
		s.path.clear() # naeher heran geht es nicht
		s.repath_t = 3.0


## Feind, der dem Schuetzling am naechsten ist oder ihn schon angreift.
func _threat(s: Squad) -> Squad:
	var best: Squad = null
	var score := INF
	for b in squads:
		if b.side == s.side or b.dead or not b.seen or s.truce != b.truce or s.truce == Squad.PEACE:
			continue
		var d := b.pos.distance_to(s.ward_at) - (10.0 if s.ward and b.foe == s.ward else 0.0)
		if d < _alarm(s) and d < score and terrain.linked(s.pos, b.pos) and (float(s.stats["range"]) > 0.0 or not _walled(s, b)):
			score = d
			best = b
	return best


## Rauna in Wolfsform: Ohne Tarin oder einen Trupp in der Naehe verliert sie die Kontrolle.
func _leash(s: Squad) -> void:
	var near := squads.any(func(b: Squad) -> bool: return b != s and b.side == Squad.GOOD and not b.dead and b.pos.distance_to(s.pos) < Squad.HOLD)
	if s.held and not near and s.beast():
		s.path.clear()
		s.marching = false
		s.flee_t = 0.0
		s.hold = false
		s.firm = false
	s.held = near


## Merrowin spuert nur gluehende Waffen richtig.
func _ledger(a: Squad, b: Squad) -> float:
	return 0.5 if b.kind == "merrowin" and a.ember_t <= 0.0 else 1.0


func _scorch(t: Squad) -> void:
	t.burn_t = maxf(t.burn_t, 4.0)
	t.burn = maxf(t.burn, 5.0)


## Steht dieser Trupp bei Odrun?
func shielded(s: Squad) -> bool:
	return s.side == Squad.GOOD and is_instance_valid(smith) and not smith.dead and s != smith and smith.pos.distance_to(s.pos) < Squad.LEAD


func _wound(t: Squad, damage: float, arrow := false) -> void:
	if t.open_t > 0.0:
		damage *= 2.5
	if shielded(t):
		damage *= 0.75
	if t.kind in ["guard", "dwarf"] and t.path.is_empty():
		damage *= 1.0 - 0.18 * boon("wall")
	if t.skill_t > 0.0:
		if t.kind == "guard":
			damage *= 0.3 if arrow else 0.65
		elif t.kind == "dwarf":
			damage *= 0.5
		elif t.kind == "spear":
			damage *= 0.75
	if arrow and t.trait_name == "iron":
		damage *= 0.4
	if arrow and t.stats.has("machine"):
		damage *= 0.3
	for p in t.hurt(damage):
		if t.kind != "undead":
			fallen += 1
		if _bodies.size() >= BODIES:
			_bodies.pop_front()
		_bodies.append({"p": p, "yaw": randf() * TAU, "t": 0.0, "side": t.side})


func _shoot(s: Squad, t: Squad) -> void:
	var f := 2.0 if s.ambush_t > 0.0 else 1.0
	if t.post:
		f *= 0.5 # Bruestung
	elif terrain.rampart and terrain.rampart.on_walk(t.pos) and not terrain.rampart.inside(s.pos):
		f *= Rampart.COVER
	f = minf(f * _spirit(s), TOP_FACTOR) * _ledger(s, t)
	if terrain.in_forest(t.pos):
		f *= 0.5
	if t.side == Squad.GOOD and outposts.any(func(o: Outpost) -> bool: return o.at.distance_to(t.pos) < Outpost.COVER):
		f *= 0.7
	s.spotted_t = 2.6
	Sound.play("pfeil", s.pos)
	var time := 0.5 + s.pos.distance_to(t.pos) / 28.0
	for i in ceili(s.men / 2.0):
		if _arrows.size() >= ARROWS - 6:
			return
		var a := s._men[randi_range(0, s.men - 1)]
		var b := t._men[randi_range(0, t.men - 1)] if t.men > 0 else t.pos
		_arrows.append({
			"a": Vector3(a.x, terrain.height(a.x, a.y) + 1.5 + (s.post.lift if s.post else 0.0), a.y),
			"b": Vector3(b.x, terrain.height(b.x, b.y) + 0.8 + (t.post.lift if t.post else 0.0), b.y),
			"t": -randf() * 0.3, "time": time, "foe": t, "by": s, "stone": s.stats.has("stones"), "fire": s.kind == "hunter" and s.skill_t > 0.0 or s.ember_t > 0.0, "dmg": 2.0 * float(s.stats["shot"]) * 2.2 * PACE * f,
		})


func _fly(delta: float) -> void:
	var keep: Array[Dictionary] = []
	for w in _arrows:
		w["t"] += delta
		if w["t"] < w["time"]:
			keep.append(w)
		elif is_instance_valid(w["foe"]) and not w["foe"].dead:
			var foe: Squad = w["foe"]
			_wound(foe, w["dmg"], true)
			Sound.play("einschlag", foe.pos, 0.7)
			if foe.side == Squad.EVIL and boon("fire") > 0:
				foe.burn_t = 4.0
				foe.burn = 2.5 * boon("fire")
			if w.get("fire", false):
				foe.burn_t = maxf(foe.burn_t, 4.0)
				foe.burn = maxf(foe.burn, 5.0)
			# Wer beschossen wird und nichts zu tun hat, geht auf den Schuetzen los
			if foe.side == Squad.EVIL:
				if is_instance_valid(w["by"]) and not w["by"].dead:
					wits.under_fire(foe, w["by"])
			elif foe.foe == null and (not foe.marching or foe.advance and foe.snub_t <= 0.0) and not foe.hold and not foe.firm and not foe.warding() and not foe.standing() and is_instance_valid(w["by"]) and w["by"].seen and (float(foe.stats["range"]) <= 0.0 or reaches(foe, w["by"])):
				foe.foe = w["by"]
	_arrows = keep
	var darts := 0
	var rocks := 0
	var hot := 0
	for i in keep.size():
		var w := keep[i]
		var q := clampf(w["t"] / w["time"], 0.0, 1.0)
		var at := _arc(w, q)
		if w.get("stone", false):
			_stone_mm.set_instance_transform(rocks, Transform3D(Basis(Vector3(0.6, 0.0, 0.8), w["t"] * 14.0 + i), at))
			rocks += 1
			continue
		var to := _arc(w, q + 0.03) - at
		darts += 1
		_arrow_mm.set_instance_transform(darts - 1, Transform3D(Basis.looking_at(to if to.length() > 0.001 else Vector3.FORWARD, Vector3.RIGHT), at))
		if w.get("fire", false) and hot < SPARKS:
			_hot.multimesh.set_instance_transform(hot, Transform3D(Basis(), at - Vector3(0, 0.15, 0)))
			hot += 1
	_arrow_mm.visible_instance_count = darts
	_stone_mm.visible_instance_count = rocks
	_hot.multimesh.visible_instance_count = hot
	_body_mm.visible_instance_count = _bodies.size()
	for i in _bodies.size():
		var b := _bodies[i]
		if b["t"] >= 1.0 and _bodies.size() < BODIES:
			continue
		b["t"] = minf(b["t"] + delta * 2.5, 1.0)
		var p: Vector2 = b["p"]
		var tilt := Basis(Vector3.UP, b["yaw"]) * Basis(Vector3.RIGHT, -(1.0 - b["t"]) * PI / 2.0)
		_body_mm.set_instance_transform(i, Transform3D(tilt, Vector3(p.x, terrain.foot(p.x, p.y), p.y)))
		_body_mm.set_instance_color(i, Color("3a5f92") if b["side"] == Squad.GOOD else Color("5c3f63"))


func _arc(w: Dictionary, q: float) -> Vector3:
	var a: Vector3 = w["a"]
	var b: Vector3 = w["b"]
	return a.lerp(b, q) + Vector3.UP * sin(q * PI) * a.distance_to(b) * 0.22


## Trupps halten Abstand, solange niemand kaempft. Im Gefecht schiebt keiner den anderen weg:
## Eigene Trupps verteilen sich rund um den gemeinsamen Gegner, so koennen mehrere auf einen gehen.
func _separate(delta: float) -> void:
	for i in squads.size():
		for j in range(i + 1, squads.size()):
			var a := squads[i]
			var b := squads[j]
			var d := b.pos - a.pos
			if d.length() >= 5.0 and (a.foe == null or a.foe != b.foe or d.length() > CONTACT * 2.0):
				continue
			if a.marching or b.marching or a.post or b.post or _on_tower(a) or _on_tower(b):
				continue
			var busy := _busy(a) or _busy(b)
			if a.side == b.side and busy:
				if a.fighting and b.fighting and a.foe == b.foe and a.foe:
					_encircle(a, b, delta)
				continue
			var gap := 5.0 if a.side == b.side else (2.4 if busy else 3.6)
			if d.length() >= gap:
				continue
			var push := (d.normalized() if d.length() > 0.01 else Vector2.RIGHT) * (gap - d.length()) * delta * 1.5
			# Fahrende Wagen haben Vorfahrt, sonst versperren eigene Trupps ihnen fuer immer den Weg
			var first := a.kind == "wagon" and not a.path.is_empty() and a.side == b.side and b.kind != "wagon"
			var second := b.kind == "wagon" and not b.path.is_empty() and a.side == b.side and a.kind != "wagon"
			if first or second:
				push *= 2.0
			if not first and _may(a, a.pos - push):
				a.pos -= push
				a.wake()
			if not second and _may(b, b.pos + push):
				b.pos += push
				b.wake()


## Auf der schmalen Bruecke eines Belagerungsturms schiebt niemand, und der Turm selbst steht fest.
func _on_tower(s: Squad) -> bool:
	return terrain.rampart != null and not terrain.rampart.docks.is_empty() and not terrain.rampart.lane(s.pos).is_empty()


## Kaempft gerade oder stuermt auf einen nahen Gegner zu.
func _busy(s: Squad) -> bool:
	return s.fighting or (s.foe != null and not s.foe.dead and s.pos.distance_to(s.foe.pos) < CONTACT * 2.5)


## Zwei Trupps am selben Gegner ruecken um ihn herum auseinander, ohne den Kontakt zu verlieren.
func _encircle(a: Squad, b: Squad, delta: float) -> void:
	var mid := a.foe.pos
	var wide := angle_difference((a.pos - mid).angle(), (b.pos - mid).angle())
	if absf(wide) > PI / 3.0:
		return
	var turn := (1.0 if wide >= 0.0 else -1.0) * RING_PACE * delta
	for pair: Array in [[a, -turn], [b, turn]]:
		var s: Squad = pair[0]
		if s.firm or s.standing():
			continue
		var arm := s.pos - mid
		if arm.length() < 2.4:
			arm = (arm.normalized() if arm.length() > 0.1 else Vector2.from_angle(squads.find(s) * 2.4)) * (arm.length() + 2.0 * delta)
		var to: Vector2 = mid + arm.rotated(pair[1] / maxf(arm.length(), 2.0))
		if _may(s, to):
			s.pos = to
			s.wake()


func _may(s: Squad, to: Vector2) -> bool:
	return terrain.open(to, s.enters(to), s.mounted()) and not terrain.bars(s, to)


func _bury() -> void:
	var fallen := squads.filter(func(s: Squad) -> bool: return s.dead)
	if fallen.is_empty():
		return
	squads = squads.filter(func(s: Squad) -> bool: return not s.dead)
	for s in squads:
		if s.ward and s.ward.dead:
			s.unward()
		if s.foe and s.foe.dead:
			s.foe = null
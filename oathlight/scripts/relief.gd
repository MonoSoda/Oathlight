class_name Relief
extends Node3D
## Kapitel 9: Vharoths Feste im Schneesturm. Sileth, Odrun und Rauna fuehren eigene Trupps und halten je
## ein Eidfeuer. Zwischendurch ruft einer um Hilfe, dann laeuft eine Frist. Die Feuer schmelzen das
## vereiste Tor. Dahinter loescht Vharoth Eide aus, bis alle vier wieder stehen und Tarin ihn abloest.

enum {FIRES, GATE, BOSS, LAST, DONE}

const LORDS: Array[String] = ["sileth", "odrun", "rauna"] # Reihenfolge wie die Feuer in levels.gd
const CREWS := {"sileth": ["archer", "archer", "spear"], "odrun": ["dwarf", "dwarf", "hunter"], "rauna": ["wolf", "wolf", "cat"]}
const NAMES := {"sileth": "Sileth", "odrun": "Odrun", "rauna": "Rauna", "captain": "Tarin"}
const WALL := 34.0 # Halbmesser des Hofs
const MOUTH := 0.2 # halbe Breite des Tors als Winkel
const MELT := 340.0 # so lange brauchen drei Feuer fuer das Tor
const SPARK := 0.06 # so viel schmilzt nach einer geschafften Hilfe zusaetzlich
const LIMIT := 70.0 # Frist nach einem Hilferuf
const WISE := 15.0 # so viel frueher warnt euch Ysmeths Wissen
const REST := 30.0 # Pause zwischen zwei Hilferufen
const HELP := 32.0 # so nah am Feuer zaehlt ein eigener Trupp als Hilfe
const LYING := 32.0 # so lange liegt ein Held am Boden
const LEASH := 26.0
const CALM := 42.0 # Pause zwischen zwei Boeen
const WARN := 8.0
const BLOWS := 14.0
const FROST := 0.013 # Anteil des Lebens je Sekunde
const THAW := 0.45 # darunter schadet die Kaelte nicht mehr
const WARM := 26.0 # so weit waermt ein Dorf
const TOWER := 2.15 # Groesse des alten Feuerturms in der Feste
const TOUCH := 8.0 # so nah muss Tarin zuletzt an Vharoth heran
const TRUST := 3 # so viele Voelker braucht das gute Ende

const PLEAS := {
	"sileth": ["Sileth: „Sie kommen aus drei Richtungen, und uns gehen die Pfeile aus. Tarin, bitte!“", "Sileth: „Das Silberlicht reicht nicht mehr. Kommt schnell!“"],
	"odrun": ["Odrun: „Hier wird es ungemütlich! Ich frage ungern, aber: Hilfe!“", "Odrun: „Mein Hammer ist gut. Aber er ist nur einer. Beeilt euch!“"],
	"rauna": ["Rauna: „Zu viele! Wenn ich mich jetzt verwandle, ist niemand mehr da, der mich hält. Kommt her!“", "Rauna: „Mein Rudel wankt. Tarin, hörst du mich?“"],
}
const THANKS := {
	"sileth": "Sileth: „Geschafft. Ich wusste, dass ihr kommt.“ Das Feuer lodert auf.",
	"odrun": "Odrun: „Na also! Das war Maßarbeit.“ Das Feuer lodert auf.",
	"rauna": "Rauna: „Danke. Allein hätte ich das nicht geschafft.“ Das Feuer lodert auf.",
}
const STOLEN := {
	"sileth": "Vharoth löscht Sileths Eid und das Westfeuer! Beschützt Sileth auf dem Weg dorthin.",
	"odrun": "Vharoth löscht Odruns Eid und das Torfeuer! Beschützt Odrun auf dem Weg dorthin.",
	"rauna": "Vharoth löscht Raunas Eid und das Ostfeuer! Beschützt Rauna auf dem Weg dorthin.",
	"captain": "Vharoth löscht Tarins Eid und alle Feuer! Bringt Tarin zum Torfeuer, er kann es noch einmal anzünden.",
}

var mission: Mission
var fires: Array[Brazier] = []
var boss: Squad
var stage := FIRES
var met := false
var melt := 0.0 # 1 heisst: Tor frei
var plea := -1 # Feuer, an dem gerade jemand um Hilfe ruft
var last := -1
var left := 0.0 # Frist
var near := false # eigene Trupps sind da
var rest_t := 85.0
var probe_t := 55.0
var saved := 0
var failed := 0
var calls := 0
var down := {} # Held -> Sekunden, bis er wieder aufsteht
var robbed := "" # wem Vharoth gerade den Eid genommen hat
var turn := 0 # so viele Eide sind schon zurueckgeholt
var hunt_t := 0.0
var gust_t := CALM
var warn_t := 0.0
var blow_t := 0.0
var heal_t := 0.0
var friends_in := false # alte Freunde sind gekommen
var _shut := []
var _gate := MeshInstance3D.new()
var _rings: Array[MeshInstance3D] = []
var _flame := MeshInstance3D.new()
var _t := 0.0


func setup(of: Mission) -> void:
	mission = of
	for name_: String in mission.level["bowls"]:
		var b := Brazier.new()
		mission.add_child(b)
		b.setup(mission.terrain, name_, mission.level["bowls"][name_])
		b.scale = Vector3.ONE * 1.7
		fires.append(b)
	_build()
	for i in fires.size() + 1:
		var r := MeshInstance3D.new()
		var wide := Brazier.LIGHT if i < fires.size() else Squad.LEAD
		r.mesh = Thunder._circle(wide, 0.7, Thunder._light(Color(1.0, 0.68, 0.25, 0.8)))
		r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		r.visible = false
		add_child(r)
		_rings.append(r)


func court() -> Vector2:
	return mission.level["court"]


func throne() -> Vector2:
	return court() + Vector2(0, -14)


func mouth() -> Vector2:
	return court() + Vector2(0, WALL)


func _ground(p: Vector2, up := 0.0) -> Vector3:
	return Vector3(p.x, mission.terrain.height(p.x, p.y) + up, p.y)


func _rim(a: float) -> Vector2:
	return court() + Vector2(sin(a), cos(a)) * WALL


## Ringmauer mit Tor im Sueden, dahinter der hohe Bergfried mit dem erloschenen Wachfeuer.
func _build() -> void:
	var t := mission.terrain
	var k := MeshKit.new()
	var stone := Color("4d4a66")
	t._fell(court(), WALL + 5.0)
	for b in fires:
		t._fell(b.at, 13.0)
	for p: Vector2 in mission.level["camps"]:
		t._fell(p + Vector2(0, 5), 17.0) # hier zeigt der Vorspann die Verbuendeten
	var snow := Color("e8eefb")
	var count := 26
	for i in count:
		var a := (i + 0.5) * TAU / count
		var off := absf(angle_difference(a, 0.0))
		if off < MOUTH:
			continue
		var p := _rim(a)
		var high := lerpf(4.6, 9.5, off / PI)
		var turned := Basis(Vector3.UP, a)
		var g := _ground(p)
		_slab(k, Transform3D(turned, g + Vector3(0, high / 2.0 - 0.8, 0)), Vector3(8.6, high + 1.6, 2.8), stone.lightened(0.05 * (i % 3)))
		_slab(k, Transform3D(turned, g + Vector3(0, high + 0.2, 0)), Vector3(8.8, 0.5, 3.2), snow)
		for q: float in [-2.9, 0.0, 2.9]:
			_slab(k, Transform3D(turned, g + turned * Vector3(q, high + 0.9, 0.9)), Vector3(1.5, 1.4, 1.1), stone.lightened(0.12))
		if i % 4 == 1:
			_slab(k, Transform3D(turned, g + turned * Vector3(0, high * 0.55, -1.6)), Vector3(2.4, high * 0.7, 0.12), Color("5a3ea0"))
	var steps := 96
	for i in steps:
		var a := i * TAU / steps
		if absf(angle_difference(a, 0.0)) > MOUTH + 0.03:
			t.block(_rim(a), 2.4)
	for side: float in [-1.0, 1.0]:
		var p := _rim(side * (MOUTH + 0.11))
		var g := _ground(p)
		k.cone(g + Vector3(0, 4.6, 0), 3.9, 3.2, 10.8, 8, stone.lightened(0.05))
		k.cone(g + Vector3(0, 10.5, 0), 4.1, 4.1, 1.2, 8, stone.lightened(0.15))
		k.cone(g + Vector3(0, 13.2, 0), 4.4, 0.2, 4.4, 8, Color("2c2742"))
		k.cone(g + Vector3(0, 14.4, 0), 2.6, 0.2, 2.6, 8, snow)
		t.block(p, 4.0)
	# Bergfried
	var hub := court() + Vector2(0, -WALL - 7.0)
	var g := _ground(hub, -0.6)
	k.cone(g + Vector3(0, 1.4, 0), 12.5, 11.0, 3.4, 10, stone.darkened(0.2))
	k.cone(g + Vector3(0, 5.6, 0), 9.4, 8.4, 7.4, 10, stone)
	k.cone(g + Vector3(0, 9.5, 0), 9.2, 9.0, 0.7, 10, snow)
	# In der Mitte sein alter Feuerturm, heller und aus besserem Stein. Die Feste ist um ihn herum gewachsen.
	OathTower.build(k, k, g + Vector3(0, 2.0, 0), TOWER, Color("a9a4bc"), Color("c99a48"), Color("b98cff"), 0.0)
	for i in 9:
		var a := PI / 2.0 + (i + 1) * TAU / 10.0 # nach vorn bleibt der Blick auf den Turm frei
		var tall: float = [9.0, 13.5, 11.0, 17.0, 20.0, 18.0, 11.5, 14.0, 9.5][i]
		var foot := g + Vector3(cos(a) * 8.2, 4.0, sin(a) * 8.2)
		k.cone(foot + Vector3(0, tall * 0.35, 0), 2.1, 1.5, tall * 0.7, 6, stone.darkened(0.08 * (i % 2)))
		k.cone(foot + Vector3(0, tall * 0.70, 0), 1.6, 2.0, 0.8, 6, stone.lightened(0.10))
		k.cone(foot + Vector3(0, tall * 0.70 + 2.6, 0), 1.9, 0.0, 4.6, 6, Color("2c2742"))
	k.box(g + Vector3(0, 5.2, 9.6), Vector3(5.0, 8.0, 1.2), Color("181224"))
	for i in 12:
		var a := i * TAU / 12.0
		t.block(hub + Vector2.from_angle(a) * 7.0, 4.2)
	t.block(hub, 5.0)
	# Stufen zum Thron: ein leerer Wachposten
	var th := _ground(throne() + Vector2(0, -8.0))
	k.cone(th + Vector3(0, 0.2, 0), 7.0, 6.4, 0.8, 10, stone.lightened(0.1))
	k.box(th + Vector3(0, 2.6, -2.4), Vector3(4.2, 5.4, 1.0), stone.darkened(0.15))
	t.block(throne() + Vector2(0, -10.0), 2.6)
	# Zerbrochene Waffen und Eiszapfen im Hof
	for i in 22:
		var p := court() + Vector2.from_angle(i * 2.4) * (17.0 + 11.0 * fposmod(i * 0.37, 1.0))
		if absf(p.x - court().x) < 8.0:
			continue
		k.cone(_ground(p, 0.7), 0.5, 0.0, 1.6 + 1.3 * fposmod(i * 0.61, 1.0), 5, Color("a9c4f0") if i % 2 else Color("6b6390"))
	var body := MeshInstance3D.new()
	body.mesh = k.build(MeshKit.paint_material())
	add_child(body)
	# Das vereiste Tor
	var ice := MeshKit.new()
	for i in 9:
		var a := (i - 4) * 0.044
		var g2 := _ground(_rim(a))
		var high := 7.2 - 0.35 * absf(i - 4) + 0.8 * (i % 2)
		ice.cone(g2 + Vector3(0, high / 2.0 - 0.5, 0), 1.25, 0.35, high, 5, [Color("8fd0ff"), Color("c4e9ff"), Color("a58cff")][i % 3])
		ice.cone(g2 + Vector3(0.5, 1.2, 0.8), 0.9, 0.0, 3.2, 5, Color("dff4ff"))
	_gate.mesh = ice.build(MeshKit.paint_material())
	add_child(_gate)
	# Das kalte Feuer ueber der Feste
	_flame = Flame.fire(Vector3.ZERO, 8.0, 12.0, "cold")
	_flame.position = g + Vector3(0, 2.0 + OathTower.FIRE * TOWER, 0)
	add_child(_flame)


func _slab(k: MeshKit, at: Transform3D, size: Vector3, tint: Color) -> void:
	var box := BoxMesh.new()
	box.size = size
	k.add(box, at, tint)


# Aufstellung

func start() -> void:
	for b in fires:
		b.reset()
	stage = FIRES
	met = false
	boss = null
	melt = 0.0
	plea = -1
	last = -1
	left = 0.0
	near = false
	rest_t = 85.0
	probe_t = 55.0
	saved = 0
	failed = 0
	calls = 0
	down.clear()
	robbed = ""
	turn = 0
	hunt_t = 0.0
	gust_t = CALM
	warn_t = 0.0
	blow_t = 0.0
	heal_t = 0.0
	friends_in = false
	for i in LORDS.size():
		var lord := LORDS[i]
		var from: Vector2 = mission.level["camps"][i]
		_join(lord, i, 0, from)
		for n in CREWS[lord].size():
			_join(CREWS[lord][n], i, n + 1, from)
	# Was ihr frueher entschieden habt, gibt einen kleinen Vorsprung
	if Story.choice("brumdar") == "schweigen":
		_join("dwarf", 1, 4, mission.level["camps"][1])
	if Story.choice("pikk") == "vertrieben":
		mission.spawn.call("rider", mission._beside(mission.level["start"] + Vector2(16, 4)), PI)
	if Story.choice("urshka") == "buendnis":
		for x: float in [-1.0, 1.0]:
			_orc(mission.level["start"] + Vector2(20 * x, 8))
	_bar(true)
	_draw()


func _join(kind: String, i: int, slot: int, at: Vector2) -> Squad:
	var s := mission._befriend(kind, mission._free_near(at))
	s.set_meta("fire", i)
	s.set_meta("slot", slot)
	s.home = s.pos
	if kind in LORDS:
		s.floor_hp = 1.0
		s.secret = false
	return s


func _orc(at: Vector2) -> Squad:
	var s: Squad = mission.spawn.call("orc", mission._free_near(at), PI)
	s.side = Squad.GOOD
	s.ally = true
	s.home = s.pos
	return s


func lord(kind: String) -> Squad:
	if kind == "captain":
		return mission.captain()
	for s in mission.battle.squads:
		if s.kind == kind and not s.dead:
			return s
	return null


func crew(i: int) -> Array[Squad]:
	var out: Array[Squad] = []
	for s in mission.battle.squads:
		if s.ally and not s.dead and s.get_meta("fire", -1) == i:
			out.append(s)
	return out


func burning() -> int:
	return fires.filter(func(b: Brazier) -> bool: return b.lit).size()


## So viele Voelker vertrauen dem Bund.
static func trust() -> int:
	return int(Story.choice("pikk") == "verschont") + int(Story.choice("ysmeth") == "frei") + int(Story.choice("brumdar") not in ["", "schweigen"]) + int(Story.choice("urshka") in ["buendnis", "heimkehr"])


## Sperrt das Tor oder gibt es frei.
func _bar(on: bool) -> void:
	var t := mission.terrain
	for a: Array in _shut:
		a[0].set_point_solid(a[1], false)
	_shut.clear()
	_gate.visible = on
	if not on:
		return
	var mid := t.cell_of(mouth())
	for net: AStarGrid2D in [t.grid, t.outer, t.meadow]:
		for z in range(-4, 5):
			for x in range(-9, 10):
				var c := mid + Vector2i(x, z)
				if net.is_in_boundsv(c) and absf(t.cell_pos(c).distance_to(court()) - WALL) < 3.0 and not net.is_point_solid(c):
					net.set_point_solid(c)
					_shut.append([net, c])


# Ablauf

func step(delta: float) -> void:
	for i in fires.size():
		var what := fires[i].step(delta, mission.battle.squads)
		if what > 0:
			_lit(i)
		elif what < 0:
			mission.news.emit(tr("Die Horde hat ein Eidfeuer gelöscht: %s!") % tr(fires[i].title))
	_wind(delta)
	_wounded(delta)
	_powers()
	heal_t -= delta
	if heal_t <= 0.0:
		heal_t = 3.0
		_mend()
	match stage:
		FIRES:
			melt = minf(melt + burning() / 3.0 * delta / MELT, 1.0)
			if plea >= 0:
				_danger(delta)
			else:
				_quiet(delta)
			if melt >= 1.0 and plea < 0 and burning() == fires.size():
				_open()
		GATE:
			var c := mission.captain()
			if c and c.inside == null and c.pos.distance_to(court()) < WALL - 5.0:
				_meet()
		BOSS:
			_oaths(delta)
		LAST:
			var c := mission.captain()
			if c and c.inside == null and c.pos.distance_to(boss.pos) < TOUCH:
				_release()
	if stage != DONE:
		_draw()


func _lit(i: int) -> void:
	Sound.play("eidlicht", fires[i].at)
	if stage == FIRES:
		mission.news.emit(tr("Ein Eidfeuer brennt: %s (%d von 3)! Das Eis am Tor beginnt zu schmelzen.") % [tr(fires[i].title), burning()])


## Zwischen zwei Hilferufen: kleine Vorstoesse, die eure Verbuendeten allein abwehren.
func _quiet(delta: float) -> void:
	probe_t -= delta
	if probe_t <= 0.0:
		probe_t = 48.0
		var i := _pick()
		if i >= 0:
			_send([["goblin"], ["imp"], ["undead"]][calls % 3], i, false)
	rest_t -= delta
	if rest_t > 0.0:
		return
	var i := _pick()
	if i < 0:
		rest_t = 5.0
		return
	plea = i
	last = i
	left = LIMIT + (WISE if Story.choice("ysmeth") == "gefangen" else 0.0)
	near = false
	_send([["goblin", "orc", "imp"], ["orc", "undead", "darkelf"], ["orc", "imp", "ogre"], ["undead", "orc", "darkelf", "imp"]][mini(calls, 3)], i, true)
	Sound.play("alarm")
	mission.news.emit(tr(PLEAS[LORDS[i]][calls % 2]))
	calls += 1


## Ein brennendes Feuer mit stehendem Helden, moeglichst nicht zweimal dasselbe.
func _pick() -> int:
	var list: Array[int] = []
	for i in fires.size():
		if fires[i].lit and not down.has(LORDS[i]) and lord(LORDS[i]):
			list.append(i)
	if list.size() > 1:
		list.erase(last)
	return list[randi() % list.size()] if not list.is_empty() else -1


func _send(kinds: Array, i: int, plea_wave: bool) -> void:
	var from: Array = mission.level["paths"][i]
	for n in kinds.size():
		var s: Squad = mission.spawn.call(kinds[n], mission._free_near(from[n % from.size()]), 0.0)
		s.wave = true
		s.set_meta("aim", i)
		if plea_wave:
			s.set_meta("plea", true)


func foes() -> Array[Squad]:
	var out: Array[Squad] = []
	for s in mission.battle.squads:
		if s.has_meta("plea") and not s.dead:
			out.append(s)
	return out


func _own_near(at: Vector2, far: float) -> bool:
	return mission.battle.squads.any(func(s: Squad) -> bool: return s.side == Squad.GOOD and not s.ally and not s.dead and s.pos.distance_to(at) < far)


## Bis ihr da seid, steht der Kampf auf der Kippe: Niemand gewinnt, aber die Frist laeuft.
func _danger(delta: float) -> void:
	near = _own_near(fires[plea].at, HELP)
	var wave := foes()
	for s in wave:
		s.floor_hp = 0.0 if near else s.cap() * 0.5
	for s in crew(plea):
		s.floor_hp = 1.0 if s.kind in LORDS and near else (0.0 if near else s.cap() * 0.45)
	if wave.is_empty():
		_rescued()
		return
	if not near:
		left -= delta
		if left <= 0.0:
			_late()


func _rescued() -> void:
	var i := plea
	plea = -1
	saved += 1
	rest_t = REST
	melt = minf(melt + SPARK, 1.0)
	_refill(i)
	_free(i)
	Sound.play("eidlicht", fires[i].at)
	mission.news.emit(tr(THANKS[LORDS[i]]))


func _late() -> void:
	var i := plea
	plea = -1
	failed += 1
	rest_t = REST + LYING
	for s in foes():
		s.floor_hp = 0.0
		s.remove_meta("plea")
	_free(i)
	fires[i].lit = false
	fires[i].work = 0.0
	fires[i].look()
	for s in crew(i):
		if s.kind in LORDS:
			s.hp = 1.0
			_fall(s)
		else:
			s.hurt(s.cap() * 0.4)
			s.foe = null
			s.order(_refuge(s.pos))
			s.flee_t = 9.0
	Sound.play("verloren")
	mission.news.emit(tr("Zu spät! %s ist verwundet, und die Horde hat das Feuer gelöscht. Holt es gemeinsam zurück.") % tr(NAMES[LORDS[i]]))


func _free(i: int) -> void:
	for s in crew(i):
		s.floor_hp = 1.0 if s.kind in LORDS else 0.0


## Naechstes brennendes Feuer, sonst das eigene Dorf.
func _refuge(from: Vector2) -> Vector2:
	var best := Vector2.INF
	for b in fires:
		if b.lit and from.distance_to(b.at) < from.distance_to(best):
			best = b.beside(mission.terrain, from)
	return best if best != Vector2.INF else mission.terrain.outside(mission.fort().post)


# Helden am Boden

func _fall(s: Squad) -> void:
	down[s.kind] = LYING
	s.truce = Squad.PEACE
	s.path.clear()
	s.marching = false
	s.foe = null
	s.fighting = false
	s.combat_t = 0.0
	s.burn_t = 0.0
	s.rotation.x = -1.35
	for e in mission.battle.squads:
		if e.foe == s:
			e.foe = null
			e.path.clear()


func _wounded(delta: float) -> void:
	for kind in LORDS:
		var s := lord(kind)
		if s == null:
			continue
		if not down.has(kind):
			if s.hp <= 1.5:
				_fall(s)
				if kind == robbed or plea != LORDS.find(kind):
					mission.news.emit(tr("%s ist verwundet und braucht einen Moment. Haltet durch!") % tr(NAMES[kind]))
			continue
		s.path.clear()
		s.rotation.x = -1.35
		down[kind] -= delta
		if down[kind] <= 0.0:
			_rise(s)


func _rise(s: Squad) -> void:
	down.erase(s.kind)
	s.truce = Squad.NONE
	s.rotation.x = 0.0
	var at := mission._free_near(_refuge(s.pos))
	if s.kind != robbed:
		s.pos = at
		s._men[0] = at
	s.home = s.pos
	s.hp = s.cap() * 0.7
	s._settled = false
	Sound.play("horn", s.pos)
	mission.news.emit(tr("%s steht wieder auf.") % tr(NAMES[s.kind]))
	if stage == FIRES:
		_refill(LORDS.find(s.kind))


## Verluste ersetzen: Der Bund schickt Nachschub an die Feuer.
func _refill(i: int) -> void:
	var there := crew(i)
	var at := lord(LORDS[i]).pos
	var kinds: Array = CREWS[LORDS[i]]
	for n in kinds.size():
		if not there.any(func(s: Squad) -> bool: return s.get_meta("slot") == n + 1):
			_join(kinds[n], i, n + 1, at)
	for s in there:
		s.revive(8)
		s.heal(s.cap() * 0.6)


func _mend() -> void:
	for s in mission.battle.squads:
		if s.ally and not s.dead and s.combat_t <= 0.0 and not down.has(s.kind) and warm(s):
			s.heal(s.cap() * 0.04)
			s.revive(1)


## Jeder Held wirkt nur, solange er steht und seinen Eid hat.
func _powers() -> void:
	var b := mission.battle
	var up := func(kind: String) -> Squad:
		var s := lord(kind)
		return s if s and not down.has(kind) and robbed != kind else null
	b.muse = up.call("sileth")
	b.smith = up.call("odrun")
	b.guide = up.call("rauna")
	b.chief = up.call("captain")
	if robbed != "":
		var s := lord(robbed)
		if s:
			s.skill_t = minf(s.skill_t, 0.1)
			s.skill_wait = maxf(s.skill_wait, 3.0)
			s.shaken_t = maxf(s.shaken_t, 1.0)
	for kind in LORDS:
		var s: Squad = up.call(kind)
		if s and s.fighting and s.skill_wait <= 0.0:
			# Rauna verwandelt sich nur, wenn jemand bei ihr ist
			b.use_skill(s)


# Verbuendete fuehren

## Liefert wahr, wenn dieser Verbuendete hier schon gefuehrt wird. Alle anderen folgen Tarin.
func leads(s: Squad) -> bool:
	if down.has(s.kind):
		return true
	if s.kind == robbed:
		var goal := fires[LORDS.find(robbed)].beside(mission.terrain, s.pos)
		if s.pos.distance_to(goal) > 3.0 and not s.fighting and (s.path.is_empty() or s.home.distance_to(goal) > 6.0):
			s.foe = null
			s.order(goal)
		return true
	var i: int = s.get_meta("fire", -1)
	if i < 0 or stage != FIRES:
		return false
	if down.has(LORDS[i]):
		var back := _refuge(s.pos)
		if s.path.is_empty() and s.foe == null and s.pos.distance_to(back) > 16.0:
			s.order(back)
		return true
	var spot := _spot(i, s.get_meta("slot", 0))
	var far := s.pos.distance_to(spot)
	var busy := s.foe != null or s.combat_t > 0.0
	if far > LEASH and busy and fires[i].lit and s.pos.distance_to(fires[i].at) > LEASH + 8.0:
		s.foe = null
		s.order(spot)
	elif far > 3.0 and not busy and (s.path.is_empty() or s.home.distance_to(spot) > 6.0):
		s.charge_on(spot)
	return true


## Der Held steht direkt am Feuer, seine Trupps im Bogen davor.
func _spot(i: int, slot: int) -> Vector2:
	var b := fires[i]
	if slot == 0:
		return b.beside(mission.terrain, mission.fort().at)
	var out: Vector2 = (mission.level["paths"][i][0] - b.at).normalized()
	for far: float in [12.0, 10.0, 14.0, 8.0]:
		var p := b.at + out.rotated((slot - 2.0) * 0.75) * far
		if mission.terrain.walkable(p):
			return p
	return b.at


## Ziel eines Angreifers oder INF, dann gilt die uebliche Regel.
func prey(s: Squad) -> Vector2:
	if s.has_meta("aim"):
		return fires[s.get_meta("aim")].at + Vector2(0, 5)
	if s.has_meta("hunter"):
		var who := lord(robbed) if robbed != "" else mission.captain()
		if who and not down.has(who.kind):
			return who.pos
		var c := mission.captain()
		return c.pos if c else Vector2.INF
	return Vector2.INF


# Schneesturm

func blowing() -> bool:
	return blow_t > 0.0


func _wind(delta: float) -> void:
	if blow_t > 0.0:
		blow_t -= delta
		for s in mission.battle.squads:
			if s.dead or s == boss or s.kind == "wagon" or down.has(s.kind) or warm(s):
				continue
			s.cold_t = 0.6
			if s.hp > s.cap() * THAW:
				s.hp = maxf(s.hp - s.cap() * FROST * delta, s.cap() * THAW)
		return
	if warn_t > 0.0:
		warn_t -= delta
		if warn_t <= 0.0:
			blow_t = BLOWS
			gust_t = CALM
		return
	gust_t -= delta
	if gust_t <= 0.0:
		warn_t = WARN
		Sound.play("horde_ruf", court(), 0.5)
		mission.news.emit(tr("Eine eisige Böe zieht auf! An brennenden Feuern, in Dörfern und nahe Tarin bleibt es warm."))


func warm(s: Squad) -> bool:
	if fires.any(func(b: Brazier) -> bool: return b.lit and b.at.distance_to(s.pos) < Brazier.LIGHT):
		return true
	for v in mission.villages:
		if v.side == s.side and v.at.distance_to(s.pos) < v.yard + WARM:
			return true
	if s.side == Squad.EVIL:
		return false
	var c := mission.battle.chief
	return is_instance_valid(c) and not c.dead and (c.inside != null and c.inside.at.distance_to(s.pos) < Squad.LEAD or c.pos.distance_to(s.pos) < Squad.LEAD)


# Vharoth

func _open() -> void:
	stage = GATE
	_bar(false)
	for s in mission.battle.squads:
		if s.has_meta("aim"):
			s.remove_meta("aim")
	boss = mission.spawn.call("vharoth", throne(), 0.0)
	boss.truce = Squad.PEACE
	boss.floor_hp = boss.cap()
	boss.home = throne()
	boss.spotted_t = 2.0
	for p: Array in [["undead", Vector2(-15, 6)], ["ogre", Vector2(14, 0)], ["orc", Vector2(17, 13)]]:
		var s: Squad = mission.spawn.call(p[0], mission._free_near(court() + p[1]), 0.0)
		s.home = s.pos
	Sound.play("turm_faellt", mouth())
	mission.scene.emit("tor")
	mission.news.emit(tr("Das Tor ist frei! Eure Verbündeten kommen zu euch. Führt Tarin in Vharoths Hof."))


func _meet() -> void:
	stage = BOSS
	met = true
	hunt_t = 9.0
	mission.scene.emit("vharoth")
	boss.truce = Squad.NONE
	mission.news.emit(tr("Vharoth lässt sich nicht erschlagen, sein Eid hält ihn aufrecht. Gebt acht, was er euren Helden antut!"))


func _oaths(delta: float) -> void:
	_tether()
	hunt_t -= delta
	if robbed == "":
		if hunt_t <= 0.0:
			_steal((LORDS + ["captain"])[turn])
		return
	var s := lord(robbed)
	if s == null:
		return
	var i := 1 if robbed == "captain" else LORDS.find(robbed)
	if not down.has(robbed) and fires[i].lit and s.pos.distance_to(fires[i].at) < Brazier.FREE:
		_restore(s, i)
		return
	if hunt_t <= 0.0:
		hunt_t = 60.0
		if mission.battle.squads.filter(func(e: Squad) -> bool: return e.has_meta("hunter") and not e.dead).size() < 2:
			_hunters(["goblin"], i)


## Vharoth verlaesst seinen Posten nie. Auch das gehoert zu seinem Eid.
func _tether() -> void:
	boss.spotted_t = 1.0
	if boss.pos.distance_to(throne()) > 25.0:
		boss.foe = null
		boss.chasing = false
		boss.home = throne()
		boss.go(throne())
		boss.flee_t = 1.5


func _steal(who: String) -> void:
	robbed = who
	hunt_t = 60.0
	var i := 1 if who == "captain" else LORDS.find(who)
	for n in fires.size():
		if n == i or who == "captain":
			fires[n].lit = false
			fires[n].work = 0.0
			fires[n].look()
	Sound.play("erwecken", boss.pos, 0.6)
	var s := lord(who)
	if s:
		s.end_skill()
		if s.inside:
			mission.leave(s.inside)
		s.foe = null
		s.path.clear()
	_hunters([["goblin", "imp"], ["orc", "goblin"], ["orc", "imp"], ["orc", "ogre", "undead"]][turn], i)
	mission.news.emit(tr(STOLEN[who]))
	if who == "captain":
		mission.scene.emit("dunkel")
		_old_friends()


func _hunters(kinds: Array, i: int) -> void:
	var from: Array = mission.level["paths"][i]
	for n in kinds.size():
		var s: Squad = mission.spawn.call(kinds[n], mission._free_near(from[n % from.size()]), 0.0)
		s.wave = true
		s.set_meta("hunter", true)


## Im schwersten Moment kommt, wer dem Bund vertraut.
func _old_friends() -> void:
	friends_in = true
	var at: Array = mission.level["friends_at"]
	var who := PackedStringArray()
	if Story.choice("pikk") == "verschont":
		for x: float in [-6.0, 6.0]:
			mission._befriend("pikk", mission._free_near(at[0] + Vector2(x, 0)))
		who.append(tr("Pikks Goblins"))
	if Story.choice("ysmeth") == "frei":
		for x: float in [-6.0, 6.0]:
			mission._befriend("archer", mission._free_near(at[1] + Vector2(x, 0)))
		who.append(tr("Ysmeths Schützen"))
	if Story.choice("brumdar") not in ["", "schweigen"]:
		for x: float in [-6.0, 6.0]:
			mission._befriend("dwarf", mission._free_near(at[2] + Vector2(x, 0)))
		who.append(tr("Kettengrunds Zwerge"))
	if Story.choice("urshka") == "heimkehr":
		for x: float in [-6.0, 6.0]:
			_orc(at[3] + Vector2(x, 0))
		who.append(tr("Urshkas Orks"))
	if not who.is_empty():
		Sound.play("horn")
		mission.news.emit(tr("Hörner aus dem Schneetreiben! Alte Freunde kommen euch zu Hilfe: %s. Bringt Tarin zum Torfeuer!") % ", ".join(who))


func _restore(s: Squad, i: int) -> void:
	robbed = ""
	turn += 1
	hunt_t = 13.0
	s.heal(s.cap())
	s.shaken_t = 0.0
	s.skill_wait = 0.0
	Sound.play("belohnung")
	# Ein erneuerter Eid gibt allen neue Kraft
	for a in mission.battle.squads:
		if a.side == Squad.GOOD and not a.dead and not down.has(a.kind):
			a.revive(6)
			a.heal(a.cap() * 0.4)
	if turn <= LORDS.size():
		mission.news.emit(tr("%s hat den Eid erneuert! Vharoth verliert seinen Halt (%d von 4).") % [tr(NAMES[s.kind]), turn])
		return
	for b in fires:
		b.lit = true
		b.look()
	stage = LAST
	boss.truce = Squad.PEACE
	boss.foe = null
	boss.chasing = false
	boss.home = throne()
	boss.go(throne())
	for e in mission.battle.squads:
		if e.has_meta("hunter"):
			e.hurt(e.cap() * 0.3)
	for p: Array in [["undead", Vector2(-9, 13)], ["orc", Vector2(9, 13)]]:
		var g: Squad = mission.spawn.call(p[0], mission._free_near(court() + p[1]), 0.0)
		g.home = g.pos
	mission.scene.emit("vier")
	mission.news.emit(tr("Alle vier Eide brennen wieder! Jetzt kann Tarin zu Vharoth vordringen. Geht zu ihm, ohne Schwert."))


func _release() -> void:
	stage = DONE
	warn_t = 0.0
	blow_t = 0.0
	for s in mission.battle.squads:
		if s.side == Squad.EVIL and s != boss:
			s.dead = true
	var good := trust() >= TRUST
	Story.choose("ende", "wache" if good else "allein")
	_draw()
	mission.battle._bodies.clear() # die letzte Szene soll friedlich sein
	mission.battle._body_mm.visible_instance_count = 0
	mission.scene.emit("abloesung")
	mission._end(true, tr("Sieg! Vharoth ist abgelöst, und die Eidfeuer brennen. Alle Völker teilen sich von heute an die Wache.") if good else tr("Sieg! Vharoth ist abgelöst, und die Eidfeuer brennen. Tarin hält jetzt die Wache im Turm, allein."))


# Anzeige

func _draw() -> void:
	_t = mission.clock
	_gate.scale = Vector3(1.0, lerpf(1.0, 0.35, melt), 1.0)
	_flame.visible = stage != DONE
	_flame.scale = Vector3.ONE * (1.0 - 0.18 * turn)
	var on := warn_t > 0.0 or blow_t > 0.0
	for i in fires.size():
		_rings[i].visible = on and fires[i].lit
		_rings[i].position = _ground(fires[i].at, 0.6)
	var c := mission.battle.chief
	_rings[-1].visible = on and is_instance_valid(c) and not c.dead and c.inside == null
	if _rings[-1].visible:
		_rings[-1].position = _ground(c.pos, 0.6)


## Wer gerade Hilfe braucht: Ort, Name und Restzeit. Leer, wenn alles ruhig ist.
func beacon() -> Dictionary:
	if stage == FIRES and plea >= 0:
		return {"at": fires[plea].at, "name": NAMES[LORDS[plea]], "left": left, "near": near}
	if stage == BOSS and robbed != "":
		var s := lord(robbed)
		if s:
			return {"at": s.pos, "name": NAMES[robbed], "left": -1.0, "near": _own_near(s.pos, HELP)}
	return {}


func status() -> String:
	match stage:
		FIRES:
			return tr("Eidfeuer: %d von 3 · Tor geschmolzen: %d %%") % [burning(), int(melt * 100.0)]
		GATE:
			return tr("Das Tor zur Feste ist offen")
		BOSS:
			return tr("Erneuerte Eide: %d von 4") % turn
	return tr("Alle vier Eide brennen")


func aim() -> String:
	match stage:
		FIRES:
			if plea >= 0:
				return tr("%s kämpft jetzt an eurer Seite. Wehrt die Welle ab!") % tr(NAMES[LORDS[plea]]) if near else tr("%s braucht Hilfe! Schickt Trupps zum Feuer (noch %d s)") % [tr(NAMES[LORDS[plea]]), ceili(left)]
			return tr("Haltet die drei Eidfeuer, bis das Tor geschmolzen ist")
		GATE:
			return tr("Führt Tarin durch das Tor zu Vharoth")
		BOSS:
			if robbed == "captain":
				return tr("Bringt Tarin zum Torfeuer")
			if robbed != "":
				return tr("Bringt %s sicher zum Feuer: %s") % [tr(NAMES[robbed]), tr(fires[LORDS.find(robbed)].title)]
			return tr("Haltet gegen Vharoth stand")
	return tr("Geht mit Tarin zu Vharoth und löst ihn ab")


func restored() -> void:
	for b in fires:
		b.look()
	_bar(stage == FIRES)
	for kind: String in down:
		var s := lord(kind)
		if s:
			s.rotation.x = -1.35
	_draw()

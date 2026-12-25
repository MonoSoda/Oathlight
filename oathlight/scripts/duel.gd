class_name Duel
extends Node3D
## Kapitel 7: Urshka Breitnarbe kaempft ehrlich. Fallen ihre zwei Aussenlager, fordert sie Tarin zum
## Zweikampf. Danach redet sie, und Qarrith faellt mit Vharoths Truppen ueber beide Seiten her.

enum {CAMPS, CALL, FIGHT, TALK, LAST}

const RING := 14.0 # Halbmesser des Kampfkreises
const ARC := 20.0 # dort stehen die Heere
const PAUSE := 70.0 # so lange dauert es nach einer Niederlage bis zum neuen Versuch
const EVERY := 9.0 # Abstand der schweren Hiebe
const WIND_UP := 2.3 # so lange holt sie aus
const SLAM := 5.0 # so weit trifft der Hieb
const BLOW := 78.0
const OPEN := 4.5 # so lange steht sie nach einem Fehlschlag offen
const HONOR := 1.5 # so lange duerfen fremde Trupps im Kreis stehen
const HOLD := 14.0 # so nah braucht Rauna in Wolfsform einen Trupp oder Tarin
const CREW := ["orc", "orc", "orc", "orc"]
const WAVES := 3

var mission: Mission
var boss: Squad
var stage := CAMPS
var met := false # Leiste mit ihrem Leben zeigen
var broken := false # eure Trupps haben sich eingemischt
var tries := 0 # verlorene Zweikaempfe
var wait_t := 0.0
var blow_t := 6.0
var blow_at := Vector2.INF
var blow_left := 0.0
var dodged := 0
var stain := 0.0 # so lange steht schon jemand Fremdes im Kreis
var woken := false # Rauna hat ihre Tierform gezeigt
var fought := 0.0 # so lange hat sie schon gekaempft
var held := true
var sent := 0 # Angriffe Qarriths
var wave_t := 0.0
var leave_t := 0.0
var _told_t := 0.0
var _sign := MeshInstance3D.new()
var _fill := MeshInstance3D.new()


func setup(of: Mission) -> void:
	mission = of
	_build()
	_sign.mesh = Thunder._circle(SLAM, 0.5, Thunder._light(Color(1.0, 0.25, 0.15, 0.95)))
	_fill.mesh = Thunder._circle(SLAM, SLAM, Thunder._light(Color(1.0, 0.3, 0.12, 0.38)))
	for n: MeshInstance3D in [_sign, _fill]:
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.visible = false
		add_child(n)


func ring() -> Vector2:
	return mission.level["ring"]


## Kampfkreis aus Steinen und dahinter das Lager der Orks mit Zelten und einer grossen Trommel.
func _build() -> void:
	var t := mission.terrain
	var k := MeshKit.new()
	var at := ring()
	var stone := Color("8b8390")
	for i in 26:
		var a := i * TAU / 26.0
		var p := at + Vector2.from_angle(a) * (RING + 1.2)
		if t.road_dist(p) < 3.0:
			continue
		var g := Vector3(p.x, t.height(p.x, p.y), p.y)
		k.cone(g + Vector3(0, 0.4, 0), 0.75, 0.5, 1.0 + 0.4 * (i % 3), 6, stone.lightened(0.08 * (i % 2)))
		if i % 2 == 0:
			k.box(g + Vector3(0, 0.95 + 0.2 * (i % 3), 0), Vector3(0.5, 0.18, 0.5), Color("a8322c"))
	for side: float in [-1.0, 1.0]:
		for i in 2:
			var p := at + Vector2(side * (9.0 + i * 9.5), -RING - 7.0 + i * 5.5)
			var g := Vector3(p.x, t.height(p.x, p.y), p.y)
			k.box(g + Vector3(0, 3.2, 0), Vector3(0.3, 6.4, 0.3), Color("4d382c"))
			k.box(g + Vector3(0, 4.9, 0), Vector3(1.9, 2.5, 0.12), Color("9c2a28"))
			k.box(g + Vector3(0, 4.9, 0.1), Vector3(0.4, 1.9, 0.12), Color("f0dcc0")) # die breite Narbe
			k.cone(g + Vector3(0, 6.7, 0), 0.4, 0.0, 0.9, 5, Color("e8dcc8"))
			t.block(p, 0.8)
	var camp: Vector2 = mission.level["camp"]
	for i in 7:
		var a := PI + 0.35 + i * (PI - 0.7) / 6.0
		var p := camp + Vector2(cos(a) * 21.0, sin(a) * 12.0)
		if t.road_dist(p) < 6.0:
			p.x += 7.0
		var g := Vector3(p.x, t.height(p.x, p.y), p.y)
		var hide := [Color("a5784f"), Color("8d5f45"), Color("b58d63")][i % 3] as Color
		k.cone(g + Vector3(0, 2.4, 0), 3.4, 0.35, 5.0, 8, hide)
		k.cone(g + Vector3(0, 0.6, 0), 3.55, 3.3, 0.7, 8, Color("8c2a28"))
		k.box(g + Vector3(0, 1.4, 2.7), Vector3(1.5, 2.6, 0.8), Color("2c2020"))
		for q: float in [-0.35, 0.35]:
			k.box(g + Vector3(q, 5.3, 0), Vector3(0.14, 1.6, 0.14), Color("5b4233"))
		t.block(p, 3.0)
	var d := camp + Vector2(13, 6)
	var h := Vector3(d.x, t.height(d.x, d.y), d.y)
	k.cone(h + Vector3(0, 1.3, 0), 2.1, 2.4, 2.6, 12, Color("7a3a2c"))
	k.cone(h + Vector3(0, 2.7, 0), 2.45, 2.4, 0.25, 12, Color("efdcbc"))
	for i in 6:
		var o := Vector2.from_angle(i * TAU / 6.0) * 2.3
		k.box(h + Vector3(o.x, 1.4, o.y), Vector3(0.22, 2.5, 0.22), Color("d8a544"))
	t.block(d, 2.2)
	var f := camp + Vector2(-9, 5)
	var low := Vector3(f.x, t.height(f.x, f.y), f.y)
	for i in 5:
		k.box(low + Vector3(cos(i * 1.26) * 0.8, 0.3, sin(i * 1.26) * 0.8), Vector3(0.5, 0.6, 0.5), stone.darkened(0.2))
	k.cone(low + Vector3(0, 1.1, 0), 0.7, 0.0, 1.8, 6, Color("ff9a3a"))
	t.block(f, 1.4)
	t._fell(camp, 26.0)
	t._fell(at, 26.0)
	var body := MeshInstance3D.new()
	body.mesh = k.build(MeshKit.paint_material())
	add_child(body)


func start() -> void:
	stage = CAMPS
	met = false
	broken = false
	tries = 0
	wait_t = 0.0
	blow_t = 6.0
	blow_at = Vector2.INF
	blow_left = 0.0
	dodged = 0
	stain = 0.0
	woken = false
	fought = 0.0
	held = true
	sent = 0
	wave_t = 0.0
	leave_t = 0.0
	boss = mission.spawn.call("urshka", ring() + Vector2(0, -5), 0.0)
	boss.home = boss.pos
	boss.truce = Squad.PEACE
	boss.floor_hp = float(boss.stats["hp"]) * 0.5
	for i in CREW.size():
		var s: Squad = mission.spawn.call(CREW[i], _post(i), 0.0)
		s.home = s.pos
		s.truce = Squad.PEACE
		s.set_meta("crew", i)
	var r := rauna()
	if r:
		r.secret = true
	_draw()


func rauna() -> Squad:
	return mission.friend()


## Platz eines Orktrupps am noerdlichen Rand des Kreises.
func _post(i: int) -> Vector2:
	var a := -PI / 2.0 + (i - (CREW.size() - 1) / 2.0) * 0.62
	return ring() + Vector2.from_angle(a) * ARC


func crew() -> Array:
	return mission.battle.squads.filter(func(s: Squad) -> bool: return s.has_meta("crew") and not s.dead)


## Wie viele Aussenlager schon gefallen sind.
func fallen() -> int:
	return mission.villages.filter(func(v: Village) -> bool: return mission.level["places"][v.title]["side"] == Squad.EVIL and (v.side != Squad.EVIL or v.ruined())).size()


func camps() -> int:
	return mission.villages.filter(func(v: Village) -> bool: return mission.level["places"][v.title]["side"] == Squad.EVIL).size()


func step(delta: float) -> void:
	_told_t -= delta
	_watch(delta)
	match stage:
		CAMPS:
			_keep_off()
			if fallen() >= camps():
				_call()
		CALL:
			_keep_off()
			wait_t = maxf(wait_t - delta, 0.0)
			if wait_t > 0.0:
				if wait_t - delta <= 0.0:
					_peace()
					mission.news.emit(tr("Urshka steht wieder im Kreis und wartet. Schickt Tarin zu ihr."))
			elif _here():
				_begin()
		FIGHT:
			_fight(delta)
		LAST:
			_last(delta)
	_draw()


## Solange sie wartet, greift niemand sie an. Das gehoert sich nicht, sagt sie.
func _keep_off() -> void:
	for s in mission.battle.squads:
		if s.side == Squad.GOOD and s.foe and s.foe.truce == Squad.PEACE:
			s.foe = null
			s.path.clear()
			s.forced = false
			if _told_t <= 0.0:
				_told_t = 6.0
				mission.news.emit(tr("Urshka: „Erst meine zwei Außenlager. Danach bekommt ihr mich.“") if stage == CAMPS else tr("Es herrscht Waffenruhe. Urshka wartet im Kreis nur auf Tarin."))


## Alle Orks und ihre Verbuendeten halten still, angefangene Angriffe enden.
func _peace() -> void:
	for s in mission.battle.squads:
		if s.side == Squad.EVIL:
			s.truce = Squad.PEACE
			s.foe = null
			s.chasing = false
			s.fighting = false
			if s.wave:
				s.wave = false
				s.pace = 0.8
				s.go(mission._free_near(mission.level["camp"] + Vector2(0, 12)))
		elif s.foe:
			s.foe = null
	for s: Squad in crew():
		s.go(_post(s.get_meta("crew")))
		s.stand_yaw = 0.0
	boss.hp = boss.cap()
	boss.go(ring() + Vector2(0, -5))
	boss.stand_yaw = 0.0


func _call() -> void:
	stage = CALL
	wait_t = 0.0
	_peace()
	boss.pos = ring() + Vector2(0, -5)
	boss.path.clear()
	Sound.play("horn_horde")
	mission.scene.emit("forderung")
	mission.news.emit(tr("Beide Außenlager sind gefallen. Urshka fordert Tarin zum Zweikampf. Schickt ihn in den Kreis, bis dahin ruhen die Waffen."))


func _here() -> bool:
	var c := mission.captain()
	return c != null and c.inside == null and c.pos.distance_to(ring()) < RING - 4.0


func _begin() -> void:
	stage = FIGHT
	met = true
	broken = false
	stain = 0.0
	blow_t = EVERY * 0.7
	blow_left = 0.0
	var c := mission.captain()
	c.path.clear()
	c.marching = false
	c.home = c.pos
	c.truce = Squad.DUEL
	c.floor_hp = 1.0
	c.foe = boss
	boss.truce = Squad.DUEL
	boss.hp = boss.cap()
	boss.path.clear()
	boss.foe = c
	# Das eigene Heer bildet die suedliche Haelfte des Kreises
	var own := mission.battle.squads.filter(func(s: Squad) -> bool: return s.side == Squad.GOOD and s != c and not s.vigil and not s.dead and s.pos.distance_to(ring()) < 60.0)
	own.sort_custom(func(a: Squad, b: Squad) -> bool: return a.pos.x > b.pos.x)
	for i in own.size():
		var s: Squad = own[i]
		var a := PI / 2.0 + ((i + 0.5) / own.size() - 0.5) * minf(own.size() * 0.5, PI * 0.95)
		var to := ring() + Vector2.from_angle(a) * (ARC + (3.0 if own.size() > 6 and i % 2 else 0.0))
		s.order(to)
		s.stand_yaw = atan2(ring().x - to.x, ring().y - to.y)
	mission.scene.emit("zweikampf")
	mission.news.emit(tr("Zweikampf! Leuchtet der Boden rot, holt Urshka aus: Zieht Tarin schnell weg. Danach steht sie offen. Haltet eure Trupps aus dem Kreis."))


func _fight(delta: float) -> void:
	var c := mission.captain()
	if c == null:
		return
	if boss.hp <= boss.floor_hp:
		_talk()
		return
	if c.hp <= 1.5:
		_spare(c)
		return
	# Keiner von beiden verlaesst den Kreis
	for s: Squad in [c, boss]:
		if s.pos.distance_to(ring()) > RING - 1.0:
			s.pos = ring() + (s.pos - ring()).limit_length(RING - 1.0)
			if not s.path.is_empty() and s.path[-1].distance_to(ring()) > RING:
				s.path.clear()
				s.marching = false
				s.home = s.pos
	if not broken:
		_honor(delta, c)
	if boss.open_t > 0.0:
		boss.path.clear()
		boss.shaken_t = maxf(boss.shaken_t, 0.2)
	if blow_left > 0.0:
		boss.work = "holt aus"
		boss.path.clear()
		boss.shaken_t = maxf(boss.shaken_t, 0.2)
		blow_left -= delta
		if blow_left <= 0.0:
			_land(c)
		return
	blow_t -= delta
	if blow_t <= 0.0 and boss.pos.distance_to(c.pos) < 8.0:
		blow_at = c.pos
		blow_left = WIND_UP
		Sound.play("oger", boss.pos, 0.8)


func _land(c: Squad) -> void:
	blow_t = EVERY
	Sound.play("fels", blow_at, 1.2)
	if c.pos.distance_to(blow_at) < SLAM:
		c.hurt(BLOW * pow(0.85, tries))
		c.shaken_t = 1.0
		mission.news.emit(tr("Der schwere Hieb trifft Tarin! Zieht ihn weg, sobald der Boden rot leuchtet."))
	else:
		dodged += 1
		boss.open_t = OPEN
		c.flee_t = 0.0
		c.path.clear()
		c.marching = false
		c.foe = boss
		mission.news.emit(tr("Daneben! Urshka steht offen, jeder Treffer zählt jetzt mehr als doppelt."))


## Treten fremde Trupps in den Kreis oder greifen sie an, tut es ihr Heer auch.
func _honor(delta: float, c: Squad) -> void:
	var guest: Squad = null
	var strike := false
	for s in mission.battle.squads:
		if s.side != Squad.GOOD or s == c or s.dead:
			continue
		if s.foe and s.foe.truce != Squad.NONE:
			guest = s
			strike = true
		elif s.pos.distance_to(ring()) < RING - 2.0 and s.path.is_empty():
			guest = s
	if guest == null:
		stain = maxf(stain - delta, 0.0)
		return
	if stain == 0.0 and not strike:
		mission.news.emit(tr("%s: raus aus dem Kreis! Sonst greift Urshkas Heer ein.") % tr(guest.stats["name"]))
	stain += delta * (1.0 if strike else 0.4)
	if stain < HONOR:
		return
	broken = true
	for s in mission.battle.squads:
		if s.truce != Squad.NONE:
			s.truce = Squad.NONE
	for s: Squad in crew():
		s.stand_yaw = NAN
	Sound.play("horn_horde")
	mission.news.emit(tr("Urshka: „Kein Zweikampf mehr? Wie du willst!“ Ihr Heer greift ein."))


## Tarin verliert: Sie laesst ihn gehen. Bis zum naechsten Versuch greift ihr Heer an.
func _spare(c: Squad) -> void:
	tries += 1
	stage = CALL
	wait_t = PAUSE
	broken = false
	blow_left = 0.0
	c.truce = Squad.NONE
	c.floor_hp = 0.0
	c.foe = null
	c.combat_t = 0.0
	var home := mission.terrain.start
	for v in mission.villages:
		if v.side == Squad.GOOD and not v.ruined() and v.at.distance_to(ring()) < home.distance_to(ring()):
			home = mission._gate(v)
	c.path.clear()
	c.pos = mission._free_near(home)
	c._men[0] = c.pos
	c.home = c.pos
	c.hp = c.cap() * 0.45
	c.wake()
	_peace()
	for s in mission.battle.squads:
		if s != boss and not s.has_meta("crew"):
			s.truce = Squad.NONE
	mission.scene.emit("verschont")
	mission._storm(["orc", "goblin"] if tries < 2 else ["goblin"], [mission.level["camp"] + Vector2(-34, 0), mission.level["camp"] + Vector2(34, 0)])
	mission.news.emit(tr("Urshka verschont Tarin. In %d Sekunden dürft ihr sie wieder fordern. Bis dahin greift ihr Heer an.") % int(PAUSE))


func _talk() -> void:
	stage = TALK
	blow_left = 0.0
	broken = false
	boss.path.clear()
	boss.open_t = 0.0
	_peace()
	boss.path.clear()
	boss.hp = boss.floor_hp
	var c := mission.captain()
	c.truce = Squad.NONE
	c.floor_hp = 0.0
	c.combat_t = 0.0
	mission.topic = "urshka"
	mission.phase = "parley"
	mission.parley.emit(mission.topic)


## Nach der Entscheidung. Buendnis: Ihre Orks kaempfen mit. Heimkehr: Ihr Volk zieht ab.
func after(answer: String) -> void:
	stage = LAST
	met = false
	sent = 0
	wave_t = 16.0
	for s in mission.battle.squads:
		s.wave = false
		if s.side == Squad.GOOD and not s.dead:
			s.heal(s.cap() * 0.35)
	if answer == "buendnis":
		while crew().size() < 3:
			var n := crew().size()
			var s: Squad = mission.spawn.call("orc", mission._free_near(_post(n)), 0.0)
			s.set_meta("crew", n)
		for s in mission.battle.squads:
			if s.side == Squad.EVIL:
				s.side = Squad.GOOD
				s.ally = true
				s.truce = Squad.NONE
				s.foe = null
				s.home = s.pos
				s.path.clear()
				s.stand_yaw = NAN
				s.heal(s.cap())
		boss.stats = boss.stats.duplicate()
		boss.stats["atk"] = 20.0
		boss.floor_hp = 1.0
	else:
		leave_t = 34.0
		for s in mission.battle.squads:
			if s.side == Squad.EVIL:
				s.truce = Squad.PEACE
				s.set_meta("gone", true)
				s.foe = null
				s.pace = 1.0
				s.go(mission.terrain.outside(Vector2(3, -116) * Levels.GROW + Vector2(randf_range(-8, 8), randf_range(0, 8))))
	mission.thunder.every = 12.0
	mission.scene.emit("verrat")
	mission.news.emit(tr("Vharoths Truppen greifen an! Urshka und ihre Orks kämpfen an eurer Seite.") if answer == "buendnis" else tr("Vharoths Truppen greifen an! Haltet stand, bis Urshkas Volk in Sicherheit ist."))


func _last(delta: float) -> void:
	if leave_t > 0.0:
		leave_t -= delta
		for s in mission.battle.squads:
			if s.has_meta("gone") and (leave_t <= 0.0 or s.pos.y < -106.0 * Levels.GROW):
				s.dead = true # zieht ab, ohne Gefallene
	if is_instance_valid(boss) and boss.side == Squad.GOOD and boss.hp <= 2.0:
		boss.heal(boss.cap() * 0.3) # sie steht immer wieder auf
	wave_t -= delta
	if sent < WAVES and (wave_t <= 0.0 or (sent > 0 and mission._storm_left() == 0)):
		_send()
	elif sent >= WAVES and mission._storm_left() == 0:
		mission.scene.emit("abgang")
		mission._end(true, tr("Sieg! Urshkas Volk steht jetzt beim Bund, und Qarrith muss Vharoth erklären, wie das passieren konnte.") if Story.choice("urshka") == "buendnis" else tr("Sieg! Urshkas Volk ist auf dem Heimweg, und Qarrith muss Vharoth erklären, wie das passieren konnte."))


func _send() -> void:
	sent += 1
	wave_t = 85.0
	var kinds: Array = [["imp", "undead", "darkelf", "imp"], ["undead", "imp", "darkelf", "undead", "imp"], ["undead", "ogre", "imp", "darkelf", "imp", "undead"]][sent - 1]
	if Story.choice("urshka") == "buendnis":
		kinds = kinds + [["imp"], ["imp", "undead"], ["ogre", "undead"]][sent - 1]
	var from: Array = [Vector2(-116, -34), Vector2(116, -34), Vector2(-60, -112), Vector2(60, -112)].map(func(p: Vector2) -> Vector2: return p * Levels.GROW)
	mission._storm(kinds, from.slice(2) if sent == 1 else from)
	if sent > 1:
		mission.news.emit(tr("Der nächste Angriff rollt an, der %d. von %d. Lockt sie unter die Salzsäulen!") % [sent, WAVES])


## Ziel eines Angreifers: das naechste eigene Dorf oder Tarin.
func prey(from: Vector2) -> Vector2:
	var best := Vector2.INF
	for v in mission.villages:
		if v.side == Squad.GOOD and from.distance_to(v.post) < from.distance_to(best):
			best = v.post
	var c := mission.captain()
	if stage == LAST and c and c.inside == null and from.distance_to(c.pos) < from.distance_to(best):
		best = c.pos
	return best


## Rauna: Irgendwann bricht der Wolf hervor. Danach gehoert er zu ihren Faehigkeiten.
func _watch(delta: float) -> void:
	var r := rauna()
	if r == null:
		return
	if not woken:
		if r.combat_t > 2.0 and stage != FIGHT:
			fought += delta
		if fought > 9.0 or (fought > 1.0 and (r.health() < 0.6 or stage == LAST)):
			_wake(r)
		return
	if held and r.raging():
		mission.news.emit(tr("Rauna ist allein und verliert die Kontrolle! Schickt einen Trupp oder Tarin zu ihr."))
	elif not held and r.skill_t > 0.0 and not r.raging():
		mission.news.emit(tr("Rauna spürt euch neben sich. Sie hört wieder auf Befehle."))
	held = not r.raging()


func _wake(r: Squad) -> void:
	woken = true
	r.secret = false
	r.skill_wait = 0.0
	r.heal(r.cap() * 0.5)
	mission.battle.use_skill(r)
	mission.scene.emit("wolf")
	mission.news.emit(tr("Das hat Rauna euch verschwiegen! In Wolfsform ist sie sehr stark. Lasst sie dabei nie allein, sonst verliert sie die Kontrolle."))


func _draw() -> void:
	var on := blow_left > 0.0 and stage == FIGHT
	_sign.visible = on
	_fill.visible = on
	if on:
		var g := Vector3(blow_at.x, mission.terrain.height(blow_at.x, blow_at.y) + 0.35, blow_at.y)
		_sign.position = g
		_fill.position = g
		_fill.scale = Vector3.ONE * clampf(1.0 - blow_left / WIND_UP, 0.05, 1.0)


func status() -> String:
	match stage:
		CAMPS:
			return tr("Außenlager gefallen: %d von %d") % [fallen(), camps()]
		CALL:
			return tr("Neuer Zweikampf in %d s") % ceili(wait_t) if wait_t > 0.0 else tr("Waffenruhe: Urshka wartet im Kreis")
		FIGHT:
			return tr("Ihr Heer hat eingegriffen!") if broken else tr("Zweikampf: Tarin gegen Urshka")
		LAST:
			return tr("Qarriths Angriff %d von %d: noch %d Trupps") % [maxi(sent, 1), WAVES, mission._storm_left()]
	return ""


func aim() -> String:
	match stage:
		CAMPS:
			return tr("Urshkas zwei Außenlager einnehmen oder zerstören (%d von %d)") % [fallen(), camps()]
		CALL:
			return tr("Haltet durch, bis Urshka euch wieder empfängt") if wait_t > 0.0 else tr("Schickt Tarin zu Urshka in den Kampfkreis")
		LAST:
			return tr("Wehrt Qarriths Truppen ab (%d von %d)") % [maxi(sent - int(mission._storm_left() > 0), 0), WAVES]
	return tr("Besiege Urshka Breitnarbe im ehrlichen Zweikampf")


func restored() -> void:
	_draw()

class_name Autoplay
extends RefCounted
## Der Computer spielt selbst: im Automodus der Optionen und als Testspieler im Selbsttest.
## Er darf nur, was ein Mensch auch darf: ausbilden, Befehle geben, Faehigkeiten nutzen, antworten.

const GROW := Levels.GROW
const BEAT := 2.0 # so oft entscheidet er
const SHY := 10.0 # so lange laesst er die Kamera in Ruhe, wenn man sie selbst bewegt
const ANSWERS := ["verschont", "frei", "offen", "buendnis", "weiter"] # was er in Gespraechen waehlt

static var on := false: set = _set_on
static var _off := false # gerade abgeschaltet
static var fast := 1 # Tempo, 1, 2 oder 4. Gilt nur, solange der Computer spielt

var trained := 0
var hunting := false
var heard := -1 # Qarriths letzter Spruch, den der Testspieler schon kennt
var first_t := 0.0 # wann das erste und das zweite Dorf fielen
var second_t := 0.0
var hop := Vector2.INF # naechster Halt der Armee
var hop_t := 0.0
var stem_was := 0 # Stammschleuse in Kapitel 6: wohin sie zuletzt stand und seit wann
var stem_t := 0.0
var storming := false
var _calm_from := -1.0 # Kapitel 1: seit wann er in der eroberten Burg aufruestet
var taken := {} # Doerfer, die er schon einmal hatte
var siege := {} # laufende Belagerung: Lager, Bauplatz, Tor, Platz am Zaun, Beginn
var beat := 0.0
var seen_t := -1.0 # Missionszeit beim letzten Mal
var talk_t := 0.0
var view_t := 0.0


static func _set_on(value: bool) -> void:
	_off = on and not value
	on = value
	if not on:
		fast = 1


## So oft laeuft die Zeit gerade ab
static func pace() -> int:
	return fast if on else 1


static func faster() -> void:
	fast = {1: 2, 2: 4}.get(fast, 1)


func fresh() -> void:
	trained = 0
	hunting = false
	heard = -1
	first_t = 0.0
	second_t = 0.0
	hop = Vector2.INF
	hop_t = 0.0
	beat = 0.0
	stem_was = 0
	stem_t = 0.0
	taken = {}
	storming = false
	siege = {}
	_calm_from = -1.0


## Jedes Bild aus main.gd. running: Die Schlacht laeuft und kein Fenster ist offen.
func tick(m: Node, delta: float, running: bool) -> void:
	var ms: Mission = m.mission
	if _off:
		# Ab jetzt steuert wieder der Mensch, niemand haengt mehr an alten Befehlen
		_off = false
		for lead: Squad in ms.leaders():
			lead.hold = false
	if not on or ms.lesson:
		return
	if ms.clock < seen_t:
		fresh()
	seen_t = ms.clock
	if m.paused or m.hud.title.visible or m.hud.saves.visible:
		return
	if m.hud.story.visible or m.hud.boons.visible:
		_answer(m, delta)
		return
	talk_t = 0.0
	if not running or ms.over:
		return
	beat -= delta
	if beat <= 0.0:
		beat = BEAT
		if ms.level["kind"] == "waves":
			castle(m)
		else:
			command(m, -1, false)
	_film(m, delta)


## Gespraeche und Belohnungen: erst ausreden lassen, dann antworten
func _answer(m: Node, delta: float) -> void:
	talk_t += delta
	if talk_t < 5.0 or Sound.left() > 0.0:
		return
	talk_t = 0.0
	if m.hud.boons.visible:
		if m.hud.boons._stop.visible:
			m.hud.boons._stop.pressed.emit()
		else:
			m.hud.boons.picks[m.mission.offered.find(boon(m.mission))].pressed.emit()
		return
	for b: Plank in m.hud.story.answers:
		if b.get_meta("id") in ANSWERS:
			b.pressed.emit()
			return


## Die nuetzlichste Belohnung zuerst
func boon(ms: Mission) -> String:
	for id: String in ["cohort", "folk", "militia", "watch", "wall", "oil", "gates", "pits", "reach", "fire", "medic", "pitch", "oath", "mason", "bell", "thorns", "plots", "crew"]:
		if id in ms.offered:
			return id
	return ms.offered[0]


## Die Kamera folgt dem Geschehen. Wer selbst schiebt, hat zehn Sekunden Vorrang.
func _film(m: Node, delta: float) -> void:
	view_t = maxf(view_t - delta, 0.0)
	if not m.cam._touch.is_empty():
		view_t = SHY
	if view_t > 0.0:
		return
	var to := focus(m)
	if to == Vector2.INF:
		return
	var at := Vector2(m.cam.target.x, m.cam.target.z)
	at += (to - at).limit_length(60.0) * (1.0 - exp(-0.9 * delta))
	m.cam.target.x = at.x
	m.cam.target.z = at.y


## Wohin man schauen sollte: der groesste Kampf, sonst die Armee, sonst Tarin
func focus(m: Node) -> Vector2:
	var ms: Mission = m.mission
	var c := ms.captain()
	if c and ms.duel and ms.duel.stage == Duel.FIGHT:
		return c.pos
	var mine: Array = m.battle.squads.filter(func(s: Squad) -> bool: return s.side == Squad.GOOD and not s.dead and not s.ally and s.inside == null)
	var busy := mine.filter(func(s: Squad) -> bool: return s.fighting or s.foe != null)
	var list: Array = busy if not busy.is_empty() else army(m.battle)
	if list.is_empty():
		return c.pos if c else Vector2.INF
	var best: Squad = list[0]
	var most := -1.0
	var eye := Vector2(m.cam.target.x, m.cam.target.z)
	for s: Squad in list:
		var n: float = list.filter(func(o: Squad) -> bool: return o.pos.distance_to(s.pos) < 25.0).size()
		# Bei zwei aehnlich grossen Kaempfen bleibt sie, wo sie ist, sonst haengt sie dazwischen
		n += 2.5 * smoothstep(120.0, 10.0, s.pos.distance_to(eye))
		if n > most:
			most = n
			best = s
	var mid := Vector2.ZERO
	var n := 0
	for s: Squad in list:
		if s.pos.distance_to(best.pos) < 25.0:
			mid += s.pos
			n += 1
	return mid / n


## Burg im Wellenmodus: bildet reihum aus und verteilt seine Trupps auf die angegriffenen Tore.
func castle(m: Node) -> void:
	var ms: Mission = m.mission
	var b: Battle = m.battle
	var v := ms.fort()
	var gates: Array = ms.level["gates"]
	_skills(m)
	var hands := b.squads.filter(func(s: Squad) -> bool: return s.kind == "engineer" and not s.dead)
	ms.recruit(v, "engineer" if hands.size() < 2 and ms.squads_of(Squad.GOOD) > 6 and v.queue.is_empty() else ["archer", "guard", "dwarf", "archer", "guard", "rider"][(ms.squads_of(Squad.GOOD) + ms.in_training()) % 6])
	if v.queue.is_empty() and ms.refusal(v, "healer") == "":
		ms.recruit(v, "healer") # zaehlt nicht zur Truppengrenze
	_crews(m, hands)
	if b.squads.filter(func(s: Squad) -> bool: return s.side == Squad.EVIL and s.fighting and m.terrain.castle.near(s.pos).at.distance_to(s.pos) < 20.0).size() > 3:
		ms.shine()
	# Den kuemmerlichen Rest vor dem Tor holt sich die ganze Wache
	if ms.phase == "fight" and ms.squads_of(Squad.EVIL) <= 2 and ms.clock - ms._begun > 60.0:
		var rest := b.squads.filter(func(s: Squad) -> bool: return s.side == Squad.EVIL and not s.dead and s.seen)
		for s: Squad in b.squads:
			if not rest.is_empty() and s.side == Squad.GOOD and s.kind in ["guard", "dwarf", "rider"] and s.foe == null:
				s.attack(rest[0])
	# Zwei schnelle Trupps gegen Belagerungsgeraet und bauende Schanzer
	var prey := b.squads.filter(func(s: Squad) -> bool: return s.side == Squad.EVIL and not s.dead and s.seen and (s.stats.has("machine") or not s.craft.is_empty()))
	if not prey.is_empty():
		var out: Squad = prey[0]
		for s: Squad in b.squads.filter(func(s: Squad) -> bool: return s.kind in ["rider", "guard"] and s.hp > 40.0 and (s.foe == null or not s.foe.stats.has("machine"))).slice(0, 2):
			if b.nearby(out.pos, 14.0, Squad.EVIL) <= 3:
				s.attack(out)
	var i := 0
	for s: Squad in b.squads:
		if s.side == Squad.EVIL:
			continue
		if s.leads() or s.kind in ["engineer", "hare"]:
			continue
		var n := gates.find(ms.gates[i % ms.gates.size()])
		var g: Array = Castle.GATES[n]
		var side: Vector2 = g[1].orthogonal()
		var spot: Vector2 = g[0] - g[1] * (17.0 + 6.0 * (i / 6)) + side * (float(i / 3 % 3) - 1.0) * 8.0
		if s.kind == "archer":
			spot = [Vector2(-25, 53), Vector2(-57.6, 15), Vector2(57.6, -9)][n] + g[1].orthogonal() * (4.0 if i % 2 else -4.0)
		i += 1
		if s.foe == null and s.combat_t <= 0.0 and s.home.distance_to(spot) > 9.0:
			s.order(spot)


## Faehigkeiten mit kurzer Wirkung zuendet er im Kampf, Haltungen nie, sie wuerden den Marsch stoeren.
func _skills(m: Node) -> void:
	for s: Squad in m.battle.squads:
		if s.side != Squad.GOOD or s.dead or s.ally:
			continue
		if s.fighting and s.kind in ["wolf", "captain", "rider", "odrun", "sileth"] or s.kind == "hunter" and s.foe != null:
			m.battle.use_skill(s)
		if s.kind == "reviver" and s.skill_wait <= 0.0:
			var mate: Squad = m.battle._fallen_near(s)
			if mate and mate.men <= mate._full * 0.75:
				m.battle.use_skill(s)


## Was der einfache Spieler als Naechstes ausbildet: reihum aus seiner Auswahl
func _wish(ms: Mission) -> String:
	var list := ["guard", "archer", "dwarf", "archer", "healer", "guard", "wolf"]
	if not ms.picks.is_empty():
		list = ms.picks.filter(func(k: String) -> bool: return k in Roster.LINE)
	return list[(trained + ms.in_training()) % list.size()]


## Pioniere richten die Bruecke auf, sobald ein Dorf steht und am eigenen Ufer niemand lauert.
func _span(m: Node, b: Battle, own: Array) -> void:
	if own.is_empty():
		return
	for br: Bridge in m.terrain.bridges:
		if br.whole():
			continue
		var hands := b.squads.filter(func(s: Squad) -> bool: return s.kind == "engineer" and s.side == Squad.GOOD and not s.dead and s.foe == null and s.combat_t <= 0.0 and s.craft.is_empty() and not s.has_meta("gear"))
		if hands.is_empty():
			return
		hands.sort_custom(func(x: Squad, y: Squad) -> bool: return x.pos.distance_to(br.at) < y.pos.distance_to(br.at))
		var to := br.bench(own[0].at)
		if b.nearby(to, 30.0, Squad.EVIL) == 0:
			hands[0].set_meta("span", true) # die Armee laesst ihn in Ruhe
			if hands[0].home.distance_to(to) > 4.0:
				hands[0].order(m._free_place(to, to, [] as Array[Vector2]))
			return
	for s in b.squads:
		s.remove_meta("span")


## Ein freier Turmplatz neben der Armee: Der naechste Pionier baut dort und zieht so lange nicht mit.
func _raise_flag(m: Node, b: Battle) -> void:
	var ms: Mission = m.mission
	for s in b.squads:
		s.remove_meta("flag")
	for v: Village in ms.villages:
		if v.side != Village.NONE or v.ruined() or (v == ms.fort() and ms.level["kind"] == "parley") or b.nearby(v.post, 22.0, Squad.EVIL) > 0 or b.nearby(v.post, 45.0, Squad.GOOD) == 0:
			continue
		var hands := b.squads.filter(func(s: Squad) -> bool: return s.kind == "engineer" and s.side == Squad.GOOD and not s.dead and not s.ally and s.foe == null and s.combat_t <= 0.0 and s.craft.is_empty() and not s.has_meta("span") and not s.has_meta("flag") and not s.has_meta("gear") and s.pos.distance_to(v.post) < (400.0 if ms.reclaim else 140.0) and m.terrain.linked(s.pos, v.post))
		if hands.is_empty():
			continue
		hands.sort_custom(func(x: Squad, y: Squad) -> bool: return x.pos.distance_to(v.post) < y.pos.distance_to(v.post))
		hands[0].set_meta("flag", true)
		if hands[0].home.distance_to(v.post) > 8.0:
			hands[0].order(v.post + (hands[0].pos - v.post).normalized() * 5.0)


## Mitte des groessten Haufens. Nachzuegler zaehlen nicht mit, sonst liegt sie irgendwo auf freiem Feld.
func _core(list: Array, other: Vector2) -> Vector2:
	var best := other
	var most := 0
	for s: Squad in list:
		var sum := Vector2.ZERO
		var n := 0
		for o: Squad in list:
			if o.pos.distance_to(s.pos) < 35.0:
				sum += o.pos
				n += 1
		if n > most:
			most = n
			best = sum / n
	return best


func army(b: Battle) -> Array:
	return b.squads.filter(func(s: Squad) -> bool: return s.side == Squad.GOOD and not s.dead and not s.ally and not s.leads() and s.kind not in ["wagon", "herald", "hare", "sileth", "odrun", "rauna"] and not s.has_meta("span") and not s.has_meta("flag") and not s.has_meta("gear") and s.kind != "belfry")


## Entscheidet alle zwei Sekunden fuer die Missionen mit Karte und Doerfern.
func command(m: Node, trial: int, never: bool) -> void:
	var ms: Mission = m.mission
	var b: Battle = m.battle
	var kind: String = "capture" if ms.reclaim else ms.level["kind"]
	if siege.is_empty(): # auch nach dem Laden gehoeren die Pioniere wieder zur Armee
		for s in b.squads:
			s.remove_meta("gear")
	if trial < 0:
		_raise_flag(m, b)
	var army := army(b)
	var c := ms.captain()
	var own := ms.villages.filter(func(v: Village) -> bool: return v.side == Squad.GOOD and v.title != "Wachturm")
	if first_t == 0.0 and not own.is_empty():
		first_t = ms.clock
	if second_t == 0.0 and (own.size() >= 2 or ms.phase == "defend"):
		second_t = ms.clock
	# Wer schon frei herumlaeuft, zieht mit der Armee. Die anderen bleiben in ihren Doerfern
	var officer: Squad = null
	for s in ms.leaders():
		if s.kind == "officer":
			if officer == null or officer.inside != null:
				officer = s
	# Ausbilden: zuerst zwei Trupps, dann der Unterhauptmann, dann weiter
	var fresh := ms.villages.any(func(v: Village) -> bool: return v.queue.any(func(q: Dictionary) -> bool: return q["kind"] == "officer"))
	for v: Village in own:
		if v.leader and v.queue.size() < 2 and not never:
			var due := (kind in ["duel", "moor"] or army.size() + ms.in_training() >= 4 and kind == "capture") if trial < 0 else trial > 0 and trained + ms.in_training() >= trial and kind != "parley"
			if officer == null and not fresh and due:
				ms.recruit(v, "officer")
			elif trial < 0 or trained + ms.in_training() < trial or (officer and kind != "capture"):
				var want: String = _wish(ms)
				if not hands_for(b, 11 if ms.reclaim and ms.reclaim.stage == Reclaim.TAKE else 1) and not v.queue.any(func(q: Dictionary) -> bool: return q["kind"] == "engineer"):
					want = "engineer"
				if ms.refusal(v, want) != "" and ms.squads_of(Squad.GOOD) + ms.in_training() < ms.most():
					# Geht das hier nicht, dann eben eine andere Truppe, sonst wartet er ewig
					for other: String in Roster.LINE:
						if ms.refusal(v, other) == "":
							want = other
							break
				if ms.refusal(v, want) == "":
					ms.recruit(v, want)
				elif trial < 0 and ms.refusal(v, "healer") == "":
					ms.recruit(v, "healer") # voll besetzt, Heiler gehen trotzdem
	_skills(m)
	if trial < 0:
		_span(m, b, own)
	if c == null:
		return
	if ms.reclaim and ms.reclaim.stage != Reclaim.TAKE:
		_reclaim_bot(m, army, c)
		return
	if ms.phase == "defend" or (trial < 0 and kind in ["hold", "escort"]):
		_guard(m, c)
		return
	# Naechstes Ziel der Reihe nach, die Hauptburg zuletzt
	var order: Array = ms.villages.filter(func(v: Village) -> bool: return v.side != Squad.GOOD)
	if kind == "capture" and trial < 0:
		# Es zaehlt nur die Hauptburg. Was die Horde sich hinter seinem Ruecken zurueckholt, laeuft er nicht hinterher
		for v: Village in own:
			taken[v.title] = true
		var rest := order.filter(func(v: Village) -> bool: return v.title not in taken)
		if not own.is_empty() and not rest.is_empty():
			order = rest
	if kind == "parley":
		order = order.filter(func(v: Village) -> bool: return v.title != "Zählposten")
	elif trial >= 0 and kind != "capture":
		order = [ms.villages[{"hold": 1, "escort": 0 if own.is_empty() else 2}[kind]]]
	if kind == "hunt":
		if not own.is_empty() or trial >= 0: # ohne eigenes Dorf ist ihm jedes recht
			order = order.filter(func(v: Village) -> bool: return v.known != Squad.EVIL and v.side == Village.NONE)
		if own.size() >= 2 or order.is_empty():
			# Mit genug Trupps zum Versteck, geschwaecht zurueck ins naechste Dorf
			hunting = army.size() >= (4 if hunting else 8)
			var h := ms.hunt
			var to: Vector2 = h.boss.pos if hunting else own[-1].at if not own.is_empty() else m.terrain.start
			if hunting and "--feuer" in OS.get_cmdline_user_args() and not h.bowls[h.den].lit:
				to = h.bowls[h.den].at
			if "--spur" in OS.get_cmdline_user_args() and int(ms.clock) % 20 < 2:
				print("  jagd %d s: Runde %d %s, Leben %d, Armee %d, Feinde %d, Feuer %d, jagt %s" % [ms.clock, h.stage, h.where(), h.boss.hp, army.size(), ms.squads_of(Squad.EVIL), h.burning(), hunting])
			_march(m, army, to)
			var muse := ms.friend()
			if muse and muse.foe == null:
				var mid := Vector2.ZERO
				for s: Squad in army:
					mid += s.pos / army.size()
				var rear: Vector2 = m.terrain.start if army.is_empty() else mid + (m.terrain.start - mid).normalized() * 10.0
				if muse.home.distance_to(rear) > 6.0:
					muse.order(rear)
			if c.inside == null and not own.is_empty() and own[-1].leader == null and c.home.distance_to(own[-1].at) > 1.0:
				c.order(own[-1].at)
			return
	if kind == "relief":
		_relief_bot(m, army, c)
		return
	if kind == "moor":
		order = order.filter(func(v: Village) -> bool: return v.known == Village.NONE)
		if own.size() >= 2 or order.is_empty() or (ms.moor.burning() > 0 and not own.is_empty()) or ms.moor.stage >= Moor.MASKS:
			_moor_bot(m, army, own, c)
			return
	if kind == "duel":
		var friend := ms.friend()
		if friend and friend.foe == null and not army.is_empty() and friend.home.distance_to(army[0].pos) > 8.0:
			friend.order(m.terrain.outside(army[0].pos + Vector2(0, 5)))
		if friend and friend.fighting and army.any(func(s: Squad) -> bool: return s.pos.distance_to(friend.pos) < 10.0):
			b.use_skill(friend)
		if ms.duel.stage != Duel.CAMPS:
			_duel_bot(m, army, own, c)
			return
		# Zwei Trupps bleiben bei Tarin, sobald er in einem Dorf sitzt
		if army.size() >= 7 and c and c.inside:
			army.sort_custom(func(x: Squad, y: Squad) -> bool: return x.pos.distance_to(c.pos) < y.pos.distance_to(c.pos))
			for i in 2:
				var place: Vector2 = m.terrain.outside(c.inside.post + Vector2.from_angle(i * PI) * 7.0)
				if army[i].foe == null and army[i].combat_t <= 0.0 and army[i].home.distance_to(place) > 9.0:
					army[i].order(place)
			army = army.slice(2)
	if kind == "forge":
		order = order.filter(func(v: Village) -> bool: return v.title == "Kettengrund" or (v.title == "Ambossheim" and ms.tally.freed))
		# Zwei Trupps bewachen Kettengrund
		if army.size() >= 7 and ms.villages[0] in own:
			for i in 2:
				var s: Squad = army[i]
				var place: Vector2 = m.terrain.outside(ms.villages[0].post + Vector2.from_angle(i * PI) * 7.0)
				if s.foe == null and s.combat_t <= 0.0 and s.crank < 0 and s.home.distance_to(place) > 9.0 and m.terrain.linked(s.pos, place):
					s.order(place)
			army = army.slice(2)
		var away: bool = not order.is_empty() and not army.is_empty() and not m.terrain.linked(army[0].pos, order[0].post)
		if away or own.size() >= 2 or order.is_empty() or (own.size() == 1 and not ms.tally.freed):
			_forge_bot(m, army, own, c, away and order[0] == ms.villages[0])
			return
	if order.is_empty():
		return
	if own.is_empty() and army.size() < 3 and trial < 0:
		# Alles verloren: Dann nehmen die Anfuehrer das naechste Dorf, das niemand bewacht
		order.sort_custom(func(x: Village, y: Village) -> bool: return x.at.distance_to(c.pos) + 500.0 * b.nearby(x.at, 26.0, Squad.EVIL) < y.at.distance_to(c.pos) + 500.0 * b.nearby(y.at, 26.0, Squad.EVIL))
	var next: Village = order[0]
	var needs := [0, 5, 5, 5] if kind in ["duel", "moor"] else [0, 6, 7, 9] if kind == "capture" else [0, 7, 9, 9]
	var home: Array = []
	if kind == "capture" and trial < 0 and not own.is_empty() and army.size() >= 6:
		# Zwei Trupps bewachen das Dorf, in dem Tarin sitzt und ausbildet
		var ward: Village = c.inside if c.inside else own[-1]
		army.sort_custom(func(x: Squad, y: Squad) -> bool: return x.pos.distance_to(ward.post) > y.pos.distance_to(ward.post))
		home = army.slice(-2)
		army = army.slice(0, -2)
		for s: Squad in home.duplicate():
			if s.kind == "engineer":
				home.erase(s)
				army.append(s)
		for s: Squad in home:
			if s.foe == null and s.combat_t <= 0.0 and s.home.distance_to(ward.post) > 14.0:
				s.order(m.terrain.outside(ward.post + Vector2.from_angle(home.find(s) * PI) * 7.0))
	# Bei der Probe zaehlt, wie viele fertig ausgebildet wurden, nicht wer noch lebt
	var ready: bool = own.is_empty() or (army.size() >= needs[ms.villages.find(next)] - home.size() if trial < 0 else trained >= trial and (officer != null or trial == 0 or kind == "parley"))
	# Wacht und Wagen behalten ihre Startbesetzung, nur die neuen Trupps ziehen los
	if kind == "capture" and trial < 0 and next.main and hop != Vector2.INF:
		ready = army.size() >= (4 if storming else 7 - home.size())
		if ms.reclaim:
			# Gegen den Zaun braucht es mehr. Wer abgeschlagen wurde, sammelt sich erst wieder
			ready = army.size() >= (6 if storming else 12 - home.size()) or not storming and army.size() >= 7 and ms.in_training() == 0
		storming = ready
	if trial > 0 and kind in ["hold", "escort"] and not own.is_empty():
		home = army.slice(0, 3 if kind == "hold" else 4)
		army = army.slice(home.size())
		_guard(m, c, home)
	var talk: bool = next == ms.fort() and kind == "parley"
	var goal := next.at if talk else next.post
	if not ready:
		goal = own[-1].at
	var mid := _core(army, c.pos)
	for v: Village in own:
		if b.nearby(v.at, 26.0 if kind in ["duel", "moor"] else 40.0, Squad.EVIL) > 0 and home.is_empty() and mid.distance_to(next.post) > 45.0 and mid.distance_to(v.at) < mid.distance_to(next.post) and trial != 0 and (kind != "capture" or trial >= 0 or v.leader == c or own.size() < 2):
			goal = v.post
	if "--spur" in OS.get_cmdline_user_args() and int(ms.clock) % 20 < 2:
		print("  spur %d s: Ziel %s (%s), Mitte %s, Halt %s, bereit %s, Armee %s" % [ms.clock, goal, next.title, mid, hop, ready, army.map(func(s: Squad) -> String: return "%s%d %s %s" % [s.kind, s.men, Vector2i(s.pos), "K" if s.combat_t > 0.0 else ("F" if s.foe else str(s.path.size()))])])
	if "--spur" in OS.get_cmdline_user_args() and not siege.is_empty() and int(ms.clock) % 10 < 2:
		print("  lager %d s: %s, Geraet %s, Tore %s, Bruecken %d" % [ms.clock, siege, b.squads.filter(func(q: Squad) -> bool: return q.side == Squad.GOOD and q.kind in ["belfry", "ram", "engineer"]).map(func(q: Squad) -> String: return "%s%d %s->%s %s" % [q.kind, q.men, Vector2i(q.pos), Vector2i(q.home), q.craft.get("what", "")]), m.terrain.rampart.gates.map(func(g: Gate) -> int: return int(g.hp)), m.terrain.rampart.docks.size()])
	if "--spur" in OS.get_cmdline_user_args() and int(ms.clock) % 60 < 2:
		print("  feinde: ", b.squads.filter(func(q: Squad) -> bool: return q.side == Squad.EVIL and not q.dead).map(func(q: Squad) -> String: return "%s%d %s->%s%s %s" % [q.kind, q.men, Vector2i(q.pos), Vector2i(q.home), "W" if q.wave else "", q.truce]), " bereit ", ready, " ziel ", Vector2i(goal))
		print("  fuehrer: ", ms.leaders().map(func(l: Squad) -> String: return "%s %s nach %s in %s" % [l.kind, Vector2i(l.pos), Vector2i(l.home), l.inside.title if l.inside else "-"]), " nah ", b.nearby(next.at, 26.0, Squad.EVIL), " Doerfer ", own.map(func(v: Village) -> String: return "%s %d %d" % [v.title, v.folk, v.queue.size()]), army.map(func(q: Squad) -> String: return "%s %s" % [q.kind, Vector2i(q.pos)]))
	var aim := goal
	if ready and goal == next.post and mid.distance_to(goal) < 40.0:
		# Wer sich im Dorf noch versteckt haelt, wird aufgesucht. Sonst traut sich niemand hinein
		var last := b.squads.filter(func(q: Squad) -> bool: return q.side == Squad.EVIL and not q.dead and minf(q.pos.distance_to(next.at), q.pos.distance_to(next.post)) < (50.0 if q.stats.has("machine") and ms.reclaim else 27.0) and m.terrain.linked(mid, q.pos))
		last.sort_custom(func(x: Squad, y: Squad) -> bool: return x.pos.distance_to(mid) - 60.0 * int(x.stats.has("machine")) < y.pos.distance_to(mid) - 60.0 * int(y.stats.has("machine"))) # das Katapult zuerst
		if not last.is_empty() and not army.any(func(s: Squad) -> bool: return s.fighting):
			aim = last[0].pos
	if not _assault(m, army, next, ready):
		_march(m, army, aim)
	# Wer nimmt das Dorf ein? Im ersten und fuer das Gespraech der Hauptmann, sonst der Unterhauptmann
	var taker := officer
	if own.is_empty() or trial == 0 or (next == ms.fort() and kind == "parley") or (trial < 0 and officer == null and not fresh and ms.squads_of(Squad.GOOD) >= ms.most()):
		taker = c # auch wenn kein Platz fuer einen neuen Unterhauptmann ist
	for lead: Squad in ms.leaders():
		var go := Vector2.INF
		if lead == taker and ready and goal == (next.at if talk else next.post):
			go = next.at if b.nearby(next.at, 26.0, Squad.EVIL) == 0 and (army.is_empty() or mid.distance_to(next.at) < 40.0 or (kind in ["duel", "moor"] and b.nearby(next.at, 40.0, Squad.GOOD) >= 3)) else mid + (mid - next.at).normalized() * 13.0
			if go != next.at and not m.terrain.walkable(go):
				go = mid
		elif lead.inside == null:
			var free := own.filter(func(v: Village) -> bool: return v.leader == null and not ms.leaders().any(func(o: Squad) -> bool: return o != lead and o.inside == null and o.home.distance_to(v.at) < 2.0))
			go = mid if free.is_empty() else free[0].at
			for v: Village in free:
				if v.at.distance_to(lead.pos) < go.distance_to(lead.pos):
					go = v.at
			# Niemand schickt seinen Hauptmann allein dem Feind entgegen
			if go != mid and (b.nearby(go, 55.0, Squad.EVIL) > 0 or lead.fighting or (lead == c and not army.is_empty() and go.distance_to(lead.pos) > 50.0 and mid.distance_to(lead.pos) < go.distance_to(lead.pos))):
				go = mid
		if go == Vector2.INF:
			continue
		if lead.inside:
			ms.leave(lead.inside)
		lead.hold = true
		if lead.home.distance_to(go) > (1.0 if go == next.at else 8.0):
			lead.order(go)


## Kapitel 9: In der Mitte warten, Hilferufen folgen, dann mit Tarin in den Hof. Mit --faul hilft er nie.
func _relief_bot(m: Node, army: Array, c: Squad) -> void:
	var ms: Mission = m.mission
	var q := ms.relief
	if "--spur" in OS.get_cmdline_user_args() and int(ms.clock) % 20 < 2:
		print("  feste %d s: Stufe %d, Feuer %d, Tor %d, Not %d (%d s, nah %s), geholfen %d, zu spaet %d, Eide %d, ohne %s, Tarin %d, Armee %d, Feinde %d, am Boden %s, Helden %s, Trupps %s" % [ms.clock, q.stage, q.burning(), q.melt * 100, q.plea, q.left, q.near, q.saved, q.failed, q.turn, q.robbed, c.hp, army.size(), ms.squads_of(Squad.EVIL), q.down.keys(), Relief.LORDS.map(func(k: String) -> int: return int(q.lord(k).hp)), [0, 1, 2].map(func(i: int) -> int: return q.crew(i).size())])
	var goal: Vector2 = Vector2(0, 14) * GROW
	var lead := false
	match q.stage:
		Relief.FIRES:
			if q.plea >= 0 and "--faul" not in OS.get_cmdline_user_args():
				goal = q.fires[q.plea].beside(m.terrain, goal)
			elif q.blowing() or q.warn_t > 0.0:
				goal = m.terrain.outside(ms.fort().at + Vector2(0, -20))
		Relief.GATE:
			goal = q.court() + Vector2(0, 17)
			lead = true
		Relief.BOSS:
			lead = true
			if q.robbed == "captain":
				goal = q.fires[1].beside(m.terrain, c.pos)
			elif q.robbed != "":
				goal = q.lord(q.robbed).pos
			else:
				goal = q.court() + Vector2(0, 30)
		Relief.LAST:
			lead = true
			goal = q.boss.pos + Vector2(0, 5)
	_march(m, army, goal)
	if lead:
		if c.inside:
			ms.leave(c.inside)
		var to := goal if q.stage == Relief.LAST or q.robbed == "captain" else goal + Vector2(0, 7)
		if c.home.distance_to(to) > 5.0 and (c.foe == null or q.stage == Relief.LAST):
			c.order(to if m.terrain.walkable(to) else goal)
		if c.fighting:
			m.battle.use_skill(c)


## Kapitel 8: Laterne fuer Laterne, dann zuhoeren. Mit --taub raet er nur.
func _moor_bot(m: Node, army: Array, own: Array, c: Squad) -> void:
	var ms: Mission = m.mission
	var q := ms.moor
	if "--spur" in OS.get_cmdline_user_args() and int(ms.clock) % 20 < 2:
		print("  moor %d s: Stufe %d, Laternen %d, Runde %d, Qarrith %d, Tarin %d, Armee %d, Feinde %d, richtig %d, falsch %d" % [ms.clock, q.stage, q.burning(), q.turn, q.boss.hp if is_instance_valid(q.boss) else 0.0, c.hp, army.size(), ms.squads_of(Squad.EVIL), q.right, q.wrong], " Begleitung %d" % (ms.friend().hp if ms.friend() else 0.0))
	# Zwei Trupps bleiben bei Tarin, solange er in einem Dorf sitzt
	if army.size() >= 7 and c.inside:
		army.sort_custom(func(x: Squad, y: Squad) -> bool: return x.pos.distance_to(c.pos) < y.pos.distance_to(c.pos))
		for i in 2:
			var by: Vector2 = m.terrain.outside(c.inside.post + Vector2.from_angle(i * PI) * 7.0)
			if army[i].foe == null and army[i].combat_t <= 0.0 and army[i].home.distance_to(by) > 9.0:
				army[i].order(by)
		army = army.slice(2)
	if army.is_empty():
		return
	var mid := Vector2.ZERO
	for s: Squad in army:
		mid += s.pos / army.size()
	if "--spur" in OS.get_cmdline_user_args() and int(ms.clock) % 20 < 2:
		print("     Mitte %s, Halt %s, %s" % [Vector2i(mid / GROW), Vector2i(hop / GROW) if hop != Vector2.INF else Vector2i.ZERO, army.map(func(s: Squad) -> String: return "%s %s %s" % [s.kind, Vector2i(s.pos / GROW), "K" if s.combat_t > 0.0 else ("F" if s.foe else str(s.path.size()))])])
	var pal := ms.friend()
	for s: Squad in [pal, c]:
		if s and s.foe == null and s.inside == null and s.home.distance_to(mid) > 12.0 and (s == c or s.health() > 0.9 or s.home.distance_to(mid) < 45.0) and (s == pal or q.stage != Moor.LAMPS):
			var rear: Vector2 = mid + (m.terrain.start - mid).limit_length(13.0 if s == pal else 8.0)
			s.order(rear if m.terrain.walkable(rear) else army[0].pos)
	if pal and pal.fighting:
		m.battle.use_skill(pal)
	if pal and pal.health() < 0.6:
		if pal.home.distance_to(mid) < 22.0 or pal.foe:
			pal.order(m.terrain.outside(mid + (m.terrain.start - mid).limit_length(32.0)))
		pal = null
	hunting = army.size() >= (4 if hunting else 7)
	match q.stage:
		Moor.LAMPS, Moor.ROAD:
			var goal: Vector2 = own[-1].post if not own.is_empty() else m.terrain.start
			if q.stage == Moor.ROAD and hunting:
				goal = q.tower() + Vector2(0, 38)
				if c.inside:
					ms.leave(c.inside)
			elif hunting:
				var row := q.lamps.duplicate()
				row.sort_custom(func(x: Brazier, y: Brazier) -> bool: return x.at.distance_to(mid) < y.at.distance_to(mid))
				for l: Brazier in row:
					if not l.lit:
						goal = l.beside(m.terrain, mid)
						for s: Squad in army:
							if s.pos.distance_to(l.at) < 25.0 and m.battle.nearby(l.at, Brazier.FREE, Squad.EVIL) == 0 and s.foe == null and s.combat_t <= 0.0 and s.kind != "healer":
								if s.home.distance_to(goal) > 2.0:
									s.order(goal)
								return
						break
			_march(m, army, goal)
			if q.stage == Moor.ROAD and mid.distance_to(goal) < 16.0:
				c.order(q.tower() + Vector2(0, 36))
		Moor.MASKS, Moor.OPEN:
			var who := q.boss
			if q.stage == Moor.MASKS:
				if q.hint == heard and q.misses == 0:
					return # wartet auf den ersten Spruch
				if ("--taub" in OS.get_cmdline_user_args() or q.wrong + q.right == 1) and q.figures().size() > 1:
					who = q.figures()[1]
			else:
				heard = q.hint
			for s: Squad in army + [c, pal]:
				if s == null:
					continue
				if q.veil_left > 0.0 and s.pos.distance_to(q.place(q.veil_i)) < Moor.VEIL + 1.0:
					if (int(ms.clock) / 25) % 3 != 2:
						s.order(q.place(q.veil_i) + (s.pos - q.place(q.veil_i) + Vector2(0, 0.5)).normalized() * (Moor.VEIL + 5.0))
				elif (s.foe == null or s.foe.truce == Squad.PEACE) and s.kind not in ["healer", "reviver", "engineer"]:
					s.attack(who)


## Kapitel 7: Tarin in den Kreis, ausweichen, danach die Angriffe abwehren.
func _duel_bot(m: Node, army: Array, own: Array, c: Squad) -> void:
	var ms: Mission = m.mission
	var d := ms.duel
	if "--spur" in OS.get_cmdline_user_args() and int(ms.clock) % 20 < 2:
		print("  duell %d s: Stufe %d, Urshka %d, Tarin %d, Versuche %d, ausgewichen %d, Armee %d, Angriff %d mit %d" % [ms.clock, d.stage, d.boss.hp if is_instance_valid(d.boss) else 0.0, c.hp, d.tries, d.dodged, army.size(), d.sent, ms._storm_left()])
	if d.stage == Duel.FIGHT:
		# Weicht meistens aus, aber nicht immer, wie ein Mensch
		if d.blow_left > 0.0 and c.pos.distance_to(d.blow_at) < 6.0 and (d.dodged + d.tries) % 4 != 3:
			var away := d.ring() - d.blow_at
			c.order(d.blow_at + (away.normalized() if away.length() > 1.0 else Vector2.DOWN) * 8.0)
		elif d.blow_left <= 0.0:
			c.foe = d.boss
		return
	if d.stage == Duel.CALL and d.wait_t <= 0.0 and c.health() > 0.9:
		if c.inside:
			ms.leave(c.inside)
		if c.home.distance_to(d.ring()) > 3.0 or c.path.is_empty():
			c.order(d.ring() + Vector2(0, 5))
		return
	var goal: Vector2 = own[-1].post if not own.is_empty() else m.terrain.start
	var best := INF
	for s: Squad in m.battle.squads:
		if s.wave and not s.dead and not army.is_empty() and s.pos.distance_to(army[0].pos) < best:
			best = s.pos.distance_to(army[0].pos)
			goal = s.pos
	_march(m, army, goal)
	if c.inside == null and not army.is_empty() and c.home.distance_to(army[-1].pos) > 9.0:
		c.order(army[-1].pos)


## Kapitel 6: Schleuse, Kerker, zweite Schleuse, General. Geschwaecht geht es zurueck ins Dorf.
func _forge_bot(m: Node, army: Array, own: Array, c: Squad, back := false) -> void:
	var ms: Mission = m.mission
	var y := ms.tally
	var t: Terrain = m.terrain
	var stem := t.lava.sluices[0]
	var gate := t.lava.sluices[1]
	# Lava kann die Armee teilen. Dann zaehlt nur der groesste Teil, sonst legt er die Schleuse ewig hin und her
	var main: Array = []
	for s: Squad in army:
		var part := army.filter(func(o: Squad) -> bool: return t.linked(o.pos, s.pos))
		if part.size() > main.size():
			main = part
	if main.size() >= 5:
		army = main
	hunting = back or army.size() >= (3 if hunting else 7 if y.freed else 5)
	var goal := y.boss.pos
	var turn: Sluice = null
	if not y.freed:
		goal = y.cage.at + Vector2(0, 7)
		turn = stem if stem.hot == 0 else null
	elif not army.is_empty() and not t.linked(army[0].pos, y.boss.pos):
		if stem.hot == 1:
			# Erst alle nach Sueden bringen, dann umlegen
			var late := army.any(func(s: Squad) -> bool: return s.pos.y < stem.at.y + 6.0 and s.pos.distance_to(stem.at) > Sluice.NEAR)
			turn = null if late else stem
			goal = stem.at + Vector2(4, 34)
		elif gate.hot == 0:
			turn = gate if gate.bench(army[0].pos) != Vector2.INF else stem
	if back:
		turn = stem
	if stem.hot != stem_was:
		stem_was = stem.hot
		stem_t = ms.clock
	if turn == stem and ms.clock - stem_t < 60.0 and stem_t > 0.0:
		turn = null # die Lava braucht Zeit zum Erkalten, solange sammeln sich alle vor der Schleuse
		goal = stem.at + Vector2(4, 34)
	if turn:
		goal = turn.at
	if not hunting:
		goal = own[-1].at if not own.is_empty() else t.start
	if "--spur" in OS.get_cmdline_user_args() and int(ms.clock) % 20 < 2:
		print("  esse %d s: frei %s, Schleusen %d %d, Leben %d, Buch %d (%d), Armee %d, Feinde %d, zieht %s nach %s" % [ms.clock, y.freed, stem.hot, gate.hot, y.boss.hp, y.debt(), y.raised, army.size(), ms.squads_of(Squad.EVIL), hunting, goal])
	var mid := Vector2.ZERO
	for s: Squad in army:
		mid += s.pos / army.size()
	if "--spur" in OS.get_cmdline_user_args() and int(ms.clock) % 60 < 2:
		print("    Trupps: ", army.map(func(s: Squad) -> String: return "%s %s c%d w%d %s" % [s.kind, Vector2i(s.pos), s.crank, s.path.size(), "K" if s.combat_t > 0.0 else s.foe.kind if s.foe else ""]))
		if turn:
			print("    Feinde an der Schleuse: ", m.battle.squads.filter(func(s: Squad) -> bool: return s.side == Squad.EVIL and not s.dead and s.pos.distance_to(turn.at) < 24.0).map(func(s: Squad) -> String: return "%s %s sichtbar %s verbunden %s Weg %d" % [s.kind, Vector2i(s.pos), s.seen, t.linked(s.pos, army[0].pos) if not army.is_empty() else false, s.path.size()]), " Arbeit %.2f" % turn.work)
	if turn and hunting:
		var near: Squad = army[0]
		for s: Squad in army:
			if s.pos.distance_to(turn.at) + (0.0 if turn.bench(s.pos) != Vector2.INF else 500.0) < near.pos.distance_to(turn.at) + (0.0 if turn.bench(near.pos) != Vector2.INF else 500.0):
				near = s
		if "--spur" in OS.get_cmdline_user_args() and int(ms.clock) % 60 < 2:
			print("    Rad: %s %s c%d Feind %s Kampf %.1f Platz %s Weg %d" % [near.kind, near.pos, near.crank, near.foe, near.combat_t, turn.bench(near.pos), near.path.size()])
		if near.pos.distance_to(turn.at) < 30.0 and near.crank < 0 and near.foe == null and near.combat_t <= 0.0:
			var spot := turn.bench(near.pos)
			if spot != Vector2.INF:
				near.order(spot)
				near.crank = t.lava.sluices.find(turn)
		if near.crank < 0:
			_march(m, army, goal)
	else:
		_march(m, army, goal)
	var pal := ms.friend()
	if pal and not army.is_empty():
		var rear := mid + (t.start - mid).normalized() * (6.0 if pal.health() > 0.6 else 26.0)
		if pal.health() < 0.35 and not own.is_empty() and t.linked(pal.pos, own[0].post):
			rear = t.outside(own[0].post) # verwundet zurueck ins Dorf, faellt Odrun, ist alles verloren
		if pal.home.distance_to(rear) > 6.0:
			pal.order(rear)
		if army.any(func(s: Squad) -> bool: return s.fighting):
			m.battle.use_skill(pal)
	if c.inside == null and not own.is_empty() and own[0].leader == null and c.home.distance_to(own[0].at) > 1.0:
		c.order(own[0].at)


## Die Armee rueckt geschlossen in Etappen vor und kaempft unterwegs alles nieder.
func _march(m: Node, army: Array, goal: Vector2) -> void:
	if army.is_empty():
		return
	var b: Battle = m.battle
	hop_t -= 2.0
	if army.any(func(s: Squad) -> bool: return s.foe != null or s.combat_t > 0.0):
		if m.mission.reclaim:
			_hush(b, army)
		for s: Squad in army:
			if s.foe == null and s.combat_t <= 0.0 and not s.stats.has("shy"):
				var best: Squad = null
				for e in b.squads:
					if e.side == Squad.EVIL and e.seen and not e.dead and e.pos.distance_to(s.pos) < (45.0 if best == null else best.pos.distance_to(s.pos)):
						best = e
				if best:
					s.attack(best)
		hop = Vector2.INF
		return
	var late := army.any(func(s: Squad) -> bool: return not s.path.is_empty())
	if hop != Vector2.INF and late and hop_t > 0.0:
		return
	var mid := Vector2.ZERO
	for s: Squad in army:
		mid += s.pos / army.size()
	var lead: Squad = army[0]
	for s: Squad in army:
		if s.pos.distance_to(mid) < lead.pos.distance_to(mid):
			lead = s
	if hop == goal and lead.pos.distance_to(goal) < 14.0:
		return
	# Ein Stueck weiter auf dem Weg
	var left := randf_range(17.0, 28.0) # nicht jeder Lauf gleich
	var at := lead.pos
	for p in m.terrain.find_path(lead.pos, goal, false):
		var d := at.distance_to(p)
		at = at.move_toward(p, left)
		left -= d
		if left <= 0.0:
			break
	hop = goal if left > 0.0 else at
	hop_t = 20.0
	# Die Auswahl des Spielers bleibt, wie sie ist
	var mine: Array = m.chosen.duplicate()
	m.chosen.assign(army.filter(func(s: Squad) -> bool: return s.inside == null))
	m._send(hop)
	m.chosen.assign(mine)


## Drei Trupps mit Schwert und Speer holen sich das Katapult im Hof, sonst trifft es den ganzen Haufen im Tor.
func _hush(b: Battle, army: Array) -> void:
	for e in b.squads:
		if e.kind != "hurler" or e.dead or not e.seen:
			continue
		var near := army.filter(func(s: Squad) -> bool: return float(s.stats["range"]) <= 0.0 and not s.stats.has("shy") and not s.stats.has("machine") and s.pos.distance_to(e.pos) < 60.0 and not b._walled(s, e))
		near.sort_custom(func(x: Squad, y: Squad) -> bool: return x.pos.distance_to(e.pos) < y.pos.distance_to(e.pos))
		for s: Squad in near.slice(0, 3):
			if s.foe != e:
				s.attack(e)
		return


## Gibt es noch Pioniere mit so vielen Leuten?
func hands_for(b: Battle, men: int) -> bool:
	return b.squads.any(func(s: Squad) -> bool: return s.kind == "engineer" and s.side == Squad.GOOD and not s.dead and s.men >= men)


const CAMP := 50.0 # so weit vor dem Zaun baut er, ausser Reichweite des Katapults
const PATIENCE := 300.0 # danach stuermt er ohne Geraet


## Steht die Armee vor dem Zaun der Horde, rennt sie nicht mit Schwertern gegen das Tor: Die Pioniere bauen
## Belagerungsturm und Rammbock, die Schuetzen geben Deckung. Liefert true, solange hier alles geregelt ist.
func _assault(m: Node, army: Array, next: Village, ready: bool) -> bool:
	var ms: Mission = m.mission
	var b: Battle = m.battle
	var r: Rampart = m.terrain.rampart
	# Die Bruecke allein reicht nicht, dort kaeme einer nach dem anderen an. Erst wenn der Rammbock durch ist, stuermen alle zugleich
	var open := r != null and (r.breached() or not r.docks.is_empty() and not b.squads.any(func(s: Squad) -> bool: return s.kind == "ram" and s.side == Squad.GOOD and not s.dead))
	if r == null or r.side != Squad.EVIL or not next.main or not ready or army.is_empty() or open:
		if not siege.is_empty() and (not ready or r == null or r.side != Squad.EVIL or open):
			_lift_siege(b)
		return false
	var mid := _core(army, army[0].pos)
	if siege.is_empty():
		var g := r.near(mid)
		if mid.distance_to(g.at) > CAMP + 24.0:
			return false
		siege = _plan_siege(m, mid, g)
		siege["since"] = ms.clock
	if ms.clock - float(siege["since"]) > PATIENCE:
		return false
	var gate: Gate = r.gates[siege["gate"]]
	var mine := b.squads.filter(func(s: Squad) -> bool: return s.side == Squad.GOOD and not s.dead and not s.ally)
	var towers := mine.filter(func(s: Squad) -> bool: return s.kind == "belfry")
	var rams := mine.filter(func(s: Squad) -> bool: return s.kind == "ram")
	var want := ""
	if towers.is_empty() and siege["berth"] != Vector2.INF:
		want = "belfry"
	elif rams.is_empty():
		want = "ram"
	if want == "belfry" and not hands_for(b, 6):
		want = "ram" # fuer den Turm sind es zu wenige
	# Pioniere: einer baut, erst den Turm, dann den Rammbock
	var hands := mine.filter(func(s: Squad) -> bool: return s.kind == "engineer" and not s.has_meta("span") and not s.has_meta("flag"))
	hands.sort_custom(func(x: Squad, y: Squad) -> bool: return x.pos.distance_to(siege["yard"]) < y.pos.distance_to(siege["yard"]))
	var busy := hands.any(func(s: Squad) -> bool: return not s.craft.is_empty())
	for s: Squad in hands:
		s.set_meta("gear", true)
	if want != "" and not busy and not siege.get("off", false):
		for s: Squad in hands:
			if s.men >= int(Crafts.LIST[want]["crew"]) and s.combat_t <= 0.0:
				var spot := _yard(b, siege["yard"])
				if spot != Vector2.INF and b.crafts.start(s, want, spot):
					busy = true
				break
	for s: Squad in rams:
		s.set_meta("gear", true)
	# Los geht es, wenn beides fertig ist oder niemand mehr bauen kann
	if not siege.get("off", false) and not (towers + rams).is_empty() and not busy and (want == "" or not hands.any(func(s: Squad) -> bool: return s.men >= 5)):
		siege["off"] = true
	if siege.get("off", false):
		if (towers + rams).is_empty():
			siege["off"] = false # alles verloren, noch einmal bauen
		for s: Squad in towers:
			if siege["berth"] != Vector2.INF and s.berth == Vector2.INF:
				var at := r.berth(siege["berth"])
				if not at.is_empty():
					s.moor(at[0], at[1])
		for s: Squad in rams:
			if s.breach == null and s.path.is_empty() and s.foe == null:
				r.aimed = gate
				s.order(gate.at - gate.out * 14.0)
				r.aimed = null
	for s: Squad in army:
		if s.breach != null:
			s.order(siege["camp"]) # einem Goblin bis ans Tor nachgelaufen
	_cover(m, army, gate, towers)
	return true


## Lager, Bauplatz und die beste Stelle am Zaun neben diesem Tor
func _plan_siege(m: Node, mid: Vector2, g: Gate) -> Dictionary:
	var t: Terrain = m.terrain
	var r := t.rampart
	var camp := mid
	var way := PackedVector2Array([mid])
	way.append_array(t.find_path(mid, g.at + g.out * 10.0, false))
	for i in range(1, way.size()):
		for k in 11:
			var p := way[i - 1].lerp(way[i], k / 10.0)
			if p.distance_to(g.at) >= CAMP:
				camp = p
	if camp.distance_to(g.at) < CAMP - 8.0:
		camp = g.at + g.out * CAMP
	camp = t.clearing(camp)
	var best := Vector2.INF
	var least := INF
	for i in range(-14, 15):
		var at := r.berth(g.at + g.across * i * 3.0)
		if at.is_empty():
			continue
		var road := t.find_path(camp, at[0], false, false, true)
		if road.is_empty() or road[-1].distance_to(at[0]) > 3.0:
			continue
		var long := (at[0] as Vector2).distance_to(g.at)
		var from := camp
		for p in road:
			long += from.distance_to(p)
			from = p
		if long < least:
			least = long
			best = at[0] + at[1] * Rampart.OFF
	return {"gate": r.gates.find(g), "camp": camp, "yard": camp, "berth": best}


## Freier Bauplatz nahe diesem Ort oder INF
func _yard(b: Battle, p: Vector2) -> Vector2:
	for i in 60:
		var q := p + Vector2.from_angle(i * 2.4) * sqrt(i) * 2.2
		if b.spot("belfry", q) == "":
			return q
	return Vector2.INF


## Die Armee wartet am Lager. Faehrt das Geraet los, schiessen die Schuetzen auf den Zaun und die anderen stellen sich bereit.
func _cover(m: Node, army: Array, gate: Gate, towers: Array) -> void:
	var b: Battle = m.battle
	var off: bool = siege.get("off", false)
	var post: Vector2 = siege["camp"]
	if off:
		post = gate.at + gate.out * 30.0
		if not towers.is_empty() and siege["berth"] != Vector2.INF:
			post = m.terrain.clearing(siege["berth"] + gate.out * 24.0)
	var idle: Array = []
	for s: Squad in army:
		if s.foe != null or s.stats.has("shy") and s.combat_t > 0.0:
			continue
		var shoots := float(s.stats["range"]) > 0.0
		var prey: Squad = null
		for e in b.squads:
			if e.side != Squad.EVIL or e.dead or not e.seen or s.stats.has("shy"):
				continue
			if not shoots and b._walled(s, e): # hinter dem Zaun erreicht ihn kein Schwert
				continue
			var far := e.pos.distance_to(s.pos)
			if far < (34.0 if off or not e.within else 22.0) and (prey == null or far < prey.pos.distance_to(s.pos)):
				prey = e
		if prey:
			s.attack(prey)
		elif s.combat_t <= 0.0:
			idle.append(s)
	var late := idle.filter(func(s: Squad) -> bool: return s.path.is_empty() and s.pos.distance_to(post) > 24.0)
	if siege.get("post", Vector2.INF) != post or not late.is_empty() and late.size() * 3 > idle.size():
		siege["post"] = post
		late = idle
	if late.is_empty():
		return
	var mine: Array = m.chosen.duplicate()
	m.chosen.assign(late.filter(func(s: Squad) -> bool: return s.inside == null))
	m._send(post)
	m.chosen.assign(mine)


func _lift_siege(b: Battle) -> void:
	siege = {}
	for s in b.squads:
		s.remove_meta("gear")


## Pioniere des Testspielers: erst Tore reparieren, dann bauen.
func _crews(m: Node, hands: Array) -> void:
	var worst: Gate = null
	for g: Gate in m.terrain.castle.gates:
		if g.hp < g.full * 0.85 and (worst == null or g.hp < worst.hp):
			worst = g
	for s: Squad in hands:
		if s.combat_t > 0.0 or not s.craft.is_empty() or s.work != "":
			continue
		if worst:
			if s.home.distance_to(worst.bench()) > 6.0:
				s.order(m._free_place(worst.bench(), worst.bench(), [] as Array[Vector2]))
			continue
		var works: Works = m.terrain.castle.works
		var rough: Array = works.sites.filter(func(w: Works.Site) -> bool: return w.kind != "" and (w.left > 0.0 or w.life < 0.7))
		if not rough.is_empty():
			var at: Vector2 = rough[0].at.move_toward(Vector2.ZERO, 5.5)
			if s.home.distance_to(at) > 2.5:
				s.order(m._free_place(at, at, [] as Array[Vector2]))
			continue
		var ms: Mission = m.mission
		var free: Array = works.sites.filter(func(w: Works.Site) -> bool: return w.open and w.kind == "" and ms.gates.any(func(g: Dictionary) -> bool: return g["name"] == ["Süden", "Westen", "Osten"][m.terrain.castle.gates.find(w.gate)]))
		if not free.is_empty() and ms.squads_of(Squad.GOOD) >= 9 and ms.fort().folk > 34.0:
			ms.raise(free[0], "catapult" if works.sites.find(free[0]) % 2 else "ballista")


## Haelt den Trupp am Lager oder am vordersten Wagen zusammen.
func _guard(m: Node, c: Squad, only: Array = []) -> void:
	var ms: Mission = m.mission
	var chief: Vector2 = ms.fort().at
	var to := ms.fort().at.lerp(ms.fort().post, 0.8)
	if not ms.wagons.is_empty() and is_instance_valid(ms.wagons[0]):
		var w := ms.wagons[0]
		var road: Array = ms.level["roads"][0]
		to = w.pos + (road[mini(w.get_meta("next"), road.size() - 1)] - w.pos).limit_length(14.0)
		chief = w.pos
		for v in ms.villages:
			if v.side == Village.NONE and v.at.distance_to(w.pos) < 45.0 and m.battle.nearby(v.at, 20.0, Squad.EVIL) == 0:
				chief = v.at
			if v.side == Squad.GOOD and v.title != "Wachturm" and v.at.distance_to(w.pos) < 75.0 and v.folk >= 20.0:
				chief = v.at # noch ausbilden, dann weiter
	if c.inside and c.inside.at != chief:
		ms.leave(c.inside)
	if c.inside == null and c.home.distance_to(chief) > 4.0:
		c.order(chief)
	var i := 0
	for s: Squad in m.battle.squads:
		if s.side != Squad.GOOD or s == c or s.leads() or s.kind == "wagon" or (not only.is_empty() and s not in only):
			continue
		i += 1
		if s.kind == "engineer":
			var site: Array = ms.villages.filter(func(v: Village) -> bool: return v.side == Village.NONE and v.post.distance_to(s.pos) < 60.0 and m.battle.nearby(v.post, 20.0, Squad.EVIL) == 0)
			if not site.is_empty():
				if s.path.is_empty() and s.pos.distance_to(site[0].post) > 9.0:
					s.order(site[0].post + Vector2(5, 0))
				continue
		var spot := to + Vector2.from_angle(i * 2.4) * (3.0 + i)
		if s.foe == null and s.combat_t <= 0.0 and s.home.distance_to(to) > 16.0 and m.terrain.walkable(spot):
			s.order(spot)


## Kapitel 1 nach der Eroberung: Tarin an den Turm, Pioniere ans Tor, Schuetzen in die Zauntuerme, der Rest hinter die Tore.
func _reclaim_bot(m: Node, army: Array, c: Squad) -> void:
	var ms: Mission = m.mission
	var q := ms.reclaim
	var r: Rampart = m.terrain.rampart
	if "--spur" in OS.get_cmdline_user_args() and int(ms.clock) % 20 < 2:
		print("  tal %d s: Stufe %d, Feuer %s, noch %d s, Angreifer %d, Armee %d, Tore %s, Turm %.2f, Tarin %d bei %s, Gegner %s" % [ms.clock, q.stage, q.lit, q.left, ms._storm_left(), army.size(), r.gates.map(func(g: Gate) -> int: return int(g.hp)), q.keep().damage, c.hp, Vector2i(c.pos), m.battle.squads.filter(func(e: Squad) -> bool: return e.side == Squad.EVIL and not e.dead and e.foe == c).map(func(e: Squad) -> String: return "%s%d %s" % [e.kind, e.men, Vector2i(e.pos)])])
	if not q.lit:
		if c.inside:
			ms.leave(c.inside)
		var to := q.at + Vector2(0, 7)
		if c.home.distance_to(to) > 3.0:
			c.order(to)
		# Erst die Tore flicken und Truppen ausbilden, dann das Feuer
		if _calm_from < 0.0 or _calm_from > ms.clock:
			_calm_from = ms.clock
		if r.gates.all(func(g: Gate) -> bool: return not g.broken and g.hp > g.full * 0.95) and army.size() >= ms.most() - 2 or ms.clock - _calm_from > 200.0:
			if q.kindle():
				_calm_from = -1.0
	elif c.inside == null and c.home.distance_to(q.keep().at) > 2.0:
		c.order(q.keep().at)
	var sore: Array = r.gates.filter(func(g: Gate) -> bool: return g.hp < g.full)
	if not siege.is_empty():
		_lift_siege(m.battle)
	var i := 0
	for s: Squad in army:
		if s.foe != null or s.combat_t > 0.0 or s.post != null:
			continue
		if s.kind == "engineer":
			if not sore.is_empty() and s.home.distance_to(sore[0].bench()) > 6.0 and s.path.is_empty():
				s.order(sore[0].bench())
			continue
		if s.kind in Outpost.SHOOTERS:
			if s.goal == null:
				for n: Outpost in r.nests.slice(0, 4):
					if n.crew == null and not army.any(func(o: Squad) -> bool: return o.goal == n) and s.order(n.foot):
						s.goal = n
						break
			continue
		var g := r.gates[i % 2]
		var spot := g.at - g.out * (16.0 + 5.0 * (i / 6)) + g.across * (float(i / 2 % 3) - 1.0) * 7.0
		i += 1
		if s.home.distance_to(spot) > 12.0 and m.terrain.walkable(spot):
			s.order(spot)

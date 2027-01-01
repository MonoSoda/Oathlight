class_name Mission
extends Node3D
## Regeln der Missionen: Doerfer einnehmen, Truppen ausheben, Angriffe der Horde
## und die drei Ziele erobern, halten und geleiten.

signal ended(won: bool, text: String)
signal news(text: String)
signal entered(s: Squad, v: Village) # Anfuehrer ist ins Dorf gegangen
signal mustered(s: Squad) # Ausbildung beendet
signal parley(id: String) # Gespraech, das Spiel wartet auf eine Antwort
signal scene(id: String) # kurze Filmszene mitten im Kapitel
signal reward(ids: Array[String]) # Welle geschafft, Spieler waehlt

const REACH := 9.0 # so nah muss der Hauptmann am Dorfplatz stehen
const GUARD := 8.0 # Feinde so nah am Zaun verhindern die Einnahme, Angreifer beschaedigen das Dorf
# Jeder Soldat ist ein Bewohner weniger. Der Hauptmann bringt sein Gefolge mit.
const COST := {"guard": 24, "spear": 20, "hunter": 14, "dwarf": 20, "archer": 16, "rider": 20, "hare": 4, "wolf": 18, "cat": 16, "healer": 10, "reviver": 14, "engineer": 16, "officer": 12}
const TRAIN := {"guard": 11.0, "spear": 10.0, "hunter": 10.0, "dwarf": 12.0, "archer": 11.0, "rider": 20.0, "hare": 8.0, "wolf": 14.0, "cat": 10.0, "healer": 14.0, "reviver": 18.0, "engineer": 10.0, "officer": 14.0} # Sekunden
const QUEUE := 3
const MAX_OWN := 9 # so viele Trupps fuehrt man ohne Dorf
const PER_VILLAGE := 3 # und so viele mehr je eigenem Dorf
const HAIL := 17.0 # so nah muss ein Anfuehrer oder Bote an einen verbuendeten Posten
const WARNING := 45.0 # so lange vorher kuendigt sich der Angriff auf einen Posten an
const LEASH := 20.0 # so weit entfernt sich ein Posten im Kampf
const APART: Array[String] = ["officer", "healer", "reviver", "hare"] # haben eine eigene Grenze und zaehlen nicht zur Truppengrenze
const FOOT: Array[String] = ["guard", "spear", "dwarf", "wolf"] # davon ist immer wenigstens ein Trupp zu bekommen, ebenso Pioniere
const NEAR := 28.0 # so nah am Zaun zieht ein Anfuehrer von selbst ein
const FAST := 1.0 / 8.0 # Pioniere bauen den Turm in 8 Sekunden
const SLOW := 1.0 / 30.0 # Goblins und, wenn es keine Pioniere mehr gibt, alle anderen in 30
const SMASH := 10.0 # so nah am Turm reisst man ihn ein oder baut
const CALL := 34.0 # aus dieser Naehe kommen Pioniere von selbst zum Turmplatz
const SALLY := 70.0 # Pause zwischen zwei Ausfaellen eines Hordendorfs
const WRECK := 80.0 # so lange laesst die Horde eine neue Bruecke in Ruhe
const SIEGE := 0.8 # Schaden an Gebaeuden im Vergleich zum Nahkampf

var _frail := false
var hunt: Hunt # nur im Kapitel mit Ysmeth
var tally: Tally # nur im Kapitel mit Merrowin und Odrun
var duel: Duel # nur im Kapitel mit Urshka und Rauna
var moor: Moor # nur im Kapitel mit Qarrith
var reclaim: Reclaim # nur in Kapitel 1, Aldwins Turm
var relief: Relief # nur im Endkampf gegen Vharoth
var mate := "sileth" # gewaehlte Begleitung in Kapitel 8
var thunder: Thunder # Gewitter auf der Salzebene
var lesson: Lesson # nur in der Uebung
var topic := "" # mit wem gerade geredet wird
var bote: Squad # Falk, solange er dabei ist
var joined := 0 # abgeholte Verbuendete
var level := {}
var picks: Array[String] = [] # gewaehlte Truppen, leer heisst ohne Auswahl (Wellenmodus)
var wagons: Array[Squad] = []
var terrain: Terrain
var battle: Battle
var spawn: Callable # (Art, Ort, Blickrichtung) -> Squad
var villages: Array[Village] = []
var _hurt := false # die Warnung vor dem Tod des Hauptmanns kam schon
var over := false
var won := false
var clock := 0.0
var _raid_t := 0.0
var _raids := 0
var _wreck_t := WRECK # Pause, bis die Horde wieder jemanden zur Bruecke schickt
var _plan_t := 0.0
var _convoy_t := 0.0
var _storm_t := INF
var _help_t := INF
var _stormed := false
# Wellenmodus
var run := 0 # Kennung der Runde, damit Laden keine Funken verdoppelt
var gained := 0 # Eidfunken der letzten Welle
var earned := 0 # Eidfunken dieser Runde
var lit := false # Eidlicht in dieser Welle noch frei
var wave := 0 # ueberstandene Wellen
var phase := "" # build, fight oder boon
var timer := 0.0
var gates: Array[Dictionary] = [] # Angriffsrichtungen der naechsten Welle
var offered: Array[String] = []
var horde: Array[String] = [] # Trupps der naechsten Welle, reihum auf die Tore verteilt
var _begun := 0.0 # Beginn der laufenden Welle
var _ways: Array = [] # Reihenfolge, in der die Tore dazukommen


func setup(t: Terrain, b: Battle, make: Callable) -> void:
	terrain = t
	battle = b
	spawn = make
	battle.crafts.spawn = make
	if terrain.castle:
		terrain.castle.works.told.connect(func(text: String) -> void: news.emit(text))
	battle.crafts.hit.connect(_batter)
	if terrain.rampart:
		terrain.rampart.told.connect(func(text: String) -> void: news.emit(text))
	battle.crafts.told.connect(func(text: String) -> void: news.emit(text))
	level = Levels.now()
	Squad.rebirth = level.get("rebirth", false)
	for title: String in level["places"]:
		var v := Village.new()
		add_child(v)
		v.setup(terrain, title, level["places"][title])
		villages.append(v)
	terrain.seal()
	if level["kind"] == "hunt":
		hunt = Hunt.new()
		add_child(hunt)
		hunt.setup(self)
		battle.fires.assign(hunt.bowls)
	if level["kind"] == "forge":
		tally = Tally.new()
		add_child(tally)
		tally.setup(self)
	if level["kind"] == "duel":
		thunder = Thunder.new()
		add_child(thunder)
		thunder.setup(self)
		duel = Duel.new()
		add_child(duel)
		duel.setup(self)
	if level["kind"] == "moor":
		moor = Moor.new()
		add_child(moor)
		moor.setup(self)
		battle.fires.assign(moor.lamps)
	if level["kind"] == "relief":
		relief = Relief.new()
		add_child(relief)
		relief.setup(self)
		battle.fires.assign(relief.fires)
	if level["kind"] == "reclaim":
		reclaim = Reclaim.new()
		add_child(reclaim)
		reclaim.setup(self)
	if level["kind"] == "lesson":
		lesson = Lesson.new()
		add_child(lesson)
		lesson.setup(self)
	if terrain.lava:
		terrain.lava.settle()
	battle.dark = level.get("night", false)


func start() -> void:
	over = false
	won = false
	clock = 0.0
	_raid_t = level["raid"]["first"]
	_raids = 0
	_wreck_t = WRECK
	for v in villages:
		v.side = level["places"][v.title]["side"]
		v.folk = level["places"][v.title]["folk"]
		v.progress = 0.0
		v.queue.clear()
		v.leader = null
		v.damage = 0.0
		v.lost = false
		v.sally_t = 0.0
		v.taker = Village.NONE
		v.look()
		v.flicker(0.0)
	_open_doors()
	picks.clear()
	if Roster.on and level["kind"] not in ["waves", "lesson", "outpost"]:
		picks.assign(Roster.picks(maxi(Story.PATH.find(Levels.current), 0)))
	mate = Roster.mate()
	for g: Array in _troops():
		var at: Vector2 = g[1]
		if not Squad.KINDS[g[0]].get("mesh", "") in ["hero", "captain"]:
			at = _beside(at)
		var s: Squad = spawn.call(g[0], at, 0.0 if Squad.KINDS[g[0]]["side"] == Squad.EVIL else PI * 0.75)
		s.home = at
	_seat_elder()
	bote = null
	for s in battle.squads:
		if s.kind == "herald":
			bote = s
	joined = 0
	for g: Array in level.get("friends", []):
		var f := _befriend(g[0], g[1])
		f.vigil = true
		f.home = f.pos
		f.spot = f.pos
		f.siege_t = g[2] if g.size() > 2 else INF
	if lesson:
		picks.assign(Lesson.TEAM)
	if hunt:
		hunt.start()
	if tally:
		tally.start()
	if moor:
		moor.start()
	if duel:
		thunder.start()
		duel.start()
	if relief:
		relief.start()
	if reclaim:
		reclaim.start()
	wave = 0
	phase = ""
	topic = ""
	gates.clear()
	battle.camp = fort().at
	battle.ward = 80.0 if terrain.castle else 34.0
	if terrain.castle:
		terrain.castle.reset(1.0 + 0.25 * Forge.level("gates"))
	if terrain.rampart:
		terrain.rampart.reset(_keep_of(terrain.rampart).side)
	if level["kind"] == "waves":
		_ways = level["gates"].duplicate()
		_ways.shuffle()
		_prepare(40.0)
		_bless()
	_stormed = false
	_storm_t = level["storm"].get("at", INF) if "storm" in level else INF
	_help_t = INF
	wagons.clear()
	if level["kind"] == "escort" and Story.choice("pikk") == "vertrieben":
		# Die Vorraete aus Krummbach reichen fuer einen zusaetzlichen Trupp
		spawn.call("rider", level["start"] + Vector2(-6, 12), PI * 0.6)
	if level["kind"] == "escort":
		var road: Array = level["roads"][0]
		for i in 3:
			var at: Vector2 = road[0].lerp(road[1], 0.4 - i * 0.18)
			var w: Squad = spawn.call("wagon", at, atan2(road[1].x - road[0].x, road[1].y - road[0].y))
			w.set_meta("next", 1)
			wagons.append(w)
	if lesson:
		lesson.start()


## Trupps der Karte. Mit Auswahl stehen an den Plaetzen der eigenen Trupps die gewaehlten.
func _troops() -> Array:
	var all: Array = level["troops"]
	if moor:
		all = all.map(func(g: Array) -> Array: return [mate, g[1]] if g[0] in Squad.PALS else g)
	for kind: String in ["hare", "healer"] if level["kind"] != "lesson" else []:
		if not all.any(func(g: Array) -> bool: return g[0] == kind):
			all = all + [[kind, _seat(all)]] # ein Spaeher und ein Heiler sind immer dabei
	if picks.is_empty():
		return all
	var own := func(g: Array) -> bool: return Squad.KINDS[g[0]]["side"] == Squad.GOOD and g[0] in Roster.NEED
	var seats := all.filter(own)
	seats.sort_custom(func(a: Array, b: Array) -> bool: return Roster.NEED.keys().find(a[0]) < Roster.NEED.keys().find(b[0]))
	var out := all.filter(func(g: Array) -> bool: return not own.call(g))
	var team := Roster.muster(picks, seats.size())
	for i in team.size():
		out.append([team[i], seats[i][1] if i < seats.size() else _seat(out + seats)])
	return out


## Freier Platz neben Tarin, mit Abstand zu allen anderen
func _seat(taken: Array) -> Vector2:
	var lead: Vector2 = taken.filter(func(g: Array) -> bool: return g[0] == "captain")[0][1]
	for turn in 90:
		var p := lead + Vector2.from_angle(turn * 2.4) * (8.0 + turn * 0.35)
		if terrain.open(p) and terrain.yard(p) == Vector3.ZERO and not taken.any(func(g: Array) -> bool: return g[1].distance_to(p) < 7.5):
			return p
	return lead + Vector2(8, 0)


## Kann diese Truppe hier ausgebildet werden?
func offers(kind: String) -> bool:
	if lesson and kind in ["hare", "healer"]:
		return false # kommt erst in den Kapiteln vor
	return kind not in ["spear", "hunter"] if picks.is_empty() else kind in picks or kind in Roster.FIXED


## Antwort auf das Gespraech in Krummbach.
func decide(answer: String) -> void:
	if phase != "parley":
		return
	if topic == "sileth":
		topic = "ysmeth"
		parley.emit.call_deferred(topic)
		return
	if topic == "ysmeth":
		Story.choose("ysmeth", answer)
		_end(true, tr("Sieg! Ysmeth ist gefangen. Was sie über die Lager der Horde weiß, gehört jetzt dem Bund.") if answer == "gefangen" else tr("Sieg! Ysmeth verschwindet im Morgengrauen. An der Schale liegt ihr zerbrochener Halbmond."))
		return
	if topic == "merrowin":
		topic = "brumdar"
		parley.emit.call_deferred(topic)
		return
	if topic == "brumdar":
		Story.choose("brumdar", answer)
		tally.boss.floor_hp = 0.0
		tally.boss.hurt(99999.0)
		_end(true, tr("Sieg! Die Große Esse brennt wieder. Von Brumdars Rissen weiß nur, wer heute hier steht.") if answer == "schweigen" else tr("Sieg! Die Große Esse brennt wieder. Brumdar wird abgeführt, und Kettengrund verspricht dem Bund seine besten Äxte."))
		return
	if topic == "urshka":
		Story.choose("urshka", answer)
		phase = ""
		topic = ""
		duel.after(answer)
		return
	Story.choose("pikk", answer)
	var v := fort()
	v.side = Squad.GOOD
	if answer == "vertrieben":
		_end(true, tr("Krummbach ist geräumt. Die Vorräte der Goblins gehören jetzt dem Bund."))
		return
	phase = "defend"
	for i in 2:
		_befriend("pikk", v.at + Vector2(-7 + i * 14, 6))
	_storm(["goblin", "orc", "darkelf", "orc"], [Vector2(56, -72) * Levels.GROW, Vector2(108, -60) * Levels.GROW])
	news.emit(tr("Die Horde will die Abtrünnigen bestrafen. Verteidige Krummbach zusammen mit Pikk!"))


## Verbuendete kaempfen fuer sich und zaehlen nicht zu deinen Trupps.
func _befriend(kind: String, at: Vector2) -> Squad:
	var s: Squad = spawn.call(kind, at if terrain.walkable(at) else _free_spot(fort()), 0.0)
	s.ally = true
	return s


## Ein grosser Angriff ausser der Reihe.
func _storm(kinds: Array, from: Array) -> void:
	Sound.play("horn_horde")
	_stormed = true
	for i in kinds.size():
		var gate: Vector2 = from[i % from.size()]
		var at := gate
		for k in 24:
			at = gate + Vector2.from_angle(k * 2.4) * k * 1.6
			if terrain.walkable(at) and not battle.squads.any(func(s: Squad) -> bool: return s.pos.distance_to(at) < 6.0):
				break
		var s: Squad = spawn.call(kinds[i], at, 0.0)
		s.wave = true
		s.set_meta("storm", true)


func _storm_left() -> int:
	return battle.squads.filter(func(s: Squad) -> bool: return s.has_meta("storm") and not s.dead).size()


## Grosser Angriff und, wenn jemand noch etwas gutzumachen hat, Hilfe in der Not.
func _events(delta: float) -> void:
	_storm_t -= delta
	if _storm_t <= 0.0:
		_storm_t = INF
		_storm(level["storm"]["kinds"], level["storm"]["from"])
		news.emit(tr("Hörner von beiden Seiten! Die Horde wirft alles in die Schlacht."))
		if Story.choice("pikk") == "verschont":
			_help_t = 14.0
	_help_t -= delta
	if _help_t <= 0.0:
		_help_t = INF
		for i in 2:
			_befriend("pikk", Vector2(-6 + i * 12, 62 * Levels.GROW))
		news.emit(tr("Trommeln im Süden! Pikk: „Du hast mein Dorf stehen lassen. Heute stehen wir bei dir!“"))


## Verbuendete greifen Feinde in der Naehe an, sonst bleiben sie beim Hauptmann oder am bedrohten Dorf.
func _lead_allies() -> void:
	var c := captain()
	for s in battle.squads:
		if s.vigil and not s.dead:
			# Posten verfolgen niemanden weit und kehren danach zurueck
			var far := s.pos.distance_to(s.spot)
			var busy := s.foe != null or s.combat_t > 0.0
			if far > LEASH or (far > 3.0 and not busy and s.path.is_empty()):
				s.order(s.spot)
			continue
		if (relief and s.ally and not s.dead and relief.leads(s)) or (reclaim and reclaim.plight.leads(s)):
			continue
		if not s.ally or s.dead or s.foe or s.combat_t > 0.0:
			continue
		var goal := c.pos if c else fort().at
		if level["kind"] in ["hold", "parley"]:
			goal = fort().at
		var room := terrain.yard(goal).z
		var best := 60.0
		for e in battle.squads:
			if e.side == Squad.EVIL and e.seen and not e.dead and e.pos.distance_to(goal) < best:
				best = e.pos.distance_to(goal)
				s.foe = e
		if s.foe == null and s.pos.distance_to(goal) > 16.0 + room and s.home.distance_to(goal) > 12.0 + room:
			var spot := terrain.outside(goal + (s.pos - goal).normalized() * 9.0)
			s.order(spot if terrain.walkable(spot) else goal)


## Ein Anfuehrer oder der Bote erreicht einen Posten: Ab jetzt hoert der Trupp auf den Spieler.
func _gather() -> void:
	for s in battle.squads:
		if not s.vigil or s.dead or (reclaim and reclaim.plight.pinned(s)):
			continue
		for a in battle.squads:
			if a.side == Squad.GOOD and a.calls() and not a.dead and a.pos.distance_to(s.pos) < HAIL:
				s.vigil = false
				s.ally = false
				s.bonus = true
				s.home = s.pos
				s.foe = null
				joined += 1
				Sound.play("horn", s.pos)
				news.emit(tr("%s schließen sich euch an und hören jetzt auf deine Befehle.") % tr(s.stats["name"]))
				break


## Posten im Feindgebiet halten nicht ewig: Die naechsten Wachen der Horde ruecken gegen sie vor.
## Es kommen keine zusaetzlichen Feinde, wer die Posten auslaesst, hat es nicht schwerer.
func _besiege(delta: float) -> void:
	for s in battle.squads:
		if not s.vigil or s.dead or s.siege_t == INF:
			continue
		var before := s.siege_t
		s.siege_t -= delta
		if before > WARNING and s.siege_t <= WARNING:
			Sound.play("alarm")
			news.emit(tr("Die Horde hat verbündete %s im Feindgebiet entdeckt. Hol sie heraus, bevor sie fallen!") % tr(s.stats["name"]))
		if before > 0.0 and s.siege_t <= 0.0:
			var near := battle.squads.filter(func(e: Squad) -> bool: return e.side == Squad.EVIL and not e.dead and not e.wave and e.post == null and e.foe == null and e.craft.is_empty() and not e.stats.has("machine") and not e.stats.has("shy") and e.pos.distance_to(s.pos) < 130.0)
			near.sort_custom(func(a: Squad, b: Squad) -> bool: return a.pos.distance_to(s.pos) < b.pos.distance_to(s.pos))
			for e: Squad in near.slice(0, 5):
				e.charge_on(s.spot)


## Bedrohte Posten fuer die Uebersichtskarte
func pleas() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if relief and not relief.beacon().is_empty():
		out.append(relief.beacon())
	if reclaim:
		out.append_array(reclaim.plight.pleas())
	for s in battle.squads:
		if s.vigil and not s.dead and s.siege_t <= WARNING:
			out.append({"at": s.pos, "name": s.stats["name"]})
	return out


## In diese Doerfer duerfen Anfuehrer hinein.
func _open_doors() -> void:
	terrain.homes.clear()
	for v in villages:
		if v.side == Squad.GOOD and v.leader == null and not v.ruined():
			terrain.homes.append(Vector3(v.at.x, v.at.y, v.yard))


func fort() -> Village:
	for v in villages:
		if v.main:
			return v
	return villages[-1]


## Was unter dem Auftrag angezeigt wird.
func status() -> String:
	if level["kind"] == "hold":
		var left := maxi(0, ceili(level["time"] - clock))
		return tr("Noch %d:%02d") % [left / 60, left % 60]
	if level["kind"] == "outpost":
		if phase == "mend":
			return tr("Gegenangriff in %d s") % ceili(timer)
		return tr("Noch %d Angreifer") % _storm_left() if phase == "guard" else ""
	if level["kind"] == "waves":
		if phase == "fight":
			return tr("Welle %d: noch %d Trupps") % [wave + 1, squads_of(Squad.EVIL)]
		var names := PackedStringArray()
		for i in gates.size():
			names.append("%s (%d)" % [tr(gates[i]["name"]), _share(i)])
		return tr("Welle %d in %d s aus: %s") % [wave + 1, ceili(timer), ", ".join(names)]
	if phase == "defend":
		return tr("Angreifer: %d Trupps") % _storm_left()
	if hunt:
		return tr("Ysmeth: %s · Feuer: %d von %d") % [tr(hunt.where()), hunt.burning(), hunt.bowls.size()]
	if tally:
		return tr("Merrowins Buch: %d von %d Toten") % [clampi(tally.debt(), 0, Tally.DEBT), Tally.DEBT]
	if moor:
		return moor.status()
	if relief:
		return relief.status()
	if reclaim:
		return reclaim.status()
	if duel:
		return duel.status()
	if level["kind"] == "escort":
		return tr("Kristallwagen: %d von 3") % wagons.size()
	return ""


## Zielliste: [Text, erledigt]. Das Hauptziel steht immer an der Stelle, die main_goal nennt.
func goals() -> Array:
	if lesson:
		return lesson.goals()
	var out := []
	for v in villages:
		if v.title in level.get("first", []):
			out.append([tr("Zuerst: %s einnehmen") % tr(v.title), v.side == Squad.GOOD])
	if phase == "defend":
		out.append([tr("Verteidige Krummbach mit Pikks Goblins"), over and won])
	else:
		out.append([tr(level["goal"]), (over and won) or (level["kind"] == "waves" and wave >= level["waves"])])
	if hunt:
		out[-1][0] = tr("Stelle Ysmeth Halblicht (%d von 3): %s") % [hunt.stage, tr(hunt.where())]
	if tally:
		out[-1][0] = tr("Stellt gemeinsam Merrowin bei der Großen Esse")
		out.insert(out.size() - 1, [tr("Befreit Odrun aus dem Kerker im Westen"), tally.freed])
	if moor and not over:
		out[-1][0] = moor.aim()
	if relief and not over:
		out[-1][0] = relief.aim()
	if reclaim and not over:
		out[-1][0] = reclaim.aim()
		if reclaim.plight.stage != Plight.DONE:
			out.push_front([reclaim.plight.aim(), false])
	if duel:
		out[-1][0] = duel.aim()
	if level["kind"] == "hold":
		out.append([tr("Das Lager darf nicht fallen"), false])
	elif level["kind"] == "waves":
		out.append([tr("Die Eidwacht darf nicht fallen"), false])
	out.append([tr("Tarin und %s müssen überleben") % tr(_pal()[0]) if _paired() else tr("Tarin (Hauptmann) muss überleben"), false])
	var posts: int = level.get("friends", []).size()
	var lost := posts - joined - battle.squads.filter(func(s: Squad) -> bool: return s.vigil and not s.dead).size()
	if posts > 0:
		var line := tr("Freiwillig: Verbündete retten (%d von %d)") % [joined, posts]
		if lost > 0:
			line += tr(", %d gefallen") % lost
		out.append([line, joined >= posts])
	return out


## Die Heldin, die Tarin in diesem Kapitel begleitet.
func friend() -> Squad:
	for s in battle.squads:
		if s.kind in Squad.PALS and not s.dead:
			return s
	return null


## Kurzer und voller Name der Heldin dieses Kapitels.
func _pal() -> Array:
	if duel or (moor and mate == "rauna"):
		return ["Rauna", "Rauna Grauwind"]
	return ["Odrun", "Odrun Kettengrund"] if tally or (moor and mate == "odrun") else ["Sileth", "Sileth vom Haus Silberlaub"]


## Mit Begleiterin: Sie muss wie Tarin ueberleben.
func _paired() -> bool:
	if tally:
		return tally.freed
	return level.get("troops", []).any(func(g: Array) -> bool: return g[0] in Squad.PALS)


## Der Hauptmann, auf der Karte oder in einem Dorf.
func captain() -> Squad:
	for s in leaders():
		if s.kind == "captain":
			return s
	return null


func leaders() -> Array[Squad]:
	var list: Array[Squad] = []
	for s in battle.squads:
		if s.leads() and not s.dead:
			list.append(s)
	for v in villages:
		if v.leader:
			list.append(v.leader)
	return list


## Anfuehrer, der gerade auf dem Dorfplatz steht.
func visitor(v: Village) -> Squad:
	for s in battle.squads:
		if s.leads() and not s.dead and s.pos.distance_to(v.at) < REACH:
			return s
	return null


## Anfuehrer in der Naehe ziehen von selbst in ein freies eigenes Dorf ein. Wer lauern soll
## oder gerade erst herausgeholt wurde, bleibt draussen.
func _move_in(v: Village) -> void:
	if battle.nearby(v.at, v.yard + GUARD, Squad.EVIL) > 0:
		return
	var best: Squad = null
	for s in battle.squads:
		if not s.leads() or s.dead:
			continue
		if not s.path.is_empty():
			if s.path[-1].distance_to(v.at) < REACH:
				return # schon jemand unterwegs
			continue
		if reclaim and reclaim.stage == Reclaim.LIGHT and s.pos.distance_to(reclaim.at) < Reclaim.NEAR + 3.0:
			continue # er wartet am Turm auf den Befehl, das Feuer zu entzuenden
		if s.hold or s.firm or s.warding() or not s.beat.is_empty() or s.left == v or s.foe or s.combat_t > 0.0 or s.pos.distance_to(v.at) > v.yard + NEAR:
			continue
		if best == null or s.pos.distance_to(v.at) < best.pos.distance_to(v.at):
			best = s
	if best:
		best.order(v.at)


## Der Anfuehrer geht ins Dorf und ist nicht mehr auf der Karte. Dort bildet er aus und erholt sich.
func enter(s: Squad, v: Village) -> void:
	v.leader = s
	s.inside = v
	s.left = null
	s.pos = v.at
	s.home = v.at
	s.path.clear()
	s.foe = null
	s.marching = false
	s.chasing = false
	s.visible = false
	s.selected = false
	battle.squads.erase(s)
	entered.emit(s, v)


## Der Anfuehrer tritt vor das Tor.
func leave(v: Village) -> Squad:
	var s := v.leader
	if s == null:
		return null
	v.leader = null
	s.inside = null
	s.left = v
	s.pos = _gate(v)
	s.home = s.pos
	s._men[0] = s.pos
	s.combat_t = 0.0
	s.visible = true
	battle.squads.append(s)
	s._place(0.0)
	return s


## Freier Platz ausserhalb des Zauns, am liebsten auf dem Weg. Fuehren mehrere Wege hinaus, zaehlt der zur
## Kartenmitte: Dort wird gekaempft, und neue Trupps kommen nicht hinten heraus.
func _gate(v: Village) -> Vector2:
	var r := v.yard + 1.6
	var best := v.at
	var score := INF
	for i in 24:
		var p := v.at + Vector2.from_angle(i * TAU / 24.0) * r
		if terrain.walkable(p) and terrain.road_dist(p) < score and battle.nearby(p, 5.0, Squad.EVIL) == 0:
			score = terrain.road_dist(p)
			best = p
	if v.at.length() < 25.0 or score == INF:
		return best
	var turn := INF
	var out := best
	for i in 24:
		var p := v.at + Vector2.from_angle(i * TAU / 24.0) * r
		if terrain.walkable(p) and terrain.road_dist(p) < score + 1.5 and battle.nearby(p, 5.0, Squad.EVIL) == 0:
			var off := absf((p - v.at).angle_to(-v.at)) + terrain.road_dist(p) * 0.15
			if off < turn:
				turn = off
				out = p
	return out


func squads_of(side: int) -> int:
	return battle.squads.filter(func(s: Squad) -> bool: return s.side == side and s.kind != "wagon" and not s.ally and not s.bonus and s.kind != "herald" and s.kind not in Squad.PALS and (side == Squad.EVIL or s.kind not in APART) and (side == Squad.EVIL or not s.stats.has("machine"))).size() + (_bands() if side == Squad.GOOD else 0) + (villages.filter(func(v: Village) -> bool: return v.leader != null and v.leader.kind not in APART).size() if side == Squad.GOOD else 0)


## Gebautes Geraet zaehlt nicht mit. Haben sich die Pioniere ganz aufgeteilt, belegt es zusammen
## weiter den einen Platz ihres Trupps.
func _bands() -> int:
	var seen := {}
	for s in battle.squads:
		if s.side == Squad.GOOD and s.stats.has("machine") and not battle.squads.any(func(o: Squad) -> bool: return o.band == s.band and o.kind == "engineer" and not o.dead):
			seen[s.band] = true
	return seen.size()


## Baut auf einem festen Bauplatz, bezahlt mit Dorfbewohnern.
func raise(s: Works.Site, kind: String) -> bool:
	var v := fort()
	if s.kind != "" or v == null or terrain.castle.works.refusal(s, kind, v.folk) != "":
		return false
	v.folk -= Works.LIST[kind]["cost"]
	terrain.castle.works.order(s, kind)
	return true


## Was die Eidschmiede zum Start mitgibt.
func _bless() -> void:
	run = randi()
	earned = 0
	fort().folk += 14.0 * Forge.level("folk")
	for i in Forge.level("troops"):
		spawn.call(["rider", "dwarf", "archer"][i], [Vector2(-14, 32), Vector2(-14, 24), Vector2(14, 22)][i], 0.0)
	if Forge.level("craft") > 1:
		var g: Gate = terrain.castle.gates[level["gates"].find(gates[0])]
		for s in terrain.castle.works.sites:
			if s.gate == g:
				terrain.castle.works.order(s, "ballista")
				s.left = 0.0
				terrain.castle.works._dress(s)
				break
	if Forge.level("gift") > 0:
		phase = "boon"
		offered = Boons.offer({}, true, Boons.need(self))
		_omen.call_deferred(run)


## Zeigt die erste Wahl, falls nicht inzwischen ein Spielstand geladen wurde.
func _omen(of: int) -> void:
	if run == of and phase == "boon" and wave == 0:
		reward.emit(offered)


## Eidlicht aus der Schmiede, einmal je Welle.
func shine() -> bool:
	if not lit or phase != "fight" or Forge.level("light") == 0:
		return false
	lit = false
	Sound.play("eidlicht")
	terrain.castle.shine(battle, Forge.level("light"))
	news.emit(tr("Das Eidlicht bricht aus den Toren!"))
	return true


## Leer, wenn das Ausheben moeglich ist, sonst der Grund.
func refusal(v: Village, kind: String) -> String:
	if over or v.side != Squad.GOOD:
		return tr("Das Dorf gehört dir nicht.")
	if v.leader == null:
		return tr("Schicke Tarin oder einen Unterhauptmann in dieses Dorf.")
	if not picks.is_empty() and not offers(kind):
		return tr("Diese Truppe hast du nicht mitgenommen.")
	if kind == "officer":
		if _have(["officer"]) >= posts():
			return tr("Je Dorf kannst du einen Unterhauptmann haben. Nimm weitere Dörfer ein.")
	if Squad.KINDS[kind].has("limit"):
		if _have([kind]) >= Squad.KINDS[kind]["limit"]:
			return tr("Spezialtruppe: Mehr als %d davon kannst du nicht führen.") % Squad.KINDS[kind]["limit"]
	if kind == "reviver" and Squad.rebirth and _pupil(v) == null:
		return tr("Ein Heiler muss in der Nähe des Dorfs sein. Er steigt dann zum Erwecker auf.")
	if v.folk < cost(kind):
		return tr("Zu wenige Bewohner.")
	if v.queue.size() >= QUEUE:
		return tr("Hier werden schon drei Trupps ausgebildet.")
	if squads_of(Squad.GOOD) + in_training() >= most() and not _spare(kind):
		if level["kind"] == "waves" or not villages.any(func(w: Village) -> bool: return w.side != Squad.GOOD):
			return tr("Mehr als %d Trupps kannst du nicht führen.") % most()
		return tr("Mehr als %d Trupps kannst du nicht führen. Jedes weitere Dorf erlaubt %d mehr.") % [most(), PER_VILLAGE]
	return ""


## So viele Trupps fuehrt man selbst, jedes eigene Dorf erlaubt mehr. Im Endkampf weniger, dort haben
## die Verbuendeten eigene. Wer ein Dorf verliert, behaelt seine Trupps, bildet aber erst wieder aus, wenn Platz ist.
func most() -> int:
	return level.get("most", MAX_OWN) + PER_VILLAGE * villages.filter(func(v: Village) -> bool: return v.side == Squad.GOOD and not v.ruined()).size()


func in_training() -> int:
	var n := 0
	for v in villages:
		n += v.queue.filter(func(q: Dictionary) -> bool: return q["kind"] not in APART).size()
	return n


## So viele Unterhauptleute zugleich: einer je eigenem Dorf.
func posts() -> int:
	return maxi(1, villages.filter(func(v: Village) -> bool: return v.side == Squad.GOOD and not v.ruined()).size())


## Lebende eigene Trupps dieser Arten, auch im Dorf und in Ausbildung.
func _have(kinds: Array) -> int:
	var n := battle.squads.filter(func(s: Squad) -> bool: return s.side == Squad.GOOD and s.kind in kinds and not s.dead and not s.ally).size()
	for v in villages:
		n += int(v.leader != null and v.leader.kind in kinds and v.leader not in battle.squads)
		n += v.queue.filter(func(q: Dictionary) -> bool: return q["kind"] in kinds).size()
	return n


## Geht auch, wenn die Truppengrenze erreicht ist.
func _spare(kind: String) -> bool:
	return kind in APART or (kind == "engineer" and _have(["engineer"]) == 0) or (kind in FOOT and _have(FOOT) == 0)


const ASCENT := 10 # so viele Bewohner kostet der Aufstieg vom Heiler zum Erwecker


## Der naechste eigene Heiler am Dorf, der zum Erwecker aufsteigen kann.
func _pupil(v: Village) -> Squad:
	var best: Squad = null
	for s in battle.squads:
		if s.kind == "healer" and s.side == Squad.GOOD and not s.ally and not s.dead and s.pos.distance_to(v.at) < v.yard + 25.0 and (best == null or s.pos.distance_to(v.at) < best.pos.distance_to(v.at)):
			best = s
	return best


func cost(kind: String) -> int:
	return (ASCENT if kind == "reviver" and Squad.rebirth else COST[kind]) + 3 * battle.boon("last")


## Schickt Bewohner in die Ausbildung. Sie laufen nacheinander, hoechstens drei je Dorf.
func recruit(v: Village, kind: String) -> bool:
	var why := refusal(v, kind)
	if why != "":
		news.emit(why)
		return false
	if kind == "reviver" and Squad.rebirth:
		_pupil(v).dead = true # geht ins Dorf und kommt als Erwecker wieder heraus
	v.folk -= cost(kind)
	v.queue.append({"kind": kind, "left": TRAIN[kind], "time": TRAIN[kind]})
	return true


func _train(v: Village, delta: float) -> void:
	if v.queue.is_empty():
		return
	v.queue[0]["left"] -= delta * v.vigor()
	if v.queue[0]["left"] <= 0.0:
		var kind: String = v.queue.pop_front()["kind"]
		var out := _free_spot(v)
		var s: Squad = spawn.call(kind, out, atan2(out.x - v.at.x, out.y - v.at.y))
		if v.rally != Vector2.INF:
			s.order(_free_near(v.rally))
		mustered.emit(s)
		Sound.play("fertig")


func _free_spot(v: Village) -> Vector2:
	return _beside(v.at, _gate(v))


## Orte im Dorf werden auf den naechsten freien Platz vor dem Zaun verlegt.
func _beside(p: Vector2, near := Vector2.INF) -> Vector2:
	var y := terrain.yard(p)
	if y == Vector3.ZERO:
		return p
	var mid := Vector2(y.x, y.y)
	var way := (near if near != Vector2.INF else p) - mid
	if way.length() < 0.5:
		way = Vector2.DOWN
	for far: float in [1.6, 7.0]:
		for i in 36:
			var q := mid + way.normalized().rotated((i + 1) / 2 * (0.175 if i % 2 else -0.175)) * (y.z + far)
			if terrain.open(q) and not battle.squads.any(func(s: Squad) -> bool: return s.pos.distance_to(q) < 7.0):
				return q
	return terrain.outside(p, near)


## Freier Platz am Sammelpunkt, auf den auch niemand unterwegs ist.
func _free_near(p: Vector2) -> Vector2:
	for i in 60:
		var q := p + Vector2.from_angle(i * 2.4) * sqrt(i) * 2.6
		if terrain.open(q) and terrain.fits(q, p) and not battle.squads.any(func(s: Squad) -> bool: return s.side == Squad.GOOD and (s.pos if s.path.is_empty() else s.path[-1]).distance_to(q) < 7.0):
			return q
	return p


## Hier sammeln sich neue Trupps dieses Dorfs.
func gather(v: Village) -> Vector2:
	return v.rally if v.rally != Vector2.INF else _gate(v)


## Setzt den Sammelpunkt so nah wie moeglich an den gewuenschten Ort. Im Dorf gewaehlt gilt wieder das Tor.
func set_rally(v: Village, p: Vector2) -> void:
	v.rally = Vector2.INF
	if p.distance_to(v.at) < v.yard:
		return
	var way := terrain.find_path(_gate(v), p, false)
	if not way.is_empty():
		v.rally = way[-1]


## Pikk wartet vor der groessten Huette von Krummbach. Er gehoert keinem Heer an und kaempft nicht.
var elder: Squad


func _seat_elder() -> void:
	if elder:
		elder.queue_free()
		elder = null
	if level["kind"] != "parley":
		return
	var v := fort()
	elder = Squad.new()
	add_child(elder)
	var at := v.at + Vector2(-1.0, 10.5)
	elder.setup(terrain, "haeuptling", at, -0.15)
	elder.visible = false


## Zu sehen ist er erst, wenn jemand nah genug ist.
func _show_elder() -> void:
	if elder:
		elder.visible = battle.squads.any(func(s: Squad) -> bool: return s.side == Squad.GOOD and not s.dead and s.pos.distance_squared_to(elder.pos) < 1600.0)


func step(delta: float) -> void:
	_show_elder()
	if over or phase == "parley":
		return
	clock += delta
	_events(delta)
	if level["kind"] == "waves":
		_waves(delta)
		if over or phase == "boon":
			return
	if terrain.rampart:
		var held := _keep_of(terrain.rampart)
		if held.side != Village.NONE and held.side != terrain.rampart.side:
			terrain.rampart.claim(held.side)
		terrain.rampart.step(delta, battle)
		if level["kind"] == "outpost":
			_outpost(delta)
	battle.chief = captain()
	var pal: Squad = null if relief else friend()
	battle.muse = pal if pal and pal.kind == "sileth" else null
	battle.guide = pal if pal and pal.kind == "rauna" else null
	battle.smith = pal if pal and pal.kind == "odrun" else null
	if pal:
		if pal.health() < 0.35 and not _frail:
			_frail = true
			news.emit(tr("%s ist schwer verletzt. Zieh sie zurück!") % tr(_pal()[0]))
		elif pal.health() > 0.6:
			_frail = false
	if battle.chief:
		if battle.chief.health() < 0.35 and not _hurt:
			_hurt = true
			news.emit(tr("Tarin ist schwer verletzt. Zieh ihn zurück!"))
		elif battle.chief.health() > 0.6:
			_hurt = false
	_gather()
	_besiege(delta)
	if bote and bote.dead:
		bote = null
		news.emit(tr("Falk ist schwer verletzt und reitet ins Lager zurück."))
	if hunt:
		hunt.step(delta)
		if phase == "parley":
			return
	if tally:
		tally.step(delta)
		if phase == "parley":
			return
	if moor:
		moor.step(delta)
		if over:
			return
	if relief:
		relief.step(delta)
		if over:
			return
	if reclaim:
		reclaim.step(delta)
		if over:
			return
	if duel:
		thunder.step(delta)
		duel.step(delta)
		if over or phase == "parley":
			return
	_open_doors()
	for s in battle.squads:
		if s.left and s.pos.distance_to(s.left.at) > s.left.yard + 45.0:
			s.left = null
	for v in villages:
		if v.ruined():
			v.flicker(clock)
			_occupy(v, delta)
			continue
		var plenty := Forge.level("folk") if terrain.castle else 0
		if v.side == Squad.GOOD and battle.boon("folk") > 0:
			v.folk += Village.GROWTH * 0.45 * battle.boon("folk") * delta
		v.folk = minf(v.folk + Village.GROWTH * (level["raid"].get("growth", 1.0) if v.side == Squad.EVIL else 1.0 + 0.1 * plenty) * v.vigor() * delta, Village.MAX_FOLK + 14.0 * plenty - 16.0 * battle.boon("oath"))
		_burn(v, delta)
		_occupy(v, delta)
		_train(v, delta)
	battle.posts.assign(villages.filter(func(v: Village) -> bool: return v.side == Squad.GOOD).map(func(v: Village) -> Vector2: return v.post))
	battle.lairs.assign(villages.filter(func(v: Village) -> bool: return v.side == Squad.EVIL).map(func(v: Village) -> Vector2: return v.post))
	battle.targets.assign(villages.filter(func(v: Village) -> bool: return v.side == Squad.EVIL and v.known == Squad.EVIL and v.towered and not v.ruined() and not (v == fort() and level["kind"] == "parley")).map(func(v: Village) -> Vector2: return v.post))
	if terrain.castle:
		for g: Array in Castle.GATES:
			battle.posts.append(g[0])
	if level["kind"] == "escort":
		_convoy(delta)
	_plan_t -= delta
	if _plan_t <= 0.0:
		_plan_t = 1.5
		_lead_waves()
		_lead_allies()
	if not over and not lesson:
		_saboteurs(delta)
	_raid_t -= delta
	if _raid_t <= 0.0:
		_raid_t = level["raid"]["every"]
		_raise_wave()
	for v in villages:
		if v.leader:
			v.leader.hp = minf(v.leader.hp + 6.0 * delta, v.leader.stats["hp"])
		elif v.side == Squad.GOOD and not v.ruined():
			var s := visitor(v)
			if s and s.path.is_empty() and s.foe == null and s.combat_t <= 0.0:
				enter(s, v)
			elif s == null:
				_move_in(v)
	if lesson and not over:
		lesson.step_by(delta)
	elif not over:
		_judge(captain())


## Ungestoerte Angreifer zerstoeren das Dorf nach und nach. Die Horde tut das von selbst,
## eigene Trupps nur auf Befehl. Pioniere reparieren, von allein dauert es lange.
func _burn(v: Village, delta: float) -> void:
	var goal := v.post if v.towered else v.at
	var reach := SMASH if v.towered else v.yard + GUARD
	var force := 0.0
	for s in battle.squads:
		if s.dead or s.fighting or s.ally or s.truce != Squad.NONE or s.pos.distance_to(goal) > reach:
			continue
		if (v.side == Squad.GOOD and s.side == Squad.EVIL) or (v.side == Squad.EVIL and _smashes(s, v)):
			force += float(s.stats.get("siege", s.men * float(s.stats["atk"]))) * SIEGE
			if v.towered:
				s.face(goal, delta)
	v.sally_t = maxf(v.sally_t - delta, 0.0)
	if force > 0.0:
		if v.damage == 0.0 and v.side == Squad.GOOD:
			Sound.play("alarm")
			news.emit(tr("Der Flaggenturm von %s wird angegriffen! Fällt er, verlierst du das Dorf.") % tr(v.title) if v.towered else tr("%s brennt! Vertreibe die Horde. Pioniere können die Häuser reparieren.") % tr(v.title))
		v.damage += force * delta / v.full
		if v.towered and v.side == Squad.EVIL:
			_sally(v)
		if v.ruined():
			_destroy(v)
	elif v.damage > 0.0:
		var crew := battle.squads.filter(func(s: Squad) -> bool: return s.kind == "engineer" and not s.dead and not s.fighting and s.pos.distance_to(goal) < reach).size()
		v.damage = maxf(v.damage - delta * ((0.0 if terrain.rampart else 1.0 / 150.0) + crew / 14.0), 0.0)
	v.flicker(clock)


## Das Lager hinter diesem Pfahlzaun.
func _keep_of(r: Rampart) -> Village:
	for v in villages:
		if v.title == r.place:
			return v
	return fort()


## Testecke: Nach der Eroberung bleibt Zeit zum Reparieren, dann kommt der Gegenangriff.
func _outpost(delta: float) -> void:
	var v := _keep_of(terrain.rampart)
	if phase == "" and v.side == Squad.GOOD:
		phase = "mend"
		timer = level["pause"]
		news.emit(tr("Das Lager gehört euch! Die Horde kommt zurück: Repariert das Tor und schickt Schützen auf den Laufgang."))
	elif phase == "mend":
		timer -= delta
		if timer <= 0.0:
			phase = "guard"
			_storm(level["storm"]["kinds"], level["storm"]["from"])
			news.emit(tr("Die Horde greift an! Haltet den Zaun."))
	elif phase == "guard" and _storm_left() == 0:
		_end(true, tr("Sieg! Der Außenposten hält."))


## Ein Felsen der eigenen Katapulte trifft einen Turm der Horde.
func _batter(p: Vector2, force: float) -> void:
	if terrain.rampart:
		terrain.rampart.smash(p, Squad.GOOD, force)
	for v in villages:
		if v.side != Squad.EVIL or v.ruined() or p.distance_to(v.post) > 5.0 or v.post not in battle.targets:
			continue
		v.damage += force / v.full
		_sally(v)
		if v.ruined():
			_destroy(v)
		v.flicker(clock)


## Wer zum Angriff geschickt wurde oder untaetig daneben steht, reisst den Turm ein.
func _smashes(s: Squad, v: Village) -> bool:
	if s.side != Squad.GOOD or s.stats.has("shy") or s.kind == "hare":
		return s.raze == v and s.stats.has("siege")
	return s.raze == v or (v.towered and not s.hold and s.path.is_empty() and s.foe == null)


## Greift jemand den Turm an, kommt die Besatzung aus dem Dorf.
func _sally(v: Village) -> void:
	if v.sally_t > 0.0 or v.folk < 24.0 or squads_of(Squad.EVIL) >= level["raid"]["cap"]:
		return
	v.sally_t = SALLY
	Sound.play("horde_ruf", v.at, 1.3)
	v.folk -= 24.0
	var s: Squad = spawn.call(_folk(horde_kind(_raids, _raids)), _free_spot(v), 0.0)
	s.home = v.post
	s.go(v.post)
	news.emit(tr("Die Besatzung von %s macht einen Ausfall, um ihren Turm zu retten!") % tr(v.title))


## Der Turm ist gefallen: Das Dorf gehoert niemandem, bis jemand einen neuen baut.
## Im Wellenmodus bleiben von der Eidwacht nur Truemmer.
func _destroy(v: Village) -> void:
	var was := v.side
	Sound.play("turm_faellt")
	if was == Squad.GOOD:
		Sound.play("verloren")
	var lead := leave(v)
	if lead:
		lead.hurt(lead.hp * 0.2)
	v.side = Village.NONE
	if lead:
		# Er schlaegt sich zum naechsten eigenen Dorf durch, sonst zurueck zum Start
		var to := terrain.start
		var free := villages.filter(func(w: Village) -> bool: return w.side == Squad.GOOD and w.leader == null)
		for w: Village in free:
			if to == terrain.start or w.at.distance_to(v.at) < to.distance_to(v.at):
				to = w.at
		lead.order(to)
		lead.flee_t = 8.0
	v.queue.clear()
	v.progress = 0.0
	v.lost = was == Squad.GOOD
	if v.towered:
		v.damage = 0.0
		v.look()
	else:
		v.folk = 0.0
	v.flicker(clock)
	for s in battle.squads:
		if s.raze == v:
			s.raze = null
	if was == Squad.EVIL:
		if level["kind"] == "hold" and not villages.any(func(w: Village) -> bool: return w.side == Squad.EVIL):
			_end(true, tr("Sieg! Kein Hordenlager bedroht die Wacht mehr."))
		else:
			news.emit(tr("Der Turm von %s ist gefallen! Baut jetzt mit Pionieren euren eigenen, dann gehört das Dorf euch.") % tr(v.title))
		return
	if v == fort() and level["kind"] == "waves":
		finish()
	elif v == fort() and level["kind"] == "hold":
		_end(false, tr("Niederlage. Das Lager ist gefallen."))
	elif v == fort() and reclaim:
		_end(false, tr("Niederlage. Die Horde hat die Schartenburg zurückgeholt."))
	elif v == fort() and phase == "guard":
		_end(false, tr("Niederlage. Der Außenposten ist gefallen."))
	elif v == fort() and phase == "defend":
		_end(false, tr("Niederlage. Krummbach ist gefallen."))
	else:
		news.emit(tr("%s ist verloren! Vertreibe die Horde und baue mit Pionieren einen neuen Turm.") % tr(v.title))


func _judge(c: Squad) -> void:
	if c == null:
		if level["kind"] == "waves":
			finish()
		else:
			_end(false, tr("Niederlage. Tarin Wehrfeld ist gefallen."))
		return
	if _paired() and friend() == null:
		_end(false, tr("Niederlage. %s ist gefallen.") % tr(_pal()[1]))
		return
	if level["kind"] == "hold":
		if clock >= level["time"]:
			_end(true, tr("Sieg! Der Bund ist da, die Wacht ist gerettet."))
		return
	if phase == "defend" and _storm_left() == 0:
		_end(true, tr("Sieg! Krummbach steht noch. Pikk: „Wenn du einmal in Not bist, Mensch, dann hör auf unsere Trommeln.“"))
		return


## So schnell waechst ein Flaggenturm. Null, solange Gegner nahe sind oder niemand Ruhe zum Bauen
## hat. In Krummbach wird nicht gebaut, dort redet der Hauptmann am Tor.
func _hoist(v: Village, side: int) -> float:
	var talk: bool = v == fort() and level["kind"] == "parley" and phase == ""
	var foe := Squad.EVIL if side == Squad.GOOD else Squad.GOOD
	if side == Squad.EVIL and (talk or not v.lost):
		return 0.0
	if battle.nearby(v.at if talk else v.post, v.yard + GUARD if talk else 18.0, foe) > 0:
		return 0.0
	var best := 0.0
	for s in battle.squads:
		if s.side != side or s.dead or s.ally or not s.path.is_empty() or s.foe or s.combat_t > 0.0 or s.post or not s.craft.is_empty():
			continue
		if talk:
			if s.kind == "captain" and s.pos.distance_to(v.at) < v.yard + GUARD:
				return 1.0 / 5.0
		elif s.pos.distance_to(v.post) < SMASH:
			if s.kind in ["engineer", "sapper"] and s.skill_t <= 0.0:
				best = FAST
			elif s.kind == "goblin" or (side == Squad.GOOD and s.men > 2 and not s.stats.has("machine") and s.kind != "wagon" and _stranded()):
				best = maxf(best, SLOW)
	return best


## Ohne Pioniere und ohne eigenes Dorf, das welche ausbilden koennte, baut zur Not jeder Trupp.
func _stranded() -> bool:
	return not battle.squads.any(func(s: Squad) -> bool: return s.side == Squad.GOOD and s.kind == "engineer" and not s.dead) and not villages.any(func(v: Village) -> bool: return v.side == Squad.GOOD)


## Pioniere in der Naehe eines freien Turmplatzes gehen von selbst hin.
func _call_crew(v: Village) -> void:
	if battle.nearby(v.post, 20.0, Squad.EVIL) > 0:
		return
	var best: Squad = null
	for s in battle.squads:
		if s.kind != "engineer" or s.dead:
			continue
		var d := s.pos.distance_to(v.post)
		if d < SMASH - 1.0 or (not s.path.is_empty() and s.path[-1].distance_to(v.post) < SMASH):
			return # schon da oder unterwegs
		if d < CALL and s.path.is_empty() and not s.hold and not s.firm and not s.warding() and s.beat.is_empty() and s.foe == null and s.combat_t <= 0.0 and s.craft.is_empty() and s.skill_t <= 0.0 and (best == null or d < best.pos.distance_to(v.post)):
			best = s
	if best:
		best.order(v.post + (best.pos - v.post).normalized() * 5.0)


func _occupy(v: Village, delta: float) -> void:
	if v.side != Village.NONE:
		v.progress = 0.0
		return
	if not (v == fort() and level["kind"] == "parley"):
		_call_crew(v)
	var talk: bool = v == fort() and level["kind"] == "parley" and phase == ""
	var by := Squad.GOOD
	var work := _hoist(v, Squad.GOOD)
	if work <= 0.0:
		by = Squad.EVIL
		work = _hoist(v, Squad.EVIL)
	if work <= 0.0:
		v.progress = maxf(v.progress - delta * 0.1, 0.0)
		return
	if by != v.taker:
		v.progress = 0.0
	if v.progress == 0.0 and by == Squad.GOOD and not talk:
		news.emit(tr("Die Pioniere bauen euren Turm vor %s.") % tr(v.title) if work > SLOW else tr("Deine Trupps bauen euren Turm vor %s. Ohne Pioniere dauert das lange.") % tr(v.title))
	v.taker = by
	v.progress += delta * work
	if v.progress < 1.0:
		return
	v.progress = 0.0
	if talk:
		phase = "parley"
		topic = "pikk"
		parley.emit(topic)
		return
	v.lost = false
	v.damage = 0.0
	v.side = by
	v.look()
	Sound.play("dorf" if by == Squad.GOOD else "verloren")
	if level["kind"] == "hold" and not villages.any(func(w: Village) -> bool: return w.side == Squad.EVIL):
		_end(true, tr("Sieg! Kein Hordenlager bedroht die Wacht mehr."))
	elif v == fort() and level["kind"] == "capture" and by == Squad.GOOD:
		_end(true, tr("Sieg! Die Schartenburg ist gefallen, das Tal ist wieder frei."))
	else:
		news.emit(tr("Eure Flagge weht über %s! Ihr könnt jetzt %d Trupps führen. Ein Anführer in der Nähe zieht ein.") % [tr(v.title), most()])


## Legt fest, woher die naechste Welle kommt, und gibt Zeit zum Aufstellen.
func _prepare(seconds: float) -> void:
	phase = "build"
	timer = seconds
	if terrain.castle:
		for g in terrain.castle.gates:
			g.told = false
		terrain.castle.garrison.refill(battle)
	gates.assign(_ways.slice(0, ways(wave)))
	# Wo der Schwerpunkt liegt, wechselt von Welle zu Welle
	gates.shuffle()
	horde.clear()
	for i in mini(2 + int(wave * 0.6 + wave * wave * 0.13), 18):
		horde.append(horde_kind(i, wave))
	if (wave + 1) % 5 == 0:
		horde.append("ogre")
	# Schanzgoblins stehen am Ende und verteilen sich so auf verschiedene Tore
	for i in (0 if wave < 2 else (1 if wave < 5 else (2 if wave < 8 else 3))):
		horde.append("sapper")


## Drei Wellen durch ein Tor, drei durch zwei, danach durch alle.
static func ways(n: int) -> int:
	return clampi(1 + n / 3, 1, 3)


## Wie viele Trupps durch das i-te angegriffene Tor kommen.
func _share(i: int) -> int:
	return (horde.size() - i + gates.size() - 1) / gates.size()


## Der Spieler ruft die Welle vorzeitig.
func call_wave() -> void:
	if phase == "build":
		Sound.play("horn")
		timer = 0.0


func _waves(delta: float) -> void:
	timer -= delta
	if terrain.castle:
		var fell := terrain.castle.step(delta, battle)
		if fell:
			news.emit(tr("%s ist zerschlagen! Haltet die Bresche, Pioniere können es wieder aufrichten.") % tr(fell.title))
		for g in terrain.castle.gates:
			if g.hp < g.full * 0.45 and g.harried > 0.0 and not g.broken and not g.told:
				g.told = true
				news.emit(tr("%s hält nicht mehr lange! Schicke Pioniere zum Reparieren oder wage einen Ausfall.") % tr(g.title))
		terrain.castle.warn(gates if phase == "build" or clock - _begun < 25.0 else ([] as Array[Dictionary]), clock)
	if phase == "build":
		if timer <= 0.0:
			_launch()
		return
	if phase != "fight":
		return
	for s in battle.squads:
		# Feldscher
		if s.side == Squad.GOOD and battle.boon("medic") > 0 and s.combat_t <= 0.0 and terrain.castle.inside(s.pos):
			s.heal(3.0 * battle.boon("medic") * delta)
	if squads_of(Squad.EVIL) > 0:
		return
	wave += 1
	Lang.mark_wave(wave)
	gained = Forge.earn(wave, run)
	earned += gained
	fort().folk += 10.0 * battle.boon("militia")
	terrain.castle.patch(0.5 * battle.boon("mason"))
	if wave == level["waves"]:
		won = true
		Lang.mark_won(Levels.current)
	phase = "boon"
	offered = Boons.offer(battle.boons, squads_of(Squad.GOOD) < most(), Boons.need(self))
	reward.emit(offered)


## Jeder dritte Trupp schiesst. Bei den uebrigen kommt mit jeder Welle ab der dritten
## ein weiteres Volk dazu, bis das bunte Heer des Daemonenfuersten beisammen ist.
static func horde_kind(i: int, age: int) -> String:
	if i % 3 == 2:
		return "darkelf"
	var folk: Array[String] = ["goblin", "orc", "imp", "undead"]
	return folk[(i - i / 3 + age) % clampi(age, 1, folk.size())]


## Im Flusstal gibt es nur Goblins und Orks, dort schiessen die Schleuderer.
func _folk(kind: String) -> String:
	return {"darkelf": "slinger", "undead": "orc", "imp": "toad"}.get(kind, kind) if level["kind"] == "reclaim" else kind


func _launch() -> void:
	phase = "fight"
	lit = true
	Sound.play("horn_horde")
	_begun = clock
	var tough := 1.0 + 0.08 * wave + 0.053 * wave * wave
	var kinds := horde
	var boss := "ogre" in kinds
	for i in kinds.size():
		var g: Dictionary = gates[i % gates.size()]
		var to_camp: Vector2 = (fort().at - g["at"]).normalized()
		var lane := i / gates.size()
		var at: Vector2 = g["at"] + to_camp.orthogonal() * ((lane % 3) - 1) * 9.0 - to_camp * (lane / 3) * 8.0
		if not terrain.walkable(at):
			at = g["at"]
		var s: Squad = spawn.call(kinds[i], at, atan2(to_camp.x, to_camp.y))
		s.wave = true
		s.toughen(tough)
		if kinds[i] == "ogre":
			s.trait_name = "iron" if (wave + 1) % 10 == 5 else "roar"
	if boss:
		Sound.play("oger")
		news.emit(tr("Ein steinhäutiger Oger führt sie an. Pfeile richten bei ihm wenig aus.") if (wave + 1) % 10 == 5 else tr("Ein brüllender Oger treibt sie an. Feinde in seiner Nähe schlagen härter zu."))
	else:
		news.emit(tr("Die Horde greift an!"))


func pick(id: String) -> void:
	if phase != "boon" or id not in offered:
		return
	Sound.play("belohnung")
	if id == "cohort":
		spawn.call("dwarf", _free_spot(fort()), PI)
	else:
		battle.boons[id] = battle.boon(id) + 1
		terrain.castle.gain(id, battle)
	_prepare(30.0 if wave > 0 else 40.0)
	if wave > 0 and ways(wave) > ways(wave - 1):
		news.emit(tr("Achtung, ein weiteres Tor wird angegriffen: %s! Teile deine Truppen auf.") % tr(_ways[ways(wave) - 1]["name"]))
	else:
		news.emit(tr("Stelle deine Truppen auf. Das Horn ruft die nächste Welle früher."))


## Ende der Runde: Lager gefallen oder nach Welle zehn freiwillig aufgehoert.
func finish() -> void:
	var text := tr("Sieg! %d Wellen überstanden. Bestwert: %d") if won else tr("Das Lager ist gefallen. %d Wellen überstanden. Bestwert: %d")
	_end(won, text % [wave, maxi(wave, Lang.best_wave())] + " " + tr("%d Eidfunken verdient.") % earned)


## Die Wagen folgen der Strasse, halten Abstand und warten, solange Feinde nahe sind.
func _convoy(delta: float) -> void:
	_convoy_t -= delta
	if _convoy_t > 0.0:
		return
	_convoy_t = 0.4
	wagons = wagons.filter(func(w: Squad) -> bool: return is_instance_valid(w) and not w.dead)
	if wagons.size() < 2:
		_end(false, tr("Niederlage. Zu viele Kristallwagen sind verloren."))
		return
	var road: Array = level["roads"][0]
	var arrived := 0
	for i in wagons.size():
		var w := wagons[i]
		var next: int = w.get_meta("next")
		if next < road.size() and w.pos.distance_to(road[next]) < 4.0 + terrain.yard(road[next]).z + (i * 5.0 if next == road.size() - 1 else 0.0):
			next += 1
			w.set_meta("next", next)
			w.path.clear()
		# Wer hinter einem geparkten Wagen ansteht, ist ebenfalls am Ziel
		if next == road.size() - 1 and i > 0 and wagons[i - 1].get_meta("next") >= road.size() and wagons[i - 1].pos.distance_to(w.pos) < 9.0:
			next += 1
			w.set_meta("next", next)
		if next >= road.size():
			arrived += 1
			w.path.clear()
			continue
		var danger := battle.squads.any(func(s: Squad) -> bool: return s.side == Squad.EVIL and s.seen and s.pos.distance_to(w.pos) < 27.0)
		var crowded := i > 0 and wagons[i - 1].pos.distance_to(w.pos) < 7.5
		if clock < 20.0 or danger or crowded:
			w.path.clear()
		elif w.path.is_empty():
			w.go(road[next])
	if arrived == wagons.size():
		_end(true, tr("Sieg! Die Kristalle sind da, der Wachturm leuchtet wieder."))


## Steht eure Bruecke eine Weile, schickt die Horde einen Trupp, der sie einreisst.
## Stehen eigene Trupps davor, muss er sich erst durchkaempfen.
func _saboteurs(delta: float) -> void:
	for i in terrain.bridges.size():
		var b := terrain.bridges[i]
		var gang := battle.squads.filter(func(s: Squad) -> bool: return not s.dead and s.side == Squad.EVIL and s.has_meta("wreck") and s.get_meta("wreck") == i)
		if not b.whole():
			for s: Squad in gang:
				s.remove_meta("wreck")
				s.wave = true # danach zieht er weiter wie jeder Angreifer
			continue
		for s: Squad in gang:
			var to := b.bench(s.pos)
			if s.foe == null and s.combat_t <= 0.0 and s.path.is_empty() and s.pos.distance_to(to) > 3.0:
				s.pace = 0.85
				s.go(to)
			if b.harm > 0.0 and s.work != "" and not s.has_meta("told"):
				s.set_meta("told", true)
				Sound.play("alarm")
				news.emit(tr("Die Horde reißt eure Brücke ein!"))
		if b.stood < WRECK or not gang.is_empty():
			continue
		_wreck_t -= delta
		if _wreck_t > 0.0:
			continue
		var nests := villages.filter(func(v: Village) -> bool: return v.side == Squad.EVIL and not v.ruined() and v.folk >= 24.0)
		if nests.is_empty() or squads_of(Squad.EVIL) >= level["raid"]["cap"]:
			_wreck_t = 20.0
			continue
		nests.sort_custom(func(x: Village, y: Village) -> bool: return x.at.distance_to(b.at) < y.at.distance_to(b.at))
		_wreck_t = WRECK * 1.6
		nests[0].folk -= 24.0
		var s: Squad = spawn.call("orc" if _raids > 3 else "goblin", _free_spot(nests[0]), 0.0)
		s.set_meta("wreck", i)
		s.pace = 0.85
		s.go(b.bench(s.pos))
		news.emit(tr("Ein Trupp der Horde ist unterwegs, um eure Brücke einzureißen. Bewacht sie!"))


func _raise_wave() -> void:
	var fresh := 0
	var want: int = 1 if _raids < 1 else level["raid"]["squads"] + int(_raids >= 6)
	for v in villages:
		if v.side != Squad.EVIL or fresh >= want or squads_of(Squad.EVIL) >= level["raid"]["cap"]:
			continue
		var kind := _folk(horde_kind(_raids + fresh, _raids))
		if v.folk < 24.0:
			continue
		v.folk -= 24.0
		var s: Squad = spawn.call(kind, _free_spot(v), -PI / 2.0)
		s.wave = true
		fresh += 1
	_raids += 1


func _lead_waves() -> void:
	for s in battle.squads:
		if not s.wave or s.dead or s.foe or s.rout_t > 0.0 or s.chasing or s.combat_t > 0.0 or battle.crafts.lead(s):
			continue
		var best := Vector2.INF
		if relief:
			best = relief.prey(s)
			if best != Vector2.INF:
				if s.home.distance_to(best) > 6.0:
					s.pace = 0.85
					s.go(best)
				continue
		if tally:
			if not s.has_meta("aim") or not villages.any(func(v: Village) -> bool: return v.side == Squad.GOOD and v.post == s.get_meta("aim")) or not terrain.linked(s.pos, s.get_meta("aim")):
				s.set_meta("aim", tally.thinnest(s.pos))
			best = s.get_meta("aim")
			if best != Vector2.INF and s.home.distance_to(best) > 1.0:
				s.pace = 0.75
				s.go(best)
			continue
		if duel and duel.stage == Duel.LAST:
			best = duel.prey(s.pos)
			if best != Vector2.INF and s.home.distance_to(best) > 6.0:
				s.pace = 0.8
				s.go(best)
			continue
		for v in villages:
			if v.side == Squad.GOOD and (best == Vector2.INF or s.pos.distance_to(v.post) < s.pos.distance_to(best)):
				best = v.post
			if v.lost and s.kind == "goblin" and s.pos.distance_to(v.post) < 30.0:
				best = v.post # erst den eigenen Turm bauen
				break
		# Der Tross ist die lohnendere Beute
		for w in wagons:
			if s.pos.distance_to(w.pos) < 90.0 or best == Vector2.INF:
				best = w.pos
				break
		if best != Vector2.INF and s.home.distance_to(best) > 1.0:
			s.pace = 0.75
			s.go(best)


func _end(win: bool, text: String) -> void:
	over = true
	won = win
	ended.emit(win, text)

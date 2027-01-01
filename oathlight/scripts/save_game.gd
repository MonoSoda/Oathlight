class_name SaveGame
extends RefCounted
## Spielstaende. Trupps, Doerfer, Tuerme, Spaehtiere, Mission und Kampf werden Feld fuer Feld gesichert.
## Verweise untereinander stehen als Kennung in der Datei, etwa {"@": "s3"} fuer den vierten Trupp.
## Neue Felder dieser Klassen kommen von selbst mit. Neue Arten von Objekten gehoeren in _ids und apply.

const FORMAT := 2 # 2: groessere Karten, aeltere Staende passen nicht mehr
const SLOTS: Array[String] = ["1", "2", "3"]
const AUTO := "auto" # wird beim Verlassen der App geschrieben
# Was sich aus dem Aufbau ergibt oder nur der Darstellung dient
const SKIP := {
	"Squad": ["_buf", "_disc_buf", "selected", "kind", "_settled", "_crouch", "behind"],
	"Village": ["_posts", "_roofs", "_flames", "_shine", "title", "at", "yard", "position", "_grown", "post", "towered", "_pennants", "_towers", "_look", "_huts", "_hut_kits", "camp"],
	"Outpost": ["at", "_t"],
	"Critter": ["kind", "_wings"],
	"Mission": ["level", "villages", "hunt", "tally", "duel", "thunder", "moor", "relief", "reclaim"],
	"Reclaim": ["mission", "at", "_grown", "lurk", "plight"],
	"Lurk": ["mission", "_flock"],
	"Plight": ["mission"],
	"Relief": ["mission", "fires", "_shut", "_gate", "_rings", "_flame", "_t"],
	"Gate": ["at", "out", "across", "title", "_leaves", "_cracks", "_wreck", "_pool", "_flames", "_shake", "rustic"],
	"Hunt": ["mission", "bowls", "_puff"],
	"Duel": ["mission", "_sign", "_fill"],
	"Moor": ["mission", "lamps", "_banks", "_dark", "_veil", "_sign", "_shut", "_r", "_puff", "_wisps"],
	"Thunder": ["mission", "pillars", "_bolt", "_glow", "_ring", "_luck"],
	"Tally": ["mission", "cage"],
	"Sluice": ["at", "title", "arms", "says", "first", "_t", "_wheel", "_spin"],
	"Cage": ["at", "_bars"],
	"Brazier": ["at", "title", "_flames", "_glow", "_grown", "_t", "lamp"],
	"Site": ["at", "gate", "node", "arm", "field", "rise", "open", "cells"],
	"Battle": ["_arrows", "critters", "eye", "fires", "dark", "smith", "muse", "guide", "flare"],
}

static var pending := {} # wird nach dem Wechsel der Karte eingespielt
static var _ids := {}


static func _file(slot: String) -> String:
	return "user://spielstand_%s.sav" % slot


## Kopf eines Spielstands fuer die Liste oder leer.
static func head(slot: String) -> Dictionary:
	var f := FileAccess.open(_file(slot), FileAccess.READ)
	if f == null:
		return {}
	return _head_of(f)


static func _head_of(f: FileAccess) -> Dictionary:
	if f.get_length() < 8:
		return {}
	var h: Variant = f.get_var()
	if h is not Dictionary or h.get("format") != FORMAT or h.get("level", -1) not in range(Levels.LIST.size()):
		return {}
	return h


## Raeumt Staende aus aelteren Versionen weg, die auf die heutigen Karten nicht mehr passen.
static func sweep() -> void:
	for slot: String in SLOTS + [AUTO]:
		var f := FileAccess.open(_file(slot), FileAccess.READ)
		if f == null or f.get_length() < 8:
			continue
		var h: Variant = f.get_var()
		f.close()
		if h is Dictionary and h.get("format") is int and h["format"] < FORMAT:
			DirAccess.remove_absolute(_file(slot))


static func any() -> bool:
	return (SLOTS + [AUTO]).any(func(slot: String) -> bool: return not head(slot).is_empty())


## Liefert {"head", "body"} oder leer, wenn sich der Spielstand nicht lesen laesst.
static func read(slot: String) -> Dictionary:
	var f := FileAccess.open(_file(slot), FileAccess.READ)
	if f == null:
		return {}
	var h := _head_of(f)
	if h.is_empty():
		return {}
	var body: Variant = f.get_var()
	return {"head": h, "body": body} if body is Dictionary and body.has("mission") else {}


## Schreibt erst daneben und tauscht dann, damit ein Abbruch den alten Stand nicht zerstoert.
static func write(slot: String, m: Node) -> bool:
	var mission: Mission = m.mission
	var h := {"format": FORMAT, "level": Levels.current, "clock": mission.clock, "wave": mission.wave, "when": Time.get_unix_time_from_system()}
	var f := FileAccess.open(_file(slot) + ".neu", FileAccess.WRITE)
	if f == null:
		return false
	f.store_var(h)
	f.store_var(_collect(m))
	var fine := f.get_error() == OK
	f.close()
	return fine and DirAccess.rename_absolute(_file(slot) + ".neu", _file(slot)) == OK


## Tortuerme eines Aussenpostens. Sie stehen fest, gesichert wird nur, wer oben ist.
static func _nests(m: Node) -> Array:
	return m.terrain.rampart.nests if m.terrain.rampart else []


static func _collect(m: Node) -> Dictionary:
	var battle: Battle = m.battle
	var squads: Array = m.squads.filter(func(s: Squad) -> bool: return not s.dead)
	_ids = {}
	var castle: Castle = m.terrain.castle
	var gates: Array = m.terrain.gates()
	var sites: Array = castle.works.sites if castle else []
	for set: Array in [["s", squads], ["v", m.mission.villages], ["o", battle.outposts], ["c", battle.critters], ["g", gates], ["w", sites], ["n", _nests(m)]]:
		for i in set[1].size():
			_ids[set[1][i]] = set[0] + str(i)
	var out := {
		"squads": squads.map(func(s: Squad) -> Dictionary: return {"kind": s.kind, "f": _fields(s, "Squad")}),
		"villages": m.mission.villages.map(func(v: Village) -> Dictionary: return {"title": v.title, "f": _fields(v, "Village")}),
		"outposts": battle.outposts.map(func(o: Outpost) -> Dictionary: return {"at": o.at, "f": _fields(o, "Outpost")}),
		"critters": battle.critters.map(func(c: Critter) -> Dictionary: return {"kind": c.kind, "keeper": _pack(c.keeper), "f": _fields(c, "Critter")}),
		"gates": gates.map(func(g: Gate) -> Dictionary: return {"f": _fields(g, "Gate")}),
		"sites": sites.map(func(s: Works.Site) -> Dictionary: return {"f": _fields(s, "Site")}),
		"bridges": m.terrain.bridges.map(func(b: Bridge) -> float: return b.left),
		"spans": m.terrain.bridges.map(func(b: Bridge) -> Array: return [b.harm, b.stood]),
		"hunt": _fields(m.mission.hunt, "Hunt") if m.mission.hunt else {},
		"tally": _fields(m.mission.tally, "Tally") if m.mission.tally else {},
		"duel": _fields(m.mission.duel, "Duel") if m.mission.duel else {},
		"thunder": _fields(m.mission.thunder, "Thunder") if m.mission.thunder else {},
		"moor": _fields(m.mission.moor, "Moor") if m.mission.moor else {},
		"relief": _fields(m.mission.relief, "Relief") if m.mission.relief else {},
		"reclaim": _fields(m.mission.reclaim, "Reclaim") if m.mission.reclaim else {},
		"lurk": _fields(m.mission.reclaim.lurk, "Lurk") if m.mission.reclaim else {},
		"plight": _fields(m.mission.reclaim.plight, "Plight") if m.mission.reclaim else {},
		"cage": _fields(m.mission.tally.cage, "Cage") if m.mission.tally else {},
		"sluices": m.terrain.lava.sluices.map(func(s: Sluice) -> Dictionary: return _fields(s, "Sluice")) if m.terrain.lava else [],
		"bowls": battle.fires.map(func(b: Brazier) -> Dictionary: return _fields(b, "Brazier")),
		"mission": _fields(m.mission, "Mission"),
		"battle": _fields(battle, "Battle"),
		"groups": _pack(m.groups),
		"day": m.daylight.clock,
		"weather": m.weather.clock,
		"target": m.cam.target,
		"dist": m.cam.dist,
	}
	_ids = {}
	return out


static func _fields(o: Object, type: String) -> Dictionary:
	var out := {}
	for p in o.get_property_list():
		if not p["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE or p["name"] in SKIP[type]:
			continue
		var value: Variant = o.get(p["name"])
		if value is Object and value not in _ids or typeof(value) in [TYPE_CALLABLE, TYPE_NIL, TYPE_RID, TYPE_SIGNAL]:
			continue
		out[p["name"]] = _pack(value)
	var extra := {}
	for key in o.get_meta_list():
		extra[key] = _pack(o.get_meta(key))
	if not extra.is_empty():
		out["@meta"] = extra
	return out


static func _pack(value: Variant) -> Variant:
	if value is Object:
		return {"@": _ids.get(value, "")}
	if value is Array:
		return value.map(_pack)
	if value is Dictionary:
		var out := {}
		for key: Variant in value:
			out[key] = _pack(value[key])
		return out
	return null if typeof(value) in [TYPE_OBJECT, TYPE_CALLABLE] else value


static func _open(value: Variant) -> Variant:
	if value is Array:
		# Verweise auf Gefallene fallen weg
		return value.map(_open).filter(func(v: Variant) -> bool: return v != null)
	if value is Dictionary:
		if value.has("@"):
			return _ids.get(value["@"])
		var out := {}
		for key: Variant in value:
			out[key] = _open(value[key])
		return out
	return value


static func _restore(o: Object, data: Dictionary) -> void:
	for key: String in data:
		if key == "@meta":
			for name: String in data[key]:
				o.set_meta(name, _open(data[key][name]))
			continue
		if key not in o:
			continue # Feld gibt es nicht mehr
		var value: Variant = _open(data[key])
		var now: Variant = o.get(key)
		if now is Array and value is Array:
			now.assign(value) # behaelt den Typ der Liste
		else:
			o.set(key, value)


## Ersetzt das frisch gestartete Spiel auf derselben Karte durch den gesicherten Stand.
static func apply(m: Node, body: Dictionary) -> void:
	var battle: Battle = m.battle
	var mission: Mission = m.mission
	if not body["mission"].has("picks"):
		mission.picks.clear() # Stand aus der Zeit vor der Truppenwahl
	for s: Squad in m.squads:
		s.queue_free()
	m.squads.clear()
	battle.clear()
	_ids = {}
	for i in body["villages"].size():
		for v in mission.villages:
			if v.title == body["villages"][i]["title"]:
				_ids["v%d" % i] = v
				v.leader = null
	for i in body["squads"].size():
		var d: Dictionary = body["squads"][i]
		_ids["s%d" % i] = m._spawn(d["kind"], d["f"]["pos"], d["f"]["yaw"])
	for i in body["outposts"].size():
		var o := Outpost.new()
		battle.add_child(o)
		o.setup(m.terrain, body["outposts"][i]["at"])
		_ids["o%d" % i] = o
	for i in body["critters"].size():
		var d: Dictionary = body["critters"][i]
		var keeper: Variant = _open(d["keeper"])
		if keeper:
			_ids["c%d" % i] = battle.critter(keeper, d["kind"])
	var castle: Castle = m.terrain.castle
	for i in _nests(m).size():
		_ids["n%d" % i] = _nests(m)[i]
		_nests(m)[i].crew = null
	for i in m.terrain.gates().size():
		_ids["g%d" % i] = m.terrain.gates()[i]
	if castle:
		for i in castle.works.sites.size():
			_ids["w%d" % i] = castle.works.sites[i]
		castle.works.reset()
	for set: Array in [["s", "squads"], ["v", "villages"], ["o", "outposts"], ["c", "critters"], ["g", "gates"], ["w", "sites"]]:
		for i in body.get(set[1], []).size():
			if _ids.has(set[0] + str(i)):
				_restore(_ids[set[0] + str(i)], body[set[1]][i]["f"])
	_restore(mission, body["mission"])
	_restore(battle, body["battle"])
	if mission.hunt:
		_restore(mission.hunt, body["hunt"])
		for i in battle.fires.size():
			_restore(battle.fires[i], body["bowls"][i])
		mission.hunt.restored()
	if mission.moor:
		_restore(mission.moor, body["moor"])
		for i in battle.fires.size():
			_restore(battle.fires[i], body["bowls"][i])
		mission.moor.restored()
	if mission.relief:
		_restore(mission.relief, body["relief"])
		for i in battle.fires.size():
			_restore(battle.fires[i], body["bowls"][i])
		mission.relief.restored()
	if mission.reclaim:
		_restore(mission.reclaim, body["reclaim"])
		_restore(mission.reclaim.lurk, body.get("lurk", {}))
		_restore(mission.reclaim.plight, body.get("plight", {"stage": Plight.DONE, "freed": true}))
		mission.reclaim.restored()
	if mission.tally:
		_restore(mission.tally, body["tally"])
		_restore(mission.tally.cage, body["cage"])
		for i in m.terrain.lava.sluices.size():
			_restore(m.terrain.lava.sluices[i], body["sluices"][i])
		mission.tally.restored()
	if mission.duel:
		_restore(mission.duel, body["duel"])
		_restore(mission.thunder, body["thunder"])
		mission.duel.restored()
		mission.thunder.restored()
	for s: Squad in m.squads:
		s.restored()
		Squad._bands = maxi(Squad._bands, s.band)
	if castle:
		Boons.tidy(mission)
		castle.restored(battle)
	for s: Squad in m.squads:
		if s.post and s.post.fixed:
			s.post.crew = s
	if m.terrain.rampart:
		m.terrain.rampart.claim(m.terrain.rampart.gates[0].side)
		for g: Gate in m.terrain.rampart.gates:
			g._look()
	for i in mini(body.get("bridges", []).size(), m.terrain.bridges.size()):
		m.terrain.bridges[i].set_left(body["bridges"][i])
		if body.has("spans"):
			m.terrain.bridges[i].harm = body["spans"][i][0]
			m.terrain.bridges[i].stood = body["spans"][i][1]
	for v in mission.villages:
		v._cloth.set_shader_parameter("tint", Village.COLORS[v.known])
		v.flicker(mission.clock)
	for i in 3:
		m.groups[i] = _open(body["groups"][i])
	m.daylight.clock = body["day"]
	m.daylight.step(0.0)
	m.weather.clock = body["weather"]
	m.cam.look_to(Vector2(body["target"].x, body["target"].z) if body["target"] is Vector3 else body["target"])
	m.cam.dist = body["dist"]
	_ids = {}

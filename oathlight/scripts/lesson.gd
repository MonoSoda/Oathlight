class_name Lesson
extends Node
## Die Uebung: Falk zeigt Schritt fuer Schritt, wie man spielt. Verlieren kann man hier nicht.
## Jeder Schritt endet von selbst, sobald er geschafft ist, oder mit "Überspringen".

signal changed
signal praised

const PAUSE := 1.1 # so lange steht das Lob, bevor es weitergeht
const PARTS: Array[String] = ["Umsehen", "Marschieren", "Angreifen", "Hinterhalt", "Dorf einnehmen", "Ausbilden", "Bauen", "Befehle", "Heilen", "Der Angriff"]
const FLAG := Vector2(3, 53) * Levels.GROW
const LAIR := Vector2(4, 30) * Levels.GROW
const WOOD := Vector2(-26, 16) * Levels.GROW
const BEAT := Vector2(20, -44) * Levels.GROW # Ende der Patrouille
const PASS := Vector2(12, -6) * Levels.GROW
const HOME := "Haselfeld"
const TEAM: Array[String] = ["guard", "hunter", "spear"]

# Kennung, Abschnitt, Text
const STEPS: Array = [
	["look", 0, "Willkommen! Ich bin Falk, der Bote. Wische mit einem Finger über die Karte und sieh dich um."],
	["zoom", 0, "Ziehe zwei Finger auseinander oder zusammen. So holst du das Bild näher heran oder weiter weg."],
	["pick", 1, "Tippe deine Schildträger an. Der Ring zeigt, wer ausgewählt ist."],
	["march", 1, "Tippe jetzt auf den goldenen Kreis. Dorthin marschieren sie. Mit einem Doppeltipp rennen sie."],
	["all", 2, "Der Knopf „Alle“ wählt jeden Trupp aus, den du gerade im Bild siehst. Drücke ihn."],
	["strike", 2, "Weiter vorn stehen Goblins. Folge dem Pfeil und tippe sie an, dann greifen alle ausgewählten Trupps an."],
	["hide", 3, "Im Wald sieht euch der Feind nicht. Wähle „Alle“ und tippe in den Wald."],
	["ambush", 3, "Still! Orks kommen den Weg herunter. Lass sie nah heran und tippe sie dann an. Aus dem Versteck trefft ihr viel härter."],
	["claim", 4, "Ich habe Pioniere mitgebracht. Wähle „Alle“ und tippe auf das Dorf Haselfeld. Die Pioniere bauen davor euren Turm."],
	["enter", 4, "Haselfeld gehört euch! Jetzt braucht es einen Anführer. Wähle Tarin und tippe auf das Dorf."],
	["open", 5, "Tarin ist im Dorf. Tippe auf Haselfeld, um Truppen auszubilden."],
	["train", 5, "Bilde Speerträger aus. Die Zahl zeigt, wie viele Bewohner das kostet. Mit jedem weiteren Dorf darfst du drei Trupps mehr führen."],
	["leave", 5, "Gleich sind sie fertig. Hole Tarin mit „Dorf verlassen“ wieder heraus, dann kann er mitkämpfen."],
	["build", 6, "Pioniere bauen auch Schützentürme, Katapulte und Rammböcke. Wähle sie und drücke „Bauen“."],
	["wall", 7, "Jede Truppe kann etwas Besonderes. Wähle nur die Schildträger und drücke „Schildwall“."],
	["firm", 7, "Mit „Halten“ bleibt ein Trupp fest stehen und läuft keinem Feind nach. Wähle die Schildträger und drücke „Halten“."],
	["ward", 7, "Sie können auch jemanden beschützen. Drücke „Verteidigen“ und tippe auf Haselfeld. Sie warten hier und eilen hin, sobald Gefahr droht."],
	["patrol", 7, "Jetzt die Jäger: Wähle sie, drücke „Patrouille“ und tippe auf den goldenen Kreis. Sie gehen dann hin und her und greifen Feinde unterwegs an."],
	["mend", 8, "Die Leiste über den Schildträgern ist gelb, sie sind verletzt. Erst im Roten fallen Leute. Wähle den Heiler und drücke „Lichtkreis“."],
	["storm", 9, "Die Horde kommt von Norden! Haltet Haselfeld und zeigt, was ihr gelernt habt."],
]

var main: Node
var step := 0
var good := 0.0 # Lob steht noch so lange
var _m: Mission
var _t := 0.0
var _from := Vector3.ZERO
var _all := false # Knopf "Alle" gedrueckt
var _built := 0 # Schuetzentuerme zu Beginn des Schritts
var _foes: Array[Squad] = []


func setup(m: Mission) -> void:
	_m = m


func start() -> void:
	step = 0
	good = 0.0
	_foes.clear()
	_begin()


func id() -> String:
	return STEPS[step][0]


func part() -> int:
	return STEPS[step][1]


func text() -> String:
	if id() == "zoom" and not OS.has_feature("mobile"):
		return tr("Drehe am Mausrad. So holst du das Bild näher heran oder weiter weg.")
	if id() == "build" and main and main.builder.placing():
		return tr("Tippe auf die Karte, um den Platz zu wählen. Grün heißt, hier geht es. Dann drücke „Bauen“ auf der Tafel.")
	return tr(STEPS[step][2])


func home() -> Village:
	return _m.villages[0]


## Der eigene Trupp dieser Art, auch wenn es mehrere gibt.
func own(kind: String) -> Squad:
	for s in _m.battle.squads:
		if s.kind == kind and s.side == Squad.GOOD and not s.dead:
			return s
	return null


func foe() -> Squad:
	for s in _foes:
		if is_instance_valid(s) and not s.dead:
			return s
	return null


func pressed_all() -> void:
	_all = true


func _begin() -> void:
	_t = 0.0
	_all = false
	_from = Vector3.INF
	_refill()
	_built = _m.battle.outposts.size()
	if id() in ["strike", "hide", "claim", "mend"]:
		_close_up()
	match id():
		"strike":
			_foe("goblin", LAIR, 13)
		"hide", "wall", "build", "patrol":
			if main:
				main.aiming = ""
				main._choose([])
			if id() == "build" and own("engineer") == null:
				_m.spawn.call("engineer", _m._free_near(home().post + Vector2(0, 14)), PI)
		"mend":
			if own("healer") == null:
				_m.spawn.call("healer", _m._free_near(own("guard").pos + Vector2(7, 5)), PI)
			_wound()
		"ambush":
			var s := _foe("orc", PASS, 11)
			s.pace = 0.8
			s.go(_edge())
		"claim":
			if own("engineer") == null:
				_m.spawn.call("engineer", _m._free_near(_lead().pos + Vector2(0, 12)), PI)
		"storm":
			var post := home().post
			for g: Array in [["goblin", Vector2(-10, -72), 16], ["orc", Vector2(4, -76), 10], ["darkelf", Vector2(16, -72), 8]]:
				var s := _foe(g[0], g[1] * Levels.GROW, g[2])
				s.charge_on(post)
	changed.emit()


## Die Orks gehen auf das Versteck zu und bleiben so nah stehen, dass man sie sieht und
## selbst noch unentdeckt ist. Naeher schiessen die Jaeger von allein.
func _edge() -> Vector2:
	var near := own("guard")
	var bow := own("hunter")
	if bow and bow.pos.distance_to(PASS) < near.pos.distance_to(PASS):
		near = bow
	return near.pos + (PASS - near.pos).normalized() * 21.0


func _foe(kind: String, at: Vector2, men: int) -> Squad:
	var s: Squad = _m.spawn.call(kind, _m._free_near(at), 0.0)
	s.men = men
	s.hp = s.cap()
	s.restored()
	_foes.append(s)
	return s


## Gelbe Leiste, bis der Lichtkreis brennt. Sonst haette der Heiler sie schon von allein geheilt.
func _wound() -> void:
	var s := own("guard")
	if s:
		s.hp = minf(s.hp, s.cap() * 0.55)


func _lead() -> Squad:
	return _m.captain()


## Niemand bleibt hier ohne Truppen: Gefallene ersetzt Falk, Tarin steht immer wieder auf.
func _refill() -> void:
	var at: Vector2 = _m.terrain.start
	if _lead() == null:
		_m.spawn.call("captain", at, PI)
	at = _lead().pos if _lead().inside == null else home().post
	for kind: String in ["guard", "hunter"]:
		var s := own(kind)
		if s == null:
			_m.spawn.call(kind, _m._free_near(at + Vector2(-8 if kind == "guard" else 8, 10)), PI)
		else:
			s.revive(99)
			s.heal(9999.0)


## Wer ausserhalb des Bildes zurueckblieb, schliesst zu den Schildtraegern auf.
func _close_up() -> void:
	var mid := own("guard").pos
	for s in _m.battle.squads.duplicate():
		if s.side == Squad.GOOD and s.kind != "guard" and s.pos.distance_to(mid) > 16.0:
			s.order(_m._free_near(mid + (s.pos - mid).normalized() * 10.0))


func step_by(delta: float) -> void:
	if _from == Vector3.INF:
		_from = Vector3(main.cam.target.x, main.cam.target.z, main.cam.dist)
	var c := _lead()
	if c == null:
		_refill()
	elif c.inside == null:
		c.hp = maxf(c.hp, c.stats["hp"] * 0.4)
	for s in _foes:
		if is_instance_valid(s):
			s.spotted_t = 1.0 # auch im Wald zu sehen, sonst verlieren Anfaenger ihr Ziel
	if good > 0.0:
		good -= delta
		if good <= 0.0:
			_next()
		return
	_t += delta
	if _t > 0.8 and _done():
		good = PAUSE
		praised.emit()
		Sound.play("fertig")
		return
	if id() == "claim" and own("engineer") == null and home().side != Squad.GOOD:
		_m.spawn.call("engineer", _m._free_near(_lead().pos + Vector2(0, 12)), PI)
	if id() == "mend":
		_wound()
	if id() in ["strike", "ambush", "storm"] and own("guard") == null and own("hunter") == null:
		_refill()


func _done() -> bool:
	var chosen: Array[Squad] = []
	chosen.assign(main.chosen if main else [])
	match id():
		"look":
			return Vector2(main.cam.target.x, main.cam.target.z).distance_to(Vector2(_from.x, _from.y)) > 9.0 and main.cam._touch.is_empty()
		"zoom":
			return absf(main.cam.dist / _from.z - 1.0) > 0.15 and main.cam._touch.is_empty()
		"pick":
			return chosen.any(func(s: Squad) -> bool: return s.kind == "guard")
		"march":
			return _m.battle.squads.any(func(s: Squad) -> bool: return s.side == Squad.GOOD and s.pos.distance_to(FLAG) < 6.0)
		"all":
			return _all and not chosen.is_empty()
		"strike", "ambush", "storm":
			return foe() == null
		"hide":
			return _m.battle.squads.filter(func(s: Squad) -> bool: return s.kind in ["guard", "hunter"] and s.hidden and s.path.is_empty()).size() >= 2
		"claim":
			return home().side == Squad.GOOD
		"enter":
			return home().leader != null
		"open":
			return main.camp == home() and home().leader != null
		"train":
			return not home().queue.is_empty() or own("spear") != null
		"leave":
			return home().leader == null and own("captain") != null
		"wall":
			var s := own("guard")
			return s != null and s.skill_t > 0.0
		"build":
			var crew := own("engineer")
			return _m.battle.outposts.size() > _built or (crew != null and not crew.craft.is_empty())
		"firm":
			return own("guard") != null and own("guard").firm
		"ward":
			return own("guard") != null and own("guard").warding()
		"patrol":
			return own("hunter") != null and not own("hunter").beat.is_empty()
		"mend":
			return own("healer") != null and own("healer").skill_t > 0.0
	return false


func _next() -> void:
	if step + 1 >= STEPS.size():
		_m._end(true, tr("Geschafft! Du weißt jetzt alles, was ein Hauptmann braucht. Auf in den Feldzug!"))
		return
	step += 1
	_begin()


## Ueberspringt den Schritt und stellt her, was der naechste braucht.
func skip() -> void:
	if _m.over:
		return
	match id():
		"strike", "ambush", "storm":
			for s in _foes:
				if is_instance_valid(s) and not s.dead:
					s.hurt(99999.0)
		"claim":
			_give()
		"enter":
			if home().leader == null:
				_m.enter(own("captain"), home())
		"leave":
			if home().leader:
				_m.leave(home())
				main.camp = null
		"build":
			main.builder.close()
		"ward", "patrol":
			main.aiming = ""
	good = 0.0
	_next()


func _give() -> void:
	var v := home()
	v.side = Squad.GOOD
	v.progress = 0.0
	v.lost = false
	v.look()


## Worauf der Pfeil zeigt: ein Bedienfeld, ein Ort (Vector3 mit Radius) oder nichts.
func target() -> Variant:
	if good > 0.0 or _m.over:
		return null
	var hud: Hud = main.hud
	var few: bool = main.chosen.filter(func(s: Squad) -> bool: return not s.leads()).size() < 2
	match id():
		"pick":
			return _at(own("guard"))
		"march":
			return Vector3(FLAG.x, FLAG.y, 4.0) if main.chosen.any(func(s: Squad) -> bool: return s.kind == "guard") else _at(own("guard"))
		"all":
			return hud.all_button
		"strike":
			return hud.all_button if main.chosen.is_empty() else _at(foe())
		"hide":
			return hud.all_button if few else Vector3(WOOD.x, WOOD.y, 8.0)
		"ambush":
			return _at(foe())
		"claim":
			var crew := own("engineer")
			if crew and not crew.path.is_empty():
				return Vector3(home().post.x, home().post.y, 5.0)
			return hud.all_button if few or crew not in main.chosen else _spot()
		"enter":
			var c := own("captain")
			return _spot() if c == null or c.selected or not c.path.is_empty() else hud.captain_button
		"open":
			return _spot()
		"train":
			return hud.camp_buttons["spear"] if main.camp == home() else _spot()
		"leave":
			return hud.leave_button if main.camp == home() else _spot()
		"wall":
			return _skill("guard")
		"build":
			if main.builder.placing() and main.builder.menu.visible:
				return main.builder.menu.go
			return _skill("engineer")
		"mend":
			return _skill("healer")
		"firm":
			return _order("guard", "firm")
		"ward":
			return _spot() if main.aiming == "ward" else _order("guard", "ward")
		"patrol":
			return Vector3(BEAT.x, BEAT.y, 4.0) if main.aiming == "patrol" else _order("hunter", "patrol")
		"storm":
			return _at(foe())
	return null


## Erst den Trupp antippen, dann seine Faehigkeit
func _skill(kind: String) -> Variant:
	var s := own(kind)
	if main.chosen.size() == 1 and main.chosen[0] == s:
		return main.hud.skills[kind] if main.hud.skills[kind].visible else main.hud.skill_button
	return _at(s)


## Erst den Trupp antippen, dann den Befehl. Ist er eingeklappt, zuerst das Menue
func _order(kind: String, what: String) -> Variant:
	if main.chosen.size() == 1 and main.chosen[0] == own(kind):
		var b: Medal = main.hud.orders[what]
		return b if b.visible else main.hud.menu_button
	return _at(own(kind))


func _at(s: Squad) -> Variant:
	return Vector3(s.pos.x, s.pos.y, 5.0) if s else null


func _spot() -> Vector3:
	return Vector3(home().at.x, home().at.y, home().yard - 4.0)


## Die Abschnitte fuer den Auftrag im Pausenmenue: [Text, erledigt]
func goals() -> Array:
	var out := []
	for i in PARTS.size():
		out.append([tr(PARTS[i]), i < part() or _m.over])
	return out

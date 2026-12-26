class_name Builder
extends Node
## Bedienung des Bauens: Bauauswahl der Pioniere und feste Bauplaetze.

var main: Node
var menu := BuildMenu.new()
var site: Works.Site # angetippter Bauplatz
var spot := Vector2.INF # hier soll der naechste Bau stehen
var _on := false
var _plan := Blueprint.new()
var _seen := [] # fuer wen, was und wo der Vorbau gerade gezeigt wird
var _far := false # dort kommen die Pioniere nicht hin


func setup(m: Node) -> void:
	main = m
	main.hud.camp.get_parent().add_child(menu)
	main.add_child.call_deferred(_plan)
	_plan.visible = false
	menu.build.connect(_build)
	menu.close.connect(close)
	menu.clear.connect(_clear)


func close() -> void:
	_on = false
	site = null
	spot = Vector2.INF
	_seen = []
	_plan.visible = false
	menu.visible = false


## Der erste ausgewaehlte Pioniertrupp, der gerade nichts baut.
func crew() -> Squad:
	var all: Array = main.chosen.filter(func(s: Squad) -> bool: return s.kind == "engineer" and not s.dead)
	for s: Squad in all:
		if s.craft.is_empty() and s.skill_t <= 0.0:
			return s
	return null if all.is_empty() else all[0]


func toggle() -> void:
	var was := _on
	close()
	_on = not was
	if _on:
		main.camp = null
		_say(tr("Tippe auf die Karte, um den Platz zu wählen. Grün heißt: Hier geht es."))


## Sucht der Spieler gerade einen Platz? Dann gehoert jeder Tipp auf die Karte dem Vorbau.
func placing() -> bool:
	return _on and site == null and crew() != null


func place(p: Vector2) -> void:
	spot = p


## Naechster freier Platz, am liebsten dort, wo die Pioniere stehen.
func _suggest(s: Squad, what: String) -> Vector2:
	for i in 60:
		var p := s.pos + Vector2.from_angle(i * 2.4) * sqrt(i) * 2.2
		if main.battle.spot(what, p) == "" and main.terrain.linked(s.pos, p) and not main.battle._fenced(s, p):
			return p
	return s.pos


func _show_plan(s: Squad, busy: bool) -> void:
	var what := menu.pick
	_plan.visible = not busy and what in Crafts.LIST
	if not _plan.visible:
		return
	if spot == Vector2.INF:
		spot = _suggest(s, what)
	var now := [s, what, spot, main.battle.outposts.size()]
	if now == _seen:
		return
	_seen = now
	var way: PackedVector2Array = main.terrain.find_path(s.pos, spot, false)
	_far = s.pos.distance_to(spot) > 2.5 and (way.is_empty() or way[-1].distance_to(spot) > 2.5)
	var ahead := spot - s.pos
	_plan.put(what, main.terrain, spot, s.yaw if ahead.length() < 1.5 else atan2(ahead.x, ahead.y), _refusal(s, what) == "")
	_plan.survey(main.terrain, spot, func(p: Vector2) -> bool: return main.battle.spot(what, p) == "")


func _refusal(s: Squad, what: String) -> String:
	if what == "raze":
		return main.battle.crafts.refusal(s, what)
	var no: String = main.battle.crafts.refusal(s, what, spot)
	return tr("Dort kommen die Pioniere nicht hin.") if no == "" and _far else no


## Oeffnet die Auswahl fuer einen festen Bauplatz.
func visit(s: Works.Site) -> void:
	close()
	site = s
	main.camp = null
	main._choose([])


## Schickt Pioniere hin, falls noch keine dort stehen.
func _call_crew(at: Vector2) -> bool:
	var s: Squad = main.terrain.castle.crew(main.battle, at)
	if s == null:
		return false
	if s.pos.distance_to(at) > Works.NEAR - 1.5 or not s.path.is_empty():
		s.order(main._free_place(at.move_toward(Vector2.ZERO, 5.5), at.move_toward(Vector2.ZERO, 5.5), [] as Array[Vector2]))
	return true


func _clear() -> void:
	if site and site.kind != "":
		var back: int = main.terrain.castle.works.clear(site)
		main.mission.fort().folk += back
		_say(tr("Abgerissen, %d Bewohner kehren zurück.") % back)


func _build(what: String) -> void:
	if site:
		var at := site.at
		if main.mission.raise(site, what):
			close()
			main._mark(at, Color("ffd45c"))
			_say(tr("Pioniere sind unterwegs zum Bauplatz.") if _call_crew(at) else tr("Der Bauplatz wartet auf Pioniere. Bilde welche in der Eidwacht aus."))
		return
	var s := crew()
	if s == null:
		return
	if what == "raze":
		if main.battle.crafts.start(s, what):
			close()
			_say(tr("Die Pioniere reißen die Brücke ein. Greift der Feind sie an, brechen sie ab."))
		return
	var far := s.pos.distance_to(spot) > 3.0
	if main.battle.crafts.start(s, what, spot):
		close()
		_say(tr("%s: Die Pioniere gehen zum Bauplatz und fangen dort an.") % tr(Crafts.LIST[what]["name"]) if far else tr("%s: Die Pioniere bauen. Greift der Feind sie an, brechen sie ab.") % tr(Crafts.LIST[what]["name"]))


func _say(text: String) -> void:
	main.hud.hint.text = text


## Haelt die Tafel aktuell, jeden Frame.
func tick() -> void:
	if main.camp:
		close()
	var s := crew()
	if _on and s == null:
		close()
	menu.visible = site != null or _on
	main.hud.skill_row.visible = true
	if menu.visible:
		main.hud._beside.custom_minimum_size.x = menu.custom_minimum_size.x
		main.hud._aside.custom_minimum_size.x = menu.custom_minimum_size.x
		main.hud.stats.visible = false
		main.hud.skill_row.visible = false # macht auf flachen Displays Platz
		if site:
			_show_site()
			return
		var busy := not s.craft.is_empty() or s.skill_t > 0.0
		if spot == Vector2.INF:
			spot = _suggest(s, menu.pick if menu.pick in Crafts.LIST else Crafts.LIST.keys()[0])
		var items: Dictionary = main.battle.crafts.offers(s)
		menu.offer(tr("Was sollen die %d Pioniere bauen?") % s.men, items, func(kind: String) -> int: return items[kind]["crew"],
				func(kind: String) -> String: return tr("Dieser Trupp baut schon.") if busy else _refusal(s, kind))
		_show_plan(s, busy)


func _show_site() -> void:
	var works: Works = main.terrain.castle.works
	var fort: Village = main.mission.fort()
	var folk := fort.folk if fort else 0.0
	if site.kind == "":
		menu.offer(tr("Bauplatz am %s · %d Bewohner") % [tr(site.gate.title), int(folk)], Works.LIST, func(kind: String) -> int: return Works.LIST[kind]["cost"],
				func(kind: String) -> String: return works.refusal(site, kind, folk))
	elif site.left > 0.0:
		menu.tell(tr("%s, noch im Bau") % tr(Works.LIST[site.kind]["name"]), tr("Noch %d s Arbeit für einen vollen Pioniertrupp, der daneben steht.") % ceili(site.left))
	else:
		menu.tell("%s · %d %%" % [tr(Works.LIST[site.kind]["name"]), ceili(site.life * 100.0)], tr(Works.LIST[site.kind]["text"]) + " " + tr("Pioniere daneben reparieren ihn."))

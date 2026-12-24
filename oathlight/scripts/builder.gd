class_name Builder
extends Node
## Bedienung des Bauens: Bauauswahl der Pioniere und Fallen, die auf den Boden getippt werden.

var main: Node
var menu := BuildMenu.new()
var site: Works.Site # angetippter Bauplatz
var laying := "" # Falle, deren Ort gleich angetippt wird
var _on := false


func setup(m: Node) -> void:
	main = m
	main.hud.camp.get_parent().add_child(menu)
	menu.build.connect(_build)
	menu.close.connect(close)
	menu.clear.connect(_clear)


func close() -> void:
	_on = false
	site = null
	laying = ""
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
	if Crafts.LIST[what]["ground"]:
		laying = what
		_say(tr("%s: Tippe auf den Boden, wo sie entstehen soll.") % tr(Crafts.LIST[what]["name"]))
		return
	if main.battle.crafts.start(s, what):
		close()
		_say(tr("%s: Die Pioniere bauen. Greift der Feind sie an, brechen sie ab.") % tr(Crafts.LIST[what]["name"]))


## Nimmt einen Tipp auf den Boden an, wenn gerade ein Ort gesucht wird.
func tap(at: Vector2) -> bool:
	if laying == "":
		return false
	var s := crew()
	if s == null:
		close()
		return false
	var no: String = main.battle.crafts.refusal(s, laying, at)
	if no != "":
		_say(no)
		return true
	if main.battle.crafts.start(s, laying, at):
		main._mark(at, Color("ffd45c"))
		_say(tr("Die Pioniere gehen hin und bauen."))
	else:
		_say(tr("Die Pioniere kommen dort nicht hin."))
	laying = ""
	return true


func _say(text: String) -> void:
	main.hud.hint.text = text


## Haelt die Tafel aktuell, jeden Frame.
func tick() -> void:
	if main.camp:
		close()
	var s := crew()
	if _on and s == null:
		close()
	menu.visible = site != null or (_on and laying == "")
	main.hud.skill_row.visible = true
	if menu.visible:
		main.hud._beside.custom_minimum_size.x = menu.custom_minimum_size.x
		main.hud._aside.custom_minimum_size.x = menu.custom_minimum_size.x
		main.hud.stats.visible = false
		main.hud.skill_row.visible = false # macht auf flachen Displays Platz
		if site:
			_show_site()
			return
		var crafts: Crafts = main.battle.crafts
		var busy := not s.craft.is_empty() or s.skill_t > 0.0
		menu.offer(tr("Was sollen die %d Pioniere bauen?") % s.men, Crafts.LIST, func(kind: String) -> int: return Crafts.LIST[kind]["crew"],
				func(kind: String) -> String: return tr("Dieser Trupp baut schon.") if busy else crafts.refusal(s, kind))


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

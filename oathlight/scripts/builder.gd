class_name Builder
extends Node
## Bedienung des Bauens: Bauauswahl der Pioniere und Fallen, die auf den Boden getippt werden.

var main: Node
var menu := BuildMenu.new()
var laying := "" # Falle, deren Ort gleich angetippt wird
var _on := false


func setup(m: Node) -> void:
	main = m
	main.hud.camp.get_parent().add_child(menu)
	menu.build.connect(_build)
	menu.close.connect(close)


func close() -> void:
	_on = false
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


func _build(what: String) -> void:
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
	menu.visible = _on and laying == ""
	main.hud.skill_row.visible = true
	if menu.visible:
		main.hud._beside.custom_minimum_size.x = menu.custom_minimum_size.x
		main.hud.stats.visible = false
		main.hud.skill_row.visible = false # macht auf flachen Displays Platz
		var crafts: Crafts = main.battle.crafts
		var busy := not s.craft.is_empty() or s.skill_t > 0.0
		menu.offer(tr("Was sollen die %d Pioniere bauen?") % s.men, Crafts.LIST, func(kind: String) -> int: return Crafts.LIST[kind]["crew"],
				func(kind: String) -> String: return tr("Dieser Trupp baut schon.") if busy else crafts.refusal(s, kind))

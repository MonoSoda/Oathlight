class_name Boons
extends RefCounted
## Belohnungen im Wellenmodus, alle rund um die Verteidigung der Burg. Jede gibt es in zwei Stufen
## (sonst steht "max" dabei), "cohort" beliebig oft.

const MAX := 2
# fort: verstaerkt die Burg selbst. Davon ist immer mindestens eine im Angebot
const LIST := {
	"gates": {"symbol": "fort", "title": "Eichentore", "text": "Alle Tore halten ein Drittel mehr aus und sind sofort wieder heil.", "fort": true},
	"mason": {"symbol": "hammer", "title": "Nachtschicht", "text": "Nach jeder Welle werden Tore und Bauten von allein zur Hälfte repariert.", "fort": true},
	"watch": {"symbol": "archer", "title": "Turmwachen", "text": "Elfen beziehen die Tortürme und schießen von selbst auf alles, was näher kommt.", "fort": true},
	"pits": {"symbol": "skull", "title": "Fallgruben", "text": "Vor jedem Tor liegt eine getarnte Grube. Der erste Trupp stürzt hinein. Jede Welle neu.", "fort": true},
	"oil": {"symbol": "flame", "title": "Ölfässer", "text": "Drängt sich die Horde vor einem Tor, rollt ein brennendes Fass hinab. Eins je Tor und Welle.", "fort": true},
	"pitch": {"symbol": "flame", "title": "Siedendes Pech", "text": "Feinde, die durch ein Tor stürmen, werden mit heißem Pech übergossen.", "fort": true},
	"plots": {"symbol": "anvil", "title": "Mehr Bauplätze", "text": "Hinter jedem Tor wird ein dritter Bauplatz frei.", "fort": true, "max": 1},
	"thorns": {"symbol": "thorn", "title": "Dornenverhau", "text": "Feinde kommen vor den Toren und in der Burg langsamer voran.", "fort": true},
	"bell": {"symbol": "horn", "title": "Sturmglocke", "text": "In der Burg laufen deine Trupps ein Viertel schneller von Tor zu Tor."},
	"fire": {"symbol": "flame", "title": "Brandpfeile", "text": "Elfenpfeile setzen Feinde vier Sekunden lang in Brand."},
	"reach": {"symbol": "hill", "title": "Lange Sehnen", "text": "Deine Schützen schießen vier Meter weiter, vom Wehrgang aus noch mehr."},
	"wall": {"symbol": "guard", "title": "Fester Stand", "text": "Schildträger und Axtkämpfer, die nicht marschieren, stecken weniger Schaden ein."},
	"oath": {"symbol": "swords", "title": "Blutzoll", "text": "Schildträger und Axtkämpfer teilen ein Viertel mehr aus. Dafür fasst das Lager 16 Bewohner weniger."},
	"last": {"symbol": "again", "title": "Kein Zurück", "text": "Trupps unter halber Stärke kämpfen viel härter. Dafür kostet jeder neue Trupp 3 Bewohner mehr."},
	"medic": {"symbol": "cross", "title": "Feldscher", "text": "Trupps in der Burg erholen sich zwischen den Kämpfen von ihren Verletzungen."},
	"folk": {"symbol": "all", "title": "Zulauf", "text": "Neue Bewohner kommen deutlich schneller ins Lager."},
	"crew": {"symbol": "gear", "title": "Eingespielte Mannschaft", "text": "Pioniere bauen schneller, Wallschleuder und Großarmbrust schießen schneller.", "forge": 1},
	"militia": {"symbol": "camp", "title": "Bürgerwehr", "text": "Nach jeder Welle ziehen sofort 10 neue Bewohner zu.", "forge": 2},
	"cohort": {"symbol": "axe", "title": "Hilfe der Zwerge", "text": "Ein Trupp Zwerge stößt sofort und kostenlos zu dir."},
}


static func top(id: String) -> int:
	return LIST[id].get("max", MAX)


## Drei verschiedene Angebote, die noch nicht ausgereizt sind. need: wie gut eine Belohnung gerade
## passt, 1 ist normal, 0 kommt nicht vor.
static func offer(have: Dictionary, room: bool, need := {}) -> Array[String]:
	var odds := {}
	for id: String in LIST:
		if id != "cohort" and have.get(id, 0) < top(id) and Forge.level("pot") >= LIST[id].get("forge", 0) and need.get(id, 1.0) > 0.0:
			odds[id] = need.get(id, 1.0)
	var out: Array[String] = []
	while out.size() < 3 and not odds.is_empty():
		var some := odds.keys()
		if out.is_empty() and some.any(func(id: String) -> bool: return LIST[id].has("fort")):
			some = some.filter(func(id: String) -> bool: return LIST[id].has("fort"))
		var sum := 0.0
		for id: String in some:
			sum += odds[id]
		var luck := randf() * sum
		var pick: String = some[-1]
		for id: String in some:
			luck -= odds[id]
			if luck <= 0.0:
				pick = id
				break
		out.append(pick)
		odds.erase(pick)
	if room and (out.size() < 3 or randf() < 0.2):
		out = out.slice(0, 2)
		out.append("cohort")
	out.shuffle()
	return out


## Was die Burg gerade brauchen kann
static func need(ms: Mission) -> Dictionary:
	var b := ms.battle
	var castle := ms.terrain.castle
	var good := b.squads.filter(func(s: Squad) -> bool: return s.side == Squad.GOOD and not s.dead)
	var many := func(kinds: Array) -> int: return good.filter(func(s: Squad) -> bool: return s.kind in kinds).size()
	var out := {}
	var worn := castle.gates.filter(func(g: Gate) -> bool: return g.hp < g.full * 0.6).size()
	out["gates"] = 1.0 + 0.8 * worn
	out["mason"] = 1.0 + 0.6 * worn
	var bows: int = many.call(["archer", "hunter"])
	out["fire"] = [0.0, 0.8, 1.3][mini(bows, 2)] if b.boon("watch") == 0 else 1.3
	out["reach"] = out["fire"]
	var front: int = many.call(["guard", "dwarf"])
	out["wall"] = [0.0, 0.8, 1.3][mini(front, 2)]
	out["oath"] = out["wall"]
	var hurt := good.filter(func(s: Squad) -> bool: return s.strength() < 0.7).size()
	out["medic"] = 0.7 + 0.4 * hurt
	out["last"] = 0.4 + 0.25 * hurt
	# Erst wenn mehr als ein Tor angegriffen wird, muessen Trupps wandern
	out["bell"] = 0.0 if Mission.ways(ms.wave) < 2 else 1.3
	var used := castle.works.sites.filter(func(s: Works.Site) -> bool: return s.kind != "").size()
	out["plots"] = 0.0 if used < 2 else 0.5 + 0.4 * used
	out["crew"] = 0.5 + 0.35 * used
	out["folk"] = 1.6 if ms.fort().folk < 15.0 else 1.0
	return out


## Spielstaende aus aelteren Versionen kennen Belohnungen, die es nicht mehr gibt.
static func tidy(ms: Mission) -> void:
	for id: String in ms.battle.boons.keys():
		if id not in LIST:
			ms.battle.boons.erase(id)
	ms.offered.assign(ms.offered.filter(func(id: String) -> bool: return id in LIST))
	if ms.phase == "boon" and ms.offered.is_empty():
		ms.offered = offer(ms.battle.boons, false, need(ms))

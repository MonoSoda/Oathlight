class_name Boons
extends RefCounted
## Belohnungen im Wellenmodus. Jede gibt es in zwei Stufen, "cohort" beliebig oft.

const MAX := 2
const LIST := {
	"fire": {"symbol": "flame", "title": "Brandpfeile", "text": "Elfenpfeile setzen Feinde vier Sekunden lang in Brand."},
	"shade": {"symbol": "tree", "title": "Waldschatten", "text": "Im Wald verschwinden deine Trupps nach einem Kampf viel schneller."},
	"thorns": {"symbol": "thorn", "title": "Dornenverhau", "text": "Feinde kommen vor den Toren und in der Burg langsamer voran."},
	"oath": {"symbol": "guard", "title": "Blutzoll", "text": "Schildträger und Axtkämpfer teilen ein Viertel mehr aus. Dafür fasst das Lager 16 Bewohner weniger."},
	"medic": {"symbol": "cross", "title": "Feldscher", "text": "Trupps in der Burg erholen sich zwischen den Kämpfen von ihren Verletzungen."},
	"pitch": {"symbol": "flame", "title": "Siedendes Pech", "text": "Feinde, die durch ein Tor stürmen, werden mit heißem Pech übergossen."},
	"folk": {"symbol": "all", "title": "Zulauf", "text": "Neue Bewohner kommen deutlich schneller ins Lager."},
	"height": {"symbol": "hill", "title": "Herren der Höhe", "text": "Von Anhöhen und Türmen schießen deine Schützen noch weiter."},
	"wall": {"symbol": "fort", "title": "Fester Stand", "text": "Schildträger und Axtkämpfer, die nicht marschieren, stecken weniger Schaden ein."},
	"reach": {"symbol": "archer", "title": "Lange Sehnen", "text": "Elfen-Bogenschützen schießen vier Meter weiter."},
	"signal": {"symbol": "horn", "title": "Hornsignal", "text": "Trupps nahe beim Hauptmann schlagen noch härter zu."},
	"dread": {"symbol": "hold", "title": "Schreckmoment", "text": "Ein Hinterhalt überrumpelt länger und auch Feinde daneben."},
	"last": {"symbol": "again", "title": "Kein Zurück", "text": "Trupps unter halber Stärke kämpfen viel härter. Dafür kostet jeder neue Trupp 3 Bewohner mehr."},
	"crew": {"symbol": "anvil", "title": "Eingespielte Mannschaft", "text": "Pioniere bauen schneller, Wallschleuder und Großarmbrust schießen schneller.", "forge": 1},
	"militia": {"symbol": "camp", "title": "Bürgerwehr", "text": "Nach jeder Welle ziehen sofort 10 neue Bewohner zu.", "forge": 2},
	"cohort": {"symbol": "guard", "title": "Hilfe der Zwerge", "text": "Ein Trupp Zwerge stößt sofort und kostenlos zu dir."},
}


## Drei verschiedene Angebote, die noch nicht ausgereizt sind.
static func offer(have: Dictionary, room: bool) -> Array[String]:
	var pool: Array[String] = []
	for id: String in LIST:
		if id != "cohort" and have.get(id, 0) < MAX and Forge.level("pot") >= LIST[id].get("forge", 0):
			pool.append(id)
	pool.shuffle()
	var out: Array[String] = pool.slice(0, 3)
	if room and (out.size() < 3 or randf() < 0.2):
		out = out.slice(0, 2)
		out.append("cohort")
	return out

class_name Boons
extends RefCounted
## Belohnungen im Wellenmodus. Jede gibt es in zwei Stufen, "cohort" beliebig oft.

const MAX := 2
const LIST := {
	"fire": {"symbol": "flame", "title": "Brandpfeile", "text": "Römische Pfeile setzen Feinde vier Sekunden lang in Brand."},
	"shade": {"symbol": "tree", "title": "Waldschatten", "text": "Im Wald verschwinden deine Trupps nach einem Kampf viel schneller."},
	"thorns": {"symbol": "thorn", "title": "Dornenverhau", "text": "Feinde kommen rund um das Lager langsamer voran."},
	"oath": {"symbol": "legion", "title": "Blutzoll", "text": "Legionäre teilen ein Viertel mehr aus. Dafür fasst das Lager 16 Bewohner weniger."},
	"medic": {"symbol": "cross", "title": "Feldscher", "text": "Trupps im Lager erholen sich, Verwundete kehren zurück."},
	"folk": {"symbol": "all", "title": "Zulauf", "text": "Neue Bewohner kommen deutlich schneller ins Lager."},
	"height": {"symbol": "hill", "title": "Herren der Höhe", "text": "Der Vorteil von oben herab wird größer."},
	"wall": {"symbol": "fort", "title": "Fester Stand", "text": "Legionäre, die nicht marschieren, stecken weniger Schaden ein."},
	"reach": {"symbol": "archer", "title": "Lange Sehnen", "text": "Bogenschützen schießen vier Meter weiter."},
	"signal": {"symbol": "horn", "title": "Hornsignal", "text": "Trupps nahe beim Centurio schlagen härter zu."},
	"dread": {"symbol": "hold", "title": "Schreckmoment", "text": "Ein Hinterhalt überrumpelt länger und auch Feinde daneben."},
	"last": {"symbol": "again", "title": "Kein Zurück", "text": "Trupps unter halber Stärke kämpfen viel härter. Dafür kostet jeder neue Trupp 3 Bewohner mehr."},
	"cohort": {"symbol": "legion", "title": "Frische Kohorte", "text": "Ein Trupp Legionäre stößt sofort und kostenlos zu dir."},
}


## Drei verschiedene Angebote, die noch nicht ausgereizt sind.
static func offer(have: Dictionary, room: bool) -> Array[String]:
	var pool: Array[String] = []
	for id: String in LIST:
		if id != "cohort" and have.get(id, 0) < MAX:
			pool.append(id)
	pool.shuffle()
	var out: Array[String] = pool.slice(0, 3)
	if room and (out.size() < 3 or randf() < 0.2):
		out = out.slice(0, 2)
		out.append("cohort")
	return out

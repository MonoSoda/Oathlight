class_name Forge
extends RefCounted
## Eidschmiede: dauerhafte Verbesserungen fuer den Wellenmodus. Jede ueberstandene Welle bringt
## Eidfunken, bezahlt wird vor der naechsten Runde. Kampagne und Spielstaende bleiben davon unberuehrt.

const PART := "eidschmiede"
# cost: Preis je Stufe
const LIST := {
	"troops": {"name": "Gefolge", "symbol": "swords", "cost": [5, 14, 28], "text": ["Du beginnst mit einem Trupp Reiter.", "Dazu ein Trupp Zwerge.", "Dazu ein zweiter Trupp Bogenschützen."]},
	"folk": {"name": "Zuzug", "symbol": "all", "cost": [5, 10, 18], "text": ["14 Bewohner mehr zu Beginn, neue kommen etwas schneller.", "28 Bewohner mehr zu Beginn, neue kommen schneller.", "42 Bewohner mehr zu Beginn, neue kommen viel schneller."]},
	"gates": {"name": "Eisentore", "symbol": "fort", "cost": [6, 14, 26], "text": ["Tore halten ein Viertel mehr aus.", "Tore halten die Hälfte mehr aus.", "Tore halten drei Viertel mehr aus."]},
	"craft": {"name": "Meisterbau", "symbol": "anvil", "cost": [6, 16], "text": ["Pioniere bauen und reparieren ein Drittel schneller.", "Außerdem steht am ersten angegriffenen Tor schon eine Großarmbrust."]},
	"armor": {"name": "Rüstkammer", "symbol": "guard", "cost": [8, 18, 32], "text": ["Deine Trupps haben 10 % mehr Leben.", "Deine Trupps haben 20 % mehr Leben.", "Deine Trupps haben 30 % mehr Leben."]},
	"blades": {"name": "Klingen", "symbol": "claw", "cost": [8, 18, 32], "text": ["Deine Trupps richten 10 % mehr Schaden an.", "Deine Trupps richten 20 % mehr Schaden an.", "Deine Trupps richten 30 % mehr Schaden an."]},
	"pot": {"name": "Neue Gaben", "symbol": "book", "cost": [8, 16], "text": ["Nach den Wellen kann „Eingespielte Mannschaft“ zur Wahl stehen: Bauten und Pioniere arbeiten schneller.", "Außerdem kann „Bürgerwehr“ zur Wahl stehen: Nach jeder Welle ziehen neue Bewohner zu."]},
	"gift": {"name": "Vorzeichen", "symbol": "star", "cost": [12], "text": ["Du wählst schon vor der ersten Welle eine Belohnung."]},
	"light": {"name": "Eidlicht", "symbol": "flame", "cost": [15, 30], "text": ["Neue Fähigkeit, einmal je Welle: Licht bricht aus allen Toren, verletzt und blendet Feinde davor.", "Das Eidlicht trifft doppelt so hart und richtet die Tore ein Stück weit wieder auf."]},
}
const RUNS := 30 # so viele Runden merkt sich die Schmiede

static var file := "" # abweichende Datei fuer Tests
static var _data: ConfigFile


static func _test() -> bool:
	return file == "" and "--test" in OS.get_cmdline_user_args()


static func _open() -> ConfigFile:
	if _data == null:
		_data = ConfigFile.new()
		if not _test():
			_data.load(file if file != "" else Lang.FILE)
		elif "--stark" in OS.get_cmdline_user_args():
			for id: String in LIST:
				_data.set_value(PART, id, LIST[id]["cost"].size())
	return _data


## Vor dem Schreiben frisch laden, damit andere Einstellungen in derselben Datei erhalten bleiben.
static func _save(values: Dictionary) -> void:
	if not _test():
		_data = null
	for key: String in values:
		_open().set_value(PART, key, values[key])
	if not _test():
		_data.save(file if file != "" else Lang.FILE)


static func forget() -> void:
	_data = null


static func level(id: String) -> int:
	return clampi(int(_open().get_value(PART, id, 0)), 0, LIST[id]["cost"].size())


static func sparks() -> int:
	return maxi(int(_open().get_value(PART, "funken", 0)), 0)


## Preis der naechsten Stufe, 0 wenn alles gekauft ist.
static func price(id: String) -> int:
	var costs: Array = LIST[id]["cost"]
	return 0 if level(id) >= costs.size() else costs[level(id)]


static func buy(id: String) -> bool:
	var cost := price(id)
	if cost == 0 or sparks() < cost:
		return false
	_save({"funken": sparks() - cost, id: level(id) + 1})
	return true


## Funken fuer eine ueberstandene Welle. Schon die erste lohnt sich.
static func reward(wave: int) -> int:
	return wave + 1 + (3 if wave == 1 else 0)


## Jede Welle zaehlt je Runde nur einmal, auch wenn ein Spielstand neu geladen wird.
static func earn(wave: int, run: int) -> int:
	var paid: Array = _open().get_value(PART, "runden", []).duplicate(true)
	var mine: Array = [run, 0]
	for p: Array in paid:
		if p[0] == run:
			mine = p
	if wave <= mine[1]:
		return 0
	paid.erase(mine)
	mine[1] = wave
	paid.append(mine)
	_save({"funken": sparks() + reward(wave), "runden": paid.slice(-RUNS)})
	return reward(wave)


## Ruestet einen eigenen Trupp im Wellenmodus aus.
static func arm(s: Squad) -> void:
	if s.side != Squad.GOOD:
		return
	s.toughen(1.0 + 0.1 * level("armor"))
	for key: String in ["atk", "shot"]:
		s.stats[key] *= 1.0 + 0.1 * level("blades")

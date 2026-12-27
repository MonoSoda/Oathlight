class_name Formation
## Wie ein Trupp steht. Ausgebildete Heere (Schildtraeger, Zwerge, Elfen, Reiter) stehen in Reihen,
## alle anderen so, wie es zu ihnen passt. Jeder behaelt seinen Platz, bis er faellt.

const KINDS := {
	"wolf": "rudel", # Leitwolf vorn, der Rest in einem lockeren Oval
	"cat": "bogen", # Jaeger im Halbkreis, die Enden nach vorn
	"hunter": "kette", # Waldlaeufer, keine Soldaten
	"engineer": "gruppe", # Handwerker, die zusammen unterwegs sind
	"sapper": "gruppe",
	"goblin": "haufen", # breit und durcheinander
	"pikk": "haufen",
	"orc": "keil", # Kriegerbande hinter dem Staerksten
	"undead": "schwarm", # schlurfen ohne Ordnung
	"imp": "schwarm",
	"slinger": "haufen",
	"toad": "haufen",
	"darkelf": "kette", # versetzte, lockere Schuetzenkette
}
# Breite, Tiefe, Platz je Kopf, Unruhe, Blick zur Seite (Bogenmass)
const OVAL := {
	"rudel": [1.32, 0.8, 1.6, 0.3, 0.3],
	"gruppe": [1.2, 0.85, 1.3, 0.3, 0.35],
	"haufen": [1.4, 0.72, 1.15, 0.38, 0.3],
	"schwarm": [1.1, 0.95, 1.1, 0.48, 0.5],
}


static func loose(kind: String) -> bool:
	return kind in KINDS


## Platz k von full, quer und nach hinten, in Mannsbreiten. Platz 0 steht vorn.
static func place(kind: String, k: int, full: int) -> Vector2:
	var form: String = KINDS[kind]
	var a := fposmod(k * 0.7548776 + 0.31, 1.0) - 0.5
	var b := fposmod(k * 0.5698402 + 0.73, 1.0) - 0.5
	match form:
		"keil":
			var row := int(sqrt(float(k))) # 1, 3, 5, 7 ... Leute je Reihe
			var in_row := mini(row * 2 + 1, full - row * row)
			var deep := sqrt(float(full))
			return Vector2((k - row * row - (in_row - 1) / 2.0) * 1.3 + a * 0.6, (row - deep * 0.55) * 1.25 + b * 0.6)
		"bogen":
			var line := k % 2 # zwei Boegen hintereinander
			var half := ceili(full / 2.0)
			var turn := ((k / 2) - (half - 1) / 2.0 + line * 0.5) / half * 2.3
			var wide := half * 0.62 + line * 1.3
			return Vector2(sin(turn) * wide + a * 0.4, cos(turn) * wide - half * 0.45 + b * 0.5)
		"kette":
			var in_row := ceili(full / 2.0)
			return Vector2((k % in_row - (in_row - 1) / 2.0 + (0.5 if k >= in_row else 0.0)) * 1.45 + a * 1.0, (-0.9 if k < in_row else 0.9) + b * 1.7)
	var o: Array = OVAL[form]
	if k == 0:
		return Vector2(0.0, -(sqrt(full * o[2] / PI) * o[1] + 0.7))
	var r := sqrt(k * o[2] / PI)
	var angle := k * 2.3999632
	return Vector2(cos(angle) * r * o[0] + a * 2.0 * o[3], sin(angle) * r * o[1] + b * 2.0 * o[3])


## So weit schaut jemand aus der gemeinsamen Richtung heraus.
static func glance(kind: String, k: int) -> float:
	if kind not in KINDS or k == 0:
		return 0.0
	return (fposmod(k * 0.6180339, 1.0) - 0.5) * 2.0 * (OVAL[KINDS[kind]][4] if KINDS[kind] in OVAL else 0.2)

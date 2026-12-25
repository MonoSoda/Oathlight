class_name Pace
extends RefCounted
## Haelt die Bildrate: Wird es zu langsam, rechnet das Spiel mit etwas weniger Bildpunkten, bei Luft wieder mit mehr.
## Hilft das nicht, weil etwas anderes bremst, kommt die volle Schaerfe zurueck.

const LEAST := 0.5

var low := 57.5 # darunter wird gespart
var high := 59.0 # darueber ist Luft
var scale := 1.0 # Anteil der erlaubten Bildpunkte
var _time := 0.0
var _count := 0
var _tries := 0
var _first := 0.0
var _from := 1.0
var _hold := 2 # Sekunden, in denen nur zugesehen wird
var _calm := 0
var _patience := 10


func aim(lowest: float, enough: float) -> void:
	low = lowest
	high = enough
	scale = 1.0
	_patience = 10
	rest()


## Nach Menues und beim Laden ruckelt es immer kurz, das zaehlt nicht.
func rest() -> void:
	_time = 0.0
	_count = 0
	_tries = 0
	_calm = 0
	_hold = 2


## need: Anteil, ab dem weniger Bildpunkte ueberhaupt etwas aendern. Liefert true, wenn sich scale geaendert hat.
func feed(delta: float, need := 1.0) -> bool:
	_time += delta
	_count += 1
	if _time < 1.0:
		return false
	var fps := _count / _time
	_time = 0.0
	_count = 0
	if _hold > 0:
		_hold -= 1
		return false
	var before := scale
	if fps < low:
		if _calm < 0:
			_patience = mini(_patience * 2, 80) # der letzte Versuch nach oben war zu viel
		_calm = 0
		if _tries >= 2 and fps < _first * 1.05:
			scale = _from
			_tries = 0
			_hold = 40
		elif scale > LEAST:
			if _tries == 0:
				_first = fps
				_from = scale
			_tries += 1
			scale = maxf(LEAST, minf(scale, need) * clampf(fps / low, 0.7, 0.93))
	else:
		_tries = 0
		_calm += 1
		if scale < 1.0 and fps >= high and _calm >= _patience:
			scale = scale * 1.08 if scale < 0.92 else 1.0
			_calm = -3
	return scale != before

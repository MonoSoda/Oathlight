class_name Pace
extends RefCounted
## Haelt die Bildrate: Wird es zu langsam, rechnet das Spiel mit etwas weniger Bildpunkten, bei Luft wieder mit mehr.
## Reicht das nicht, folgen Sparstufen fuer Schatten, Bewuchs und Kanten (ease, siehe Gfx.ease).
## Hilft alles nichts, weil etwas anderes bremst, kommt das volle Bild zurueck, aber nur, wenn es davon nicht langsamer wird.
## Bis 120 Bilder: Reicht es dafuer auch mit weniger Bildpunkten nicht, laeuft es gleichmaessig mit 60 weiter.

const LEAST := 0.5
const EASY := 3 # Sparstufen
const ENOUGH := 90.0 # mit so vielen Bildern lohnt sich die hohe Rate noch

var low := 57.5 # darunter wird gespart
var high := 59.0 # darueber ist Luft
var top := 60 # so viele Bilder sind erlaubt
var cap := 60 # und so viele gerade das Ziel
var scale := 1.0 # Anteil der erlaubten Bildpunkte
var least := LEAST # weniger Bildpunkte gibt es nicht
var ease := 0 # Sparstufe
var _origin := 0.0 # Bildrate, bevor gespart wurde
var _saved := [] # Schaerfe, Sparstufe und Bildrate, solange probeweise wieder alles an ist
var _time := 0.0
var _count := 0
var _tries := 0
var _first := 0.0
var _hold := 2 # Sekunden, in denen nur zugesehen wird
var _calm := 0
var _patience := 10
var _again := 0 # Sekunden bis zum naechsten Versuch mit der hohen Rate
var _wait := 45


func aim(lowest: float, enough: float, most := 60) -> void:
	low = lowest
	high = enough
	top = most
	cap = most
	scale = 1.0
	ease = 0
	_saved = []
	_patience = 10
	_wait = 45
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
	if cap < top:
		_again -= 1
		if _again <= 0 and fps >= high:
			cap = top
			rest()
			return false
	var fast := cap > 60
	var floor_ := cap * 0.95 if fast else low
	if fps < floor_:
		if _calm < 0:
			_patience = mini(_patience * 2, 80) # der letzte Versuch nach oben war zu viel
		_calm = 0
		if not _saved.is_empty():
			# Mit vollem Bild ist es noch langsamer: Das Sparen hat doch geholfen
			if fps < _saved[2] * 0.92:
				scale = _saved[0]
				ease = _saved[1]
			_saved = []
			_hold = 40
			return scale != before
		if scale >= 1.0 and ease == 0:
			_origin = fps
		var stuck := _tries >= 2 and fps < _first * 1.05
		if fast and fps < ENOUGH and (stuck or scale <= least):
			cap = 60
			scale = 1.0
			_again = _wait
			_wait = mini(_wait * 2, 360)
			rest()
		elif not fast and (stuck or scale <= least or need < least) and ease < EASY:
			ease += 1
			_tries = 0
			_hold = 2
		elif stuck or (ease == EASY and fps < _origin * 1.05):
			if fps < _origin * 1.05:
				_saved = [scale, ease, fps]
				scale = 1.0
				ease = 0
				_hold = 3
			else:
				_hold = 40
			_tries = 0
		elif scale > least:
			if _tries == 0:
				_first = fps
			_tries += 1
			scale = maxf(least, minf(scale, need) * clampf(fps / floor_, 0.7, 0.93))
	else:
		_tries = 0
		_saved = []
		_calm += 1
		if scale < 1.0 and fps >= (cap * 0.98 if fast else high) and _calm >= _patience:
			scale = scale * 1.08 if scale < 0.92 else 1.0
			_calm = -3
		elif ease > 0 and fps >= high and _calm >= _patience:
			ease -= 1
			_calm = -3
	return scale != before

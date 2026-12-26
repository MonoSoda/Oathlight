class_name Painting
extends Control
## Zeigt die gemalten Bilder des Prologs und die beiden Endbilder (entwurf/prolog/bilder.py).
## Jedes Bild besteht aus Ebenen, die sich bei der Kamerafahrt verschieden schnell verschieben.

const DIR := "res://art/prolog/"
const MID := Vector2(300, 110)
const VIEW := Vector2(520, 200) # so viele Bildpunkte sind hoechstens zu sehen

var shots: Array = []
var _t := 0.0
var _layers := {} # Name des Bilds -> Ebenen
static var _plan: Array = []


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE


static func plan() -> Array:
	if _plan.is_empty():
		_plan = JSON.parse_string(FileAccess.get_file_as_string(DIR + "film.json"))
	return _plan


## Oeffnet eine Szene. Bilder, die nicht mehr gebraucht werden, gibt sie frei.
func open(list: Array, next: Array = []) -> void:
	shots = list
	_t = 0.0
	var keep := {}
	for shot: Dictionary in list:
		var id: String = shot["bild"]
		keep[id] = _layers[id] if id in _layers else _load(id)
	_layers = keep
	for shot: Dictionary in next: # im Hintergrund, damit der Schnitt nicht stockt
		for e: Dictionary in _read(shot["bild"]):
			ResourceLoader.load_threaded_request(DIR + e["bild"])


func close() -> void:
	_layers.clear()
	shots = []


static func _read(id: String) -> Array:
	return JSON.parse_string(FileAccess.get_file_as_string(DIR + id + ".json"))


func _load(id: String) -> Array:
	var friends := Story.friends()
	var out := []
	for e: Dictionary in _read(id):
		if e.has("wer") and e["wer"] not in friends:
			continue
		var path: String = DIR + e["bild"]
		var busy := ResourceLoader.load_threaded_get_status(path) in [ResourceLoader.THREAD_LOAD_IN_PROGRESS, ResourceLoader.THREAD_LOAD_LOADED]
		e["tex"] = ResourceLoader.load_threaded_get(path) if busy else load(path)
		out.append(e)
	return out


func roll(t: float) -> void:
	_t = t
	queue_redraw()


static func _at(keys: Array, t: float) -> float:
	if t <= keys[0][0]:
		return keys[0][1]
	for i in keys.size() - 1:
		if t <= keys[i + 1][0]:
			return lerpf(keys[i][1], keys[i + 1][1], (t - keys[i][0]) / maxf(keys[i + 1][0] - keys[i][0], 0.0001))
	return keys[-1][1]


func shot() -> Dictionary:
	var now: Dictionary = shots[0]
	for s: Dictionary in shots:
		if s["ab"] <= _t:
			now = s
	return now


## Wie laut Feuer und Wind gerade sind
func sound(what: String) -> float:
	return shot().get(what, 0.0) if not shots.is_empty() else 0.0


func _draw() -> void:
	if shots.is_empty() or size.x < 1.0:
		return
	var s := shot()
	var t: float = _t - s["ab"]
	var u := smoothstep(0.0, 1.0, clampf((t - s.get("warte", 0.0)) / s["fahrt"], 0.0, 1.0))
	var look := Vector2(s["von"][0], s["von"][1]).lerp(Vector2(s["bis"][0], s["bis"][1]), u)
	var px := maxf(size.x / VIEW.x, size.y / VIEW.y)
	# Auf ganze Punkte des Schirms runden, sonst flimmern die Kanten
	var own := get_global_transform_with_canvas().get_scale().x * get_viewport().get_screen_transform().get_scale().x
	for e: Dictionary in _layers[s["bild"]]:
		var clear := _at(e["klar"], t) if e.has("klar") else 1.0
		if clear <= 0.0:
			continue
		var n := int(e["zahl"])
		var f := int(t * e["fps"])
		f = mini(f, n - 1) if e.has("einmal") else f % n
		var cell := Vector2(e["w"], e["h"])
		var at := Vector2(e["x"], e["y"]) - MID - (look - MID) * float(e["tief"])
		at += Vector2(_at(e["quer"], t) if e.has("quer") else 0.0, _at(e["hoch"], t) if e.has("hoch") else 0.0)
		at = ((at * px + size / 2.0) * own).round() / own
		var wide := int(e["spalten"])
		draw_texture_rect_region(e["tex"], Rect2(at, cell * px), Rect2(Vector2(f % wide, f / wide) * cell, cell), Color(1, 1, 1, clear))

class_name Faces
extends RefCounted
## Grosse Bilder der Figuren fuer Gespraeche und Erzaehlleiste (Ordner faces, gebaut von werkzeug/gesichter.sh).

const FILE := "res://faces/%s.webp"


const MIENS: Array[String] = ["froh", "zorn", "trauer", "staunt", "denkt"]
## Miene, wenn eine Zeile nur den Laut nennt
const BY_MOOD := {"lacht": "froh", "kichert": "froh", "gluckst": "froh", "knurrt": "zorn", "bruellt": "zorn", "zornig": "zorn", "ruft": "zorn", "erschrickt": "staunt", "denkt": "denkt", "fragt": "denkt", "atmet": "trauer"}

static var _worn: ShaderMaterial


static func of(who: String, mien := "") -> Texture2D:
	return load(FILE % (who + "_" + mien if mien in MIENS else who))


## Alter Wald: grobe Bildpunkte und erdige Farben wie bei den Symbolen dort
static func dress(rect: TextureRect) -> void:
	if Looks.now != Looks.WILDS:
		rect.material = null
		return
	if _worn == null:
		_worn = ShaderMaterial.new()
		_worn.shader = load("res://scripts/face_worn.gdshader")
	rect.material = _worn


## Bildfeld mit Goldrahmen im Stil der Bedienfelder
static func frame(rect: TextureRect) -> void:
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.draw.connect(func() -> void:
		if rect.texture == null:
			return
		dress(rect)
		var area := Rect2(Vector2.ZERO, rect.size)
		rect.draw_rect(area.grow(1.5), Color("20142c"), false, 5.0)
		rect.draw_rect(area.grow(0.5), Color("e9b44a"), false, 2.0)
		rect.draw_rect(area.grow(-1.5), Color("20142c", 0.55), false, 1.0))

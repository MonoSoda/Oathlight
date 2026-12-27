class_name KGame
extends RefCounted
## Spielfassung der K-Figuren fuer MultiMesh und soldier.gdshader. Netze sind fertig gebacken, nur dieser Ordner wird gebraucht.

const LIGHT := ["guard", "spear", "hunter", "dwarf", "archer", "hare", "wolf", "cat", "rider", "captain", "hero", "hero_blaze", "healer", "engineer", "frost", "wolf_beast", "sileth", "odrun", "rauna", "rauna_beast", "hero_buch", "hero_sitzt", "pikk"]
const DARK := ["goblin", "slinger", "toad", "darkelf", "orc", "undead", "imp", "ogre", "ysmeth", "merrowin", "urshka", "qarrith", "vharoth", "vharoth_frei", "glefe"]
const KINDS := LIGHT + DARK
## Fein gebaute Truppen: eigenes Netz "_fein" fuer Hoch und Ultra, jeder Mann etwas anders
const FINE := ["guard", "orc", "spear", "hunter", "dwarf", "archer", "captain", "rider", "healer", "engineer", "frost", "hare", "wolf", "wolf_beast", "cat", "goblin", "slinger", "toad", "darkelf", "undead", "imp", "ogre"]
## Trupps mit einfacher Fassung "_fern" fuer den Blick von weit oben, gerechnet mit werkzeug/fern.sh
const FAR := ["guard", "spear", "hunter", "dwarf", "archer", "hare", "wolf", "wolf_beast", "cat", "rider", "engineer", "goblin", "slinger", "toad", "orc", "undead", "imp", "darkelf"]
## Neue Einzelfiguren, die es klassisch nie gab: dann springt eine alte ein
const STAND_IN := {"pikk": "goblin", "slinger": "goblin", "toad": "goblin", "hero_buch": "hero", "hero_sitzt": "hero"}
## Klassische Figuren aus dem Ordner "alt", umschaltbar in den Optionen
static var classic: bool = Lang.read("figuren_alt", false)


## Eine Flaeche, Fuesse auf y = 0, Blick nach +Z. Material setzt der Aufrufer oder gibt es mit.
static func build(kind: String, material: Material = null, fine := false) -> ArrayMesh:
	var old := classic and kind != "glefe"
	var file := "alt/%s.res" % STAND_IN.get(kind, kind) if old else "game/%s.res" % (kind + "_fein" if fine and kind in FINE else kind)
	var mesh := (load((KGame as Script).resource_path.get_base_dir().path_join(file)) as ArrayMesh).duplicate() as ArrayMesh
	if material:
		mesh.surface_set_material(0, material)
	return mesh


static func build_far(kind: String, material: Material) -> ArrayMesh:
	var mesh := (load((KGame as Script).resource_path.get_base_dir().path_join("game/%s_fern.res" % kind)) as ArrayMesh).duplicate() as ArrayMesh
	mesh.surface_set_material(0, material)
	return mesh


## Gehoert diese Figur zu den fein gebauten, bei denen jeder Mann etwas anders ist?
static func varied(kind: String) -> bool:
	return not classic and kind in FINE

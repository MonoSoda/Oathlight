class_name KGame
extends RefCounted
## Spielfassung der K-Figuren fuer MultiMesh und soldier.gdshader. Netze sind fertig gebacken, nur dieser Ordner wird gebraucht.

const LIGHT := ["guard", "spear", "hunter", "dwarf", "archer", "hare", "wolf", "cat", "rider", "captain", "hero", "hero_blaze", "healer", "engineer", "frost", "wolf_beast", "sileth", "odrun", "rauna", "rauna_beast"]
const DARK := ["goblin", "darkelf", "orc", "undead", "imp", "ogre", "ysmeth", "merrowin", "urshka", "qarrith", "vharoth", "vharoth_frei"]
const KINDS := LIGHT + DARK


## Eine Flaeche, Fuesse auf y = 0, Blick nach +Z. Material setzt der Aufrufer oder gibt es mit.
static func build(kind: String, material: Material = null) -> ArrayMesh:
	var mesh := (load((KGame as Script).resource_path.get_base_dir().path_join("game/%s.res" % kind)) as ArrayMesh).duplicate() as ArrayMesh
	if material:
		mesh.surface_set_material(0, material)
	return mesh

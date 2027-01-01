class_name Squad
extends Node3D
## Ein Trupp. Befehle, Wege und Kampfwerte gelten fuer den ganzen Trupp,
## die Soldaten folgen nur ihrem Platz in der Formation.

const GAP := 1.25
const FLOATS := 20 # 12 Lage, 4 Farbe, 4 Schrittdaten
const GOOD := 0
const EVIL := 1
const KINDS := {
	"guard": {"name": "Menschen-Schildträger", "side": GOOD, "men": 24, "cols": 8, "hp": 12.0, "atk": 0.62, "speed": 4.2, "range": 0.0, "shot": 0.0},
	"spear": {"name": "Menschen-Speerträger", "side": GOOD, "men": 20, "cols": 7, "hp": 10.5, "atk": 0.72, "speed": 4.4, "range": 0.0, "shot": 0.0},
	"hunter": {"name": "Menschen-Jäger", "side": GOOD, "men": 16, "cols": 8, "hp": 6.5, "atk": 0.35, "speed": 5.0, "range": 18.0, "shot": 0.34},
	"dwarf": {"name": "Zwergen-Axtkämpfer", "side": GOOD, "men": 20, "cols": 7, "hp": 14.0, "atk": 0.8, "speed": 3.6, "range": 0.0, "shot": 0.0},
	"hare": {"name": "Hasen-Späher", "side": GOOD, "men": 1, "cols": 1, "size": 1.3, "hp": 80.0, "atk": 3.2, "speed": 7.0, "range": 0.0, "shot": 0.0, "limit": 2},
	"wolf": {"name": "Wolfs-Berserker", "side": GOOD, "men": 18, "cols": 6, "hp": 11.0, "atk": 0.95, "speed": 5.2, "range": 0.0, "shot": 0.0},
	"cat": {"name": "Katzen-Schleicher", "side": GOOD, "men": 16, "cols": 8, "hp": 8.0, "atk": 0.8, "speed": 5.8, "range": 0.0, "shot": 0.0},
	"archer": {"name": "Elfen-Bogenschützen", "side": GOOD, "men": 16, "cols": 8, "hp": 6.0, "atk": 0.2, "speed": 4.6, "range": 24.0, "shot": 0.42},
	"rider": {"name": "Menschen-Reiter", "side": GOOD, "men": 12, "cols": 4, "hp": 26.0, "atk": 1.5, "speed": 8.4, "range": 0.0, "shot": 0.0, "gap": 1.9, "limit": 2},
	"healer": {"name": "Menschen-Heiler", "side": GOOD, "men": 1, "cols": 1, "size": 1.3, "hp": 90.0, "atk": 1.0, "speed": 5.4, "range": 0.0, "shot": 0.0, "shy": true, "limit": 2},
	"reviver": {"name": "Elfen-Erwecker", "side": GOOD, "men": 1, "cols": 1, "size": 1.3, "hp": 90.0, "atk": 1.0, "speed": 5.4, "range": 0.0, "shot": 0.0, "shy": true, "limit": 2},
	"engineer": {"name": "Menschen-Pioniere", "side": GOOD, "men": 16, "cols": 6, "hp": 8.0, "atk": 0.3, "speed": 4.8, "range": 0.0, "shot": 0.0, "shy": true},
	"pikk": {"name": "Pikks Goblins", "side": GOOD, "men": 22, "cols": 8, "hp": 11.0, "atk": 0.65, "speed": 4.8, "range": 0.0, "shot": 0.0, "mesh": "goblin"},
	# Nur zum Zeigen: Dorfaeltester und die Figuren der Schlussszene, sie kaempfen nie
	"haeuptling": {"name": "Pikk (Häuptling von Krummbach)", "side": GOOD, "men": 1, "cols": 1, "size": 1.15, "hp": 100.0, "atk": 0.0, "speed": 4.0, "range": 0.0, "shot": 0.0, "mesh": "pikk"},
	"vorleser": {"name": "Tarin (Hauptmann)", "side": GOOD, "men": 1, "cols": 1, "size": 1.15, "hp": 100.0, "atk": 0.0, "speed": 4.0, "range": 0.0, "shot": 0.0, "mesh": "hero_buch"},
	"wache": {"name": "Tarin (Hauptmann)", "side": GOOD, "men": 1, "cols": 1, "size": 1.15, "hp": 100.0, "atk": 0.0, "speed": 4.0, "range": 0.0, "shot": 0.0, "mesh": "hero_sitzt"},
	"glefe": {"name": "Vharoth", "side": EVIL, "men": 1, "cols": 1, "size": 1.25, "hp": 100.0, "atk": 0.0, "speed": 0.0, "range": 0.0, "shot": 0.0},
	"captain": {"name": "Tarin (Hauptmann)", "side": GOOD, "men": 1, "cols": 1, "size": 1.15, "hp": 340.0, "atk": 11.0, "speed": 5.0, "range": 0.0, "shot": 0.0, "mesh": "hero"},
	"officer": {"name": "Unterhauptmann", "side": GOOD, "men": 1, "cols": 1, "hp": 110.0, "atk": 5.0, "size": 0.78, "speed": 5.2, "range": 0.0, "shot": 0.0, "mesh": "captain"},
	"herald": {"name": "Falk (Bote)", "side": GOOD, "men": 1, "cols": 1, "size": 1.1, "hp": 130.0, "atk": 3.0, "speed": 9.0, "range": 0.0, "shot": 0.0, "mesh": "rider", "shy": true},
	"wagon": {"name": "Kristallwagen", "side": GOOD, "men": 1, "cols": 1, "hp": 780.0, "atk": 0.0, "speed": 3.0, "range": 0.0, "shot": 0.0},
	"ogre": {"name": "Oger", "side": EVIL, "men": 1, "cols": 1, "hp": 300.0, "atk": 11.0, "speed": 4.4, "range": 0.0, "shot": 0.0},
	"sileth": {"name": "Sileth (Haus Silberlaub)", "side": GOOD, "men": 1, "cols": 1, "size": 1.15, "hp": 300.0, "atk": 7.0, "speed": 5.0, "range": 24.0, "shot": 3.6},
	"rauna": {"name": "Rauna Grauwind", "side": GOOD, "men": 1, "cols": 1, "size": 1.15, "hp": 340.0, "atk": 11.0, "speed": 5.4, "range": 0.0, "shot": 0.0},
	"urshka": {"name": "Urshka Breitnarbe (Generalin)", "side": EVIL, "men": 1, "cols": 1, "size": 1.2, "hp": 1000.0, "atk": 5.0, "speed": 4.4, "range": 0.0, "shot": 0.0},
	"qarrith": {"name": "Qarrith", "side": EVIL, "men": 1, "cols": 1, "size": 1.2, "hp": 1500.0, "atk": 10.0, "speed": 4.6, "range": 0.0, "shot": 0.0},
	"vharoth": {"name": "Vharoth", "side": EVIL, "men": 1, "cols": 1, "size": 1.3, "hp": 2000.0, "atk": 11.0, "speed": 4.0, "range": 0.0, "shot": 0.0},
	"vharoth_frei": {"name": "Vharoth", "side": EVIL, "men": 1, "cols": 1, "size": 1.25, "hp": 100.0, "atk": 0.0, "speed": 3.6, "range": 0.0, "shot": 0.0},
	"odrun": {"name": "Odrun Kettengrund", "side": GOOD, "men": 1, "cols": 1, "size": 1.15, "hp": 380.0, "atk": 11.0, "speed": 4.4, "range": 0.0, "shot": 0.0},
	"merrowin": {"name": "Merrowin der Zähler (General)", "side": EVIL, "men": 1, "cols": 1, "size": 1.2, "hp": 1200.0, "atk": 11.0, "speed": 3.8, "range": 20.0, "shot": 5.0},
	"ysmeth": {"name": "Ysmeth Halblicht (Generalin)", "side": EVIL, "men": 1, "cols": 1, "size": 1.15, "hp": 1350.0, "atk": 10.0, "speed": 4.8, "range": 23.0, "shot": 5.0},
	"darkelf": {"name": "Dunkelelfen-Bogenschützen", "side": EVIL, "men": 14, "cols": 7, "hp": 6.0, "atk": 0.2, "speed": 4.6, "range": 22.0, "shot": 0.36},
	"catapult": {"name": "Katapult", "side": GOOD, "men": 1, "cols": 1, "hp": 230.0, "atk": 0.0, "speed": 3.0, "range": 0.0, "shot": 0.0, "machine": true},
	"belfry": {"name": "Belagerungsturm", "side": GOOD, "men": 1, "cols": 1, "hp": 460.0, "atk": 0.0, "speed": 2.8, "range": 0.0, "shot": 0.0, "machine": true},
	"ram": {"name": "Rammbock", "side": GOOD, "men": 1, "cols": 1, "hp": 380.0, "atk": 6.0, "speed": 3.4, "range": 0.0, "shot": 0.0, "machine": true, "siege": 22.0},
	"sapper": {"name": "Goblin-Schanzer", "side": EVIL, "men": 18, "cols": 6, "hp": 8.0, "atk": 0.3, "speed": 4.4, "range": 0.0, "shot": 0.0, "shy": true},
	"hordram": {"name": "Horden-Rammbock", "side": EVIL, "men": 1, "cols": 1, "hp": 320.0, "atk": 0.0, "speed": 3.0, "range": 0.0, "shot": 0.0, "machine": true, "siege": 22.0},
	"hurler": {"name": "Horden-Katapult", "side": EVIL, "men": 1, "cols": 1, "hp": 230.0, "atk": 0.0, "speed": 2.8, "range": 0.0, "shot": 0.0, "machine": true},
	"slinger": {"name": "Goblin-Schleuderer", "side": EVIL, "men": 22, "cols": 8, "hp": 5.5, "atk": 0.2, "speed": 4.8, "range": 16.0, "shot": 0.15, "load": 1.4, "stones": true},
	"toad": {"name": "Krötenreiter", "side": EVIL, "men": 10, "cols": 5, "hp": 15.0, "atk": 1.2, "speed": 8.0, "range": 0.0, "shot": 0.0, "gap": 2.5},
	"goblin": {"name": "Goblins", "side": EVIL, "men": 24, "cols": 8, "hp": 10.0, "atk": 0.55, "speed": 4.6, "range": 0.0, "shot": 0.0},
	"orc": {"name": "Orks", "side": EVIL, "men": 18, "cols": 6, "hp": 13.0, "atk": 0.72, "speed": 4.2, "range": 0.0, "shot": 0.0},
	"undead": {"name": "Untote", "side": EVIL, "men": 24, "cols": 8, "hp": 11.5, "atk": 0.42, "speed": 3.4, "range": 0.0, "shot": 0.0},
	"imp": {"name": "Imps", "side": EVIL, "men": 28, "cols": 7, "hp": 6.5, "atk": 0.54, "speed": 5.6, "range": 0.0, "shot": 0.0},
}

const RED := 0.4 # erst unter diesem Anteil der Lebenspunkte fallen Leute
const YELLOW := 0.7
const GLOW := 20.0 # so viele Gefallene holt ein Erwecker zurueck, bevor er Kraft sammeln muss

const BULK := 1.18 # Truppen etwas groesser als ihre Modelle, damit man sie gut sieht
const WIND := 9.0 # so viele Sekunden kann ein Trupp am Stueck rennen
const DASH := 1.6 # so viel schneller
const LEAD := 18.0 # so weit reicht das Eidfeuer des Hauptmanns
const HEROES: Array[String] = ["captain", "sileth", "odrun", "rauna"] # fallen sie, ist das Kapitel verloren
const PALS: Array[String] = ["sileth", "odrun", "rauna"] # begleiten Tarin je ein Kapitel lang
const HOLD := 14.0 # so nah braucht Rauna in Wolfsform einen Trupp oder Tarin
enum {NONE, PEACE, DUEL} # Waffenruhe: niemand greift an, oder nur die beiden im Zweikampf
const LEADERS: Array[String] = ["captain", "officer"] # nehmen Doerfer ein und bilden dort aus

# Faehigkeiten auf Knopfdruck: Dauer und Abklingzeit in Sekunden.
# "stay" ist eine Haltung: Sie gilt, bis der Trupp einen neuen Befehl bekommt oder man sie abschaltet.
const SKILLS := {
	"guard": {"name": "Schildwall", "stay": true, "wait": 3.0, "text": "Schildwall: Der Trupp steht fest und nimmt viel weniger Schaden, vor allem durch Pfeile. Ein Marschbefehl löst ihn auf."},
	"spear": {"name": "Speerwall", "stay": true, "wait": 3.0, "text": "Speerwall: Der Trupp steht fest, trifft viel härter und nimmt weniger Schaden. Ein Marschbefehl löst ihn auf."},
	"hunter": {"name": "Brandpfeile", "time": 8.0, "wait": 40.0, "text": "Brandpfeile: 8 Sekunden lang setzen die Pfeile der Jäger Feinde in Brand."},
	"dwarf": {"name": "Ambossstand", "stay": true, "wait": 3.0, "text": "Ambossstand: Der Trupp steht fest und nimmt nur halben Schaden. Ein Marschbefehl löst ihn auf."},
	"archer": {"name": "Hinknien", "stay": true, "wait": 3.0, "text": "Hinknien: Die Schützen bleiben an ihrem Platz und schießen ein Drittel weiter. Ein Marschbefehl löst es auf."},
	"captain": {"name": "Eidflamme", "time": 8.0, "wait": 45.0, "text": "Eidflamme: Feinde rund um Tarin fangen Feuer. 8 Sekunden lang schlägt er doppelt so hart zu, und Trupps in der Nähe laufen schneller."},
	"sileth": {"name": "Silberlicht", "time": 12.0, "wait": 45.0, "text": "Silberlicht: 12 Sekunden lang ist es rund um Sileth hell. Nichts bleibt dort versteckt, und die Horde verliert im Dunkeln ihre Stärke."},
	"odrun": {"name": "Glühende Waffen", "time": 10.0, "wait": 45.0, "text": "Glühende Waffen: 10 Sekunden lang glühen die Waffen aller Trupps rund um Odrun. Sie treffen härter und setzen Feinde in Brand."},
	"rauna": {"name": "Wolfsform", "time": 12.0, "wait": 45.0, "text": "Wolfsform: 12 Sekunden lang ist Rauna sehr stark. Ist Tarin oder ein Trupp in der Nähe, hört sie auf Befehle. Allein stürzt sie sich auf den nächsten Feind."},
	"rider": {"name": "Sturmangriff", "time": 6.0, "wait": 35.0, "text": "Sturmangriff: Die Reiter preschen los. Der erste Aufprall trifft doppelt so hart."},
	"healer": {"name": "Lichtkreis", "stay": true, "wait": 3.0, "text": "Lichtkreis: Der Heiler bleibt stehen und heilt alle Trupps in der Nähe langsam, auch mitten im Kampf. Ein Marschbefehl löst ihn auf."},
	"reviver": {"name": "Wiederbeleben", "time": 1.5, "wait": 90.0, "text": "Wiederbeleben: In einem Trupp, der gerade nicht kämpft, steht bis zu ein Drittel der Leute wieder auf. Danach braucht der Erwecker 90 Sekunden Ruhe."},
	"engineer": {"name": "Schützenturm", "time": 12.0, "wait": 50.0, "text": "Die Pioniere bauen 12 Sekunden lang einen Turm für Bogenschützen. Greift der Feind sie an, brechen sie ab."},
	"wolf": {"name": "Raserei", "time": 10.0, "wait": 45.0, "text": "Die Berserker verwandeln sich und stürzen sich auf den nächsten Feind. Befehle hören sie erst danach wieder."},
	"cat": {"name": "Schattenpfote", "stay": true, "roam": true, "wait": 12.0, "text": "Die Schleicher sind auch ohne Wald versteckt, bis sie angreifen. Sie bewegen sich dabei langsamer."},
}

static var _meshes := {}
static var _sets := {} # schlichte (false) und verzierte (true) Figuren
static var _ornate := false
static var _banners := {}
static var _disc: Mesh
var _perched := PackedVector2Array() # Plaetze am Felsrand, siehe _perch()
var _perch_for := []
var _perch_at := Vector2.INF
var _perch_yaw := 0.0
static var _covers := {} # Einfaerbungen im Wald
static var _paint: ShaderMaterial

var floor_hp := 0.0 # darunter faellt niemand: Generaele entkommen vorher oder geben auf
var douse := -1 # Feuerschale, die dieser Trupp loeschen soll
var crank := -1 # Schleuse, die dieser Trupp umlegen soll
var truce := NONE
var open_t := 0.0 # steht offen und nimmt viel mehr Schaden
var secret := false # Rauna verschweigt ihre Tierform noch
var held := true # jemand ist nah genug, sie bleibt Herrin ihrer selbst
var ember_t := 0.0 # Waffen gluehen noch so lange, siehe Odrun
var lair := Vector2.ZERO # dorthin kehrt er danach zurueck
var terrain: Terrain
var kind := ""
var stats := {}
var side := GOOD
var pos := Vector2.ZERO
var yaw := 0.0
var path := PackedVector2Array()
var selected := false: set = _set_selected
var roaming := false
var pace := 1.0
var limit := INF # Marschtempo, damit eine Armee zusammenbleibt
var inside: Village # Anfuehrer in einem Dorf, solange nicht auf der Karte
var post: Outpost # steht oben auf diesem Turm
var breach: Gate # dieses fremde Tor versperrt den Weg und wird eingeschlagen
var beyond := Vector2.ZERO # dorthin wollte er
var berth := Vector2.INF # Belagerungsturm: sein Platz am Zaun
var span_t := 0.0 # so weit ist seine Bruecke heruntergeklappt
var _plank: MeshInstance3D
var _stairs: MeshInstance3D
var goal: Outpost # will auf diesen Turm
var scouting := false # Hasen erkunden auf eigene Faust
var left: Village # hier hat der Spieler den Anfuehrer herausgeholt, er geht nicht von selbst zurueck
var raze: Village # dieses Dorf soll der Trupp zerstoeren
var ally := false # Verbuendete, die fuer sich entscheiden
var vigil := false # Verbuendete, die einen Weg bewachen, bis ein Anfuehrer oder Bote sie abholt
var spot := Vector2.INF # Platz eines Postens
var siege_t := INF # dann greift die Horde den Posten an
var bonus := false # hat sich unterwegs angeschlossen und zaehlt nicht zur Truppengrenze
var faint := false # nur Verbuendete auf fernem Posten sehen ihn, der Spieler noch nicht
var mend_t := 0.0 # wird gerade geheilt
var tending := false # Heiler ist von selbst zu einem Verwundeten unterwegs
var tend_t := 0.0
var glow := GLOW # Kraft des Erweckers
var spotted_t := 0.0 # hat geschossen und ist dadurch zu sehen
# Selbsterhaltung der Horde
var rout_t := 0.0 # geht aus der Schussbahn
var react_t := 0.0 # hat gerade auf Beschuss reagiert

# Kampfzustand, wird von Battle gepflegt
var men := 0
var hp := 0.0
var foe: Squad
var home := Vector2.ZERO
var drag := 1.0 # Bremse durch Hindernisse
var burn_t := 0.0
var burn := 0.0
var _sword: MultiMeshInstance3D # Feuer an der Waffe eines Hueters: Tarin oder Vharoth
var _blaze: MultiMeshInstance3D # Flammen, solange der Trupp brennt
var trait_name := "" # Besonderheit eines Ogers
var wave := false # gehoert zu einem Angriff der Horde
var marching := false
var chasing := false
var hold := false
var firm := false # haelt die Stellung, bis ein neuer Befehl kommt
var advance := false # rueckt vor und greift unterwegs alles an
var beat := PackedVector2Array() # die beiden Enden einer Patrouille
var beat_t := 0.0
var ward: Squad # diesen Trupp beschuetzt er
var ward_at := Vector2.INF # Ort, den er beschuetzt. Bei einem Trupp geht der Ort mit
var ward_stay := Vector2.ZERO # hier wartet er, bis er gebraucht wird
var scatter := false # Katapult: viele kleine Steine statt eines grossen Felsens
var ring := Vector2.INF # Baustelle, um die sich die Pioniere stellen
var snub_t := 0.0 # der Feind war nicht zu erreichen, weiter zum Ziel
var hidden := false
var seen := true
var dead := false
var fighting := false
var combat_t := 0.0
var flee_t := 0.0
var ambush_t := 0.0
var shaken_t := 0.0 # ueberrumpelt: teilt kaum aus
var hidden_t := 0.0
var volley_t := 0.0
var repath_t := 0.0

var misty := false # steht im Nebel
var within := false # steht in der Burg
var forced := false # der Spieler hat das Ziel selbst gewaehlt
var craft := {} # Bauvorhaben: what, left, time, at
var band := 0 # Trupp, aus dem dieser hervorging
var shots := 0 # geworfene Felsen
var fling_t := 0.0 # Wurfarm schnellt hoch
static var _bands := 0
var toil_t := 0.0 # hantiert gerade mit Hammer und Saege
var work := "" # was die Pioniere gerade tun, fuer die Anzeige
var skill_t := 0.0 # so lange wirkt die Faehigkeit noch
var skill_wait := 0.0
var spurred := false # ein Unterhauptmann ist nah: Die Puste reicht doppelt so lange
var led := false # steht im Eidfeuer des Hauptmanns
var halo: MeshInstance3D # Ring am Boden unter den Helden
var _wave: MeshInstance3D # Ring, der sich bei der Eidflamme ausbreitet
var charge_t := 0.0 # Aufprall der Reiter
var stand_yaw := NAN # Blickrichtung, die der Spieler vorgegeben hat
var behind := false # hinter einem Berg, scheint durch
var _gap := GAP
var cold_t := 0.0 # friert in der Boee des Schneesturms
var haste_t := 0.0 # schneller durch den Ruf des Hauptmanns
var tired_t := 0.0 # erschoepft nach der Raserei

var wind := WIND # Puste zum Rennen, kommt im Stehen und langsam auch im Gehen zurueck
var running := false

var pets: Array[String] = [] # Spaehtiere, der Spaeher fuehrt beide
var _size := 1.0
var _cols := 8
var _full := 0 # Sollstaerke
var _speed := 4.2
var _men := PackedVector2Array()
var _yaws := PackedFloat32Array()
var _walk := PackedFloat32Array()
var _phase := PackedFloat32Array()
## Hauptfiguren bewegen sich eigen (star_of in stance.gdshaderinc): Netz -> Nummer
const STARS := {"hero": 0, "hero_blaze": 0, "sileth": 1, "odrun": 2, "rauna": 3, "pikk": 4, "ysmeth": 5, "merrowin": 6, "urshka": 7, "qarrith": 8, "vharoth": 9, "vharoth_frei": 10, "rauna_beast": 11, "hero_buch": 12, "hero_sitzt": 13}
enum { REST, TALK, RAGE, LAUGH, GRIEF, SHOCK, THINK, CALL, BOW, HEED_LEFT, HEED_RIGHT }
var _act := REST # Geste, die gerade zu sehen ist
var _act_far := 0.0 # wie weit sie ausgefuehrt ist
var _act_next := REST
var _act_goal := 0.0
var _act_left := INF
var show_yaw := NAN # im Film: hierhin wendet sich, wer spricht
var _spot := PackedInt32Array() # Platz in der Aufstellung, siehe Formation
var _buf := PackedFloat32Array()
var _disc_buf := PackedFloat32Array()
var _mm := MultiMesh.new()
var _discs := MultiMesh.new()
var _disc_node := MultiMeshInstance3D.new()
var _banner := MeshInstance3D.new()
var _settled := false
var _swing := 0.0
var _crouch := 0.0
var _body := MultiMeshInstance3D.new()
# Neuer Erwecker, bisher nur in der Testecke: Ein Heiler steigt im Dorf auf, heilt weiter einzeln und belebt auf Knopfdruck wieder
static var rebirth := false
const FRAIL := 60.0 # Lebenspunkte des neuen Erweckers, der Heiler hat 90
const RAISED := 1.0 / 3.0 # so viel eines Trupps steht hoechstens wieder auf
var _blot: MultiMeshInstance3D # Schattenflecken, nur auf Sparsam


func setup(t: Terrain, type: String, at: Vector2, facing: float) -> void:
	terrain = t
	kind = type
	stats = KINDS[type]
	if kind == "reviver" and rebirth:
		stats = stats.duplicate()
		stats["hp"] = FRAIL
	side = stats["side"]
	men = stats["men"]
	hp = men * stats["hp"]
	_full = men
	_cols = stats["cols"]
	_speed = stats["speed"]
	_gap = stats.get("gap", GAP)
	_size = stats.get("size", 1.0) * (1.0 if stats.has("machine") or type == "wagon" else BULK)
	if kind == "hare":
		pets.assign(Critter.KINDS.keys())
	pos = at
	home = at
	yaw = facing
	_bands += 1
	band = _bands
	if _meshes.is_empty():
		_make_meshes()
	for i in men:
		_spot.append(i)
		_men.append(_slot(i))
		_yaws.append(yaw)
		_walk.append(0.0)
		_phase.append(randf() * 0.9 + (i % 2) * 0.3)
	if terrain.near_cliff(pos):
		_men = _perch().duplicate()
	_buf.resize(men * FLOATS)
	_disc_buf.resize(men * 12)
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	# Farbe ausdruecklich auf Weiss: sonst multipliziert der Kompatibilitaets-Renderer Zufallswerte
	_mm.use_colors = true
	_mm.use_custom_data = true
	_mm.mesh = _meshes[stats.get("mesh", type)]
	_mm.instance_count = men
	_discs.transform_format = MultiMesh.TRANSFORM_3D
	_discs.mesh = _disc
	_discs.instance_count = men
	_body.multimesh = _mm
	_body.custom_aabb = AABB(Vector3(-14, -6, -14), Vector3(28, 14, 28))
	add_child(_body)
	if stats.get("mesh", "") == "hero" or type == "vharoth": # die Waffen der Hueter tragen Eidfeuer
		_sword = MultiMeshInstance3D.new()
		_sword.multimesh = MultiMesh.new()
		_sword.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		_sword.multimesh.use_colors = true
		_sword.multimesh.use_custom_data = true
		_sword.multimesh.mesh = Flame.blade(false, type == "vharoth")
		_sword.multimesh.instance_count = 1
		_sword.material_override = Flame.look("cold", 1, 2.311) if type == "vharoth" else Flame.look("oath", 1)
		_sword.custom_aabb = _body.custom_aabb
		_sword.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_sword)
	if type == "belfry":
		_body.custom_aabb = AABB(Vector3(-14, -6, -14), Vector3(28, 24, 28))
		_plank = MeshInstance3D.new()
		_plank.mesh = SiegeTower.plank().build(MeshKit.paint_material())
		add_child(_plank)
		_stairs = MeshInstance3D.new()
		_stairs.mesh = SiegeTower.stairs(SiegeTower.HIGH - Rampart.TOP + Castle.GROUND).build(MeshKit.paint_material())
		add_child(_stairs)
	add_to_group("squads")
	_disc_node.multimesh = _discs
	Looks.sign(_disc_node, Color("ffe08a"), Vector2(0.46, 0.05), 3.0, true, 0.3)
	_disc_node.custom_aabb = _body.custom_aabb
	_disc_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_disc_node.visible = false
	add_child(_disc_node)
	_banner.mesh = _banners[GOOD]
	_banner.visible = type == "herald" # nur der Bote traegt eine Flagge, alle anderen erkennt man am Zeichen
	add_child(_banner)
	if type in HEROES:
		halo = _aura(false, type == "sileth")
		add_child(halo)
		Looks.sign(halo, Color("b9dcff") if type == "sileth" else Color("ffd45c"), Vector2(1.68, 0.10), 4.0)
		_wave = _aura(true, type == "sileth")
		_wave.visible = false
		add_child(_wave)
	if thrift:
		_shade()
	_place(0.0)


## Marschbefehl des Spielers.
func order(target: Vector2) -> bool:
	if raging():
		return false
	if post:
		if target.distance_to(post.at) < 4.0:
			return false
		climb_down()
	if skill_t > 0.0 and standing():
		end_skill()
	raze = null
	breach = null
	berth = Vector2.INF
	unward()
	crank = -1
	craft = {}
	firm = false
	running = false
	advance = false
	beat.clear()
	forced = false
	scouting = false
	if left and target.distance_to(left.at) < left.yard:
		left = null
	goal = null
	stand_yaw = NAN
	limit = INF
	tending = false
	path = way(target)
	_settled = false
	foe = null
	chasing = false
	marching = not path.is_empty()
	if marching:
		home = path[-1]
		if combat_t > 0.0:
			flee_t = 3.0
	return marching


## Rennt auf dem Weg, den er gerade geht, bis die Puste ausgeht.
func dash() -> bool:
	if path.is_empty() and foe == null or wind < 1.0 or fighting or raging() or kind == "wagon" or stats.has("machine"):
		return false
	running = true
	return true


## Beschuetzt gerade jemanden oder etwas.
func warding() -> bool:
	return ward_at != Vector2.INF


## who: Trupp oder null, at: der Ort. Er bleibt stehen, wo er ist, und eilt erst bei Gefahr dorthin.
func protect(who: Squad, at: Vector2) -> void:
	if raging() or post: # vom Turm aus wehrt er ohnehin alles ab
		return
	var facing := yaw if is_nan(stand_yaw) or not path.is_empty() else stand_yaw
	order(pos)
	path.clear()
	marching = false
	flee_t = 0.0
	home = pos
	stand_yaw = facing
	ward = who
	ward_at = at
	ward_stay = pos


func unward() -> void:
	ward = null
	ward_at = Vector2.INF


## Vorruecken: wie ein Marsch, aber unterwegs wird gekaempft. Danach geht es weiter zum Ziel.
func charge_on(target: Vector2, between := PackedVector2Array()) -> bool:
	var ok := order(target)
	if raging():
		return false
	advance = true
	beat = between
	beat_t = 1.5
	flee_t = 0.0
	return ok


## Anhalten und stehen bleiben. Wehrt sich und schiesst, laeuft aber niemandem nach.
func stand() -> void:
	if raging():
		return
	unward()
	if not standing():
		order(pos)
	path.clear()
	marching = false
	chasing = false
	foe = null
	raze = null
	limit = INF
	home = pos
	stand_yaw = yaw
	firm = true


## Am Ziel des Vorrueckens: fertig, oder auf Patrouille wieder zurueck.
func carry_on(delta: float) -> void:
	if beat.is_empty():
		advance = false
		return
	beat_t -= delta
	if beat_t <= 0.0:
		var ends := beat.duplicate()
		charge_on(ends[0] if pos.distance_to(ends[0]) > pos.distance_to(ends[1]) else ends[1], ends)


## Der Trupp dreht sich auf der Stelle oder nach dem Marsch in diese Richtung.
func turn_to(angle: float) -> void:
	stand_yaw = angle
	_settled = false


## Weg zu einem Ort. Reiter kommen nicht durch den Wald, in Doerfer nur Anfuehrer.
func way(target: Vector2) -> PackedVector2Array:
	if kind == "belfry":
		target = terrain.clearing(target)
	return terrain.rampart.route(self, target, enters(target)) if terrain.rampart else terrain.find_path(pos, target, enters(target), mounted(), bulky())


## Belagerungsturm: faehrt gerade auf den Zaun zu. n zeigt nach innen.
func moor(at: Vector2, n: Vector2) -> bool:
	if at == berth:
		return false
	order(at - n * 9.0)
	if path.is_empty() and pos.distance_to(at - n * 9.0) > 4.0:
		return false
	path.append(at)
	marching = true
	home = at
	berth = at
	stand_yaw = atan2(n.x, n.y)
	return true


## Lebenspunkte, die der Trupp mit den Leuten haben kann, die er noch hat.
func cap() -> float:
	return men * float(stats["hp"])


## 1 = unverletzt. Unter RED verliert der Trupp Leute.
func health() -> float:
	return clampf(hp / maxf(cap(), 0.01), 0.0, 1.0)


## Staerke im Vergleich zum vollen Trupp.
func strength() -> float:
	return clampf(hp / (_full * float(stats["hp"])), 0.0, 1.0)


## Laenge der Lebensleiste: Sie bleibt voll und wechselt nur die Farbe, bis der Trupp im Roten ist. Erst dort wird sie kuerzer.
func bar() -> float:
	return clampf(strength() / RED, 0.0, 1.0)


## Marsch ohne Rueckzugsverhalten, fuer die Horde.
func go(target: Vector2) -> void:
	home = target
	path = way(target)
	_settled = false


## Im Wald bleiben die Baeume stehen, dafuer scheint der Trupp einfarbig durch.
## Rot heisst versteckt, helle Farben heissen im Wald, aber entdeckt.
func set_cover(in_wood: bool) -> void:
	var look: Material = null
	if hidden and side == GOOD:
		look = _covers["hidden"]
	elif in_wood or behind:
		look = _covers[side]
	if _body.material_overlay != look:
		_body.material_overlay = look
		_settled = false


## Goldener Ring am Boden, damit man den Hauptmann sofort findet.
static func _aura(blaze := false, silver := false) -> MeshInstance3D:
	var kit := MeshKit.new()
	for i in 24:
		var a := Vector3(sin(i * TAU / 24.0), 0, cos(i * TAU / 24.0))
		var b := Vector3(sin((i + 1) * TAU / 24.0), 0, cos((i + 1) * TAU / 24.0))
		var inner := 1.72 if blaze else 1.5
		kit.tri(a * inner, a * 1.85, b * 1.85, Color.WHITE)
		kit.tri(a * inner, b * 1.85, b * inner, Color.WHITE)
		if i % 6 == 0 and not blaze:
			var side := Vector3(a.z, 0, -a.x) * 0.3
			kit.tri(a * 1.85 - side, a * 2.5, a * 1.85 + side, Color.WHITE)
	var gold := StandardMaterial3D.new()
	gold.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gold.albedo_color = (Color("e8f4ff") if blaze else Color("b9dcff")) if silver else (Color("ff8a2a") if blaze else Color("ffd45c"))
	gold.cull_mode = BaseMaterial3D.CULL_DISABLED
	gold.no_depth_test = true
	var node := MeshInstance3D.new()
	node.mesh = kit.build(gold)
	node.position.y = 0.2
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


## Reitertrupps kommen nicht in den Wald. Falk ist allein unterwegs und findet auch dort einen Weg.
## Fahrbares Geraet macht einen Bogen um jeden Baum.
func bulky() -> bool:
	return stats.has("machine")


func mounted() -> bool:
	return kind == "rider"


## Wen die Verbuendeten auf ihren Posten anhoeren
func calls() -> bool:
	return leads() or kind == "herald"


func leads() -> bool:
	return kind in LEADERS


## Nur Anfuehrer duerfen in Doerfer, und nur in eigene ohne Anfuehrer.
func enters(p: Vector2) -> bool:
	return leads() and terrain.yard(p) in terrain.homes


## Haltung, in der sich der Trupp nicht von der Stelle bewegt.
## Kniende Schuetzen treffen weiter, sehen aber nicht weiter.
func kneeling() -> bool:
	return kind == "archer" and skill_t > 0.0 and path.is_empty()


func standing() -> bool:
	return post != null or skill_t > 0.0 and SKILLS[kind].has("stay") and not SKILLS[kind].has("roam")


## Verlaesst den Turm.
func climb_down() -> void:
	post.crew = null
	if post.fixed:
		pos = post.foot
		home = pos
	post = null
	_settled = false


## Beendet eine Haltung.
func end_skill() -> void:
	skill_t = 0.0
	skill_wait = SKILLS[kind]["wait"]
	_settled = false


## Verwandelt und ausser sich: hoert auf keinen Befehl.
func raging() -> bool:
	return beast() and (kind == "wolf" or not held)


## In Tierform
func beast() -> bool:
	return kind in ["wolf", "rauna"] and skill_t > 0.0


func use_skill() -> bool:
	if dead or kind not in SKILLS or skill_wait > 0.0:
		return false
	if SKILLS[kind].has("stay"):
		if skill_t > 0.0:
			end_skill()
			return true
		skill_t = INF
		if standing():
			path.clear()
			marching = false
			chasing = false
			foe = null
			raze = null
			home = pos
	else:
		skill_t = SKILLS[kind]["time"]
		skill_wait = SKILLS[kind]["wait"]
	if kind == "guard":
		shaken_t = 0.0
		_settled = false
	elif kind == "captain":
		_mm.mesh = _meshes["hero_blaze"]
		act(CALL, 1.0, 1.0)
	elif kind == "archer":
		volley_t = 1.5 # erst einrichten, dann schiessen
	elif kind == "rauna":
		_mm.mesh = _meshes["rauna_beast"]
		_settled = false
	elif kind == "wolf":
		_mm.mesh = _meshes["wolf_beast"]
		marching = false
		path.clear()
		flee_t = 0.0
		_settled = false
	return true


func tick_skill(delta: float) -> void:
	skill_wait = maxf(skill_wait - delta, 0.0)
	tired_t = maxf(tired_t - delta, 0.0)
	haste_t = maxf(haste_t - delta, 0.0)
	charge_t = maxf(charge_t - delta, 0.0)
	mend_t = maxf(mend_t - delta, 0.0)
	if _wave:
		var since: float = SKILLS[kind]["time"] - skill_t
		_wave.visible = skill_t > 0.0 and since < 0.6
		_wave.scale = Vector3.ONE * lerpf(1.0, 5.0, clampf(since / 0.6, 0.0, 1.0))
	if skill_t <= 0.0:
		return
	skill_t -= delta
	if skill_t <= 0.0:
		_settled = false
	if skill_t <= 0.0 and kind == "captain":
		_mm.mesh = _meshes["hero"]
	if skill_t <= 0.0 and kind in ["wolf", "rauna"]:
		_mm.mesh = _meshes[kind]
		tired_t = 8.0
		foe = null
		home = pos


func attack(target: Squad) -> void:
	if raging():
		return
	if standing() and post == null:
		end_skill()
	raze = null
	craft = {}
	unward()
	firm = false
	advance = false
	beat.clear()
	forced = true
	scouting = false
	goal = null
	foe = target
	marching = false
	flee_t = 0.0
	repath_t = 0.0


func face(target: Vector2, delta: float) -> void:
	yaw = rotate_toward(yaw, atan2(target.x - pos.x, target.y - pos.y), 3.0 * delta)
	_settled = false


## Zieht Schaden ab und liefert die Plaetze der Gefallenen. Erst wenn der Trupp im roten Bereich ist,
## fallen Leute, und zwar gerade so viele, dass die uebrigen an seinem oberen Rand stehen.
func hurt(damage: float) -> PackedVector2Array:
	var fallen := PackedVector2Array()
	hp = maxf(hp - damage, floor_hp)
	combat_t = 3.0
	var left := maxi(0, ceili(hp / (float(stats["hp"]) * RED) - 0.0001))
	while men > left:
		var i := randi_range(0, men - 1)
		fallen.append(_men[i])
		_men.remove_at(i)
		_yaws.remove_at(i)
		_walk.remove_at(i)
		_phase.remove_at(i)
		_spot.remove_at(i)
		men -= 1
	if not fallen.is_empty():
		_mm.visible_instance_count = men
		_discs.visible_instance_count = men
		_settled = false
	dead = men <= 0
	return fallen


## Gibt Leute ab, die etwas anderes uebernehmen. Sie kommen nicht wieder.
func detach(n: int) -> void:
	var part := health()
	for i in mini(n, men - 1):
		_full -= 1
		men -= 1
		_men.remove_at(men)
		_yaws.remove_at(men)
		_walk.remove_at(men)
		_phase.remove_at(men)
		_spot.remove_at(men)
	hp = part * cap()
	_mm.visible_instance_count = men
	_discs.visible_instance_count = men
	_settled = false


## Heilt Verletzte. Gefallene kommen dadurch nicht zurueck.
func heal(amount: float) -> void:
	if dead:
		return
	hp = minf(hp + amount, cap())


## Holt Gefallene zurueck in die Reihen.
func revive(n: int) -> void:
	if dead:
		return
	var before := men
	while men < _full and men < before + n:
		_men.append(pos)
		_yaws.append(yaw)
		_walk.append(0.0)
		_phase.append(randf() * 0.9 + (men % 2) * 0.3)
		var free := 0
		while free in _spot:
			free += 1
		_spot.append(free)
		men += 1
		hp += float(stats["hp"]) * YELLOW
	if men != before:
		_mm.visible_instance_count = men
		_discs.visible_instance_count = men
		_settled = false


## Nach dem Laden: Darstellung an die gesicherten Werte anpassen.
func restored() -> void:
	if kind == "hare" and men > 1: # Stand aus der Zeit, als sie zu zweit unterwegs waren
		_full = 1
		men = 1
		_men.resize(1)
		_yaws.resize(1)
		_walk.resize(1)
		_phase.resize(1)
		_spot.resize(1)
		_spot[0] = 0
		pets.assign(Critter.KINDS.keys())
	if _mm.instance_count != _full:
		_buf.resize(_full * FLOATS)
		_disc_buf.resize(_full * 12)
		_mm.instance_count = _full
		_discs.instance_count = _full
	_mm.visible_instance_count = men
	_discs.visible_instance_count = men
	if kind == "captain":
		_mm.mesh = _meshes["hero_blaze" if skill_t > 0.0 else "hero"]
	if kind in ["wolf", "rauna"]:
		_mm.mesh = _meshes[kind + "_beast" if beast() else kind]
	visible = inside == null
	_settled = false
	_place(0.0)


## Staerkere Gegner in spaeten Wellen.
func toughen(factor: float) -> void:
	stats = stats.duplicate()
	stats["hp"] *= factor
	hp *= factor


## Spielzeit fuer die Bewegungen, damit in der Pause alles stillsteht.
static func tell_time(clock: float) -> void:
	Flame.tell_time(clock)
	if _paint == null:
		return
	_paint.set_shader_parameter("clock", clock)
	for cover: ShaderMaterial in _covers.values():
		cover.set_shader_parameter("clock", clock)


func _set_selected(on: bool) -> void:
	selected = on
	_disc_node.visible = on


func _slot(i: int) -> Vector2:
	if ring != Vector2.INF:
		return ring + Vector2.from_angle(i * TAU / men + 0.3) * (4.7 + 0.5 * (i % 2)) # rund um die Baustelle
	if post:
		# Dicht an dicht auf der Plattform
		var side_by := ceili(sqrt(float(_full)))
		var gap := 4.0 / side_by
		return pos + Vector2(i % side_by - (side_by - 1) / 2.0, i / side_by - (side_by - 1) / 2.0) * gap
	var line := terrain.rampart.lane(pos) if terrain.rampart and not stats.has("machine") else {}
	if not line.is_empty():
		# Zu zweit nebeneinander durch den Belagerungsturm
		var n: Vector2 = line["n"]
		var up := 1.0 if n.dot(Vector2(sin(yaw), cos(yaw))) >= 0.0 else -1.0
		var far: float = (pos - line["mid"]).dot(n) - up * (i / 2 - (men - 1) / 4.0) * 1.0
		return line["mid"] + n * minf(far, 13.4) + n.orthogonal() * ((i % 2 - 0.5) * 1.3 if men > 1 else 0.0)
	var rows := ceili(float(men) / _cols)
	var row := i / _cols
	var in_row := _cols if row < rows - 1 else men - row * _cols
	var across := (i % _cols - (in_row - 1) / 2.0) * _gap
	var back := (row - (rows - 1) / 2.0) * _gap * 1.15
	if Formation.loose(kind):
		# Nach Verlusten ruecken alle etwas zusammen. Verwandelte Woelfe brauchen mehr Platz
		var at := Formation.place(kind, _spot[i], KINDS[kind]["men"]) * _gap * sqrt(maxf(float(men) / KINDS[kind]["men"], 0.35)) * (1.3 if raging() else 1.0)
		across = at.x
		back = at.y
	if kind == "guard" and skill_t > 0.0:
		# Schild an Schild
		across *= 0.66
		back *= 0.62
	if fighting:
		# Im Nahkampf ruecken die Reihen vor und geraten etwas durcheinander
		back -= 0.7 + sin(_phase[i] * 31.0 + _swing) * 0.35
		across += cos(_phase[i] * 47.0 + _swing * 0.8) * 0.3
	var fwd := Vector2(sin(yaw), cos(yaw))
	return pos + Vector2(fwd.y, -fwd.x) * across - fwd * back


## Am Felsrand: Jeder steht auf derselben Hoehe wie die Mitte des Trupps, wer dort keinen Platz in der Reihe hat,
## rueckt daneben auf. Niemand steht im anderen, niemand rutscht hinunter.
func _perch() -> PackedVector2Array:
	var state := [men, fighting, skill_t > 0.0, ring]
	if _perched.size() == men and _perch_for == state and pos.distance_to(_perch_at) < 0.6 and absf(angle_difference(yaw, _perch_yaw)) < 0.2:
		return _perched
	_perch_for = state
	_perch_at = pos
	_perch_yaw = yaw
	_perched.resize(men)
	var near := _gap * 0.8 # so dicht duerfen sie stehen
	var late := PackedInt32Array()
	var taken := PackedVector2Array()
	for i in men:
		var q := _slot(i)
		if terrain.level_with(pos, q):
			_perched[i] = q
			taken.append(q)
		else:
			late.append(i)
	if late.is_empty():
		return _perched
	var free := PackedVector2Array()
	for z in range(-7, 8):
		for x in range(-7, 8):
			var q := pos + Vector2(x + 0.5 * (z & 1), z * 0.87) * near
			var clear := terrain.level_with(pos, q)
			for t in taken:
				if not clear:
					break
				clear = t.distance_squared_to(q) > near * near * 0.8
			if clear:
				free.append(q)
	for i in late:
		var want := _slot(i)
		var best := -1
		var least := INF
		for k in free.size():
			var d := free[k].distance_to(want) + free[k].distance_to(pos) * 0.5
			if d < least:
				least = d
				best = k
		if best < 0:
			_perched[i] = terrain.keep(pos, want)
			continue
		_perched[i] = free[best]
		free.remove_at(best)
	return _perched


func step(delta: float) -> void:
	if post == null and terrain.yard(pos) != Vector3.ZERO and not enters(pos):
		# In ein Dorf duerfen nur Anfuehrer, alle anderen werden hinausgeschoben
		pos = pos.move_toward(terrain.outside(pos), maxf(_speed, 5.0) * 1.5 * delta)
		if path.is_empty():
			home = terrain.outside(home)
		_settled = false
	if running and (wind <= 0.0 or fighting or path.is_empty() and foe == null):
		running = false
	var rate := -1.0 if running else (0.36 if path.is_empty() and not fighting else 0.15)
	if spurred:
		rate *= 0.5 if running else 2.0
	wind = clampf(wind + rate * delta, 0.0, WIND)
	# Wegpunkte, an denen der Trupp schon vorbeigeschoben wurde, nicht noch einmal anlaufen
	while path.size() > 1 and pos.distance_to(path[1]) < path[0].distance_to(path[1]) and terrain.open((pos + path[1]) / 2.0, enters(path[-1])):
		path.remove_at(0)
	if not path.is_empty():
		var to := path[0] - pos
		var go := minf(_speed, limit) * pace * drag * delta * (DASH if running else 1.0)
		if terrain.in_forest(pos):
			go *= 0.65
		if terrain.snow and not terrain.on_road(pos):
			go *= 0.85
		if terrain.height(pos.x, pos.y) < Terrain.WATER:
			go *= 0.4 if terrain.rain else 0.6
		var want := atan2(to.x, to.y)
		if to.length() > 0.5:
			yaw = rotate_toward(yaw, want, 2.6 * delta)
		# In engen Kurven langsamer, damit die Reihen zusammenbleiben
		go *= clampf(1.15 - absf(angle_difference(yaw, want)) * 0.6, 0.25, 1.0)
		var next := path[0] if to.length() <= go else pos + to.normalized() * go
		if terrain.bars(self, next):
			pass # wartet vor dem Tor
		elif to.length() <= go:
			pos = path[0]
			path.remove_at(0)
			if path.is_empty():
				marching = false
		else:
			pos = next
		_settled = false
	elif not is_nan(stand_yaw) and not fighting and foe == null:
		yaw = rotate_toward(yaw, stand_yaw, 2.2 * delta)
		if absf(angle_difference(yaw, stand_yaw)) > 0.01:
			_settled = false
	elif roaming:
		order(Vector2(randf_range(-55, 55), randf_range(-55, 55)))
	if fighting:
		_swing += delta * 2.0
		_settled = false
	if work != "":
		toil_t = 0.3
	if burn_t > 0.0 or _blaze and _blaze.visible:
		_settled = false
	if toil_t > 0.0:
		toil_t -= delta
		_settled = false
	if not _settled:
		# Wen der Spieler nicht sieht, der rueckt nur zehnmal in der Sekunde nach
		_late += delta
		if visible or _late >= 0.1 or star() >= 0:
			_place(_late)
			_late = 0.0


## Nummer der Hauptfigur oder -1
func star() -> int:
	return -1 if KGame.classic or _full > 1 else STARS.get("rauna_beast" if kind == "rauna" and beast() else stats.get("mesh", kind), -1)


## Geste einer Hauptfigur, secs = wie lange. Alle anderen bleiben, wie sie sind.
func act(what: int, much := 1.0, secs := INF) -> void:
	_act_next = what
	_act_goal = clampf(much, 0.0, 1.0) if what != REST else 0.0
	_act_left = secs
	_settled = false


## Steht jemand im Film, laeuft nur die Geste weiter
func pose(delta: float) -> void:
	if star() >= 0 and (_act_next != _act or _act_far != _act_goal or _act_left < INF or not is_nan(show_yaw) or absf(angle_difference(_yaws[0], yaw)) > 0.5):
		_place(delta)


func _gesture(delta: float) -> void:
	_act_left -= delta
	if _act_left <= 0.0:
		_act_next = REST
		_act_goal = 0.0
		_act_left = INF
	# Erst zurueck in die Ruhe, dann in die naechste Geste
	_act_far = move_toward(_act_far, _act_goal if _act == _act_next else 0.0, delta * 2.8)
	if _act_far == 0.0 and _act != _act_next:
		_act = _act_next


var _hop := 0.0 # Takt der Kroeten
var _late := 0.0 # Zeit seit dem letzten Nachruecken


func _place(delta: float) -> void:
	var ground := (terrain.foot(pos.x, pos.y) if kind != "belfry" else terrain.soil(pos.x, pos.y)) + (post.lift if post else 0.0)
	position = Vector3(pos.x, ground, pos.y)
	var busy := not path.is_empty() or fighting or fling_t > 0.0 or toil_t > 0.0
	var rage := 1.0 if fighting or fling_t > 0.0 else (0.75 if toil_t > 0.0 else 0.0)
	var wide := 4.2 if stats.has("machine") else 1.0
	var wheeled := kind == "wagon" or stats.has("machine")
	var low := 1.0 if hidden else 0.0
	if kneeling():
		low = 1.5
	_crouch = move_toward(_crouch, low, 2.5 * delta) if delta > 0.0 else low
	if _crouch != low:
		busy = true
	_hop = fposmod(_hop + delta * 5.0, TAU)
	var role := star()
	if role >= 0:
		_gesture(delta)
		busy = busy or _act != _act_next or _act_far != _act_goal or _act_left < INF
	var tight := terrain.near_cliff(pos) and post == null and (terrain.rampart == null or terrain.rampart.lane(pos).is_empty()) and kind != "belfry"
	var plain := terrain.plain(pos, 16.0)
	var perch := _perch() if tight else PackedVector2Array()
	var mixed: bool = _full > 1 and KGame.varied(stats.get("mesh", kind))
	for i in men:
		var p := _men[i]
		var to := (perch[i] if tight else _slot(i)) - p
		var d := to.length()
		var speed := 0.0
		if d > 0.03:
			var move := minf(d, minf(_speed * (1.7 * DASH if running else 1.7), d * 5.0 + 0.4) * delta)
			var q := p + to / d * move
			if tight and terrain.is_cliff(q):
				# Um die Felskante herum statt hindurch
				q = p.move_toward(pos, move * 1.5)
			p = q
			_men[i] = p
			speed = clampf(move / maxf(delta, 0.0001) / _speed, 0.0, 1.35 if running else 1.0)
		var rest := yaw if fighting or post else yaw + Formation.glance(kind, _spot[i])
		if ring != Vector2.INF:
			rest = atan2(ring.x - p.x, ring.y - p.y)
		var want := atan2(to.x, to.y) if d > 0.9 else rest
		if not is_nan(show_yaw):
			rest = show_yaw
			want = show_yaw
		_yaws[i] = rotate_toward(_yaws[i], want, (6.0 if is_nan(show_yaw) else 3.0) * delta)
		_walk[i] = move_toward(_walk[i], speed, 5.0 * delta)
		if d > 0.03 or _walk[i] > 0.0 or absf(angle_difference(_yaws[i], rest)) > 0.01:
			busy = true
		var h := 0.0 if post or kind == "belfry" else (terrain.sole(p.x, p.y) if plain else terrain.foot(p.x, p.y)) - ground
		if kind == "toad": # jede huepft in ihrem eigenen Takt
			h += absf(sin(_hop + _phase[i] * 7.0)) * 0.75 * minf(_walk[i], 1.0)
		var s := sin(_yaws[i])
		var c := cos(_yaws[i])
		var o := i * FLOATS
		var tall := _size * (0.95 + 0.1 * fposmod(_phase[i] * 53.7, 1.0) if mixed else 1.0) # nicht jeder ist gleich gross
		_buf[o] = c * tall
		_buf[o + 2] = s * tall
		_buf[o + 3] = p.x - pos.x
		_buf[o + 5] = tall
		_buf[o + 7] = h
		_buf[o + 8] = -s * tall
		_buf[o + 10] = c * tall
		_buf[o + 11] = p.y - pos.y
		_buf[o + 12] = 1.0
		_buf[o + 13] = 1.0
		_buf[o + 14] = 1.0
		_buf[o + 15] = 1.0
		_buf[o + 16] = (_phase[i] if not wheeled else -1.0 - _phase[i]) if role < 0 else 8.0 + _act + 0.96 * _act_far
		_buf[o + 17] = _walk[i] if role < 0 else 2.0 * role + _walk[i]
		_buf[o + 18] = rage
		_buf[o + 19] = _crouch
		if selected:
			o = i * 12
			_disc_buf[o] = wide
			_disc_buf[o + 3] = p.x - pos.x
			_disc_buf[o + 5] = 1.0
			_disc_buf[o + 7] = h + 0.12
			_disc_buf[o + 10] = wide
			_disc_buf[o + 11] = p.y - pos.y
	_mm.buffer = _buf
	if _blot:
		_stain()
	if _plank:
		_swing_bridge()
	if _sword:
		_sword.multimesh.mesh = Flame.blade(_mm.mesh == _meshes["hero_blaze"], kind == "vharoth")
		_sword.multimesh.buffer = _buf
	_scorch()
	if selected:
		_discs.buffer = _disc_buf
	if men > 0:
		var lead := _men[mini(_cols / 2, men - 1)] + Vector2(sin(yaw), cos(yaw)) * 1.1
		if Formation.loose(kind):
			lead = _men[maxi(_spot.find(0), 0)] + Vector2(sin(yaw), cos(yaw)) * 0.4 + Vector2(cos(yaw), -sin(yaw)) * 0.8
		if kind == "captain":
			# Banner schraeg hinter der Hauptfigur, damit es sie nie verdeckt
			lead = _men[0] - Vector2(sin(yaw), cos(yaw)) * 0.9 + Vector2(cos(yaw), -sin(yaw)) * 1.5
		_banner.position = Vector3(lead.x - pos.x, 0.0 if post else terrain.foot(lead.x, lead.y) - ground, lead.y - pos.y)
		_banner.rotation.y = yaw
	_settled = not busy


## Stufe Sparsam: einfache Figuren schon aus der Naehe und ein weicher Fleck statt echter Schatten je Soldat.
static func scrimp(on: bool, tree: SceneTree) -> void:
	thrift = on
	for s: Squad in tree.get_nodes_in_group("squads"):
		s._shade()


func _shade() -> void:
	var flat := thrift and not stats.has("machine") and kind != "wagon"
	_body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if flat else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	if flat == (_blot != null):
		return
	if not flat:
		_blot.queue_free()
		_blot = null
		return
	var wide := 1.9 if mounted() or kind == "toad" else 1.0
	if wide not in _stains:
		_stains[wide] = _stain_quad(wide)
	_blot = MultiMeshInstance3D.new()
	_blot.multimesh = MultiMesh.new()
	_blot.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_blot.multimesh.use_colors = true
	_blot.multimesh.use_custom_data = true
	_blot.multimesh.mesh = _stains[wide]
	_blot.custom_aabb = _body.custom_aabb
	_blot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_blot)
	_settled = false
	if not _buf.is_empty() and men > 0:
		_stain()


## Die Flecken stehen genau dort, wo die Soldaten stehen.
func _stain() -> void:
	var mm := _blot.multimesh
	if mm.instance_count != _mm.instance_count:
		mm.instance_count = _mm.instance_count
	mm.visible_instance_count = _mm.visible_instance_count
	mm.buffer = _buf


static func _stain_quad(wide: float) -> Mesh:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(1, 0, 1), Vector3(-1, 0, 1)])
	arr[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)])
	arr[Mesh.ARRAY_TEX_UV2] = PackedVector2Array([Vector2(wide, 0), Vector2(wide, 0), Vector2(wide, 0), Vector2(wide, 0)])
	arr[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://scripts/blot.gdshader")
	mesh.surface_set_material(0, mat)
	return mesh


## Bruecke des Belagerungsturms: Sie haengt am Turm und klappt mit span_t herunter.
func _swing_bridge() -> void:
	var turn := Basis(Vector3.UP, _yaws[0])
	var at := Vector3(_men[0].x - pos.x, 0, _men[0].y - pos.y)
	_plank.transform = Transform3D(turn * Basis(Vector3.RIGHT, -1.45 * (1.0 - smoothstep(0.0, 1.0, span_t))), at + turn * SiegeTower.HINGE)
	_stairs.transform = Transform3D(turn, at)
	_stairs.visible = span_t >= 1.0


## Wer brennt, traegt kleine Flammen: hoechstens sechs je Trupp.
func _scorch() -> void:
	if burn_t <= 0.0 or men == 0:
		if _blaze:
			_blaze.visible = false
		return
	if _blaze == null:
		_blaze = Flame.crowd(6, 1.5, 2.3)
		add_child(_blaze)
	_blaze.visible = true
	var many := mini(men, 6)
	_blaze.multimesh.visible_instance_count = many
	var big := 1.0 if _full > 1 else 1.5
	for i in many:
		var o := i * men / many * FLOATS
		_blaze.multimesh.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * big * minf(burn_t + 0.3, 1.0)), Vector3(_buf[o + 3], _buf[o + 7] + 0.35 * _size, _buf[o + 11])))


## Wo der Hase steht, dem dieses Tier gehoert.
func pet_spot(kind_of: String) -> Vector2:
	return (pos if _men.is_empty() else _men[0]) + Vector2(cos(yaw), -sin(yaw)) * (-0.55 if kind_of == "owl" else 1.5)


## Nach dem Auswaehlen einmal neu setzen, damit die Ringe an der richtigen Stelle liegen.
func wake() -> void:
	_settled = false


## Der Erwecker: Gestalt wie ein Heiler, aber in Gruen und Gold und mit leuchtendem Kranz.
static func _reviver(base: ArrayMesh, mat: Material) -> ArrayMesh:
	var arr := base.surface_get_arrays(0)
	var pts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var cols: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	var top := 0.0
	for i in cols.size():
		var c := cols[i]
		top = maxf(top, pts[i].y)
		if c.r > c.g + 0.12 and c.b > c.g + 0.04:
			cols[i] = Color("0e6b4a").lerp(Color("8df0b0"), clampf(c.get_luminance() * 1.1, 0.0, 1.0))
	arr[Mesh.ARRAY_COLOR] = cols
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var k := MeshKit.new()
	for i in 12:
		var a := i * TAU / 12.0
		k.cone(Vector3(sin(a) * 0.62, top * 0.42 + 0.08 * (i % 2), cos(a) * 0.62), 0.09, 0.0, 0.3, 4, Color("fff0a0") if i % 2 else Color("8dffc8"))
	var arr2 := k.build(mat).surface_get_arrays(0)
	var sum := []
	sum.resize(Mesh.ARRAY_MAX)
	var order: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] else PackedInt32Array(range(pts.size()))
	for slot: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV]:
		var part: Variant = arr[slot].duplicate()
		part.clear()
		for i in order:
			part.append(arr[slot][i])
		part.append_array(arr2[slot])
		sum[slot] = part
	out = ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, sum)
	out.surface_set_material(0, mat)
	return out


## Netz einer Figur, wie es die Trupps gerade tragen ("hero" = Hauptmann)
static func figure(kind: String) -> ArrayMesh:
	if _meshes.is_empty():
		_make_meshes()
	return _meshes[kind]


## Verzierte Figuren fuer die Grafikstufen Hoch und Ultra. Vorhandene Trupps wechseln sofort.
static func adorn(on: bool, tree: SceneTree) -> void:
	_ornate = on
	_classic = KGame.classic
	_swap(tree)


## Von weit oben genuegt ein Drittel der Dreiecke. Etwas Spielraum, damit es an der Grenze nicht hin und her springt.
static func see_from(dist: float, tree: SceneTree) -> void:
	var men := 0
	for s: Squad in tree.get_nodes_in_group("squads"):
		if s.visible:
			men += s.men
	_crowded = men > (CROWD - 80 if _crowded else CROWD)
	var away := AWAY * (0.62 if lean else (0.83 if _crowded else 1.0)) * (0.72 if Looks.now == Looks.WILDS else 1.0) # im Alten Wald schon frueher: klare, ruhige Figuren
	if thrift:
		away = 24.0 # Sparsam
	_distant = dist > (away - 6.0 if _distant else away)
	_swap(tree)


static func _swap(tree: SceneTree) -> void:
	if _dressed == _set_of():
		return
	var before := _meshes
	if _sets.has(_set_of()):
		_meshes = _sets[_set_of()]
		_dressed = _set_of()
	else:
		_meshes = {}
		_make_meshes()
	for s: Squad in tree.get_nodes_in_group("squads"):
		for figure: String in before:
			if s._mm.mesh == before[figure]:
				s._mm.mesh = _meshes[figure]
				s._settled = false
				break
	for node: MultiMeshInstance3D in tree.get_nodes_in_group("figures"):
		for figure: String in before:
			if node.multimesh.mesh == before[figure]:
				node.multimesh.mesh = _meshes[figure]
				break


static var _classic: bool = KGame.classic
static var _distant := false
static var thrift := false # Stufe Sparsam
static var _stains := {} # Breite -> Fleck
static var lean := false # Sparstufe: einfache Figuren schon aus der Naehe
static var _dressed := -1 # welcher Satz Figuren gerade zu sehen ist
static var _crowded := false
const CROWD := 380 # ab so vielen sichtbaren Soldaten kommt die einfache Fassung frueher
const AWAY := 52.0 # ab dieser Entfernung der Kamera die einfache Fassung


static func _set_of() -> int:
	return int(_ornate) + 2 * int(_classic) + 4 * int(_distant)


static func _make_meshes() -> void:
	if _distant and not _sets.has(_set_of() - 4):
		# Die Fernfassung baut auf der nahen auf. Fehlt die noch, etwa nach dem Umstellen der Grafik, entsteht sie zuerst.
		var far := _meshes
		_distant = false
		_meshes = {}
		_make_meshes()
		_distant = true
		_meshes = far
	_sets[_set_of()] = _meshes
	_dressed = _set_of()
	if _distant:
		# Fernfassung: nur die Trupps sind einfacher, alles andere ist dasselbe Netz
		_meshes.merge(_sets[_dressed - 4])
		if not _classic:
			for figure: String in KGame.FAR:
				_meshes[figure] = KGame.build_far(figure, _paint)
				Looks.enroll(_meshes[figure], [], true)
		return
	var blue := Color("2f69b3")
	var gold := Color("e0b85a")
	var wood := Color("7a5a38")
	var leather := Color("5a3d27")
	var mat := _paint
	if mat == null:
		mat = ShaderMaterial.new()
		_paint = mat
		mat.shader = load("res://scripts/soldier.gdshader")
	Looks.raw = true
	for figure: String in KGame.KINDS:
		_meshes[figure] = KGame.build(figure, mat, _ornate)
		if _ornate:
			_meshes[figure] = Trim.dress(_meshes[figure], figure, mat) # nur bei den klassischen Figuren

	_meshes["reviver"] = _reviver(_meshes["healer"], mat)
	Looks.raw = false
	for figure: String in KGame.KINDS + ["reviver"]:
		Looks.enroll(_meshes[figure], [], true)

	_meshes["wagon"] = Machines.wagon().build(mat)
	_meshes["ram"] = Machines.ram(false).build(mat)
	_meshes["belfry"] = SiegeTower.build().build(mat)
	_meshes["hordram"] = Machines.ram(true).build(mat)
	_meshes["sapper"] = Machines.sapper().build(mat)
	for horde: bool in [false, true]:
		var rig := MeshKit.new()
		Machines.catapult(rig, rig, horde, Vector2(2, 1.5))
		for x: float in [-2.2, 2.2]:
			Machines.crew(rig, "goblin" if horde else "engineer", Vector3(x, 0, 0))
			Machines.crew(rig, "goblin" if horde else "engineer", Vector3(x, 0, -2.0))
		_meshes["hurler" if horde else "catapult"] = rig.build(mat)

	for c: Array in [["hidden", Color(0.95, 0.12, 0.08, 0.72), true], [GOOD, Color(1.0, 0.86, 0.55, 0.45), false], [EVIL, Color(0.65, 0.25, 0.75, 0.5), false]]:
		var cover := ShaderMaterial.new()
		cover.shader = load("res://scripts/cover.gdshader")
		cover.set_shader_parameter("tint", c[1])
		cover.set_shader_parameter("fade_in", c[2])
		_covers[c[0]] = cover

	# Flagge des Boten: langes Tuch mit goldener Raute
	var b := MeshKit.new()
	b.box(Vector3(0, 1.7, 0), Vector3(0.08, 3.4, 0.08), wood)
	b.box(Vector3(0, 3.2, 0), Vector3(1.0, 0.07, 0.07), gold)
	b.box(Vector3(0, 2.62, 0.03), Vector3(0.85, 1.05, 0.05), blue)
	var gem := BoxMesh.new()
	gem.size = Vector3(0.36, 0.36, 0.09)
	b.add(gem, Transform3D(Basis(Vector3.BACK, PI / 4.0), Vector3(0, 2.68, 0.03)), gold)
	b.cone(Vector3(0, 3.55, 0), 0.13, 0.0, 0.35, 4, gold)
	_banners[GOOD] = b.build(MeshKit.paint_material())

	var ring := TorusMesh.new()
	ring.inner_radius = 0.4
	ring.outer_radius = 0.54
	ring.rings = 12
	ring.ring_segments = 3
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color("ffd45c")
	ring.material = glow
	_disc = ring

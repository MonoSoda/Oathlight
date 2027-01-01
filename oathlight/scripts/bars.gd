class_name Bars
extends Control
## Zeichnet Lebensbalken und Zustand ueber die Trupps.

var cam: Camera3D
var squads: Array[Squad] = []
var mission_fort: Village # Krummbach vor dem Gespraech: dort wird nicht gebaut
var villages: Array[Village] = []
var critters: Array[Critter] = []
var gates: Array[Gate] = []
var worn := false # hier flicken nur Pioniere, Beschaedigtes traegt einen Hammer
var bridges: Array[Bridge] = []
var fords: Array[Ford] = []
var sites: Array[Works.Site] = []
var outposts: Array[Outpost] = []
var reclaim: Reclaim # Kapitel 1: hierhin muss Tarin, solange das Feuer aus ist
var nests: Array[Outpost] = [] # Tuerme im Zaun eines Aussenpostens
var fires: Array[Brazier] = []
var hunt: Hunt
var tally: Tally
var duel: Duel
var moor: Moor
var relief: Relief
var beacon := Rect2() # Schild mit dem Hilferuf, zum Antippen
## Zeichen auf dem Banner je Truppenart
const SIGNS := {"guard": "wall", "spear": "spear", "hunter": "quiver", "dwarf": "axe", "archer": "archer", "rider": "horse", "hare": "hare", "wolf": "wolf", "cat": "cat", "healer": "heal", "reviver": "life", "engineer": "hammer", "captain": "crown", "officer": "star", "herald": "letter", "pikk": "goblin", "wagon": "wagon", "catapult": "catapult", "ram": "ram", "belfry": "belfry", "hordram": "ram", "hurler": "catapult", "ogre": "club", "darkelf": "archer", "ysmeth": "crown", "merrowin": "crown", "odrun": "anvil", "rauna": "wolf", "urshka": "crown", "sileth": "star", "sapper": "hammer", "goblin": "goblin", "slinger": "slinger", "toad": "toad", "orc": "orc", "undead": "skull", "imp": "imp"}
const CLOTH := Vector2(30, 27)
var _signs := {} # Bilder festhalten, sonst bleiben sie weiss
var _tags: Array = [] # [Flaeche, Trupp] der gezeichneten Banner, zum Antippen
var _aimed := {} # angegriffener Trupp oder Dorf -> seit wann (ms), fuer das Aufblitzen
var _sent := {} # ausgewaehlter Angreifer -> [Ziel, seit wann (ms)], fuer das Verblassen der Linie
var paused := false # dann sind die Marschbefehle eingezeichnet


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


## Trupp, dessen Banner an dieser Stelle steht. Das zuletzt gezeichnete liegt oben.
func pick(at: Vector2) -> Squad:
	for i in range(_tags.size() - 1, -1, -1):
		var s: Variant = _tags[i][1]
		if is_instance_valid(s) and not s.dead and s.visible and _tags[i][0].has_point(at):
			return s
	return null


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var font := get_theme_default_font()
	var aims := _targets()
	for what: Node3D in aims:
		_draw_ring(what, aims[what])
	_draw_leads(aims)
	for v in villages:
		_draw_village(v, font)
	_draw_critters(font)
	for g in gates:
		_draw_gate(g, font)
	for b in bridges:
		_draw_bridge(b, font)
	for f in fords:
		var w := Vector3(f.at.x, 4.2, f.at.y)
		if not cam.is_position_behind(w):
			_text(font, cam.unproject_position(w), tr("Furt"), 13, Color("bfe6ea"))
	for s in sites:
		if not s.open:
			continue
		_draw_site(s, font)
	_draw_towers(font)
	_draw_nests(font)
	if reclaim and reclaim.stage != Reclaim.TAKE and not reclaim.lit:
		_arrow(font, reclaim.position + Vector3(0, 15.5, 0), tr("Aldwins Turm"))
	for f in fires:
		_draw_fire(f, font)
	if tally:
		_draw_forge(font)
	if moor:
		_draw_moor(font)
	if worn:
		_draw_hammers()
	if paused:
		_draw_orders()
	_draw_boss(font)
	_draw_plea(font)
	_tags.clear()
	var alone := squads.filter(func(s: Squad) -> bool: return s.selected).size() == 1
	for s in squads:
		if not s.visible or s.dead:
			continue
		var w := s.position + Vector3(0, 4.6, 0)
		if cam.is_position_behind(w):
			continue
		var p := cam.unproject_position(w)
		if s.kind == "ysmeth":
			_text(font, Vector2(p.x, p.y + 24), tr("Ysmeth Halblicht"), 17, Color("bfe4ff"))
		if s.kind == "merrowin":
			_text(font, Vector2(p.x, p.y + 24), tr("Merrowin der Zähler"), 17, Color("9ffff0"))
		if s.kind == "urshka" and not s.ally:
			_text(font, Vector2(p.x, p.y + 24), tr("Urshka Breitnarbe"), 17, Color("ffb488"))
			if s.open_t > 0.0:
				_text(font, Vector2(p.x, p.y - 36), tr("Steht offen!"), 17, Color("9df08a"))
		if s.kind == "ogre":
			_text(font, Vector2(p.x, p.y + 20), tr("Oger"), 14, Color("ffb0a0"))
		if s.side == Squad.EVIL and (s.stats.has("machine") or s.kind == "sapper"):
			_text(font, Vector2(p.x, p.y + 20), tr(s.stats["name"]), 13, Color("ffb0a0"))
		if not s.craft.is_empty() and s.work != "":
			draw_rect(Rect2(p.x - 27, p.y + 8, 54, 6), Color("20281acc"))
			draw_rect(Rect2(p.x - 26, p.y + 9, 52.0 * (1.0 - s.craft["left"] / s.craft["time"]), 4), Color("ffd45c"))
		if s.kind == "wagon":
			_text(font, Vector2(p.x, p.y + 20), tr("Kristallwagen"), 13, Color("ffd45c"))
		if s.kind == "vharoth":
			_text(font, Vector2(p.x, p.y + 24), tr("Vharoth"), 17, Color("cdb4ff"))
		if s.ally and s.kind not in Squad.HEROES:
			_text(font, Vector2(p.x, p.y + 20), tr(s.stats["name"]), 13, Color("9df08a"))
		if s.mend_t > 0.0:
			for r: Rect2 in [Rect2(p.x + 32, p.y - 5, 5, 15), Rect2(p.x + 27, p.y, 15, 5)]:
				draw_rect(r.grow(1.5), Color("20281a"))
			for r: Rect2 in [Rect2(p.x + 32, p.y - 5, 5, 15), Rect2(p.x + 27, p.y, 15, 5)]:
				draw_rect(r, Color("8fe07a"))
		if s.led and not s.ally and Rect2(Vector2.ZERO, size).grow(50.0).has_point(p):
			# Kleine Flamme: Der Hauptmann ist nah, der Trupp schlaegt haerter zu
			for f: Array in [[1.0, Color("2a1420")], [0.78, Color("ff8a2a")], [0.42, Color("fff0a8")]]:
				var q: float = f[0]
				var c := Vector2(p.x - 33, p.y + 5)
				draw_colored_polygon(PackedVector2Array([c + Vector2(0, -13) * q, c + Vector2(5.5, -3) * q, c + Vector2(6, 2) * q, c + Vector2(0, 7) * q, c + Vector2(-6, 2) * q, c + Vector2(-4.5, -4) * q]), f[1])
		if s.kind in Squad.HEROES:
			_text(font, Vector2(p.x, p.y + 24), tr(s.stats["name"]), 17, Color("ffd45c"))
		elif (s.selected and alone) or s.calls():
			_text(font, Vector2(p.x, p.y + 20), tr(s.stats["name"]), 13, Color("ffd45c"))
		_draw_cloth(s, p)
		_draw_health(s, p)
		var note := ""
		if s.running and s.side == Squad.GOOD:
			note = tr("rennt")
		elif s.ambush_t > 0.0:
			note = tr("Hinterhalt!")
		elif s.skill_t > 0.0:
			note = tr(Squad.SKILLS[s.kind]["name"])
		elif s.work != "":
			note = tr(s.work)
		elif s.warding() and s.selected:
			note = tr("verteidigt")
		elif relief and relief.down.has(s.kind):
			note = tr("verwundet, noch %d s") % ceili(relief.down[s.kind])
		elif relief and relief.robbed == s.kind:
			note = tr("ohne Eid")
		elif s.cold_t > 0.0:
			note = tr("friert")
		elif s.burn_t > 0.0:
			note = tr("brennt")
		elif s.ember_t > 0.0:
			note = tr("glühende Waffen")
		elif s.shaken_t > 0.0:
			note = tr("überrumpelt")
		elif s.vigil:
			note = tr("umzingelt") if reclaim and reclaim.plight.pinned(s) else tr("bewacht den Weg")
		elif s.hidden:
			note = tr("versteckt")
		elif s.post:
			note = tr("im Turm")
		elif s.side == Squad.GOOD and s.position.y > 4.5:
			note = tr("Anhöhe")
		elif s.side == Squad.GOOD and s.misty:
			note = tr("im Nebel")
		if s.hold and s.side == Squad.GOOD:
			note += " · " + tr("lauert") if note != "" else tr("lauert")
		if s.side == Squad.GOOD and (s.firm or not s.beat.is_empty()):
			var duty := tr("hält") if s.firm else tr("Patrouille")
			note += " · " + duty if note != "" else duty
		if note != "":
			_text(font, Vector2(p.x, p.y - CLOTH.y - 8), note, 13, Color("ffe08a") if s.ambush_t > 0.0 else Color("fff6dc"))
	for what: Node3D in aims:
		_draw_aim(what, aims[what])


## Was eigene Trupps gerade angreifen: Trupp oder Dorf -> die ausgewaehlten Angreifer (kann leer sein).
func _targets() -> Dictionary:
	var out := {}
	for s in squads:
		if s.side != Squad.GOOD or s.dead or s.inside:
			continue
		var what: Node3D = null
		if is_instance_valid(s.foe) and not s.foe.dead and s.foe.visible:
			what = s.foe
		elif s.raze and s.raze.side == Squad.EVIL and s.raze.towered:
			what = s.raze
		if what:
			out.get_or_add(what, [])
			if s.selected:
				out[what].append(s)
	var now := Time.get_ticks_msec()
	for old: Variant in _aimed.keys():
		if not is_instance_valid(old) or old not in out:
			_aimed.erase(old)
	for what: Node3D in out:
		_aimed.get_or_add(what, now)
	return out


## Mitte und Halbmesser des Ziels am Boden.
func _foot(what: Node3D) -> Vector4:
	if what is Village:
		var at: Vector3 = what._mast.global_position
		return Vector4(at.x, at.y, at.z, 4.6)
	var s := what as Squad
	return Vector4(s.position.x, s.position.y, s.position.z, 4.4 if s.men > 4 else 2.8)


## Roter Kreis am Boden um das Ziel. Kraeftig, wenn die Angreifer ausgewaehlt sind.
func _draw_ring(what: Node3D, by: Array) -> void:
	var f := _foot(what)
	var mid := Vector3(f.x, f.y, f.z)
	if cam.is_position_behind(mid) or not Rect2(Vector2.ZERO, size).grow(120.0).has_point(cam.unproject_position(mid)):
		return
	var pop := clampf((Time.get_ticks_msec() - int(_aimed[what])) / 300.0, 0.0, 1.0)
	var wide := f.w * (1.8 - 0.8 * pop) * (1.0 + 0.05 * sin(Time.get_ticks_msec() * 0.007))
	var line := PackedVector2Array()
	for i in 29:
		var a := i * TAU / 28.0
		var q := mid + Vector3(cos(a) * wide, 0.3, sin(a) * wide)
		if cam.is_position_behind(q):
			return
		line.append(cam.unproject_position(q))
	if Looks.now == Looks.WILDS: # Boegen statt eines ganzen Kreises
		for k in 4:
			var arc := line.slice(k * 7 + 1, k * 7 + 7)
			draw_polyline(arc, Color("0c090bb0"), 4.0)
			draw_polyline(arc, Color("c4513ce0") if by else Color("c4513c90"), 2.0)
		return
	draw_polyline(line, Color("17102280"), 4.0 if by else 3.5, true)
	draw_polyline(line, Color("ff4a36c0") if by else Color("ff4a3690"), 2.0 if by else 1.5, true)


## Duenne Linien von den Angreifern zum Ziel, unter allen Bannern. Nach einem neuen Befehl kurz
## deutlich, danach kaum noch zu sehen. Wer schon am Ziel kaempft, bekommt keine.
func _draw_leads(aims: Dictionary) -> void:
	var now := Time.get_ticks_msec()
	var kept := {}
	for what: Node3D in aims:
		var f := _foot(what)
		for s: Squad in aims[what]:
			var old: Array = _sent.get(s, [null, 0])
			kept[s] = old if is_same(old[0], what) else [what, now]
			var goal := Vector3(f.x, f.y + 0.3, f.z)
			var way := goal - s.position
			var far := Vector2(way.x, way.z).length()
			var bare := far - f.w - 5.0 # frei zwischen Trupp und Kreis
			if bare < 3.0:
				continue
			var from := s.position + way * (5.0 / far)
			var to := goal - way * (f.w / far)
			if cam.is_position_behind(from) or cam.is_position_behind(to):
				continue
			var fresh := 1.0 - smoothstep(900.0, 1800.0, float(now - int(kept[s][1])))
			var tint := Looks.aged(Color("ff7a5c"))
			tint.a = lerpf(0.22, 0.9, fresh) * clampf((bare - 3.0) / 4.0, 0.0, 1.0)
			draw_dashed_line(cam.unproject_position(from), cam.unproject_position(to), tint, 2.0, 8.0)
	_sent = kept


## Ueber dem Ziel: gekreuzte Schwerter, dazu Klammern um das Banner, die nach dem Befehl verblassen.
func _draw_aim(what: Node3D, by: Array) -> void:
	var f := _foot(what)
	var foot := Vector3(f.x, f.y + 0.6, f.z)
	var tip := Vector3(f.x, f.y + (12.4 if what is Village else 4.6), f.z)
	if cam.is_position_behind(foot) or cam.is_position_behind(tip):
		return
	var p := cam.unproject_position(tip)
	var pop := 1.0 + 0.9 * (1.0 - clampf((Time.get_ticks_msec() - int(_aimed[what])) / 300.0, 0.0, 1.0))
	var fade := 1.0 - smoothstep(900.0, 1800.0, float(Time.get_ticks_msec() - int(_aimed[what])))
	if what is Squad and fade > 0.0:
		var box := Rect2(p.x - 34, p.y - CLOTH.y - 10, 68, CLOTH.y + 24)
		box = box.grow(box.size.x * (pop - 1.0) * 0.4)
		for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
			var at := box.position + box.size * c
			var into := Vector2(1, 1) - c * 2.0
			for pen: Array in [[Color("171022", fade), 6.0], [Looks.aged(Color("ff4a36", fade)), 3.0]]:
				draw_polyline(PackedVector2Array([at + Vector2(11 * into.x, 0), at, at + Vector2(0, 11 * into.y)]), pen[0], pen[1])
	if "swords" not in _signs:
		_signs["swords"] = Medal.image("swords")
	# Beim Trupp neben dem Banner, damit Hinweise wie "brennt" lesbar bleiben
	var mid := p if what is Village else p + Vector2(48, -CLOTH.y / 2.0)
	var r := (12.0 if by else 10.0) * pop
	draw_circle(mid, r + 2.5, Color("171022"))
	if Looks.now == Looks.WILDS:
		draw_circle(mid, r + 1.0, Color("9c6650"))
	draw_circle(mid, r - (0.5 if Looks.now == Looks.WILDS else 0.0), Looks.aged(Color("c8281e") if by else Color("8c2a26")))
	if _signs["swords"]:
		draw_texture_rect(_signs["swords"], Rect2(mid - Vector2(r, r) * 0.85, Vector2(r, r) * 1.7), false)


## Banner mit Zeichen der Truppe: blau eigene, gold der Hauptmann, gruen Verbuendete, rot die Horde.
func _draw_cloth(s: Squad, p: Vector2) -> void:
	var tint := Color("8c2036")
	if s.side == Squad.GOOD:
		tint = Color("3f8f52") if s.ally else (Color("c98a22") if s.leads() or s.kind in Squad.HEROES else Color("2f62d8"))
	var box := Rect2(p.x - CLOTH.x / 2.0, p.y - CLOTH.y - 4.0, CLOTH.x, CLOTH.y)
	_tags.append([box.grow_individual(8, 5, 8, 10), s])
	if Looks.now == Looks.WILDS:
		_draw_pennant(s, box, Looks.aged(tint).darkened(0.12))
		return
	for a: Array in [[2.0, Color("171022")], [0.5, Color("ffe08a") if s.selected else tint.lightened(0.35)], [-1.5, tint]]:
		var b := box.grow(a[0])
		draw_colored_polygon(PackedVector2Array([b.position, Vector2(b.end.x, b.position.y), Vector2(b.end.x, b.end.y - 5), Vector2(p.x, b.end.y), Vector2(b.position.x, b.end.y - 5)]), a[1])
	if s.kind not in _signs:
		_signs[s.kind] = Medal.image(SIGNS.get(s.kind, "banner"))
	var art: Texture2D = _signs[s.kind]
	if art:
		draw_texture_rect(art, Rect2(p.x - 11.5, box.position.y + 0.5, 23, 23), false)


## Alter Wald: ausgefranster Wimpel an einer Kupferstange, das Zeichen wie Knochen
func _draw_pennant(s: Squad, box: Rect2, tint: Color) -> void:
	var copper := Color("f0c07a") if s.selected else Color("9c6650")
	for a: Array in [[2.0, Color("0c090b")], [0.0, copper if s.selected else tint.darkened(0.35)], [-1.5, tint]]:
		var b := box.grow(a[0])
		var mid := b.get_center().x
		draw_colored_polygon(PackedVector2Array([b.position, Vector2(b.end.x, b.position.y), Vector2(b.end.x, b.end.y), Vector2(mid + 6, b.end.y - 4), Vector2(mid, b.end.y - 7),
			Vector2(mid - 6, b.end.y - 4), Vector2(b.position.x, b.end.y)]), a[1])
	draw_rect(Rect2(box.position.x - 5, box.position.y - 4, box.size.x + 10, 5), Color("0c090b"))
	draw_rect(Rect2(box.position.x - 4, box.position.y - 3, box.size.x + 8, 3), copper)
	if s.kind not in _signs:
		_signs[s.kind] = Medal.image(SIGNS.get(s.kind, "banner"))
	if _signs[s.kind]:
		draw_texture_rect(_signs[s.kind], Rect2(box.get_center().x - 10.5, box.position.y + 1.0, 21, 21), false, Color("e6d6b4"))


static func tone(s: Squad) -> Color:
	var h := s.health()
	if Looks.now == Looks.WILDS:
		return Color("86a244") if h > Squad.YELLOW else (Color("d09a38") if h > Squad.RED + 0.02 else Color("bb4030"))
	return Color("6fd35f") if h > Squad.YELLOW else (Color("f4c53c") if h > Squad.RED + 0.02 else Color("ec4632"))


## Gruen, gelb, rot: Erst im roten Bereich fallen Leute und die Leiste wird kuerzer. Wo sie grau ist,
## fehlen Gefallene. Der Rahmen zeigt die Seite: blau eigene, gruen Verbuendete, dunkelrot die Horde.
func _draw_health(s: Squad, p: Vector2) -> void:
	var rim := (Color("8fe07a") if s.ally else (Color("ffd45c") if s.kind in Squad.HEROES else Color("6fb8ff"))) if s.side == Squad.GOOD else Color("b3283c")
	var box := Rect2(p.x - 26, p.y, 52, 6)
	draw_rect(box.grow(2.5), Color("171022"))
	draw_rect(box.grow(1.5), rim if Looks.now != Looks.WILDS else Looks.aged(rim).darkened(0.25))
	draw_rect(box, Color("20281a"))
	draw_rect(Rect2(box.position, Vector2(52.0 * minf(s.bar(), float(s.men) / s._full), 6)), tone(s))
	if s.men < s._full:
		var x := box.position.x + 52.0 * s.men / s._full
		draw_rect(Rect2(x, box.position.y, box.end.x - x, 6), Color("4a4458"))
	if s.side == Squad.GOOD and s.wind < Squad.WIND - 0.2:
		# Puste: gelb beim Rennen, blass solange sie zurueckkommt, gruen bei einem Unterhauptmann
		var low := p.y + (15 if s.kind == "reviver" else 9)
		draw_rect(Rect2(p.x - 27, low - 1, 54, 5), Color("171022"))
		draw_rect(Rect2(p.x - 26, low, 52.0 * s.wind / Squad.WIND, 3), Color("7df0a0") if s.spurred else (Color("ffd45c") if s.running else Color("c9d6f2")))
	if s.kind == "reviver":
		draw_rect(Rect2(p.x - 26, p.y + 9, 52, 4), Color("171022"))
		draw_rect(Rect2(p.x - 26, p.y + 9, 52.0 * (1.0 - s.skill_wait / 90.0 if Squad.rebirth else s.glow / Squad.GLOW), 4), Color("8dffc8"))


## Sind Schuetzen ausgewaehlt, zeigt ein Pfeil, in welche Tuerme im Zaun sie steigen koennen.
func _draw_nests(font: Font) -> void:
	if not squads.any(func(s: Squad) -> bool: return s.selected and s.kind in Outpost.SHOOTERS and s.post == null):
		return
	for n in nests:
		var w := n.position + Vector3(0, n.floor_y + 5.6, 0)
		if n.crew or n.fort.side != Squad.GOOD or cam.is_position_behind(w):
			continue
		_arrow(font, w, tr("Zaunturm"))


## Gelber Pfeil mit Namen ueber einem Ort
func _arrow(font: Font, w: Vector3, words: String) -> void:
	if cam.is_position_behind(w):
		return
	var p := cam.unproject_position(w)
	draw_colored_polygon(PackedVector2Array([p + Vector2(-11, -13), p + Vector2(11, -13), p]), Color("20281a"))
	draw_colored_polygon(PackedVector2Array([p + Vector2(-8, -11), p + Vector2(8, -11), p + Vector2(0, -2)]), Color("ffd45c"))
	_text(font, p - Vector2(0, 18), words, 13, Color("fff6dc"))


## Zustand der Schuetzentuerme.
func _draw_towers(font: Font) -> void:
	for o in outposts:
		var w := o.position + Vector3(0, 1.2 if o.crew else Outpost.LIFT + 4.6, 0) # besetzt: unter die Schuetzen
		if not is_instance_valid(o) or cam.is_position_behind(w) or (o.strength > 0.99 and o.crew):
			continue
		var p := cam.unproject_position(w)
		draw_rect(Rect2(p.x - 31, p.y - 1, 62, 8), Color("20281acc"))
		draw_rect(Rect2(p.x - 30, p.y, 60.0 * o.strength, 6), Color("5fb4f0") if o.strength > 0.5 else Color("ff9a4a"))
		_text(font, Vector2(p.x, p.y - 5), tr("Schützenturm"), 13, Color("fff6dc"))


func _draw_fire(f: Brazier, font: Font) -> void:
	var w := f.position + Vector3(0, 6.6 if f.lit else 4.4, 0)
	if cam.is_position_behind(w):
		return
	var p := cam.unproject_position(w)
	_text(font, p, tr(f.title), 13, Color("ffc46a") if f.lit else Color("a9adc4"))
	if f.work > 0.0:
		draw_rect(Rect2(p.x - 31, p.y + 4, 62, 8), Color("20281acc"))
		draw_rect(Rect2(p.x - 30, p.y + 5, 60.0 * (1.0 - f.work if f.lit else f.work), 6), Color("ff9a4a") if f.lit else Color("ffd45c"))


## Namen der vier Plaetze am Turm, solange Qarrith dort sein Spiel treibt.
func _draw_moor(font: Font) -> void:
	if moor.stage not in [Moor.MASKS, Moor.OPEN]:
		return
	for i in Moor.PLACES.size():
		var w := moor._ground(moor.place(i) + Vector2(0, 5.5), 0.5)
		if not cam.is_position_behind(w):
			_text(font, cam.unproject_position(w), tr(Moor.PLACES[i]), 17, Color("d9b8ff"))


## Schleusen und Kerker mit Namen und Fortschritt, dazu das Dorf, auf das Merrowin gerade sieht.
func _draw_forge(font: Font) -> void:
	var spots: Array = [] # [Ort, Hoehe, Name, Fortschritt]
	for g in tally.lava().sluices:
		spots.append([g.position, 9.0, tr(g.title), g.work])
	if not tally.cage.open:
		spots.append([tally.cage.position, 7.2, tr("Odruns Kerker"), tally.cage.work])
	for a: Array in spots:
		var w: Vector3 = a[0] + Vector3(0, a[1], 0)
		if cam.is_position_behind(w):
			continue
		var p := cam.unproject_position(w)
		_text(font, p, a[2], 14, Color("ffc46a"))
		if a[3] > 0.0:
			draw_rect(Rect2(p.x - 31, p.y + 4, 62, 8), Color("20281acc"))
			draw_rect(Rect2(p.x - 30, p.y + 5, 60.0 * a[3], 6), Color("ffd45c"))


## Schild am Ort des Hilferufs. Liegt er ausserhalb des Bildes, haengt es mit Pfeil am Rand.
func _draw_plea(font: Font) -> void:
	beacon = Rect2()
	if relief == null:
		return
	if relief.warn_t > 0.0:
		_text(font, Vector2(size.x / 2.0, 176), tr("Eisige Böe in %d s") % ceili(relief.warn_t), 19, Color("bfe8ff"), 420.0)
	elif relief.blowing():
		_text(font, Vector2(size.x / 2.0, 176), tr("Eisige Böe! Schnell ins Warme!"), 19, Color("bfe8ff"), 420.0)
	var call := relief.beacon()
	if call.is_empty():
		return
	var at: Vector2 = call["at"]
	var w := relief._ground(at, 9.0)
	var frame := Rect2(Vector2(110, 140), size - Vector2(290, 300))
	var p := cam.unproject_position(w)
	var out := cam.is_position_behind(w) or not frame.has_point(p)
	var way := Vector2.ZERO
	if out:
		var mid := cam.unproject_position(cam.global_position + (relief._ground(at) - cam.global_position).normalized() * 10.0) if not cam.is_position_behind(w) else size / 2.0 + Vector2(0, 999)
		way = (mid - frame.get_center()).normalized()
		p = frame.get_center() + way * minf(frame.size.x / 2.0 / maxf(absf(way.x), 0.001), frame.size.y / 2.0 / maxf(absf(way.y), 0.001))
	var text: String = tr("%s: gut, dass ihr da seid!") % tr(call["name"]) if call["near"] else tr("%s braucht Hilfe!") % tr(call["name"])
	if call["left"] >= 0.0 and not call["near"]:
		text += "  %d s" % ceili(call["left"])
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 28.0
	var box := Rect2(p - Vector2(wide / 2.0, 17), Vector2(wide, 34))
	var beat := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.008)
	var tint := Color("2f7d46") if call["near"] else Color("b3283c").lerp(Color("e8542f"), beat)
	draw_rect(box.grow(4.0), Color("20141a"))
	draw_rect(box.grow(2.0), Color("ffe08a"))
	draw_rect(box, tint)
	_text(font, box.get_center() + Vector2(0, 6), text, 18, Color("fff6dc"), wide + 40.0)
	if out:
		var tip := box.get_center() + way * (30.0 + absf(way.x) * wide / 2.0)
		var wing := way.orthogonal() * 11.0
		draw_colored_polygon(PackedVector2Array([tip + way * 8.0, tip - way * 9.0 + wing, tip - way * 9.0 - wing]), Color("ffe08a"))
	beacon = box.grow(12.0)


## Grosse Lebensleiste der Generalin. Die Kerben zeigen, wann sie entkommt.
func _draw_boss(font: Font) -> void:
	var boss: Squad = null
	if hunt and hunt.met:
		boss = hunt.boss
	elif tally and tally.met:
		boss = tally.boss
	elif duel and duel.met:
		boss = duel.boss
	elif moor and moor.met:
		boss = moor.boss
	elif relief and relief.met:
		boss = relief.boss
	if not is_instance_valid(boss) or boss.dead:
		return
	var parts := 4 if relief else Hunt.ROUNDS if hunt or moor else 2
	var full := 1.0 - relief.turn / 4.0 if relief else boss.hp / float(boss.stats["hp"])
	var wide := minf(size.x * 0.32, 300.0)
	var at := Vector2((size.x - wide) / 2.0, 62.0)
	var box := Rect2(at, Vector2(wide, 11))
	draw_rect(box.grow(4.0), Color("171022"))
	draw_rect(box.grow(2.5), Color("bfe4ff"))
	draw_rect(box, Color("20283c"))
	draw_rect(Rect2(at, Vector2(wide * full, 11)), Color("8a6cff") if relief else Color("7f6cf0") if hunt else Color("a05cf0") if moor else (Color("e0622e") if duel else Color("18c8b4")))
	for i in range(1, parts):
		draw_rect(Rect2(at.x + wide * i / parts - 1.5, at.y - 2, 3, 15), Color("171022"))
	_text(font, Vector2(size.x / 2.0, at.y - 8), tr("Vharoths Eid") if relief else tr("Ysmeth Halblicht") if hunt else tr("Qarrith") if moor else (tr("Urshka Breitnarbe") if duel else tr("Merrowin der Zähler")), 15, Color("dfeaff"))


## Name und Ausdauer der Spaehtiere.
func _draw_critters(font: Font) -> void:
	for c in critters:
		var w := c.position + Vector3(0, 2.6, 0)
		if not c.visible or c.state == Critter.HOME or cam.is_position_behind(w):
			continue
		var p := cam.unproject_position(w)
		draw_rect(Rect2(p.x - 21, p.y - 1, 42, 7), Color("20281acc"))
		draw_rect(Rect2(p.x - 20, p.y, 40.0 * c.share(), 5), Color("f2c14e") if c.share() > 0.25 else Color("e4533f"))
		_text(font, Vector2(p.x, p.y - 5), tr(Critter.KINDS[c.kind]["name"]), 13, Color("ffe08a"))


func _draw_orders() -> void:
	for s in squads:
		if s.side != Squad.GOOD or s.dead or s.ally or s.kind == "wagon":
			continue
		var to := Vector3.INF
		var color := Color("ffd45c")
		if s.foe and not s.foe.dead:
			to = s.foe.position
			color = Color("ff6a4a")
		elif not s.path.is_empty():
			to = Vector3(s.path[-1].x, s.terrain.height(s.path[-1].x, s.path[-1].y), s.path[-1].y)
			if s.advance:
				color = Color("ff9a4a") if s.beat.is_empty() else Color("8fe07a")
		if to == Vector3.INF or cam.is_position_behind(to) or cam.is_position_behind(s.position):
			continue
		var a := cam.unproject_position(s.position)
		var b := cam.unproject_position(to)
		draw_dashed_line(a, b, color, 3.0, 10.0)
		draw_circle(b, 7.0, color, false, 3.0, true)


func _draw_site(s: Works.Site, font: Font) -> void:
	var w := s.node.position + Vector3(0, 5.4 if s.kind != "" else 4.6, 0)
	if cam.is_position_behind(w) or (s.ready() and s.life >= 1.0):
		return
	var p := cam.unproject_position(w)
	if s.kind == "":
		_text(font, p, tr("Bauplatz"), 13, Color("ffe08a"))
		return
	var share := s.life if s.ready() else 1.0 - s.left / float(Works.LIST[s.kind]["time"])
	if not s.ready():
		_text(font, p - Vector2(0, 4), tr(Works.LIST[s.kind]["name"]), 13, Color("fff6dc"))
	draw_rect(Rect2(p.x - 27, p.y, 54, 7), Color("20281acc"))
	draw_rect(Rect2(p.x - 26, p.y + 1, 52.0 * share, 5), Color("c9a26a") if s.ready() else Color("ffd45c"))


func _draw_bridge(b: Bridge, font: Font) -> void:
	var w := b.position + Vector3(0, 4.2, 0)
	if (b.whole() and b.harm <= 0.0) or cam.is_position_behind(w):
		return
	var p := cam.unproject_position(w)
	if b.whole():
		_text(font, p, tr("Brücke wird eingerissen"), 13, Color("ff9a4a"))
		draw_rect(Rect2(p.x - 37, p.y + 5, 74, 8), Color("20281acc"))
		draw_rect(Rect2(p.x - 36, p.y + 6, 72.0 * (1.0 - b.harm), 6), Color("ff9a4a"))
		return
	_text(font, p, tr("Eingestürzte Brücke") if b.share() <= 0.0 else tr("Brücke · %d %%") % int(b.share() * 100.0), 13, Color("fff6dc"))
	if b.share() > 0.0:
		draw_rect(Rect2(p.x - 37, p.y + 5, 74, 8), Color("20281acc"))
		draw_rect(Rect2(p.x - 36, p.y + 6, 72.0 * b.share(), 6), Color("ffd45c"))


## Ein Hammer ueber allem, was Pioniere reparieren koennen.
func _draw_hammers() -> void:
	var spots: Array[Vector3] = []
	for g in gates:
		if g.side == Squad.GOOD and g.hp < g.full:
			spots.append(g.position + Vector3(0, 9.4, 0))
	for o in outposts:
		if o.strength < 0.99:
			spots.append(o.position + Vector3(0, 12.0, 0))
	for v in villages:
		if v.side == Squad.GOOD and v.damage > 0.01 and v.towered:
			spots.append(v.position + v._mast.position + Vector3(0, 17.5, 0))
	for b in bridges:
		if not b.whole():
			spots.append(b.position + Vector3(0, 7.5, 0))
	for w in spots:
		if cam.is_position_behind(w):
			continue
		var p := cam.unproject_position(w)
		# Nur der Hammer mit dunklem Umriss, damit er nicht vom Geschehen ablenkt
		for pen: Array in [[Color("171022c0"), 3.0], [Color.TRANSPARENT, 0.0]]:
			var rim: float = pen[1]
			draw_line(p + Vector2(-6, 8), p + Vector2(3, -3), pen[0] if rim > 0.0 else Color("b07c4c"), 3.0 + rim)
			draw_line(p + Vector2(-2, -8) - Vector2(rim, rim) * 0.35, p + Vector2(8, 2) + Vector2(rim, rim) * 0.35, pen[0] if rim > 0.0 else Color("c9cedb"), 6.0 + rim)


## Lebensleiste eines beschaedigten Tores.
func _draw_gate(g: Gate, font: Font) -> void:
	var w := g.position + Vector3(0, 6.0, 0)
	if g.hp >= g.full or cam.is_position_behind(w):
		return
	var p := cam.unproject_position(w)
	var low := g.hp < g.full * 0.45
	_text(font, p, tr("zerschlagen") if g.broken else tr(g.title), 14, Color("ff9a4a") if low else Color("fff6dc"))
	draw_rect(Rect2(p.x - 37, p.y + 5, 74, 9), Color("20281acc"))
	draw_rect(Rect2(p.x - 36, p.y + 6, 72.0 * g.hp / g.full, 7), Color("ff9a4a") if low else Color("c9a26a"))


func _draw_village(v: Village, font: Font) -> void:
	var w := v.position + Vector3(0, 8.6, 0)
	if cam.is_position_behind(w):
		return
	var p := cam.unproject_position(w)
	_text(font, p, tr(v.title), 16, Color("fff6dc") if v.near else Color("a9adc4"))
	if not v.near:
		return
	if v.ruined():
		_text(font, p + Vector2(0, 17), tr("zerstört"), 14, Color("ff9a4a"))
	elif v.side != Village.NONE:
		if not v.towered:
			draw_rect(Rect2(p.x - 45, p.y + 5, 90, 9), Color("20281acc"))
			draw_rect(Rect2(p.x - 44, p.y + 6, 88.0 * (1.0 - v.damage), 7), Color("5fb4f0"))
	if v.side == Squad.GOOD:
		_text(font, p + Vector2(0, 29), tr("%d Bewohner") % int(v.folk), 13, Color("ffe08a"))
		if v.leader:
			_text(font, p + Vector2(0, 44), tr(v.leader.stats["name"]), 14, Color("ffd45c"))
		if not v.queue.is_empty():
			var q := v.queue[0]
			draw_rect(Rect2(p.x - 31, p.y + 49, 62, 7), Color("20281acc"))
			draw_rect(Rect2(p.x - 30, p.y + 50, 60.0 * (1.0 - q["left"] / q["time"]), 5), Color("8fe07a"))
		if v.damage > 0.04 and not v.towered:
			_text(font, p + Vector2(0, -18), tr("brennt: %d %%") % int(v.damage * 100.0), 14, Color("ff9a4a"))
	if v.towered:
		_draw_post(v, font)


## Lebensleiste und Baufortschritt am Flaggenturm.
func _draw_post(v: Village, font: Font) -> void:
	var w := v._mast.position + Vector3(0, 14.6 if v.side != Village.NONE else 4.0, 0)
	if cam.is_position_behind(w):
		return
	var p := cam.unproject_position(w)
	var full := 1.0 - v.damage
	var color := Color("5fb4f0") if v.side == Squad.GOOD else Color("e4533f")
	if v.side == Village.NONE:
		if v == mission_fort:
			return
		if v.progress <= 0.0:
			_text(font, p, tr("Turmplatz"), 13, Color("ffe08a"))
			return
		full = v.progress
		color = Color("ffd45c") if v.taker == Squad.GOOD else Color("ff8a4a")
	elif v.damage <= 0.0 and v not in _aimed:
		return
	draw_rect(Rect2(p.x - 35, p.y, 70, 9), Color("20281acc"))
	draw_rect(Rect2(p.x - 34, p.y + 1, 68.0 * full, 7), color)


func _text(font: Font, mid: Vector2, text: String, px: int, color: Color, wide := 180.0) -> void:
	var at := mid - Vector2(wide / 2.0, 0)
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, wide, px, 5, Color("20281a"))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, wide, px, color)

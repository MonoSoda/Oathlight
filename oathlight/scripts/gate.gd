class_name Gate
extends Node3D
## Ein Burgtor mit zwei Fluegeln. Es geht nur fuer eigene Trupps auf, die hinaus oder herein befohlen
## sind, und haelt die Horde auf, bis es zerschlagen ist.

const FULL := 900.0
const LEAF := 6.7 # Breite eines Fluegels
const STAND := 5.0 # so nah kommen Feinde an das geschlossene Tor
const BREACH := 0.33 # ab hier steht ein zerstoertes Tor wieder

var at := Vector2.ZERO
var out := Vector2.DOWN
var across := Vector2.RIGHT
var title := ""
var full := FULL
var hp := FULL
var open := 0.0 # 0 zu, 1 offen
var broken := false
var pitch := 0.0 # brennendes Pech, solange groesser null
var told := false # Warnung in dieser Welle schon gegeben
var harried := 0.0 # vor Kurzem beschaedigt
var pits := 0 # Fallgruben, die noch bereitliegen
var casks := 0 # Oelfaesser auf der Mauer
var volley_t := 0.0 # naechste Salve der Turmwachen
var side := Squad.GOOD # wem das Tor gehorcht
var rustic := false # aus Holz statt mit Wappen, fuer Aussenposten
var _knock := false # ein eigener Trupp steht davor
var _leaves: Array[Node3D] = []
var _cracks: Array[MeshInstance3D] = []
var _wreck: MeshInstance3D
var _pool := MeshInstance3D.new()
var _flames := MeshInstance3D.new()
var _shake := 0.0


func setup(p: Vector2, dir: Vector2, text: String) -> void:
	at = p
	out = dir
	across = dir.orthogonal()
	title = text
	position = Vector3(p.x, Castle.GROUND, p.y)
	rotation.y = atan2(out.x, out.y) # -Z zeigt in den Hof
	var iron := Color("4b4f5e")
	for wing: float in [-1.0, 1.0]:
		var kit := MeshKit.new()
		var slit := MeshKit.new()
		for i in 6:
			kit.box(Vector3(-wing * (0.55 + i * 1.12), 1.95 + 0.12 * (i % 2), 0), Vector3(1.08, 3.9 + 0.24 * (i % 2), 0.5), Color("8a5a30") if i % 2 else Color("75491f"))
		for y: float in [0.8, 2.9]:
			kit.box(Vector3(-wing * LEAF / 2.0, y, 0), Vector3(LEAF, 0.42, 0.72), iron)
			for i in 5:
				kit.box(Vector3(-wing * (0.8 + i * 1.3), y, 0), Vector3(0.24, 0.24, 0.9), Color("a8acba"))
		if rustic:
			Rampart._beam(kit, Vector3(-wing * 0.6, 0.9, 0.35), Vector3(-wing * (LEAF - 0.6), 2.9, 0.35), 0.4, Color("5b3d22"))
		else:
			# Halbes Wappen, geschlossen ergeben beide Fluegel ein ganzes
			kit.box(Vector3(-wing * (LEAF - 0.75), 1.85, 0), Vector3(1.5, 1.5, 0.66), Castle.GOLD)
			kit.box(Vector3(-wing * (LEAF - 0.45), 1.85, 0), Vector3(0.9, 0.9, 0.78), Castle.BLUE)
		for i in 5:
			var gash := BoxMesh.new()
			gash.size = Vector3(0.26, 1.5 + 0.3 * (i % 3), 0.62)
			slit.add(gash, Transform3D(Basis(Vector3.BACK, 0.6 * sin(i * 2.4)), Vector3(-wing * (0.9 + i * 1.1), 1.4 + 0.5 * (i % 3), 0)), Color("1d1420"))
		var hinge := Node3D.new()
		hinge.position = Vector3(wing * LEAF, 0, -1.2)
		add_child(hinge)
		hinge.add_child(_mesh(kit))
		_cracks.append(_mesh(slit))
		hinge.add_child(_cracks[-1])
		_leaves.append(hinge)
	var junk := MeshKit.new()
	for i in 14:
		var beam := BoxMesh.new()
		beam.size = Vector3(0.7, 0.26, 2.2 + 0.7 * (i % 3))
		junk.add(beam, Transform3D(Basis(Vector3.UP, i * 1.9) * Basis(Vector3.RIGHT, 0.12 * (i % 3)), Vector3(-6.0 + i * 0.92, 0.2, sin(i * 2.7) * 2.2)), Color("75491f") if i % 3 else iron)
	_wreck = _mesh(junk)
	add_child(_wreck)
	_make_pitch()


func _mesh(kit: MeshKit) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = kit.build(MeshKit.paint_material())
	return m


## Schwarze Lache vor dem Tor, aus der Flammen schlagen, sobald Feinde darin stehen.
func _make_pitch() -> void:
	var hot := StandardMaterial3D.new()
	hot.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hot.vertex_color_use_as_albedo = true
	var tar := MeshKit.new()
	var fire := Flame.new()
	for i in 9:
		var p := Vector3(sin(i * 2.4) * (1.5 + i * 0.6), 0.1, 6.4 + cos(i * 2.4) * (0.6 + i * 0.28))
		tar.cone(p, 1.9, 1.7, 0.12 + i * 0.004, 9, Color("2a1c22"))
		tar.cone(p + Vector3(0.3, 0.05, 0.2), 0.8, 0.7, 0.14, 7, Color("8c3a1c"))
		fire.place(p, 1.9, 2.5 + 0.5 * (i % 3), i % 4 == 0)
	_pool.mesh = tar.build(hot)
	_flames = fire.done()
	for m: MeshInstance3D in [_pool, _flames]:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visible = false
		add_child(m)


func reset(strength: float) -> void:
	full = strength
	hp = strength
	open = 0.0
	broken = false
	told = false
	pitch = 0.0
	harried = 0.0
	pits = 0
	casks = 0
	volley_t = 0.0
	_pool.visible = false
	_look()


## Abstand zur Torlinie, draussen positiv.
func depth(p: Vector2) -> float:
	return (p - at).dot(out)


func aside(p: Vector2) -> float:
	return absf((p - at).dot(across))


func shut() -> bool:
	return not broken and open < 0.55


## Platz im Hof, an dem Pioniere arbeiten.
func bench() -> Vector2:
	return at - out * 9.0


## Fuehrt dieser Weg durch das Tor?
func crossed(from: Vector2, path: PackedVector2Array) -> bool:
	var a := from
	for b in path:
		var da := depth(a)
		var db := depth(b)
		if da * db < 0.0 and aside(a.lerp(b, da / (da - db))) < Castle.HOLE:
			return true
		a = b
	return false


## Haelt das geschlossene Tor diesen Schritt auf?
func bars(s: Squad, to: Vector2) -> bool:
	if not shut() or aside(to) > Castle.HOLE:
		return false
	var d := depth(to)
	var was := depth(s.pos)
	if absf(d) >= (STAND if was > 0.0 and s.side != side else 3.0) or absf(d) >= absf(was):
		return false
	if s.side == side:
		_knock = true
	return true


func step(delta: float, squads: Array[Squad]) -> void:
	var want := _knock
	_knock = false
	for s in squads:
		if s.dead or s.post:
			continue
		var d := depth(s.pos)
		if absf(d) < 3.4 and aside(s.pos) < Castle.HOLE:
			want = want or open > 0.3 or s.side == side # nicht auf Trupps im Durchgang schliessen
		elif s.side == side and not s.path.is_empty() and s.pos.distance_to(at) < 16.0:
			want = want or crossed(s.pos, s.path) or (open > 0.0 and absf(d) < 7.5 and aside(s.pos) < Castle.HOLE)
	open = move_toward(open, 1.0 if want else 0.0, delta * (1.1 if want else 0.8))
	_shake = maxf(_shake - delta * 2.5, 0.0)
	pitch = maxf(pitch - delta, 0.0)
	harried = maxf(harried - delta, 0.0)
	_look()


func _look() -> void:
	var swing := smoothstep(0.0, 1.0, open) * 1.7
	for i in 2:
		var wing := -1.0 if i == 0 else 1.0
		_leaves[i].visible = not broken
		_leaves[i].rotation.y = -wing * (swing + 0.07 * _shake * sin(_shake * 26.0))
		_cracks[i].visible = hp < full * 0.55
	_wreck.visible = broken
	_flames.visible = pitch > 0.0
	if pitch > 0.0:
		_flames.scale = Vector3.ONE * clampf(pitch * 1.6, 0.35, 1.0)


func show_pitch(on: bool) -> void:
	_pool.visible = on


## Liefert true, wenn das Tor dabei zerbricht.
func hit(amount: float, heavy := false) -> bool:
	if broken:
		return false
	hp = maxf(hp - amount, 0.0)
	harried = 3.0
	_shake = 1.0 if heavy else maxf(_shake, 0.3)
	broken = hp <= 0.0
	_look()
	return broken


## Dauerhaft staerker und gleich wieder heil
func strengthen(by: float) -> void:
	full *= by
	repair(full)


func repair(amount: float) -> void:
	hp = minf(hp + amount, full)
	if broken and hp >= full * BREACH:
		broken = false
		open = 1.0 # faellt gleich wieder zu, wenn niemand im Weg steht

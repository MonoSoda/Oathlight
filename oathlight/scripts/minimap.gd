class_name Minimap
extends Control
## Uebersichtskarte. Antippen oder Ziehen verschiebt die Kamera.

signal jump(to: Vector2)

var squads: Array[Squad] = []
var villages: Array[Village] = []
var cam: CameraRig
var alarms: Array[Dictionary] = [] # Angriffsrichtungen im Wellenmodus
var critters: Array[Critter] = []
var doors: Array[Gate] = []
var bridges: Array[Bridge] = []
var fords: Array[Ford] = []
var fires: Array[Brazier] = []
var hunt: Hunt
var tally: Tally
var duel: Duel
var moor: Moor
var reclaim: Reclaim
var relief: Relief
var _held := false


func _ready() -> void:
	custom_minimum_size = Vector2(132, 132)
	mouse_filter = Control.MOUSE_FILTER_STOP
	for dark in 2:
		var layer := TextureRect.new()
		layer.set_anchors_preset(Control.PRESET_FULL_RECT)
		layer.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.show_behind_parent = true
		add_child(layer)
		if dark:
			var mat := ShaderMaterial.new()
			mat.shader = load("res://scripts/mapveil.gdshader")
			layer.material = mat


func show_map(ground: Texture2D, light: Texture2D) -> void:
	(get_child(0) as TextureRect).texture = ground
	(get_child(1) as TextureRect).texture = light


func _process(_delta: float) -> void:
	queue_redraw()


func _gui_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch or (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT):
		_held = e.pressed
	elif not (_held and (e is InputEventScreenDrag or e is InputEventMouseMotion)):
		return
	accept_event()
	if _held:
		jump.emit((e.position / size - Vector2(0.5, 0.5)) * Terrain.SIZE)


func _spot(p: Vector2) -> Vector2:
	return (p / Terrain.SIZE + Vector2(0.5, 0.5)) * size


func _draw() -> void:
	draw_rect(Rect2(Vector2(-3, -3), size + Vector2(6, 6)), Slab.INK, false, 6.0)
	draw_rect(Rect2(Vector2(-2.5, -2.5), size + Vector2(5, 5)), Color("9c6650") if Looks.now == Looks.WILDS else Slab.HUES["panel"][2], false, 2.5)
	if tally:
		_draw_lava()
	for v in villages:
		draw_rect(Rect2(_spot(v.at) - Vector2(5, 5), Vector2(10, 10)), Color("20281a"))
		draw_rect(Rect2(_spot(v.at) - Vector2(4, 4), Vector2(8, 8)), Village.COLORS[v.known])
	for f in fords:
		for i in 3:
			draw_circle(_spot(f.at) + f.along * (i - 1) * 4.0, 1.6, Color("d8f0f0"))
	for b in bridges:
		var over := b.along * (4.5 if b.whole() else 3.5)
		draw_line(_spot(b.at) - over, _spot(b.at) + over, Color("20281a"), 5.0)
		draw_line(_spot(b.at) - over, _spot(b.at) + over, Color("d9a566") if b.whole() else Color("ff9a4a"), 2.5)
	for g in doors:
		var wide := Vector2(absf(g.across.x), absf(g.across.y)) * 8.0 + Vector2(4, 4)
		var tone := Color("20281a") if g.broken else Color("8a5a30").lerp(Color("ff6a2a"), 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.012) if g.harried > 0.0 else 0.0)
		draw_rect(Rect2(_spot(g.at) - wide / 2.0, wide), tone)
	for v in villages:
		if v.leader:
			draw_circle(_spot(v.at), 3.0, Color("ffd45c"))
	for s in squads:
		if s.visible and not s.dead:
			var big := 3.6 if s.kind in Squad.HEROES else 2.6
			draw_circle(_spot(s.pos), big + 1.0, Color("20281a"))
			draw_circle(_spot(s.pos), big, Color("ffd45c") if s.kind in Squad.HEROES else (Color("8fe07a") if s.ally else Color("7cc8ff") if s.side == Squad.GOOD else Color("ff6a4a")))
	for c in critters:
		if c.visible:
			draw_circle(_spot(c.pos), 3.0, Color("20281a"))
			draw_circle(_spot(c.pos), 2.0, Color("ffb14a"))
	for f in fires:
		draw_circle(_spot(f.at), 4.6, Color("20281a"))
		draw_circle(_spot(f.at), 3.4, Color("ffa030") if f.lit else Color("6a6880"))
		if f.lit:
			draw_circle(_spot(f.at), 1.6, Color("fff2b0"))
	if reclaim:
		draw_circle(_spot(reclaim.at), 4.6, Color("20281a"))
		draw_circle(_spot(reclaim.at), 3.4, Color("ffa030") if reclaim.lit else Color("6a6880"))
		if reclaim.lit:
			draw_circle(_spot(reclaim.at), 1.6, Color("fff2b0"))
	if hunt and is_instance_valid(hunt.boss) and not hunt.boss.dead:
		# Halbmond an ihrem Versteck
		var moon := _spot(hunt.place())
		draw_circle(moon, 6.5, Color("171022"))
		draw_circle(moon, 5.2, Color("bfe4ff"))
		draw_circle(moon + Vector2(2.4, -1.6), 4.0, Color("171022"))
	if tally:
		if Story.choice("ysmeth") == "gefangen":
			for s in squads:
				if s.side == Squad.EVIL and not s.visible and not s.dead and not s.wave:
					draw_circle(_spot(s.home), 2.2, Color(0.95, 0.3, 0.22, 0.55))
		var marks: Array = []
		if not tally.cage.open:
			marks.append([tally.cage.at, Color("ffd45c")])
		if is_instance_valid(tally.boss) and not tally.boss.dead:
			marks.append([tally.boss.home, Color("18e8d0")])
		for g in tally.lava().sluices:
			marks.append([g.at, Color("ffffff")])
		for a: Array in marks:
			var q := _spot(a[0])
			for r: Array in [[6.0, Color("171022")], [4.0, a[1]]]:
				draw_colored_polygon(PackedVector2Array([q + Vector2(0, -r[0]), q + Vector2(r[0], 0), q + Vector2(0, r[0]), q + Vector2(-r[0], 0)]), r[1])
		if tally.eyed_at() != Vector2.INF:
			# Hierhin schickt Merrowin seine Trupps
			draw_arc(_spot(tally.eyed_at()), 9.0 + sin(Time.get_ticks_msec() * 0.005), 0, TAU, 20, Color("18e8d0"), 2.0)
	if moor:
		var unit := size.x / Terrain.SIZE
		for i in moor.banks():
			for b in moor.body(i) + moor.scouts(i):
				draw_circle(_spot(Vector2(b.x, b.y)), b.z * unit, Color(0.78, 0.86, 1.0, 0.42))
		var hub := _spot(moor.tower())
		if moor._r > 0.0:
			draw_circle(hub, moor._r * unit, Color(0.10, 0.06, 0.20, 0.8))
		draw_circle(hub, 4.6, Color("171022"))
		draw_circle(hub, 3.2, Color("c79bff"))
	if relief:
		var hub := _spot(relief.court())
		var tone := Color("8fd0ff") if relief.stage == Relief.FIRES else Color("ffd45c")
		draw_arc(hub, Relief.WALL / Terrain.SIZE * size.x, 0, TAU, 24, Color("171022"), 5.0)
		draw_arc(hub, Relief.WALL / Terrain.SIZE * size.x, 0, TAU, 24, Color("8d7fd0"), 2.5)
		draw_circle(_spot(relief.mouth()), 3.6, Color("171022"))
		draw_circle(_spot(relief.mouth()), 2.6, tone)
	if duel:
		for i in duel.mission.thunder.pillars.size():
			var q := _spot(duel.mission.thunder.pillars[i])
			var hot: bool = duel.mission.thunder.mark == i
			draw_circle(q, 6.0 if hot else 2.8, Color("171022"))
			draw_circle(q, 4.6 if hot else 1.8, Color("ffe56a") if hot else Color("ffffff"))
		if duel.stage < Duel.TALK:
			draw_arc(_spot(duel.ring()), 7.0, 0, TAU, 24, Color("171022"), 4.0)
			draw_arc(_spot(duel.ring()), 7.0, 0, TAU, 24, Color("ff9a5a"), 2.0)
	for g in alarms:
		var beat := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.006)
		draw_circle(_spot(g["at"]), 7.0 + 3.0 * beat, Color(0.95, 0.2, 0.12, 0.45))
		draw_circle(_spot(g["at"]), 5.0, Color("ff4a30"))
	if cam:
		var half := Vector2(cam.dist, cam.dist) * 0.44 / Terrain.SIZE * size
		var mid := _spot(Vector2(cam.target.x, cam.target.z))
		draw_rect(Rect2(mid - half, half * 2.0).intersection(Rect2(Vector2.ZERO, size)), Color("fff6dc"), false, 1.5)


## Gluehende Arme rot, erkaltete grau.
func _draw_lava() -> void:
	for a in tally.lava().stem:
		_draw_arm(a, true)
	for g in tally.lava().sluices:
		for a in g.arms:
			_draw_arm(a, a.shut)


func _draw_arm(a: Lava.Arm, hot: bool) -> void:
	var line := PackedVector2Array(a.line.map(_spot))
	draw_polyline(line, Color("20141a"), 4.5)
	draw_polyline(line, Color("ff6a1c") if hot else Color("8a7f88"), 2.5)

class_name Rise
extends Node3D
## Etwas, das gerade gebaut wird: Teil fuer Teil von unten nach oben, mit Geruest und Holzstapel.
## Das neueste Stueck wird sichtbar hinaufgezogen.

const LIFT := 1.6 # aus dieser Hoehe senkt sich ein neues Teil herab

var _kit: MeshKit
var _done := MeshInstance3D.new()
var _new := MeshInstance3D.new()
var _frame := MeshInstance3D.new()
var _count := -1
var _stage := -1
var _wide := 2.0
var _tall := 4.0


func setup(kit: MeshKit) -> void:
	_kit = kit
	kit.upward()
	var box := kit.bounds()
	_wide = maxf(maxf(absf(box.position.x), absf(box.end.x)), maxf(absf(box.position.z), absf(box.end.z)))
	_wide = clampf(_wide, 1.2, 3.4) + 0.7
	_tall = box.end.y
	for n: MeshInstance3D in [_done, _new, _frame]:
		add_child(n)


func show_share(share: float) -> void:
	share = clampf(share, 0.0, 1.0)
	var all := _kit.parts()
	var n := all if share >= 1.0 else int(all * share)
	if n != _count:
		if _count >= 0 and n > _count and n < all:
			_new.mesh = _kit.build(MeshKit.paint_material(), Vector3.ONE, _count, n)
			_done.mesh = _kit.build(MeshKit.paint_material(), Vector3.ONE, 0, _count)
			_new.position.y = LIFT
		else:
			_new.mesh = null
			_done.mesh = _kit.build(MeshKit.paint_material(), Vector3.ONE, 0, n)
		_count = n
	var stage := -1 if share <= 0.0 else (9 if share >= 1.0 else int(share * 5.0))
	if stage != _stage:
		_stage = stage
		_frame.mesh = null if stage in [-1, 9] else _scaffold(stage)


func _process(delta: float) -> void:
	if _new.position.y > 0.0:
		_new.position.y = maxf(_new.position.y - delta * 4.0, 0.0)


## Das Geruest waechst mit, der Holzstapel daneben wird kleiner.
func _scaffold(stage: int) -> ArrayMesh:
	var k := MeshKit.new()
	var pale := Color("c79a62")
	var rope := Color("d8b45a")
	var top := clampf(_tall * (stage + 1.4) / 5.0, 1.6, 8.0)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 0.0, 1.0]:
			k.box(Vector3(x * _wide, top / 2.0, z * _wide), Vector3(0.18, top + 0.5, 0.18), pale)
		var y := 1.5
		while y < top:
			k.box(Vector3(x * _wide, y, 0), Vector3(0.7, 0.12, _wide * 2.2), Color("9a6c3c"))
			k.box(Vector3(x * _wide, y + 0.7, 0), Vector3(0.1, 0.1, _wide * 2.1), rope)
			y += 1.9
		TowerLook.beam(k, Vector3(x * _wide, 0.1, -_wide), Vector3(x * _wide, minf(top, _wide * 1.6), _wide), 0.07, pale)
	for i in maxi(6 - stage, 1):
		k.box(Vector3(-_wide * 0.2 + 0.46 * (i % 3), 0.2 + 0.36 * int(i / 3.0), _wide + 1.6), Vector3(0.4, 0.34, 3.0), Color("9a6c3c") if i % 2 else pale)
	return k.build(MeshKit.paint_material())

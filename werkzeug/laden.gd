extends SceneTree
func _init():
	print("LADEN ", load("res://scripts/selftest.gd").can_instantiate())
	quit()

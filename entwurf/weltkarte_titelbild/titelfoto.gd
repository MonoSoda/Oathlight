extends Node
func _ready() -> void:
	TranslationServer.set_locale("de")
	var m = get_parent(); var a := OS.get_cmdline_user_args()
	var name_ := a[a.find("--name") + 1]
	await get_tree().process_frame
	for g in a[a.find("--steps") + 1].split(","):
		Story._now["stage"] = int(g)
		if not m.hud.title.visible: m.hud.title.open()
		await get_tree().process_frame
		while m.hud.title.scene.stage != int(g): await get_tree().process_frame
		m.hud.title._live.modulate.a = 1.0
		for i in 9: await get_tree().process_frame
		m.hud.title._live.modulate.a = 1.0
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("/tmp/claude-0/s/473829525900/scratchpad/karte/%s_%s.png" % [name_, g])
	print("FERTIG")
	get_tree().quit()

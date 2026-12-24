extends Node
func _ready() -> void:
	TranslationServer.set_locale("de")
	var m = get_parent(); var a := OS.get_cmdline_user_args()
	Lang._store("gewonnen_0", true); Lang._store("gewonnen_4", true); Lang._store("feuer_gesehen", 2)
	await get_tree().process_frame
	m.hud.title.hide()
	if "rows_" in m.hud.choice: m.hud.choice.rows_ = float(a[a.find("--rows") + 1])
	var t := Time.get_ticks_msec()
	m._open_menu()
	var won: Array[bool] = []; var ok: Array[bool] = []
	for i in 9: won.append(i < 2); ok.append(i < 3)
	m.hud.choice.world.show_state(won, ok); m.hud.choice._ready_at = ok; m.hud.choice.world.hero(2)
	print("BAU ms ", Time.get_ticks_msec() - t)
	var name_ := a[a.find("--name") + 1]
	for s in a[a.find("--steps") + 1].split(","):
		m.hud.choice.pick(int(s)); m.hud.choice.world.turn = int(s) * WorldMap.STEP
		for i in 12: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("/tmp/claude-0/s/473829525900/scratchpad/karte/%s_%s.png" % [name_, s])
	print("FERTIG ", m.hud.choice.world.size, " Dreiecke ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	get_tree().quit()

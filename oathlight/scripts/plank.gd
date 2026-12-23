class_name Plank
extends Button
## Breite Schaltflaeche fuer Menues.


func _init(label := "", px := 20) -> void:
	text = label
	focus_mode = Control.FOCUS_NONE
	custom_minimum_size = Vector2(230, 48)
	add_theme_font_size_override("font_size", px)
	for state: String in ["font_color", "font_hover_color", "font_focus_color"]:
		add_theme_color_override(state, Medal.PALE)
	add_theme_color_override("font_pressed_color", Color.WHITE)
	add_theme_color_override("font_hover_pressed_color", Color.WHITE)
	add_theme_color_override("font_disabled_color", Color("8f8a7c"))
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		var s := Medal.plate(0.82)
		if "pressed" in state:
			s.bg_color = Medal.LIT
			s.border_color = Medal.SHINE
		elif state == "disabled":
			s.border_color = Color("5c5648")
		elif state == "focus":
			s = null
		add_theme_stylebox_override(state, s if s else StyleBoxEmpty.new())

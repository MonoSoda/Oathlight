class_name LicensePage
extends CanvasLayer
## Lizenzen: erst die eigene, dann Godot mit allen Bausteinen, Schrift und Instrumentenklaenge.
## Liegt ueber allem, damit sie im Titel und in der Pause gleich aussieht.

signal closed

const OWN := {
	"de": "Oathlight\nCopyright (c) 2026 MonoSoda. Alle Rechte vorbehalten, außer dem, was hier erlaubt ist.\n\nErlaubt: das Spiel kostenlos spielen und zeigen, es für sich ändern, Mods und geänderte Fassungen bauen und weitergeben. Dabei muss klar dastehen, dass sie auf Oathlight von MonoSoda beruhen und nicht das offizielle Spiel sind.\n\nNicht erlaubt: das Spiel 1:1 oder kaum verändert neu veröffentlichen, es als eigenes Werk ausgeben, es oder Mods davon ohne schriftliche Erlaubnis verkaufen.\n\nDer vollständige Text steht in LICENSE.md auf der Projektseite. Für die folgenden Teile gelten die Lizenzen ihrer Urheber.",
	"en": "Oathlight\nCopyright (c) 2026 MonoSoda. All rights reserved, except for what is allowed here.\n\nYou may play the game for free and show it, change it for yourself, and make and share mods and changed versions. Say clearly that they are based on Oathlight by MonoSoda and are not the official game.\n\nYou may not republish the game 1:1 or barely changed, pass it off as your own work, or sell it or mods of it without written permission.\n\nThe full text is in LICENSE.md on the project page. The parts below stay under the licenses of their authors.",
}

var scroll := ScrollContainer.new()
var close_button := TitleButton.new("Zurück", 20, "grey", "door")


func _init() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	var back := ColorRect.new()
	back.color = Color("120c20")
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(back)
	var edge := MarginContainer.new()
	edge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right"]:
		edge.add_theme_constant_override("margin_" + side, 44)
	for side: String in ["top", "bottom"]:
		edge.add_theme_constant_override("margin_" + side, 12)
	add_child(edge)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	edge.add_child(col)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.mouse_filter = Control.MOUSE_FILTER_PASS
	list.add_theme_constant_override("separation", 22)
	scroll.add_child(list)
	for text: String in texts():
		var l := Label.new()
		Hud.style(l, 16)
		l.add_theme_constant_override("outline_size", 0)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		l.text = text
		list.add_child(l)
	close_button.custom_minimum_size = Vector2(340, 44)
	close_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	close_button.pressed.connect(close)
	col.add_child(close_button)


func close() -> void:
	closed.emit()
	queue_free()


static func texts() -> Array[String]:
	var out: Array[String] = [OWN["en" if Lang.english() else "de"]]
	out.append("Godot Engine\nThis game uses Godot Engine, available under the following license:\n\n" + Engine.get_license_text())
	out.append("Jersey 15\n" + FileAccess.get_file_as_string("res://fonts/OFL.txt"))
	out.append(FileAccess.get_file_as_string("res://licenses/soundfont.txt"))
	out.append(FileAccess.get_file_as_string("res://licenses/sounds.txt"))
	var parts := "Third-party parts of Godot Engine\n"
	for c: Dictionary in Engine.get_copyright_info():
		parts += "\n" + c["name"] + "\n"
		for p: Dictionary in c["parts"]:
			for who: String in p["copyright"]:
				parts += "(c) " + who + "\n"
			parts += "License: " + p["license"] + "\n"
	out.append(parts)
	var info := Engine.get_license_info()
	for name: String in info:
		out.append(name + "\n\n" + info[name])
	return out

class_name TitleName
extends Control
## Schriftzug "Oathlight" als Pixelkunst. Ein Kaestchen ist genau zwei Punkte gross.

const DOT := 2.0
var _art: Texture2D = load("res://art/schriftzug.png")


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	custom_minimum_size = _art.get_size() * DOT


func _draw() -> void:
	draw_texture_rect(_art, Rect2(Vector2.ZERO, _art.get_size() * DOT), false)

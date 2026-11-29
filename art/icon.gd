extends Control
const Shapes = preload("res://art/shapes.gd")
var id: String

func _init(art_id: String = "icon.ore", pixels: float = 28.0) -> void:
	id = art_id
	custom_minimum_size = Vector2(pixels, pixels)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	Shapes.draw(self, id, size / 2, minf(size.x, size.y) / 2 - 1)

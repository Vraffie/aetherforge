extends Control
const Shapes = preload("res://art/shapes.gd")
var id: String
var accent: Color = Color.TRANSPARENT

func _init(art_id: String = "icon.ore", pixels: float = 28.0) -> void:
	id = art_id
	custom_minimum_size = Vector2(pixels, pixels)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func set_accent(color: Color) -> void:
	if color != accent:
		accent = color
		queue_redraw()

func _draw() -> void:
	Shapes.draw(self, id, size / 2, minf(size.x, size.y) / 2 - 1, 0, 0.0, Color.WHITE, accent)

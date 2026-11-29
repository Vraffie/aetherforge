extends Control

func _ready() -> void:
	resized.connect(queue_redraw)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#101827"))
	var center := size * 0.5
	draw_circle(center, 84.0, Color("#22384a"))
	draw_arc(center, 100.0, 0.0, TAU, 64, Color("#39c9b0"), 3.0, true)
	var crystal := PackedVector2Array([center + Vector2(0,-65), center + Vector2(42,0), center + Vector2(0,65), center + Vector2(-42,0)])
	draw_colored_polygon(crystal, Color("#39c9b0"))
	draw_string(ThemeDB.fallback_font, center + Vector2(-70,145), "AETHERFORGE", HORIZONTAL_ALIGNMENT_LEFT, -1, 20)

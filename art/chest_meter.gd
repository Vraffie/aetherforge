extends Button
# Floating chest meter: the chest, its progress bar and the number ready to open.
const Shapes = preload("res://art/shapes.gd")
const Palette = preload("res://art/palette.gd")
var chest_id: String
var caption: String
var fill: Color
var fraction: float = 0.0
var ready_count: int = 0
var always_open: bool = false # Can be tapped with nothing ready.

func _init(art_id: String = "chest.cache", label: String = "", color: Color = Color.WHITE) -> void:
	chest_id = art_id
	caption = label
	fill = color
	flat = true
	custom_minimum_size = Vector2(54, 72)
	disabled = true

func show_state(progress: float, count: int) -> void:
	progress = clampf(progress, 0.0, 1.0)
	if count != ready_count or not is_equal_approx(progress, fraction):
		fraction = progress
		ready_count = count
		disabled = count <= 0 and not always_open
		queue_redraw()

func _draw() -> void:
	var middle := size.x / 2
	if ready_count > 0:
		draw_arc(Vector2(middle, 22), 21.0, 0, TAU, 40, fill, 2.0, true)
	Shapes.draw(self, chest_id, Vector2(middle, 22), 16.0, 0, 0.0, Color.WHITE if ready_count > 0 else Color(0.65, 0.65, 0.7))
	var track := Rect2(4, 48, size.x - 8, 6)
	draw_rect(track.grow(2), Palette.EDGE)
	draw_rect(track, Palette.VOID)
	draw_rect(Rect2(track.position, Vector2(track.size.x * fraction, track.size.y)), fill)
	var font := get_theme_default_font()
	draw_string_outline(font, Vector2(0, size.y - 3), caption, HORIZONTAL_ALIGNMENT_CENTER, size.x, 12, 4, Palette.VOID)
	draw_string(font, Vector2(0, size.y - 3), caption, HORIZONTAL_ALIGNMENT_CENTER, size.x, 12, Palette.TEXT)
	if ready_count > 0:
		var badge := "×%d" % mini(ready_count, 999) + ("+" if ready_count > 999 else "")
		draw_string_outline(font, Vector2(middle + 8, 40), badge, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 5, Palette.VOID)
		draw_string(font, Vector2(middle + 8, 40), badge, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Palette.TEXT)

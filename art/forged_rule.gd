extends StyleBox
# Under a heading: a chiselled rule that starts hot, with the three-notch maker's mark at its head.
const Plate = preload("res://art/forged_plate.gd")

var strength := 1.0

func _init(force: float = 1.0) -> void:
	strength = force
	content_margin_bottom = 6.0 * force

func _draw(canvas: RID, rect: Rect2) -> void:
	if rect.size.x < 40.0:
		return
	var mesh := Plate.new_mesh()
	var y := rect.end.y - 2.0
	var from := rect.position.x
	for n in range(3):
		var tall := (6.0 if n == 1 else 4.0) * strength
		var x := from + 4.0 * n
		Plate.line(mesh, Vector2(x, y + 1.0), Vector2(x + 1.4, y + 1.0 - tall), 1.8, Color(Plate.EMBER, strength))
	from += 14.0
	var long := minf(rect.size.x - 14.0, 220.0 * strength)
	var parts := 8
	for i in range(parts):
		var a := Vector2(from + long * i / parts, y)
		var b := Vector2(from + long * (i + 1) / parts, y)
		var fade := 1.0 - float(i) / parts
		Plate.line(mesh, a, b, 1.5, Color(Plate.EMBER.lerp(Plate.BRIGHT, minf(1.0, i / 3.0)), (0.12 + 0.6 * fade * fade) * strength))
		Plate.line(mesh, a + Vector2(0, 1.5), b + Vector2(0, 1.5), 1.0, Color(Plate.DARK, 0.7 * fade))
	RenderingServer.canvas_item_add_triangle_array(canvas, mesh.indices, mesh.points, mesh.colors)

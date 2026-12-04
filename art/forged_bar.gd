extends StyleBox
# A progress bar in the Hearthmark style: a channel cut into iron, filled with hot metal.
const Plate = preload("res://art/forged_plate.gd")
const Palette = preload("res://art/palette.gd")
const NOTCH := 14.0

var color: Color
var channel := false # The empty channel; otherwise the metal in it.

func _init(colour: Color = Palette.TEAL_DIM, empty: bool = false) -> void:
	color = colour
	channel = empty

func _draw(canvas: RID, rect: Rect2) -> void:
	if rect.size.x < 1.0 or rect.size.y < 1.0:
		return
	var mesh := Plate.new_mesh()
	var cut := minf(3.0, rect.size.y / 3.0)
	if channel:
		Plate.flat(mesh, Plate.octagon(rect, cut), Palette.EDGE)
		var inner := rect.grow(-1.0)
		if inner.size.y > 0.0 and inner.size.x > 0.0:
			Plate.flat(mesh, Plate.octagon(inner, cut), Palette.VOID)
			Plate.line(mesh, inner.position + Vector2(cut, 0.5), Vector2(inner.end.x - cut, inner.position.y + 0.5), 1.0, Color(0, 0, 0, 0.55))
		for i in range(1, int(rect.size.x / NOTCH)):
			var x := rect.position.x + NOTCH * i
			Plate.line(mesh, Vector2(x, rect.end.y - 1.0), Vector2(x, rect.end.y - minf(3.0, rect.size.y * 0.4)), 1.0, Color(Plate.BRIGHT, 0.16))
	else:
		var points := Plate.octagon(rect, minf(cut, rect.size.x / 2.0))
		var colors := PackedColorArray()
		for point in points:
			var depth := clampf((point.y - rect.position.y) / rect.size.y, 0.0, 1.0)
			colors.append(color.lightened(0.22 * (1.0 - depth)).darkened(0.28 * depth))
		Plate.piece(mesh, points, colors)
		Plate.line(mesh, rect.position + Vector2(cut, 0.75), Vector2(rect.end.x - cut, rect.position.y + 0.75), 1.5, color.lightened(0.45))
		for i in range(int(rect.size.x / NOTCH)):
			var x := rect.position.x + NOTCH * i + 6.0
			Plate.line(mesh, Vector2(x + 2.0, rect.position.y + 2.0), Vector2(x - 1.0, rect.end.y - 1.0), 1.0, Color(Plate.DARK, 0.3))
		if rect.size.x > 4.0:
			Plate.line(mesh, Vector2(rect.end.x - 1.5, rect.position.y + 1.0), Vector2(rect.end.x - 1.5, rect.end.y - 1.0), 1.5, Color(Plate.EMBER_CORE, 0.85))
	RenderingServer.canvas_item_add_triangle_array(canvas, mesh.indices, mesh.points, mesh.colors)

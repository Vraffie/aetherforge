extends RefCounted
# The wall behind the interface: riveted iron sheets, barely there, and the warmth of the
# forge from below. One triangle list for each screen size.
const Plate = preload("res://art/forged_plate.gd")
const Palette = preload("res://art/palette.gd")
const SHEET := Vector2(150.0, 96.0)

static var _cache := {}

static func draw(canvas: CanvasItem, size: Vector2) -> void:
	canvas.draw_rect(Rect2(Vector2.ZERO, size), Palette.BACKDROP)
	if size.x < 1.0 or size.y < 1.0:
		return
	var key := size.round()
	if not _cache.has(key):
		if _cache.size() > 8:
			_cache.clear()
		_cache[key] = _build(key)
	var mesh: Dictionary = _cache[key]
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), mesh.indices, mesh.points, mesh.colors)

static func _build(size: Vector2) -> Dictionary:
	var mesh := Plate.new_mesh()
	for row in range(int(ceil(size.y / SHEET.y))):
		var shift := -SHEET.x * (0.5 if row % 2 == 1 else 0.0)
		for column in range(int(ceil(size.x / SHEET.x)) + 1):
			var at := Vector2(shift + SHEET.x * column, SHEET.y * row)
			var seed := row * 977 + column
			# Two hammered halves.
			var split := at + SHEET * Vector2(0.3 + Plate.noise(seed, 1) * 0.4, 0.5)
			var corners := [at, at + Vector2(SHEET.x, 0), at + SHEET, at + Vector2(0, SHEET.y)]
			for i in range(4):
				var tone := (Plate.noise(seed, 2 + i) - 0.5) + (0.3 if i == 0 else -0.3 if i == 2 else 0.0)
				Plate.flat(mesh, PackedVector2Array([split, corners[i], corners[(i + 1) % 4]]), Color(Plate.BRIGHT if tone > 0.0 else Plate.DARK, absf(tone) * 0.042))
			# The seam, shaded on one side and lit on the other.
			Plate.line(mesh, at, at + Vector2(SHEET.x, 0), 2.0, Color(Plate.DARK, 0.5))
			Plate.line(mesh, at + Vector2(0, 1.8), at + Vector2(SHEET.x, 1.8), 1.0, Color(Plate.BRIGHT, 0.05))
			Plate.line(mesh, at, at + Vector2(0, SHEET.y), 2.0, Color(Plate.DARK, 0.5))
			Plate.line(mesh, at + Vector2(1.8, 0), at + Vector2(1.8, SHEET.y), 1.0, Color(Plate.BRIGHT, 0.05))
			for rivet in [Vector2(10, 10), Vector2(SHEET.x - 10, 10), Vector2(10, SHEET.y - 10), SHEET - Vector2(10, 10)]:
				Plate.rivet(mesh, at + rivet, 2.2, 0.5)
	var glow := Color(Plate.EMBER, 0.13)
	var clear := Color(Plate.EMBER, 0.0)
	var high := size.y * 0.62
	Plate.piece(mesh, PackedVector2Array([Vector2(0, high), Vector2(size.x, high), size, Vector2(0, size.y)]),
		PackedColorArray([clear, clear, glow, glow]))
	return mesh

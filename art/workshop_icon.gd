extends Control
# Original monoline geometry in a 24-unit drawing grid.
const P = preload("res://art/palette.gd")
var kind: String
var ink: Color = P.TEXT_DIM
var dot: Color = Color.TRANSPARENT
func _init(id: String = "mine", pixels: float = 24) -> void:
	kind = id
	custom_minimum_size = Vector2(pixels, pixels)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
func _stroke(points: Array) -> void:
	var scale_by := minf(size.x, size.y) / 24.0
	var offset := (size - Vector2.ONE * 24 * scale_by) / 2
	var path := PackedVector2Array()
	for point in points:
		path.append(offset + Vector2(point[0], point[1]) * scale_by)
	draw_polyline(path, ink, 1.5, true)
func _draw() -> void:
	match kind:
		"mine":
			_stroke([[5,21],[16,7],[18,9],[7,22],[5,21]])
			_stroke([[3,7],[8,3],[15,4],[21,10],[16,7],[10,7],[3,7]])
		"forge":
			_stroke([[3,10],[11,10],[14,7],[22,7],[19,13],[14,15],[14,19],[19,21],[5,21],[9,18],[9,14],[3,10]])
			_stroke([[7,2],[7,6],[10,7]])
		"bastion":
			_stroke([[3,21],[3,8],[7,8],[7,3],[10,3],[10,8],[14,8],[14,3],[17,3],[17,8],[21,8],[21,21],[3,21]])
			_stroke([[9,21],[9,15],[12,12],[15,15],[15,21]])
		"research":
			_stroke([[8,3],[16,3],[14,5],[14,10],[21,21],[3,21],[10,10],[10,5],[8,3]])
			_stroke([[7,15],[17,15]])
		"garden":
			_stroke([[12,22],[12,10],[8,5],[3,5],[4,10],[12,14]])
			_stroke([[12,10],[17,4],[22,4],[21,10],[12,15]])
			_stroke([[5,22],[19,22]])
		"archive":
			_stroke([[3,4],[21,4],[21,8],[3,8],[3,4]])
			_stroke([[5,8],[5,22],[19,22],[19,8]])
			_stroke([[9,12],[15,12]])
		"reforge":
			_stroke([[4,10],[7,5],[16,4],[21,8],[21,3]])
			_stroke([[21,8],[16,9]])
			_stroke([[20,14],[17,20],[8,21],[3,16],[3,21]])
			_stroke([[3,16],[8,15]])
		"ore":
			_stroke([[3,8],[10,2],[20,6],[22,16],[14,22],[5,19],[3,8],[14,9],[20,6]])
			_stroke([[14,9],[14,22]])
		"bar": _stroke([[3,17],[6,8],[18,8],[22,17],[3,17],[7,14],[19,14],[18,8]])
		"gold":
			_stroke([[7,3],[17,3],[22,8],[22,16],[17,21],[7,21],[2,16],[2,8],[7,3]])
			_stroke([[9,7],[15,7],[15,16],[9,16],[9,7]])
		"marks": _stroke([[12,2],[15,9],[22,12],[15,15],[12,22],[9,15],[2,12],[9,9],[12,2]])
		"temper": _stroke([[8,2],[16,2],[15,5],[15,10],[21,18],[18,22],[6,22],[3,18],[9,10],[9,5],[8,2]])
		"more":
			for x in [5,12,19]:
				draw_circle(Vector2(x,12) * size.x / 24.0, 1.5, ink)
		"keg":
			_stroke([[6,4],[18,4],[21,9],[21,18],[18,22],[6,22],[3,18],[3,9],[6,4]])
			_stroke([[4,9],[20,9]])
			_stroke([[4,18],[20,18]])
			_stroke([[11,11],[15,14],[12,17],[9,14],[11,11]])
		"lock":
			_stroke([[5,11],[19,11],[19,21],[5,21],[5,11]])
			_stroke([[8,11],[8,6],[10,3],[14,3],[16,6],[16,11]])
			_stroke([[12,15],[12,18]])
		"close":
			_stroke([[6,6],[18,18]])
			_stroke([[18,6],[6,18]])
		"menu":
			for y in [4,10,16]:
				for x in [4,10,16]:
					draw_rect(Rect2((size - Vector2.ONE * minf(size.x, size.y)) / 2 + Vector2(x,y) * minf(size.x, size.y) / 24.0, Vector2.ONE * 4 * minf(size.x, size.y) / 24.0), ink)
		"floor":
			_stroke([[3,20],[9,20],[9,14],[15,14],[15,8],[21,8],[21,3]])
		"clock":
			_stroke([[6,3],[18,3],[22,7],[22,17],[18,21],[6,21],[2,17],[2,7],[6,3]])
			_stroke([[12,6],[12,12],[17,15]])
		_: _stroke([[4,4],[20,4],[20,20],[4,20],[4,4],[20,20]])
	if dot.a > 0:
		draw_circle(Vector2(size.x - 2.5, 2.5), 2.5, dot)

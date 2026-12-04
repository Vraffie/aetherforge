extends Control
# Forged icons in a 24-unit drawing grid: solid silhouettes in one ink, lit from the upper
# left and shaded at the lower right, with cuts chiselled into them. One draw call each.
const P = preload("res://art/palette.gd")
const Plate = preload("res://art/forged_plate.gd")
var kind: String
var ink: Color = P.TEXT_DIM
var dot: Color = Color.TRANSPARENT
var _mesh := {}
var _scale := 1.0
var _offset := Vector2.ZERO
func _init(id: String = "mine", pixels: float = 24) -> void:
	kind = id
	custom_minimum_size = Vector2(pixels, pixels)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _points(list: Array) -> PackedVector2Array:
	var points := PackedVector2Array()
	for at in list:
		points.append(_offset + Vector2(at[0], at[1]) * _scale)
	return points

# Any simple polygon, filled with one colour.
func _fill(points: PackedVector2Array, color: Color) -> void:
	var indices := Geometry2D.triangulate_polygon(points)
	var base: int = _mesh.points.size()
	_mesh.points.append_array(points)
	for i in range(points.size()):
		_mesh.colors.append(color)
	for index in indices:
		_mesh.indices.append(base + index)

# A piece of the silhouette: its face, then each edge by the way it faces.
func _solid(list: Array) -> void:
	var points := _points(list)
	_fill(points, ink.darkened(0.1))
	var turn := 0.0
	for i in range(points.size()):
		turn += points[i].cross(points[(i + 1) % points.size()])
	var edge := maxf(1.0, _scale * 1.1)
	for i in range(points.size()):
		var a := points[i]
		var b := points[(i + 1) % points.size()]
		var outward := (b - a).orthogonal().normalized() * (1.0 if turn > 0.0 else -1.0)
		var lit := outward.dot(Plate.LIGHT_DIR.normalized())
		var inward := -outward * edge * 0.5
		Plate.line(_mesh, a + inward, b + inward, edge, ink.lightened(0.55 * lit) if lit > 0.0 else ink.darkened(-0.55 * lit))

# A hole through the piece.
func _hole(list: Array) -> void:
	_fill(_points(list), Color(Plate.DARK, 0.88))

# A chiselled line with a lit lip below it.
func _cut(from: Array, to: Array, width: float = 1.4) -> void:
	var points := _points([from, to])
	var wide := maxf(1.0, _scale * width)
	Plate.line(_mesh, points[0], points[1], wide, Color(Plate.DARK, 0.8))
	var lip := -Plate.LIGHT_DIR * wide * 0.7
	Plate.line(_mesh, points[0] + lip, points[1] + lip, wide * 0.4, Color(Plate.BRIGHT, 0.3))

# A struck bar: for the signs that are only strokes.
func _beam(from: Array, to: Array, width: float) -> void:
	var a := Vector2(from[0], from[1])
	var b := Vector2(to[0], to[1])
	var side := (b - a).orthogonal().normalized() * width / 2.0
	var list: Array = []
	for at in [a + side, b + side, b - side, a - side]:
		list.append([at.x, at.y])
	_solid(list)

func _draw() -> void:
	_mesh = Plate.new_mesh()
	_scale = minf(size.x, size.y) / 24.0
	_offset = (size - Vector2.ONE * 24 * _scale) / 2
	match kind:
		"mine":
			_solid([[13,8],[16,11],[7,22],[3,19]])
			_solid([[1,9],[6,4],[13,2],[19,5],[22,10],[23,17],[19,11],[14,9],[9,8]])
		"forge":
			_solid([[1,9],[8,9],[8,8],[22,8],[22,12],[17,13],[15,15],[16,18],[19,19],[19,22],[6,22],[6,19],[9,18],[10,15],[7,13],[3,12]])
			_solid([[13,1],[15,4],[18,5],[15,6],[13,7],[11,6],[8,5],[11,4]])
		"bastion":
			_solid([[3,22],[4,9],[2,9],[2,2],[6,2],[6,5],[10,5],[10,2],[14,2],[14,5],[18,5],[18,2],[22,2],[22,9],[20,9],[21,22]])
			_hole([[9,22],[9,16],[12,13],[15,16],[15,22]])
			_cut([4,9],[20,9])
		"research":
			_solid([[8,2],[16,2],[15,4],[15,9],[21,19],[19,22],[5,22],[3,19],[9,9],[9,4]])
			_hole([[8,15],[16,15],[19,20],[5,20]])
			_fill(_points([[8.5,16],[15.5,16],[17.5,19],[6.5,19]]), ink)
		"garden":
			_solid([[11,20],[11,11],[7,8],[2,7],[3,3],[8,3],[11,6],[12,9],[14,4],[19,2],[23,3],[22,8],[18,11],[13,12],[13,20]])
			_solid([[5,20],[19,20],[17,23],[7,23]])
		"archive":
			_solid([[2,3],[22,3],[22,8],[2,8]])
			_solid([[4,9],[20,9],[20,22],[4,22]])
			_cut([9,13],[15,13],2.2)
		"reforge":
			_solid([[3,11],[5,6],[10,3],[16,3],[19,5],[22,2],[22,11],[13,11],[16,8],[14,7],[11,7],[8,9],[7,11]])
			_solid([[21,13],[19,18],[14,21],[8,21],[5,19],[2,22],[2,13],[11,13],[8,16],[10,17],[13,17],[16,15],[17,13]])
		"ore":
			_solid([[3,8],[10,2],[19,5],[22,15],[15,22],[5,19],[2,13]])
			_cut([3,8],[13,10],1.2)
			_cut([13,10],[19,5],1.2)
			_cut([13,10],[15,22],1.2)
		"bar":
			_solid([[2,17],[6,8],[18,8],[22,17],[22,19],[2,19]])
			_cut([4,15],[20,15])
		"gold":
			_solid([[7,2],[17,2],[22,7],[22,17],[17,22],[7,22],[2,17],[2,7]])
			_hole([[9,7],[15,7],[15,17],[9,17]])
			_fill(_points([[10.7,9],[13.3,9],[13.3,15],[10.7,15]]), ink)
		"marks":
			_solid([[12,1],[15,9],[23,12],[15,15],[12,23],[9,15],[1,12],[9,9]])
			_hole([[12,9],[15,12],[12,15],[9,12]])
		"temper":
			_solid([[12,1],[15,7],[19,11],[20,16],[17,21],[12,23],[7,21],[4,16],[5,11],[8,13],[8,7]])
			_hole([[12,12],[15,17],[14,20],[12,21],[10,20],[9,17]])
		"more":
			for x in [5,12,19]:
				_solid([[x,9],[x+3,12],[x,15],[x-3,12]])
		"keg":
			_solid([[6,3],[18,3],[21,8],[21,18],[18,22],[6,22],[3,18],[3,8]])
			_cut([4,8],[20,8],1.8)
			_cut([4,18],[20,18],1.8)
			_hole([[12,10],[15,13],[12,16],[9,13]])
		"lock":
			_solid([[6,11],[6,6],[9,2],[15,2],[18,6],[18,11],[15,11],[15,7],[13,5],[11,5],[9,7],[9,11]])
			_solid([[4,11],[20,11],[20,22],[4,22]])
			_hole([[10.5,14],[13.5,14],[13,19],[11,19]])
		"close":
			_beam([5,5],[19,19],4.0)
			_beam([19,5],[5,19],4.0)
		"menu":
			for y in [3,9.5,16]:
				for x in [3,9.5,16]:
					_solid([[x,y],[x+5,y],[x+5,y+5],[x,y+5]])
		"floor":
			_solid([[2,22],[2,17],[8,17],[8,12],[14,12],[14,7],[22,7],[22,22]])
		"clock":
			_solid([[7,2],[17,2],[22,7],[22,17],[17,22],[7,22],[2,17],[2,7]])
			_hole([[8,5],[16,5],[19,8],[19,16],[16,19],[8,19],[5,16],[5,8]])
			_beam([12,7],[12,13],2.0)
			_beam([12,12],[16,15],2.0)
		_:
			_solid([[4,4],[20,4],[20,20],[4,20]])
			_cut([4,4],[20,20])
	if dot.a > 0:
		Plate.dot(_mesh, Vector2(size.x - 2.5, 2.5), 2.5, dot)
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _mesh.indices, _mesh.points, _mesh.colors)

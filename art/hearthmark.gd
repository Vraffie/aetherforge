extends RefCounted
## The Aetherforge surface style: every large piece looks hammered, chiselled and
## marked by hand. Over a flat polygon it lays facets lit from the upper left, a
## chamfered edge, then either rivets and a chiselled line (forged work) or pits and
## fractures (rock), one ember seam, and on forged work the three-notch maker's mark.
## Built once per outline into a single triangle list, so a piece costs one draw call.
## Deterministic: no clock, no RNG. Small pieces get less, so silhouettes stay clear.

const FORGED := 0
const ROCK := 1
const WALL := 2 # Backdrop stone: as rock, with an ember seam on only a few blocks.
# Smallest size in pixels (longer side of the part) for each level of detail.
const SIZES := [14.0, 28.0, 56.0]
const LIGHT := Vector2(-0.6, -0.8) # The one light of art/lit.gd.
const BRIGHT := Color(1.0, 0.94, 0.82)
const DARK := Color(0.05, 0.035, 0.025)
const EMBER := Color("#d46a28")
const EMBER_CORE := Color("#ffc27a")

static var _cache := {}

## Draws over a polygon that was just filled. `scale` is pixels per unit of `points`.
static func draw(canvas: CanvasItem, points: PackedVector2Array, scale: float, kind: int, fill: Color, tint: Color = Color.WHITE) -> void:
	# Slots and hollows stay clean: names are written on them.
	if fill.a < 0.6 or fill.get_luminance() < 0.1 or tint.a <= 0.0:
		return
	var mesh := mesh_for(points, kind, level_of(points, scale))
	if mesh.is_empty():
		return
	var colors: PackedColorArray = mesh.colors
	if tint != Color.WHITE:
		colors = colors.duplicate()
		for i in range(colors.size()):
			colors[i] = colors[i] * tint
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), mesh.indices, mesh.points, colors)

static func level_of(points: PackedVector2Array, scale: float) -> int:
	var size := _bounds(points).size
	var pixels := maxf(size.x, size.y) * scale
	var level := 0
	for least in SIZES:
		if pixels >= least:
			level += 1
	return level

## Collects the marks of many separate pieces, so that flush() draws them in one call.
static func add(batch: Dictionary, points: PackedVector2Array, kind: int, strength: float = 1.0) -> void:
	var mesh := mesh_for(points, kind, level_of(points, 1.0))
	if mesh.is_empty():
		return
	if batch.is_empty():
		batch.merge({"points": PackedVector2Array(), "colors": PackedColorArray(), "indices": PackedInt32Array()})
	var base: int = batch.points.size()
	batch.points.append_array(mesh.points)
	for color in mesh.colors:
		batch.colors.append(Color(color, color.a * strength))
	for index in mesh.indices:
		batch.indices.append(base + index)

static func flush(canvas: CanvasItem, batch: Dictionary) -> void:
	if not batch.is_empty():
		RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), batch.indices, batch.points, batch.colors)
		batch.clear()

## {points, colors, indices, marks} or {} when the part gets no detail.
static func mesh_for(points: PackedVector2Array, kind: int, level: int) -> Dictionary:
	if level <= 0 or points.size() < 3:
		return {}
	var key := [points, kind, level]
	if not _cache.has(key):
		if _cache.size() > 4000:
			_cache.clear()
		_cache[key] = _build(points, kind, level)
	return _cache[key]

static func _bounds(points: PackedVector2Array) -> Rect2:
	var box := Rect2(points[0], Vector2.ZERO)
	for point in points:
		box = box.expand(point)
	return box

static func _noise(a: int, b: int) -> float:
	return float(posmod(hash(Vector2i(a, b)), 10007)) / 10007.0

static func _build(shape: PackedVector2Array, kind: int, level: int) -> Dictionary:
	var out := {"points": PackedVector2Array(), "colors": PackedColorArray(), "indices": PackedInt32Array(), "marks": 0}
	var box := _bounds(shape)
	var size := maxf(box.size.x, box.size.y)
	var thin := minf(box.size.x, box.size.y)
	if size <= 0.0 or thin <= 0.0:
		return {}
	var seed := hash(shape)
	var width := minf(size * (0.085 if level == 2 else 0.055), thin * 0.2)
	var turn := 1.0 if _signed_area(shape) > 0.0 else -1.0
	var inner := _inset(shape, width * 2.4)

	# Hammered facets: wedges from an off-centre point, each lit by the way it faces.
	var middle := Vector2.ZERO
	for point in shape:
		middle += point
	middle /= shape.size()
	middle += Vector2(_noise(seed, 1) - 0.5, _noise(seed, 2) - 0.5) * thin * 0.3
	var facets := 5 if level == 1 or kind == WALL else 9
	for i in range(facets):
		var from := TAU * (i + _noise(seed, 10 + i) * 0.7) / facets
		var to := TAU * (i + 1 + _noise(seed, 10 + (i + 1) % facets) * 0.7) / facets
		var wedge := PackedVector2Array([middle, middle + Vector2.from_angle(from) * size * 2.0, middle + Vector2.from_angle(to) * size * 2.0])
		var lit := Vector2.from_angle((from + to) / 2.0).dot(LIGHT.normalized()) + (_noise(seed, 30 + i) - 0.5)
		_clipped(out, shape, wedge, Color(BRIGHT if lit > 0.0 else DARK, minf(absf(lit), 1.0) * 0.17))

	# Chamfer: one band to an edge, lit or shaded by the edge's normal.
	for i in range(shape.size()):
		var a := shape[i]
		var b := shape[(i + 1) % shape.size()]
		if a.is_equal_approx(b):
			continue
		var out_normal := (b - a).orthogonal().normalized() * turn
		var lit := out_normal.dot(LIGHT.normalized())
		var inward := -out_normal * width
		_clipped(out, shape, PackedVector2Array([a, b, b + inward, a + inward]), Color(BRIGHT if lit > 0.0 else DARK, 0.1 + absf(lit) * 0.3))
	if level < 2:
		return out if not out.points.is_empty() else {}

	if kind == FORGED:
		# A chiselled line following the outline: a dark groove with a lit lip.
		for loop in inner:
			_line(out, shape, loop, width * 0.28, Color(DARK, 0.42), true)
			var lip := PackedVector2Array()
			for point in loop:
				lip.append(point - LIGHT * width * 0.28)
			_line(out, shape, lip, width * 0.18, Color(BRIGHT, 0.22), true)
		# Rivets along the margin.
		for loop in _inset(shape, width * 1.25):
			var gap := size * 0.3
			var walked := gap * _noise(seed, 3)
			for i in range(loop.size()):
				var a: Vector2 = loop[i]
				var b: Vector2 = loop[(i + 1) % loop.size()]
				var length := a.distance_to(b)
				while walked < length:
					var at := a.lerp(b, walked / length)
					_dot(out, shape, at - LIGHT * width * 0.2, width * 0.5, Color(DARK, 0.5))
					_dot(out, shape, at, width * 0.4, Color(BRIGHT, 0.28))
					_dot(out, shape, at + LIGHT * width * 0.16, width * 0.16, Color(BRIGHT, 0.7))
					walked += gap
				walked -= length
		# The maker's mark: three notches, the middle one longest.
		if thin > size * 0.35:
			var mark := box.position + box.size * Vector2(0.62, 0.72)
			for n in range(3):
				var x := mark + Vector2(width * 1.1 * n, 0.0)
				var tall := width * (2.2 if n == 1 else 1.4)
				_line(out, shape, PackedVector2Array([x, x + Vector2(width * 0.35, -tall)]), width * 0.34, Color(DARK, 0.55), false)
	else:
		# Pits and chips.
		for i in range(8 if kind == WALL else 22):
			var at := box.position + box.size * Vector2(_noise(seed, 100 + i), _noise(seed, 130 + i))
			var r := width * (0.2 + _noise(seed, 160 + i) * 0.45)
			_dot(out, shape, at, r, Color(DARK, 0.34))
			_dot(out, shape, at - LIGHT * r * 0.8, r * 0.55, Color(BRIGHT, 0.2))
		# Fractures running in from the edge.
		for i in range(3):
			var edge := int(_noise(seed, 200 + i) * shape.size())
			var at := shape[edge].lerp(shape[(edge + 1) % shape.size()], 0.5)
			var crack := PackedVector2Array([at])
			for step in range(1, 4):
				at = at.lerp(middle, 0.24) + Vector2(_noise(seed, 210 + i * 5 + step) - 0.5, _noise(seed, 240 + i * 5 + step) - 0.5) * size * 0.13
				crack.append(at)
			_line(out, shape, crack, width * 0.3, Color(DARK, 0.5), false)

	# The ember seam: one hot, forked crack low on the shaded side.
	if kind == WALL and posmod(seed, 11) != 0:
		return out if not out.points.is_empty() else {}
	var start := middle + Vector2(0.18, 0.12) * box.size
	var seam := PackedVector2Array([start])
	var at := start
	for step in range(1, 5):
		at += Vector2(0.075 + (_noise(seed, 300 + step) - 0.5) * 0.08, 0.045 + (_noise(seed, 320 + step) - 0.5) * 0.12) * size
		seam.append(at)
	var fork := PackedVector2Array([seam[2], seam[2] + Vector2(0.02, 0.13) * size])
	for run in [seam, fork]:
		_line(out, shape, run, width * 0.85, Color(EMBER, 0.22), false)
		_line(out, shape, run, width * 0.32, Color(EMBER, 0.85), false)
		_line(out, shape, run, width * 0.12, Color(EMBER_CORE, 0.9), false)
	return out if not out.points.is_empty() else {}

static func _signed_area(shape: PackedVector2Array) -> float:
	var sum := 0.0
	for i in range(shape.size()):
		sum += shape[i].cross(shape[(i + 1) % shape.size()])
	return sum

static func _inset(shape: PackedVector2Array, by: float) -> Array:
	var loops: Array = []
	for loop in Geometry2D.offset_polygon(shape, -by):
		if loop.size() >= 3:
			loops.append(loop)
	return loops

static func _dot(out: Dictionary, shape: PackedVector2Array, at: Vector2, r: float, color: Color) -> void:
	var dot := PackedVector2Array()
	for i in range(6):
		dot.append(at + Vector2.from_angle(TAU * i / 6.0) * r)
	_clipped(out, shape, dot, color)

static func _line(out: Dictionary, shape: PackedVector2Array, path: PackedVector2Array, width: float, color: Color, closed: bool) -> void:
	for i in range(path.size() if closed else path.size() - 1):
		var a := path[i]
		var b := path[(i + 1) % path.size()]
		if a.is_equal_approx(b):
			continue
		var side := (b - a).orthogonal().normalized() * width * 0.5
		var along := (b - a).normalized() * width * 0.25
		_clipped(out, shape, PackedVector2Array([a - along + side, b + along + side, b + along - side, a - along - side]), color)

## Adds the part of `mark` that lies on `shape`.
static func _clipped(out: Dictionary, shape: PackedVector2Array, mark: PackedVector2Array, color: Color) -> void:
	var added := false
	# Most small marks lie wholly on the piece: those need no clipping.
	var within := true
	for point in mark:
		within = within and Geometry2D.is_point_in_polygon(point, shape)
	for piece in [mark] if within else Geometry2D.intersect_polygons(shape, mark):
		var triangles := Geometry2D.triangulate_polygon(piece)
		if triangles.is_empty():
			continue
		var base: int = out.points.size()
		for point in piece:
			out.points.append(point)
			out.colors.append(color)
		for index in triangles:
			out.indices.append(base + index)
		added = true
	if added:
		out.marks += 1

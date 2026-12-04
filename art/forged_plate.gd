extends RefCounted
## The Hearthmark surface for interface pieces: what art/hearthmark.gd does for shapes, kept
## faint enough to write on. Hammered facets, a chamfered and chiselled edge, rivets, the
## three-notch maker's mark and, on a chosen piece, one ember seam. Each size is built once
## into one triangle list, so a plate costs one draw call. Deterministic: no clock, no RNG.

const LIGHT_DIR := Vector2(-0.6, -0.8)
const BRIGHT := Color(1.0, 0.94, 0.82)
const DARK := Color(0.05, 0.035, 0.025)
const EMBER := Color("#d46a28")
const EMBER_CORE := Color("#ffc27a")
const CELL := 26.0 # About the width of one hammer mark.

static var _cache := {}

## Draws the surface over a face already filled at `area`, whose corners are cut by `cut`.
static func draw(canvas: RID, area: Rect2, cut: float, ember: bool, strength: float = 1.0) -> void:
	if area.size.x < 12.0 or area.size.y < 12.0:
		return
	var mesh := mesh_for(area.size, cut, ember, strength)
	RenderingServer.canvas_item_add_triangle_array(canvas, mesh.indices, Transform2D(0.0, area.position) * (mesh.points as PackedVector2Array), mesh.colors)

static func mesh_for(size: Vector2, cut: float, ember: bool, strength: float) -> Dictionary:
	var key := [size.round(), cut, ember, strength]
	if not _cache.has(key):
		if _cache.size() > 600:
			_cache.clear()
		_cache[key] = _build(size.round(), cut, ember, strength)
	return _cache[key]

static func new_mesh() -> Dictionary:
	return {"points": PackedVector2Array(), "colors": PackedColorArray(), "indices": PackedInt32Array()}

static func noise(a: int, b: int) -> float:
	return float(posmod(hash(Vector2i(a, b)), 10007)) / 10007.0

## A convex piece with one colour a corner.
static func piece(mesh: Dictionary, points: PackedVector2Array, colors: PackedColorArray) -> void:
	var base: int = mesh.points.size()
	mesh.points.append_array(points)
	mesh.colors.append_array(colors)
	for i in range(1, points.size() - 1):
		mesh.indices.append(base)
		mesh.indices.append(base + i)
		mesh.indices.append(base + i + 1)

static func flat(mesh: Dictionary, points: PackedVector2Array, color: Color) -> void:
	var colors := PackedColorArray()
	colors.resize(points.size())
	colors.fill(color)
	piece(mesh, points, colors)

static func line(mesh: Dictionary, a: Vector2, b: Vector2, width: float, color: Color) -> void:
	if a.is_equal_approx(b):
		return
	var side := (b - a).orthogonal().normalized() * width * 0.5
	flat(mesh, PackedVector2Array([a + side, b + side, b - side, a - side]), color)

static func dot(mesh: Dictionary, at: Vector2, radius: float, color: Color) -> void:
	var points := PackedVector2Array()
	for i in range(8):
		points.append(at + Vector2.from_angle(TAU * i / 8.0) * radius)
	flat(mesh, points, color)

static func rivet(mesh: Dictionary, at: Vector2, radius: float, strength: float) -> void:
	dot(mesh, at - LIGHT_DIR * radius * 0.45, radius * 1.15, Color(DARK, 0.6 * strength))
	dot(mesh, at, radius, Color(BRIGHT, 0.2 * strength))
	dot(mesh, at + LIGHT_DIR * radius * 0.4, radius * 0.42, Color(BRIGHT, 0.6 * strength))

## The corners of a rectangle with its corners cut, clockwise from the top left.
static func octagon(area: Rect2, cut: float) -> PackedVector2Array:
	var a := area.position
	var b := area.end
	var c := minf(cut, minf(area.size.x, area.size.y) / 2.0)
	return PackedVector2Array([Vector2(a.x + c, a.y), Vector2(b.x - c, a.y), Vector2(b.x, a.y + c), Vector2(b.x, b.y - c),
		Vector2(b.x - c, b.y), Vector2(a.x + c, b.y), Vector2(a.x, b.y - c), Vector2(a.x, a.y + c)])

# Pulls a point out of a cut corner.
static func _inside(at: Vector2, size: Vector2, cut: float) -> Vector2:
	var near := Vector2(minf(at.x, size.x - at.x), minf(at.y, size.y - at.y))
	var short := cut - near.x - near.y
	if short <= 0.0:
		return at
	return at + Vector2(1.0 if at.x < size.x / 2.0 else -1.0, 1.0 if at.y < size.y / 2.0 else -1.0) * short / 2.0

static func _build(size: Vector2, cut: float, ember: bool, strength: float) -> Dictionary:
	var mesh := new_mesh()
	var seed := int(size.x) * 4099 + int(size.y)
	var columns := clampi(int(round(size.x / CELL)), 1, 40)
	var rows := clampi(int(round(size.y / CELL)), 1, 60)
	var step := Vector2(size.x / columns, size.y / rows)

	# A wide plate carries words, so its hammering is quieter.
	var quiet := 0.65 if size.x >= 120.0 and size.y >= 56.0 else 1.0

	# Hammered facets: a jittered grid, each half of a cell tilted its own way. The upper part
	# catches more of the light than the lower.
	var at: Array[Vector2] = []
	for y in range(rows + 1):
		for x in range(columns + 1):
			var jitter := Vector2(noise(seed, x * 131 + y) - 0.5, noise(seed, y * 197 + x + 7) - 0.5) * step * 0.7
			if x == 0 or x == columns:
				jitter.x = 0.0
			if y == 0 or y == rows:
				jitter.y = 0.0
			at.append(_inside(Vector2(x, y) * step + jitter, size, cut))
	for y in range(rows):
		for x in range(columns):
			var i := y * (columns + 1) + x
			var corners := [at[i], at[i + 1], at[i + columns + 2], at[i + columns + 1]]
			var turned := noise(seed, i * 3 + 1) > 0.5
			var halves := [[0, 1, 2], [0, 2, 3]] if turned else [[0, 1, 3], [1, 2, 3]]
			for h in range(2):
				var tone := noise(seed, i * 11 + h) - 0.5 + (0.45 - (y + 0.5) / rows) * 0.5
				flat(mesh, PackedVector2Array([corners[halves[h][0]], corners[halves[h][1]], corners[halves[h][2]]]),
					Color(BRIGHT if tone > 0.0 else DARK, minf(absf(tone), 0.6) * quiet * 0.085 * strength))

	# Chamfer: a band along each edge, lit or shaded by the way it faces.
	var outer := octagon(Rect2(Vector2.ZERO, size), cut)
	var width := 2.0 if size.y < 56.0 else 3.0
	var inner := octagon(Rect2(Vector2.ZERO, size).grow(-width), maxf(cut - width * 0.6, 0.0))
	for i in range(8):
		var j := (i + 1) % 8
		var lit := (outer[j] - outer[i]).orthogonal().normalized().dot(LIGHT_DIR.normalized())
		flat(mesh, PackedVector2Array([outer[i], outer[j], inner[j], inner[i]]), Color(BRIGHT if lit > 0.0 else DARK, (0.05 + absf(lit) * 0.2) * strength))

	var card := size.x >= 120.0 and size.y >= 56.0
	var tile := not card and size.x >= 52.0 and size.y >= 52.0
	if card or tile:
		# A chiselled groove with a lit lip.
		var groove := octagon(Rect2(Vector2.ZERO, size).grow(-width - 2.0), maxf(cut - 2.0, 0.0))
		for i in range(8):
			var j := (i + 1) % 8
			line(mesh, groove[i], groove[j], 1.0, Color(DARK, 0.42 * strength))
			line(mesh, groove[i] - LIGHT_DIR * 1.2, groove[j] - LIGHT_DIR * 1.2, 1.0, Color(BRIGHT, 0.09 * strength))
		var inset := width + 2.5
		for corner in [Vector2(inset, inset), Vector2(size.x - inset, inset), Vector2(inset, size.y - inset), size - Vector2(inset, inset)]:
			rivet(mesh, corner, 1.7, strength)
	elif size.x >= 76.0 and size.y >= 30.0:
		# A button: one rivet at each end.
		rivet(mesh, Vector2(7.0, size.y / 2.0), 1.8, strength)
		rivet(mesh, Vector2(size.x - 7.0, size.y / 2.0), 1.8, strength)

	# The maker's mark: three notches, the middle one longest.
	if card:
		var mark := Vector2(size.x - 30.0, size.y - 5.0)
		for n in range(3):
			var from := mark + Vector2(4.5 * n, 0.0)
			var tall := 8.0 if n == 1 else 5.0
			line(mesh, from, from + Vector2(1.6, -tall), 1.6, Color(DARK, 0.65 * strength))
			line(mesh, from + Vector2(1.2, 0.3), from + Vector2(2.8, -tall + 0.3), 0.8, Color(BRIGHT, 0.22 * strength))

	if ember:
		# One hot, forked crack along the foot, from the left.
		var from := Vector2(cut + 4.0, size.y - 2.5)
		var reach := clampf(size.x * 0.55, 20.0, 150.0)
		var run: Array[Vector2] = [from]
		for i in range(1, 6):
			from = Vector2(cut + 4.0 + reach * i / 5.0, size.y - 2.5 - noise(seed, 300 + i) * 3.5)
			run.append(from)
		var branches := [[run, 1.0], [[run[2], run[2] + Vector2(5.0, -6.0)], 0.7]]
		for branch in branches:
			var points: Array = branch[0]
			for i in range(points.size() - 1):
				var fade: float = branch[1] * (1.0 - 0.6 * i / points.size())
				line(mesh, points[i], points[i + 1], 4.5, Color(EMBER, 0.28 * fade * strength))
				line(mesh, points[i], points[i + 1], 1.8, Color(EMBER, 0.95 * fade * strength))
				line(mesh, points[i], points[i + 1], 0.8, Color(EMBER_CORE, fade * strength))
	return mesh

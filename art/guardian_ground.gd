extends Control
## The hall a guardian is fought in, drawn behind it: a block wall with a deep arch
## between two columns, flagstones running to the back, and a round dais of cut stone.
## It only redraws when resized or when the guardian's element or state changes.
const Shapes = preload("res://art/shapes.gd")
const Palette = preload("res://art/palette.gd")
const Lit = preload("res://art/lit.gd")
const Hearthmark = preload("res://art/hearthmark.gd")
const Backdrop = preload("res://art/hollow_backdrop.gd")
const HORIZON: float = 0.55 # Where the floor meets the wall, as a share of the height.
const DAIS: float = 0.76
const COURSE: float = 24.0

var accent: Color = Palette.EMBER
var defeated: bool = false # The fires are out over a beaten guardian.

func _init() -> void:
	show_behind_parent = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)

func show_hall(element: Color, cleared: bool) -> void:
	if element == accent and cleared == defeated:
		return
	accent = element
	defeated = cleared
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Palette.VOID)
	if size.x <= 40 or size.y <= 40:
		return
	var horizon := size.y * HORIZON
	_draw_wall(horizon)
	_draw_arch(horizon)
	_draw_floor(horizon)
	Lit.vignette(self, Rect2(Vector2.ZERO, size), 0.24, 0.55)
	_draw_columns(horizon)
	_draw_dais()

func _draw_wall(horizon: float) -> void:
	var stones := {}
	var marks := {}
	for row in range(int(horizon / COURSE) + 1):
		var top := horizon - (row + 1) * COURSE
		var x := -Shapes.noise(711, row) * 50.0
		var block := 0
		while x < size.x:
			var width := 34.0 + 30.0 * Shapes.noise(712 + row, block)
			var area := Rect2(x + 1.0, top + 1.0, width - 2.0, COURSE - 2.0)
			var face := Palette.SLATE.darkened(0.2 + 0.22 * Shapes.noise(713 + row, block))
			var stone := _cut(area, 3.0)
			Backdrop.fill_into(stones, stone, face)
			Hearthmark.add(marks, stone, Hearthmark.WALL, 0.25)
			Backdrop.line_into(stones, PackedVector2Array([stone[5], stone[0], stone[1], stone[2]]), face.lightened(0.07), 1.0)
			x += width
			block += 1
	Hearthmark.flush(self, stones)
	Hearthmark.flush(self, marks)

# A round-headed recess the guardian stands before, kept dark so that it reads.
func _draw_arch(horizon: float) -> void:
	var middle := size.x * 0.5
	var radius := minf(size.x * 0.22, horizon * 0.55)
	var spring := horizon - radius * 0.45
	var recess := PackedVector2Array([Vector2(middle - radius, horizon)])
	for i in range(13):
		recess.append(Vector2(middle, spring) + Vector2.from_angle(PI + PI * i / 12.0) * radius)
	recess.append(Vector2(middle + radius, horizon))
	draw_colored_polygon(recess, Palette.VOID)
	if not defeated:
		Lit.halo(self, Vector2(middle, spring), radius * 1.15, accent, 0.12)
	var stones := {}
	var marks := {}
	var depth := clampf(radius * 0.2, 9.0, 18.0)
	var count := 11
	for i in range(count):
		var from := PI + PI * i / count + 0.012
		var to := PI + PI * (i + 1) / count - 0.012
		var outer := radius + depth + (4.0 if i == count / 2 else 0.0) # The keystone stands proud.
		var pivot := Vector2(middle, spring)
		var stone := PackedVector2Array([pivot + Vector2.from_angle(from) * outer, pivot + Vector2.from_angle(to) * outer, pivot + Vector2.from_angle(to) * radius, pivot + Vector2.from_angle(from) * radius])
		_block(stones, marks, stone, Palette.STONE_LIGHT.darkened(0.3 + 0.18 * Shapes.noise(721, i)))
	var courses := maxi(1, int((horizon - spring) / 13.0))
	var step := (horizon - spring) / courses
	for side in [-1.0, 1.0]:
		for course in range(courses):
			var left: float = middle + side * radius - (depth if side < 0.0 else 0.0)
			var stone := _cut(Rect2(left, spring + course * step + 1.0, depth, step - 2.0), 2.0)
			_block(stones, marks, stone, Palette.STONE_LIGHT.darkened(0.34 + 0.18 * Shapes.noise(722, course)))
	Hearthmark.flush(self, stones)
	Hearthmark.flush(self, marks)

# Flagstones that widen toward the front, so the floor runs back to the wall.
func _draw_floor(horizon: float) -> void:
	var stones := {}
	var marks := {}
	var middle := size.x * 0.5
	var rows := maxi(3, int((size.y - horizon) / 26.0))
	var pitch := 30.0
	var reach := int(middle / pitch) + 2
	for row in range(rows):
		var near := pow(float(row) / rows, 1.4)
		var far := pow(float(row + 1) / rows, 1.4)
		var top := lerpf(horizon, size.y, near)
		var bottom := lerpf(horizon, size.y, far)
		var offset := Shapes.noise(731, row)
		for i in range(-reach, reach):
			var left := (i + offset) * pitch
			var stone := PackedVector2Array([
				Vector2(middle + left * (1.0 + near * 1.3) + 1.0, top + 1.0),
				Vector2(middle + (left + pitch) * (1.0 + near * 1.3) - 1.0, top + 1.0),
				Vector2(middle + (left + pitch) * (1.0 + far * 1.3) - 1.0, bottom - 1.0),
				Vector2(middle + left * (1.0 + far * 1.3) + 1.0, bottom - 1.0)])
			if stone[2].x < 0.0 or stone[3].x > size.x:
				continue
			var face := Palette.STONE.darkened(0.42 + 0.18 * Shapes.noise(732 + row, i + reach))
			Backdrop.fill_into(stones, stone, face)
			Hearthmark.add(marks, stone, Hearthmark.WALL, 0.25)
			Backdrop.line_into(stones, PackedVector2Array([stone[3], stone[0], stone[1]]), face.lightened(0.08), 1.0)
	Backdrop.line_into(stones, PackedVector2Array([Vector2(0, horizon), Vector2(size.x, horizon)]), Palette.EDGE, 2.0)
	Hearthmark.flush(self, stones)
	Hearthmark.flush(self, marks)

# Two columns of stacked drums, each with a fire bowl.
func _draw_columns(horizon: float) -> void:
	var radius := minf(size.x * 0.22, horizon * 0.55)
	var out := maxf(radius * 2.0, size.x * 0.36)
	var width := clampf(size.x * 0.045, 16.0, 34.0)
	var foot := horizon + 8.0
	var stones := {}
	var marks := {}
	for side in [-1.0, 1.0]:
		var middle: float = size.x * 0.5 + side * out
		var count := maxi(2, int(foot / 30.0))
		var drum := foot / count
		for i in range(count):
			var face := Palette.STONE.darkened(0.08 + 0.18 * Shapes.noise(741, i))
			# Lit side and shaded side, split down the drum.
			_block(stones, marks, _cut(Rect2(middle - width * 0.5, i * drum + 1.0, width * 0.55, drum - 2.0), 2.0), face)
			_block(stones, marks, _cut(Rect2(middle + width * 0.05, i * drum + 1.0, width * 0.45, drum - 2.0), 2.0), face.darkened(0.25))
		_block(stones, marks, _cut(Rect2(middle - width * 0.8, foot - 6.0, width * 1.6, 10.0), 2.0), Palette.STONE_LIGHT.darkened(0.2))
	Hearthmark.flush(self, stones)
	Hearthmark.flush(self, marks)
	for side in [-1.0, 1.0]:
		var at := Vector2(size.x * 0.5 + side * out, horizon * 0.5)
		var half := width * 0.7
		var bowl := PackedVector2Array([at + Vector2(-half, 0), at + Vector2(half, 0), at + Vector2(half * 0.55, half * 0.8), at + Vector2(-half * 0.55, half * 0.8)])
		if not defeated:
			Lit.halo(self, at + Vector2(0, -4), width * 2.6, Palette.EMBER, 0.2)
			for flame in range(3):
				var base := at + Vector2((flame - 1) * half * 0.5, 0)
				var tall := half * (1.2 if flame == 1 else 0.8)
				draw_colored_polygon(PackedVector2Array([base + Vector2(-half * 0.28, 0), base + Vector2(0, -tall), base + Vector2(half * 0.28, 0)]), Palette.EMBER)
				draw_colored_polygon(PackedVector2Array([base + Vector2(-half * 0.12, 0), base + Vector2(0, -tall * 0.5), base + Vector2(half * 0.12, 0)]), Hearthmark.EMBER_CORE)
		draw_polygon(bowl, Lit.tones(Palette.STONE_LIGHT, Lit.shade(bowl)))
		draw_polyline(PackedVector2Array([bowl[0], bowl[1]]), Palette.EDGE, 2.0, true)

# The fighting ground: a raised ring of curved blocks around two rings of flags.
func _draw_dais() -> void:
	var middle := Vector2(size.x * 0.5, size.y * DAIS)
	var wide := minf(size.x * 0.44, size.y * 1.1)
	var radii := Vector2(wide, minf(wide * 0.26, size.y * 0.2))
	var side := PackedVector2Array()
	for i in range(48):
		side.append(middle + Vector2(0, 7) + Vector2.from_angle(TAU * i / 48.0) * radii)
	draw_colored_polygon(side, Palette.VOID)
	for i in range(side.size()):
		side[i].y -= 4.0
	draw_colored_polygon(side, Palette.STONE.darkened(0.45))
	var stones := {}
	var marks := {}
	var rim := maxi(16, int(TAU * wide * 0.6 / 34.0))
	for ring in [[0.86, 1.0, rim, 0.12], [0.55, 0.85, rim * 2 / 3, 0.32], [0.22, 0.54, rim / 3, 0.38]]:
		var count: int = maxi(6, ring[2])
		var start := TAU * Shapes.noise(751, count)
		for i in range(count):
			var from := start + TAU * i / count + 0.008
			var to := start + TAU * (i + 1) / count - 0.008
			var between := (from + to) / 2
			var stone := PackedVector2Array([
				middle + Vector2.from_angle(from) * radii * float(ring[1]),
				middle + Vector2.from_angle(between) * radii * float(ring[1]),
				middle + Vector2.from_angle(to) * radii * float(ring[1]),
				middle + Vector2.from_angle(to) * radii * float(ring[0]),
				middle + Vector2.from_angle(from) * radii * float(ring[0])])
			var face := Palette.STONE_LIGHT.darkened(float(ring[3]) + 0.14 * Shapes.noise(752 + count, i))
			Backdrop.fill_into(stones, stone, face)
			Hearthmark.add(marks, stone, Hearthmark.WALL, 0.4)
			Backdrop.line_into(stones, PackedVector2Array([stone[0], stone[1], stone[2]]), face.lightened(0.12 if sin(between) > 0.0 else 0.04), 1.0)
	Hearthmark.flush(self, stones)
	Hearthmark.flush(self, marks)
	draw_set_transform(middle, 0.0, Vector2(1.0, radii.y / radii.x))
	draw_circle(Vector2.ZERO, wide * 0.2, Palette.STONE.darkened(0.3))
	draw_arc(Vector2.ZERO, wide * 0.2, 0.0, TAU, 40, Color(accent, 0.0 if defeated else 0.55), 3.0, true)
	draw_set_transform(Vector2.ZERO)

func _block(stones: Dictionary, marks: Dictionary, stone: PackedVector2Array, face: Color) -> void:
	Backdrop.fill_into(stones, stone, face)
	Hearthmark.add(marks, stone, Hearthmark.WALL, 0.4)
	Backdrop.line_into(stones, PackedVector2Array([stone[stone.size() - 1], stone[0], stone[1]]), face.lightened(0.1), 1.0)

# A rectangle with two cut corners, clockwise from the top left.
func _cut(area: Rect2, chip: float) -> PackedVector2Array:
	return PackedVector2Array([area.position + Vector2(chip, 0), Vector2(area.end.x - chip, area.position.y), Vector2(area.end.x, area.position.y + chip), area.end, Vector2(area.position.x, area.end.y), area.position + Vector2(0, chip)])

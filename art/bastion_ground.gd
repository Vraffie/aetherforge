extends Control
## The Bastion's floor, drawn behind the fight: a forge yard of cut flagstones
## laid in rings, four ember channels running from the core to braziers on a
## block rampart, and dark masonry outside it. It only redraws when resized.
const Shapes = preload("res://art/shapes.gd")
const Palette = preload("res://art/palette.gd")
const Lit = preload("res://art/lit.gd")
const Hearthmark = preload("res://art/hearthmark.gd")
const Backdrop = preload("res://art/hollow_backdrop.gd")
const COURSE: float = 22.0
const BLOCK: float = 30.0
const CHANNELS: int = 4

func _init() -> void:
	show_behind_parent = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Palette.VOID)
	var center := size / 2
	var reach := minf(size.x, size.y) / 2 - 8
	if reach <= 40:
		return
	_draw_surround()
	Lit.vignette(self, Rect2(Vector2.ZERO, size), 0.3, 0.6)
	draw_circle(center, reach + 7, Palette.VOID)
	_draw_flags(center, reach)
	_draw_rampart(center, reach)
	_draw_channels(center, reach)

func _draw_surround() -> void:
	var stones := {}
	for row in range(int(size.y / COURSE) + 1):
		var x := -Shapes.noise(611, row) * 40.0
		var block := 0
		while x < size.x:
			var width := 28.0 + 26.0 * Shapes.noise(612 + row, block)
			var area := Rect2(x + 1.5, row * COURSE + 1.5, width - 3.0, COURSE - 3.0)
			var face := Palette.SLATE.darkened(0.3 + 0.2 * Shapes.noise(613 + row, block))
			var corners := PackedVector2Array([area.position + Vector2(3, 0), Vector2(area.end.x - 3, area.position.y), Vector2(area.end.x, area.position.y + 3), area.end, Vector2(area.position.x, area.end.y), area.position + Vector2(0, 3)])
			Backdrop.fill_into(stones, corners, face)
			Backdrop.line_into(stones, PackedVector2Array([corners[5], corners[0], corners[1], corners[2]]), face.lightened(0.08), 1.0)
			x += width
			block += 1
	Hearthmark.flush(self, stones)

# Rings of flagstones from the platform out to the rampart.
func _draw_flags(center: Vector2, reach: float) -> void:
	var stones := {}
	var marks := {}
	var inner := reach * 0.24
	var courses := maxi(3, int((reach - inner) / COURSE))
	var depth := (reach - inner) / courses
	for ring in range(courses):
		var near := inner + ring * depth + 1.0
		var far := near + depth - 2.0
		var count := maxi(8, int(TAU * far / BLOCK))
		var start := TAU * Shapes.noise(621, ring)
		for i in range(count):
			var stone := _sector(center, near, far, start + TAU * i / count, TAU / count, 1.0)
			var face := Palette.STONE.darkened(0.28 + 0.22 * Shapes.noise(622 + ring, i))
			Backdrop.fill_into(stones, stone, face)
			Hearthmark.add(marks, stone, Hearthmark.WALL, 0.35)
			_lit_edge(stones, center, stone, face.lightened(0.1))
	Hearthmark.flush(self, stones)
	Hearthmark.flush(self, marks)

func _draw_rampart(center: Vector2, reach: float) -> void:
	var stones := {}
	var marks := {}
	var count := maxi(16, int(TAU * reach / 38.0))
	for i in range(count):
		var stone := _sector(center, reach + 1.0, reach + 7.0, TAU * i / count, TAU / count, 1.5)
		var face := Palette.STONE_LIGHT.darkened(0.12 + 0.2 * Shapes.noise(631, i))
		Backdrop.fill_into(stones, stone, face)
		Hearthmark.add(marks, stone, Hearthmark.WALL, 0.5)
		_lit_edge(stones, center, stone, face.lightened(0.18))
	Hearthmark.flush(self, stones)
	Hearthmark.flush(self, marks)

# Molten grooves, kept dim so that enemies stay the brightest things on the field.
func _draw_channels(center: Vector2, reach: float) -> void:
	var lines := {}
	for i in range(CHANNELS):
		var angle := PI / 4 + TAU * i / CHANNELS
		var out := Vector2.from_angle(angle)
		var across := out.orthogonal()
		var path := PackedVector2Array()
		for step in range(6):
			var t := step / 5.0
			var bend := 0.0 if step in [0, 5] else (Shapes.noise(641 + i, step) - 0.5) * 10.0
			path.append(center + out * lerpf(reach * 0.24, reach, t) + across * bend)
		Backdrop.line_into(lines, path, Palette.VOID, 5.0)
		Backdrop.line_into(lines, path, Color(Palette.EMBER, 0.45), 1.5)
	Hearthmark.flush(self, lines)
	for i in range(CHANNELS):
		var at := center + Vector2.from_angle(PI / 4 + TAU * i / CHANNELS) * (reach + 2.0)
		var bowl := PackedVector2Array()
		for corner in range(6):
			bowl.append(at + Vector2.from_angle(TAU * corner / 6.0) * 7.0)
		Lit.halo(self, at, 16.0, Palette.EMBER, 0.16)
		draw_polygon(bowl, Lit.tones(Palette.STONE_LIGHT, Lit.shade(bowl)))
		draw_circle(at, 3.5, Palette.EMBER)
		draw_circle(at, 1.5, Hearthmark.EMBER_CORE)

# A flagstone between two radii: straight inner edge, outer edge bent once.
func _sector(center: Vector2, near: float, far: float, from: float, span: float, gap: float) -> PackedVector2Array:
	var a := from + gap / far
	var b := from + span - gap / far
	return PackedVector2Array([center + Vector2.from_angle(a) * far, center + Vector2.from_angle((a + b) / 2) * far, center + Vector2.from_angle(b) * far, center + Vector2.from_angle(b) * near, center + Vector2.from_angle(a) * near])

# The edge turned to the game's one light catches it: outer or inner.
func _lit_edge(batch: Dictionary, center: Vector2, stone: PackedVector2Array, colour: Color) -> void:
	var outward := center.direction_to(stone[1])
	var edge := PackedVector2Array([stone[0], stone[1], stone[2]]) if outward.dot(Lit.LIGHT) > 0.0 else PackedVector2Array([stone[4], stone[3]])
	Backdrop.line_into(batch, edge, colour, 1.0)

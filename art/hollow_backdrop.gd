extends Control
## The Hollow behind the rocks: an old forge cut into columnar basalt, with iron
## braces and bronze rivets. Each of the ten ore layers adds its own growths along
## the edges and its own slow motion. Shapes shaded by the one light in art/lit.gd, mostly neutral, and it
## takes no input. The middle stays dark so that rocks read clearly.

const Shapes = preload("res://art/shapes.gd")
const Lit = preload("res://art/lit.gd")
const Palette = preload("res://art/palette.gd")
const Materials = preload("res://content/materials.gd")
const Organic = preload("res://art/organic.gd")
const Subthemes = preload("res://art/hollow_subthemes.gd")
const Fx = preload("res://art/fx.gd")

## One entry for each ore layer, in the order of content/materials.gd.
const LAYERS: Array[Dictionary] = [
	{"growth": "vents", "motion": "rise"},
	{"growth": "moss", "motion": "drift"},
	{"growth": "pipes", "motion": "spark"},
	{"growth": "blades", "motion": "mist"},
	{"growth": "chains", "motion": "fall"},
	{"growth": "studs", "motion": "orbit"},
	{"growth": "ribs", "motion": "glint"},
	{"growth": "quartz", "motion": "rise"},
	{"growth": "hollows", "motion": "inward"},
	{"growth": "gilding", "motion": "glint"},
]
const MOTE_STEP: float = 1.0 / 20.0
# The stonework's colours follow the five-floor place; see _tint().
var _rock_face := Color("#1b1a17")
var _rock_top := Color("#262320")
var _joint := Color("#191815")
var floor_number: int = 0
var _walls: Array[PackedVector2Array] = []
var _anchors: Array[Dictionary] = []
var _motes: Control
var _time: float = 0.0
var _since: float = 0.0
var _still: bool = false

const Hearthmark = preload("res://art/hearthmark.gd")

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	show_behind_parent = true
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(_redraw)
	# Fog under the specks, embers over them; both belong to the effects setting.
	Fx.overlay(self, "fog")
	# A child of its own, so that moving specks do not redraw the stonework.
	_motes = Control.new()
	_motes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_motes.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_motes.draw.connect(_draw_motes)
	add_child(_motes)
	Fx.overlay(self, "embers")

func show_floor(value: int) -> void:
	if value != floor_number:
		floor_number = value
		_redraw()

func place() -> int:
	return Subthemes.index(floor_number)

# The part of the mine in view, which the place's large shape is fitted to.
func open_area() -> Vector2:
	return size

func _tint() -> void:
	var stone: Color = Subthemes.PLACES[place()].stone
	_rock_top = stone
	_rock_face = stone.darkened(0.28)
	_joint = stone.darkened(0.45)

func layer() -> int:
	return Materials.tier_of(floor_number)

func _redraw() -> void:
	queue_redraw()
	_motes.queue_redraw()

func _process(delta: float) -> void:
	var still: bool = get_parent() != null and get_parent().get("reduced_motion") == true
	if still != _still:
		_still = still
		_time = 0.0
		_motes.queue_redraw()
	if still or not is_visible_in_tree():
		return
	_time += delta
	_since += delta
	if _since >= MOTE_STEP:
		_since = 0.0
		_motes.queue_redraw()

func _shape(canvas: CanvasItem, points: PackedVector2Array, fill: Color, edge := Color.TRANSPARENT) -> void:
	canvas.draw_colored_polygon(points, fill)
	if edge.a > 0.0:
		var outline := points.duplicate()
		outline.append(points[0])
		canvas.draw_polyline(outline, edge, 1.0, true)

## Adds a filled polygon to a batch, which Hearthmark.flush() draws in one call.
static func fill_into(batch: Dictionary, points: PackedVector2Array, color: Color) -> void:
	if batch.is_empty():
		batch.merge({"points": PackedVector2Array(), "colors": PackedColorArray(), "indices": PackedInt32Array()})
	var base: int = batch.points.size()
	batch.points.append_array(points)
	for i in points.size():
		batch.colors.append(color)
	for index in Geometry2D.triangulate_polygon(points):
		batch.indices.append(base + index)

## Adds a soft-edged line to a batch: each segment fades out over a pixel.
static func line_into(batch: Dictionary, points: PackedVector2Array, color: Color, width: float) -> void:
	var clear := Color(color, 0.0)
	for i in range(points.size() - 1):
		var from := points[i]
		var to := points[i + 1]
		var side := from.direction_to(to).orthogonal()
		if side == Vector2.ZERO:
			continue
		var core := side * maxf(width - 1.0, 0.0) * 0.5
		var rim := side * (width + 1.0) * 0.5
		for band in [[core, -core, color, color], [rim, core, clear, color], [-core, -rim, color, clear]]:
			fill_into(batch, PackedVector2Array([from + band[0], to + band[0], to + band[1], from + band[1]]), color)
			var last: int = batch.colors.size() - 4
			batch.colors[last] = band[2]
			batch.colors[last + 1] = band[2]
			batch.colors[last + 2] = band[3]
			batch.colors[last + 3] = band[3]

func _grown(points: PackedVector2Array, fill: Color, edge := Color.TRANSPARENT) -> void:
	_shape(self, Organic.soften(points), fill, edge)

func _draw() -> void:
	_tint()
	_build_walls()
	draw_rect(Rect2(Vector2.ZERO, size), Palette.VOID)
	_draw_masonry()
	_draw_columns()
	_draw_side_walls()
	_draw_ironwork()
	var near := Subthemes.lean(floor_number)
	if near.other >= 0:
		Subthemes.hint(self, near.other, open_area(), floor_number, near.share)
	Subthemes.draw(self, place(), open_area(), floor_number)
	_draw_growth()
	# One warm pool from the upper left, then the edges fall into the dark.
	Lit.halo(self, size * Vector2(0.18, 0.1), size.x * 0.7, Palette.AMBER, 0.05)
	Lit.vignette(self, Rect2(Vector2.ZERO, size))

## Courses of cut blocks, barely lighter than the dark behind them.
func _draw_masonry() -> void:
	# Each stone stands above a dark joint, lit along its top. How they are cut
	# and laid depends on the place.
	var style: Dictionary = Subthemes.style(floor_number)
	var course: float = style.course
	var near := Subthemes.lean(floor_number)
	var cut: float = style.cut
	# Stones, then their marks: two draw calls for the whole wall.
	var stones := {}
	var marks := {}
	for row in range(int(size.y / course) + 1):
		var y := row * course + 4.0
		var x: float = -(style.width * (0.5 if row % 2 else 0.0)) - Shapes.noise(401, row) * style.jitter
		var block := 0
		while x < size.x:
			var width: float = style.width + style.jitter * Shapes.noise(402 + row, block)
			var skew: float = (Shapes.noise(403 + row, block) - 0.5) * minf(cut, 6.0)
			var left := x + 2.0
			var right := x + width - 3.0
			var low := y + course - 5.0
			var corner := minf(cut, minf(right - left, low - y) * 0.4) # Narrow stones.
			var stone := PackedVector2Array([Vector2(left + corner, y + skew * 0.4), Vector2(right - corner, y - skew * 0.4), Vector2(right, y + corner), Vector2(right, low - corner), Vector2(right - corner, low), Vector2(left + corner, low + skew * 0.4), Vector2(left, low - corner), Vector2(left, y + corner)])
			var under := stone.duplicate()
			for i in under.size():
				under[i] += Vector2(1, 3)
			fill_into(stones, under, _joint.darkened(0.5))
			var colour := _rock_top
			if near.other >= 0 and Shapes.noise(405 + row, block) < near.share:
				colour = Subthemes.PLACES[near.other].stone
			var face := colour.darkened(0.1 + 0.22 * Shapes.noise(404 + row, block))
			fill_into(stones, stone, face)
			Hearthmark.add(marks, stone, Hearthmark.WALL, 0.55)
			line_into(stones, PackedVector2Array([stone[7], stone[0], stone[1], stone[2]]), face.lightened(0.12), 1.5)
			x += width
			block += 1
	Hearthmark.flush(self, stones)
	Hearthmark.flush(self, marks)

## Basalt columns: their broken ends hang from the roof and stand on the floor.
func _draw_columns() -> void:
	var stones := {}
	var marks := {}
	for end in [0, 1]:
		var x := 0.0
		var column := 0
		while x < size.x:
			var width := 20.0 + 22.0 * Shapes.noise(floor_number * 7 + end, column)
			var reach := 10.0 + size.y * (0.015 + 0.065 * pow(Shapes.noise(floor_number * 7 + 2 + end, column), 2.0))
			var tilt := (Shapes.noise(floor_number * 7 + 4 + end, column) - 0.5) * 8.0
			var base := 0.0 if end == 0 else size.y
			var way := 1.0 if end == 0 else -1.0
			var tip := base + way * reach
			fill_into(stones, PackedVector2Array([Vector2(x, base), Vector2(x + width - 2.0, base), Vector2(x + width - 2.0, tip + tilt), Vector2(x + width * 0.5, tip + way * 5.0), Vector2(x, tip - tilt)]), _rock_face)
			Hearthmark.add(marks, PackedVector2Array([Vector2(x, base), Vector2(x + width - 2.0, base), Vector2(x + width - 2.0, tip + tilt), Vector2(x + width * 0.5, tip + way * 5.0), Vector2(x, tip - tilt)]), Hearthmark.WALL)
			# The cut end catches a little light, and one long edge of the column.
			fill_into(stones, PackedVector2Array([Vector2(x, tip - tilt), Vector2(x + width * 0.5, tip + way * 5.0), Vector2(x + width - 2.0, tip + tilt), Vector2(x + width * 0.5, tip - way * 3.0)]), _rock_top)
			line_into(stones, PackedVector2Array([Vector2(x + width * 0.62, base), Vector2(x + width * 0.62, tip - way * 3.0)]), _joint, 1.0)
			x += width
			column += 1
	Hearthmark.flush(self, stones)
	Hearthmark.flush(self, marks)

func _build_walls() -> void:
	_walls = []
	for side in [0, 1]:
		var origin := 0.0 if side == 0 else size.x
		var inward := 1.0 if side == 0 else -1.0
		var points := PackedVector2Array()
		for step in range(9):
			var reach := clampf(size.x * (0.03 + Shapes.noise(floor_number + side * 37, step) * 0.05), 9.0, 58.0)
			points.append(Vector2(origin + inward * reach, size.y * step / 8.0))
		_walls.append(points)
	_anchors = []
	# Six places down the walls for the layer's growths, left and right in turn.
	for index in range(6):
		var side := index % 2
		var y := size.y * (0.1 + 0.8 * (index + 0.25 + 0.5 * Shapes.noise(floor_number + 51, index)) / 6.0)
		_anchors.append({"at": Vector2(_wall_x(side, y), y), "in": 1.0 if side == 0 else -1.0, "size": clampf(minf(size.x, size.y) * 0.04, 10.0, 24.0), "seed": floor_number * 10 + index})

func _wall_x(side: int, y: float) -> float:
	var points := _walls[side]
	var at := clampf(y / maxf(size.y, 1.0) * 8.0, 0.0, 7.999)
	return lerpf(points[int(at)].x, points[int(at) + 1].x, at - int(at))

func _draw_side_walls() -> void:
	var stones := {}
	for side in [0, 1]:
		var origin := 0.0 if side == 0 else size.x
		var inward := 1.0 if side == 0 else -1.0
		var inner: PackedVector2Array = _walls[side]
		var wall := PackedVector2Array([Vector2(origin, 0)])
		wall.append_array(inner)
		wall.append(Vector2(origin, size.y))
		# The raised wall throws a shadow onto the floor.
		var cast := inner.duplicate()
		for i in cast.size():
			cast[i].x += inward * 5.0
		line_into(stones, cast, Color(0, 0, 0, 0.55), 11.0)
		fill_into(stones, wall, _rock_top.lightened(0.04))
		for step in range(8):
			fill_into(stones, PackedVector2Array([Vector2(origin, inner[step].y), inner[step], inner[step + 1]]), _rock_face.lightened(0.03) if step % 2 else _rock_top)
			line_into(stones, PackedVector2Array([Vector2(origin, inner[step].y), inner[step]]), _joint.darkened(0.45), 2.0)
			line_into(stones, PackedVector2Array([Vector2(origin, inner[step].y + 2.0), inner[step] + Vector2(0, 2)]), _rock_top.lightened(0.14), 1.0)
		line_into(stones, inner, _rock_top.lightened(0.22), 2.0)
	Hearthmark.flush(self, stones)

## Soot-stained iron straps bolted over the walls, and a lintel under the roof.
func _draw_ironwork() -> void:
	for side in [0, 1]:
		var origin := 0.0 if side == 0 else size.x
		var inward := 1.0 if side == 0 else -1.0
		for share in [0.27, 0.71]:
			var y: float = size.y * share + side * 14.0
			var end := _wall_x(side, y) + inward * 6.0
			_shape(self, PackedVector2Array([Vector2(origin, y - 6.0), Vector2(end, y - 4.0), Vector2(end + inward * 3.0, y + 2.0), Vector2(end - inward * 2.0, y + 7.0), Vector2(origin, y + 6.0)]), Palette.FUNDING, Palette.EDGE)
			for rivet in [0.35, 0.8]:
				draw_circle(Vector2(lerpf(origin, end, rivet), y), 1.8, Palette.AMBER.darkened(0.45), true, -1.0, true)
	var sag := PackedVector2Array()
	for step in range(13):
		var share := step / 12.0
		sag.append(Vector2(size.x * share, 4.0 + 7.0 * pow(absf(share - 0.5) * 2.0, 2.0)))
	draw_polyline(sag, Palette.FUNDING, 6.0, true)
	for step in range(1, 12, 2):
		draw_circle(sag[step], 1.5, Palette.AMBER.darkened(0.5), true, -1.0, true)

func _draw_growth() -> void:
	var tier := layer()
	var ore: Color = Palette.ORES[tier]
	var deep := ore.darkened(0.62)
	var mid := ore.darkened(0.42)
	var lit := ore.darkened(0.15)
	# The three floors of a layer carry more of it the deeper they lie.
	var count := 4 + (floor_number - 1) % Materials.FLOORS_PER_ORE
	for index in range(count):
		var anchor := _anchors[index]
		var at: Vector2 = anchor.at
		var way: float = anchor["in"]
		var reach: float = anchor.size
		var seed_value: int = anchor.seed
		# Points are given away from the wall (x) and down (y), in units of reach.
		var put := func(x: float, y: float) -> Vector2: return at + Vector2(x * way, y) * reach
		match LAYERS[tier].growth:
			"vents":
				_grown(PackedVector2Array([put.call(-0.9, -0.5), put.call(0.5, -0.6), put.call(0.7, 0.4), put.call(-0.9, 0.6)]), Palette.VOID, Palette.EDGE)
				for slot in range(3):
					draw_line(put.call(-0.5, -0.3 + slot * 0.3), put.call(0.35, -0.28 + slot * 0.3), mid, 2.0, true)
			"moss":
				_grown(PackedVector2Array([put.call(-0.9, -0.6), put.call(0.2, -0.5), put.call(0.8, -0.1), put.call(0.3, 0.2), put.call(0.4, 0.7), put.call(-0.2, 0.35), put.call(-0.9, 0.5)]), deep)
				_grown(PackedVector2Array([put.call(-0.8, -0.4), put.call(0.1, -0.35), put.call(0.45, -0.1), put.call(-0.3, 0.1)]), mid)
				draw_polyline(PackedVector2Array([put.call(0.1, 0.1), put.call(0.3, 0.9), put.call(0.15, 1.5), put.call(0.35, 2.0)]), deep, 1.5, true)
			"pipes":
				draw_polyline(PackedVector2Array([put.call(-1.6, -1.1), put.call(0.1, -1.1), put.call(0.1, 1.1), put.call(-1.6, 1.1)]), deep, 5.0, true)
				for joint in [-0.55, 0.55]:
					draw_line(put.call(-0.2, joint), put.call(0.4, joint), mid, 3.0, true)
				draw_circle(put.call(0.1, 0.0), 2.0, lit, true, -1.0, true)
			"blades":
				for blade in range(3):
					var x := -0.5 + blade * 0.45
					var drop := 0.9 + Shapes.noise(seed_value, blade)
					_shape(self, PackedVector2Array([put.call(x - 0.18, -0.8), put.call(x + 0.18, -0.8), put.call(x + 0.06, drop)]), deep, mid)
			"chains":
				for link in range(7):
					var centre: Vector2 = put.call(0.15 + 0.12 * sin(link * 0.9), -1.2 + link * 0.42)
					draw_arc(centre, reach * (0.2 if link % 2 else 0.13), 0.0, TAU, 12, deep.lightened(0.08), 2.0, true)
				_grown(PackedVector2Array([put.call(-1.0, -1.7), put.call(0.4, -1.5), put.call(0.5, -1.1), put.call(-1.0, -1.0)]), deep)
			"studs":
				for stud in range(3):
					var centre: Vector2 = put.call(-0.35 + stud * 0.4, -0.7 + stud * 0.65 + 0.3 * Shapes.noise(seed_value, stud))
					var half := reach * (0.28 + 0.14 * Shapes.noise(seed_value, stud + 5))
					_shape(self, PackedVector2Array([centre + Vector2(0, -half), centre + Vector2(half * 0.8, 0), centre + Vector2(0, half), centre + Vector2(-half * 0.8, 0)]), deep, mid)
					draw_line(centre + Vector2(0, -half * 0.6), centre + Vector2(-half * 0.4, 0), lit, 1.0, true)
			"ribs":
				for rib in range(4):
					var y := -0.9 + rib * 0.55
					draw_polyline(PackedVector2Array([put.call(-1.0, y), put.call(-0.1, y - 0.25), put.call(0.6, y), put.call(0.75, y + 0.4)]), deep.lightened(0.05), 2.5, true)
				_shape(self, PackedVector2Array([put.call(0.1, -1.7), put.call(0.45, -1.0), put.call(0.0, -1.2)]), deep, mid)
			"quartz":
				for spike in range(3):
					var lean := -0.7 + spike * 0.65
					var tall := 1.0 + 0.7 * Shapes.noise(seed_value, spike)
					_shape(self, PackedVector2Array([put.call(-0.7, lean * 0.5 + 0.5), put.call(tall * 0.55, lean - 0.12), put.call(tall * 0.8, lean + 0.05), put.call(-0.4, lean * 0.5 + 0.85)]), deep, mid)
			"hollows":
				_grown(PackedVector2Array([put.call(-0.5, -0.8), put.call(0.35, -0.55), put.call(0.5, 0.35), put.call(-0.15, 0.85), put.call(-0.75, 0.2)]), Palette.VOID, mid)
				draw_arc(put.call(-0.12, 0.0), reach * 1.1, -1.9, 0.9 if way > 0 else 1.2, 18, deep, 1.0, true)
			"gilding":
				_shape(self, PackedVector2Array([put.call(-0.9, -1.3), put.call(0.15, -1.15), put.call(0.15, 1.15), put.call(-0.9, 1.3)]), _rock_top, Palette.EDGE)
				for band in [-0.85, 0.85]:
					draw_line(put.call(-0.8, band), put.call(0.1, band), mid, 2.0, true)
				_shape(self, PackedVector2Array([put.call(-0.35, -0.4), put.call(-0.08, 0.0), put.call(-0.35, 0.4), put.call(-0.62, 0.0)]), deep, lit)
		# A thin seam of the ore runs out of the wall beside the growth.
		draw_polyline(PackedVector2Array([put.call(-1.4, 1.7), put.call(-0.4, 1.5), put.call(-0.1, 1.9), put.call(0.4, 2.0)]), Color(mid, 0.55), 1.0, true)
	_draw_layer_set_piece(deep, mid)

## The two layers that close a stretch of the dig get one larger piece each.
func _draw_layer_set_piece(deep: Color, mid: Color) -> void:
	match LAYERS[layer()].growth:
		"quartz":
			# A channel of banked heat along the floor.
			var channel := PackedVector2Array()
			for step in range(11):
				channel.append(Vector2(size.x * step / 10.0, size.y - 9.0 - 5.0 * Shapes.noise(floor_number + 61, step)))
			draw_polyline(channel, deep, 5.0, true)
			draw_polyline(channel, mid, 1.5, true)
		"gilding":
			# The arch of the old throne hall, inlaid along its inner edge.
			var outer := PackedVector2Array()
			var inner := PackedVector2Array()
			for step in range(25):
				var share := step / 24.0
				var rise := sin(share * PI)
				var x := lerpf(size.x * 0.08, size.x * 0.92, share)
				outer.append(Vector2(x, size.y * 0.2 - rise * size.y * 0.16))
				inner.append(Vector2(x, size.y * 0.2 - rise * size.y * 0.16 + 12.0))
			draw_polyline(outer, _rock_top, 9.0, true)
			draw_polyline(inner, Color(mid, 0.6), 1.5, true)
			for step in range(2, 24, 3):
				draw_line(outer[step] + Vector2(0, -4), outer[step] + Vector2(0, 5), Palette.VOID, 1.0, true)

## Specks of the layer, placed from the clock alone. With Reduced motion the clock
## stays at zero and they hold still.
func _draw_motes() -> void:
	if floor_number >= 1:
		Subthemes.animate(_motes, place(), open_area(), 0.0 if _still else _time)
	if floor_number < 1 or _anchors.is_empty():
		return
	var motion: String = LAYERS[layer()].motion
	var ore: Color = Palette.ORES[layer()]
	var count := 6 if motion == "mist" else 18
	for index in range(count):
		var a := Shapes.noise(500 + layer(), index)
		var b := Shapes.noise(520 + layer(), index)
		var c := Shapes.noise(540 + layer(), index)
		# Specks keep to the two sides of the floor.
		var x := size.x * (a * 0.22 if index % 2 == 0 else 1.0 - a * 0.22)
		var phase := fposmod(_time * (0.035 + 0.05 * c) + b, 1.0)
		var fade := sin(phase * PI)
		var dot := 1.0 + 1.4 * c
		match motion:
			"rise":
				var at := Vector2(x + 7.0 * sin(phase * 9.0 + a * 6.0), size.y * (1.0 - phase * 0.85))
				_motes.draw_circle(at, dot, Color(ore, 0.55 * fade), true, -1.0, true)
			"fall":
				var at := Vector2(x + 5.0 * sin(phase * 7.0 + a * 6.0), size.y * phase)
				_motes.draw_rect(Rect2(at, Vector2(dot * 1.6, dot)), Color(ore, 0.5 * fade))
			"drift":
				var at := Vector2(x + 22.0 * sin(_time * 0.17 + a * TAU), size.y * b + 16.0 * sin(_time * 0.23 + c * TAU))
				_motes.draw_circle(at, dot, Color(ore, 0.2 + 0.25 * c), true, -1.0, true)
			"mist":
				var at := Vector2(size.x * fposmod(_time * (0.008 + 0.012 * c) + a, 1.3) - size.x * 0.15, size.y * (0.12 + 0.8 * b))
				var long := size.x * (0.07 + 0.09 * c)
				_motes.draw_line(at, at + Vector2(long, 0), Color(ore, 0.07), 5.0, true)
				_motes.draw_line(at + Vector2(long * 0.25, 7), at + Vector2(long * 0.9, 7), Color(ore, 0.05), 2.0, true)
			"orbit", "inward":
				var anchor := _anchors[index % _anchors.size()]
				var spread: float = anchor.size * (1.1 + b)
				if motion == "inward":
					spread = anchor.size * 2.4 * (1.0 - phase)
				var angle := a * TAU + _time * (0.25 + 0.3 * c)
				var at: Vector2 = anchor.at + Vector2.from_angle(angle) * spread
				_motes.draw_circle(at, dot, Color(ore, 0.5 if motion == "orbit" else 0.55 * fade), true, -1.0, true)
			"spark", "glint":
				var anchor := _anchors[index % _anchors.size()]
				var at: Vector2 = anchor.at + Vector2(b - 0.5, c - 0.5) * anchor.size * 2.4
				var blink := maxf(0.0, sin(_time * (0.9 + c) + a * TAU))
				var strength := pow(blink, 8.0 if motion == "spark" else 3.0)
				var long: float = 2.0 + 3.0 * c
				if _still:
					strength = 0.5 if index % 3 == 0 else 0.0
				_motes.draw_line(at - Vector2(long, 0), at + Vector2(long, 0), Color(ore, strength * 0.8), 1.0, true)
				_motes.draw_line(at - Vector2(0, long), at + Vector2(0, long), Color(ore, strength * 0.8), 1.0, true)

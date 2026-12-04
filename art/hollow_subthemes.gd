extends RefCounted
# The Hollow's six five-floor places: each has its own stone, its own way of
# laying it, one large shape behind the rocks and one small motion. See
# docs/WORLD_THEMES.md. `area` is the part of the mine that nothing covers.
const Shapes = preload("res://art/shapes.gd")
const Palette = preload("res://art/palette.gd")
const FLOORS := 5
const MIX := 0.5
# `course` and `width` size the stones, `jitter` varies the width and `cut` is
# how far each corner is taken off.
const PLACES: Array[Dictionary] = [
	{"name": "The Cold Intake", "stone": Color("#24282b"), "course": 40.0, "width": 46.0, "jitter": 28.0, "cut": 7.0},
	{"name": "The Rootbound Gallery", "stone": Color("#28261a"), "course": 36.0, "width": 30.0, "jitter": 26.0, "cut": 13.0},
	{"name": "The Quench Channels", "stone": Color("#192a2a"), "course": 46.0, "width": 74.0, "jitter": 8.0, "cut": 3.0},
	{"name": "The Haulage Shaft", "stone": Color("#2d241a"), "course": 30.0, "width": 80.0, "jitter": 60.0, "cut": 5.0},
	{"name": "The Banked Furnaces", "stone": Color("#301e19"), "course": 22.0, "width": 44.0, "jitter": 3.0, "cut": 2.0},
	{"name": "The Throne Approach", "stone": Color("#282231"), "course": 56.0, "width": 56.0, "jitter": 0.0, "cut": 2.0},
]
const TIMBER := Color("#4a3a26")
const IRON := Color("#4a463f")
const ROOT := Color("#4d4128")

static func index(floor_number: int) -> int:
	return clampi((floor_number - 1) / FLOORS, 0, PLACES.size() - 1)

# Each block leads into the next the same way: three floors are fully its own,
# the fourth shows very little of the next place, the fifth mixes the two, and
# the floor after is fully the new place. `share` is how much of the next place
# shows and `other` is -1 on floors with none. The last place leads nowhere.
static func lean(floor_number: int) -> Dictionary:
	var own := index(floor_number)
	var step := (floor_number - 1) % FLOORS
	if step >= FLOORS - 2 and own < PLACES.size() - 1:
		return {"other": own + 1, "share": 0.15 if step == FLOORS - 2 else MIX}
	return {"other": -1, "share": 0.0}

# How the stones are cut and laid, drawn toward the next place as it comes near.
static func style(floor_number: int) -> Dictionary:
	var out: Dictionary = PLACES[index(floor_number)].duplicate()
	var near := lean(floor_number)
	if near.other >= 0:
		for key in ["course", "width", "jitter", "cut"]:
			out[key] = lerpf(out[key], PLACES[near.other][key], near.share)
	return out

static func _root(canvas: CanvasItem, start: Vector2, long: float, seed_value: int, i: int) -> void:
	var points := PackedVector2Array([start])
	for step in range(1, 5):
		points.append(start + Vector2((Shapes.noise(seed_value + 73 + i, step) - 0.5) * 34.0, long * step / 4.0))
	for step in range(4):
		_bar(canvas, points[step], points[step + 1], 12.0 - step * 2.6, ROOT)
	_bar(canvas, points[2], points[2] + Vector2(20.0 if i % 2 else -20.0, long * 0.2), 4.0, ROOT)

static func _furnace(canvas: CanvasItem, base: Vector2) -> void:
	var arch := PackedVector2Array([base + Vector2(-48, 0), base + Vector2(-48, -46)])
	for step in range(1, 8):
		arch.append(base + Vector2(-48.0 * cos(PI * step / 8.0), -46.0 - 38.0 * sin(PI * step / 8.0)))
	arch.append(base + Vector2(48, -46))
	arch.append(base + Vector2(48, 0))
	_poly(canvas, arch, Color("#4b2f26"))
	var mouth := PackedVector2Array()
	for point in arch:
		mouth.append(base + (point - base) * 0.66)
	_poly(canvas, mouth, Palette.VOID)
	canvas.draw_rect(Rect2(base.x - 24, base.y - 20, 48, 6), Palette.DANGER.darkened(0.25))

static func _pillar(canvas: CanvasItem, x: float, h: float) -> void:
	for step in range(3):
		var half := 24.0 - step * 4.0
		var top := h * (0.62 - 0.28 * step)
		_poly(canvas, PackedVector2Array([Vector2(x - half, top), Vector2(x + half, top), Vector2(x + half, top + h * 0.38), Vector2(x - half, top + h * 0.38)]), Color("#332d3d").lightened(0.05 * step))
		_bar(canvas, Vector2(x - half - 3, top), Vector2(x + half + 3, top), 6.0, Color("#443b52"))

# One or two pieces of a neighbouring place, kept to the edges.
static func hint(canvas: CanvasItem, place: int, area: Vector2, seed_value: int, share: float) -> void:
	var w := area.x
	var h := area.y
	var sides := PackedFloat32Array([1.0])
	if share >= MIX:
		sides.append(0.0)
	for side in sides:
		var x := w * (0.22 + 0.56 * side) # Clear of the meters and floor arrows.
		var inward := 1.0 - 2.0 * side
		match place:
			0:
				_bar(canvas, Vector2(x, h), Vector2(x + inward * w * 0.06, 22), 12.0, TIMBER)
			1:
				_root(canvas, Vector2(x, -6), h * 0.6, seed_value, int(side) * 3)
				_root(canvas, Vector2(x + inward * w * 0.11, -6), h * 0.28, seed_value, int(side) * 3 + 1)
			2:
				_bar(canvas, Vector2(x - inward * w * 0.06, h * 0.14), Vector2(x + inward * w * 0.14, h * 0.14), 15.0, IRON)
				_bar(canvas, Vector2(x + inward * w * 0.14, h * 0.14), Vector2(x + inward * w * 0.14, h * 0.14 + 24), 11.0, IRON)
			3:
				var rail := h - 30.0
				for i in range(3):
					_bar(canvas, Vector2(x + inward * (i * 34.0 + 8), rail - 6), Vector2(x + inward * (i * 34.0), rail + 24), 8.0, TIMBER)
				for line in [rail, rail + 17]:
					_bar(canvas, Vector2(x - inward * w * 0.06, line), Vector2(x + inward * 96.0, line - 1), 5.0, IRON.lightened(0.08))
			4:
				_furnace(canvas, Vector2(x + inward * 30.0, h - 4.0))
			5:
				_pillar(canvas, x + inward * 12.0, h)

static func _poly(canvas: CanvasItem, points: PackedVector2Array, fill: Color) -> void:
	canvas.draw_colored_polygon(points, fill)
	preload("res://art/hearthmark.gd").draw(canvas, points, 1.0, preload("res://art/hearthmark.gd").FORGED, fill)
	var outline := points.duplicate()
	outline.append(points[0])
	canvas.draw_polyline(outline, Palette.VOID, 2.0, true)

# A raised beam or block: dark outline, face and a lit top edge.
static func _bar(canvas: CanvasItem, from: Vector2, to: Vector2, thick: float, colour: Color) -> void:
	canvas.draw_line(from, to, Palette.VOID, thick + 4.0, true)
	canvas.draw_line(from, to, colour, thick, true)
	var side := (to - from).orthogonal().normalized() * (thick * 0.3)
	if side.y > 0.0 or (side.y == 0.0 and side.x > 0.0):
		side = -side
	canvas.draw_line(from + side, to + side, colour.lightened(0.18), 2.0, true)

static func draw(canvas: CanvasItem, place: int, area: Vector2, seed_value: int) -> void:
	var w := area.x
	var h := area.y
	match place:
		0: # Leaning props and a crossbeam.
			_bar(canvas, Vector2(w * 0.10, h), Vector2(w * 0.16, 22), 13.0, TIMBER)
			_bar(canvas, Vector2(w * 0.90, h), Vector2(w * 0.84, 22), 13.0, TIMBER)
			_bar(canvas, Vector2(w * 0.06, 26), Vector2(w * 0.94, 19), 15.0, TIMBER)
			_bar(canvas, Vector2(w * 0.15, h * 0.26), Vector2(w * 0.30, 28), 8.0, TIMBER)
			_bar(canvas, Vector2(w * 0.85, h * 0.26), Vector2(w * 0.70, 28), 8.0, TIMBER)
		1: # Roots through the roof and down the walls.
			for i in range(7):
				var long := h * (0.18 + 0.42 * Shapes.noise(seed_value + 71, i))
				if i == 0 or i == 6:
					long = h * 0.9
				_root(canvas, Vector2(w * (0.04 + 0.153 * i), -6), long, seed_value, i)
		2: # A riveted pipe run emptying into stone troughs.
			var y := h * 0.14
			_bar(canvas, Vector2(0, y), Vector2(w, y), 17.0, IRON)
			for side in [0.2, 0.8]:
				var x: float = w * side
				_bar(canvas, Vector2(x, y), Vector2(x, y + 28), 12.0, IRON)
				_bar(canvas, Vector2(x - 9, y + 30), Vector2(x + 9, y + 30), 6.0, IRON.lightened(0.1))
				var top := h - 26.0
				_poly(canvas, PackedVector2Array([Vector2(x - 46, top), Vector2(x + 46, top), Vector2(x + 36, h - 4), Vector2(x - 36, h - 4)]), Color("#35403f"))
				canvas.draw_rect(Rect2(x - 40, top + 3, 80, 7), Palette.TEAL_DIM)
			for rivet in range(1, 12):
				canvas.draw_circle(Vector2(w * rivet / 12.0, y), 2.2, Palette.AMBER.darkened(0.4), true, -1.0, true)
		3: # Cart rails, a pulley wheel and rope.
			var rail := h - 30.0
			for i in range(int(w / 34.0) + 1):
				_bar(canvas, Vector2(i * 34.0 + 12, rail - 6), Vector2(i * 34.0 + 4, rail + 24), 8.0, TIMBER)
			_bar(canvas, Vector2(0, rail), Vector2(w, rail - 3), 5.0, IRON.lightened(0.08))
			_bar(canvas, Vector2(0, rail + 17), Vector2(w, rail + 14), 5.0, IRON.lightened(0.08))
			var hub := Vector2(w * 0.74, h * 0.15)
			_bar(canvas, Vector2(hub.x, 0), hub, 7.0, TIMBER)
			canvas.draw_arc(hub, 25.0, 0, TAU, 32, Palette.VOID, 11.0, true)
			canvas.draw_arc(hub, 25.0, 0, TAU, 32, IRON, 7.0, true)
			for spoke in range(3):
				var way := Vector2.from_angle(spoke * PI / 3.0 + 0.3) * 24.0
				canvas.draw_line(hub - way, hub + way, IRON, 3.0, true)
		4: # Two arched furnace mouths, low at the sides.
			for side in [0.17, 0.83]:
				_furnace(canvas, Vector2(w * side, h - 4.0))
		5: # Stepped pillars, torn banners and the stairs of a dais.
			for step in range(3):
				var half := w * (0.40 - 0.08 * step)
				var top := h - 15.0 * (step + 1)
				_poly(canvas, PackedVector2Array([Vector2(w * 0.5 - half, top), Vector2(w * 0.5 + half, top), Vector2(w * 0.5 + half, top + 15), Vector2(w * 0.5 - half, top + 15)]), Color("#373042").lightened(0.04 * step))
				canvas.draw_line(Vector2(w * 0.5 - half + 2, top + 2), Vector2(w * 0.5 + half - 2, top + 2), Palette.AMBER.darkened(0.45), 1.5)
			for side in [0.13, 0.87]:
				_pillar(canvas, w * side, h)
			for side in [0.31, 0.69]:
				var x: float = w * side
				_bar(canvas, Vector2(x - 24, 12), Vector2(x + 24, 12), 5.0, IRON)
				_poly(canvas, PackedVector2Array([Vector2(x - 19, 15), Vector2(x + 19, 15), Vector2(x + 19, h * 0.34), Vector2(x + 8, h * 0.29), Vector2(x, h * 0.37), Vector2(x - 9, h * 0.30), Vector2(x - 19, h * 0.33)]), Palette.VIOLET.darkened(0.55))
				canvas.draw_line(Vector2(x, 24), Vector2(x, h * 0.24), Palette.AMBER.darkened(0.35), 3.0)
	_detail(canvas, place, area, seed_value)

# A second layer over each scene: wear, fixings and small props, so no wall is bare.
static func _detail(canvas: CanvasItem, place: int, area: Vector2, seed_value: int) -> void:
	var w := area.x
	var h := area.y
	var worn := Color(0, 0, 0, 0.28)
	match place:
		0: # Nails, chalk tallies and a dropped pick.
			for i in range(5):
				canvas.draw_circle(Vector2(w * (0.09 + 0.2 * i), 22 + 3 * i), 2.0, Palette.TEXT_DIM, true, -1.0, true)
			for t in range(5):
				var x := w * 0.62 + t * 7.0
				canvas.draw_line(Vector2(x, h * 0.5), Vector2(x - 1, h * 0.5 + 16), Palette.TEXT_DIM, 1.5)
			canvas.draw_line(Vector2(w * 0.62 - 3, h * 0.5 + 12), Vector2(w * 0.62 + 32, h * 0.5 + 4), Palette.TEXT_DIM, 1.5)
			_bar(canvas, Vector2(w * 0.4, h - 6), Vector2(w * 0.47, h - 20), 4.0, TIMBER)
			_bar(canvas, Vector2(w * 0.43, h - 24), Vector2(w * 0.51, h - 16), 4.0, IRON)
		1: # Pale fungus, leaf litter and a pooled drip on the floor.
			for i in range(8):
				var at := Vector2(w * (0.08 + 0.12 * i), h - 6 - 4 * Shapes.noise(seed_value, i))
				canvas.draw_circle(at, 4.0 + 3.0 * Shapes.noise(seed_value + 9, i), ROOT.lightened(0.2), true, -1.0, true)
				canvas.draw_line(at, at + Vector2(0, 8), ROOT.darkened(0.2), 2.0)
			for i in range(9):
				canvas.draw_circle(Vector2(w * Shapes.noise(seed_value + 5, i), h * (0.35 + 0.5 * Shapes.noise(seed_value + 6, i))), 1.5, Palette.TEAL.darkened(0.3), true, -1.0, true)
		2: # Mineral crust, a valve wheel and drip stains.
			var y := h * 0.14
			canvas.draw_arc(Vector2(w * 0.5, y), 12.0, 0, TAU, 20, Palette.VOID, 5.0, true)
			canvas.draw_arc(Vector2(w * 0.5, y), 12.0, 0, TAU, 20, IRON.lightened(0.1), 3.0, true)
			canvas.draw_line(Vector2(w * 0.5 - 12, y), Vector2(w * 0.5 + 12, y), IRON.lightened(0.1), 2.0)
			canvas.draw_line(Vector2(w * 0.5, y - 12), Vector2(w * 0.5, y + 12), IRON.lightened(0.1), 2.0)
			for side in [0.2, 0.8]:
				canvas.draw_line(Vector2(w * side + 4, y + 9), Vector2(w * side + 7, y + 64), Color(Palette.TEAL, 0.25), 3.0)
			for i in range(10):
				canvas.draw_rect(Rect2(w * (0.04 + 0.1 * i), h - 3.0, 10, 2.0), Color(Palette.TEAL, 0.3))
		3: # Rock dust piles, a lantern hook and a coil of rope.
			for i in range(4):
				_poly(canvas, PackedVector2Array([Vector2(w * (0.1 + 0.22 * i) - 18, h - 3), Vector2(w * (0.1 + 0.22 * i), h - 14 - 4 * i % 3), Vector2(w * (0.1 + 0.22 * i) + 18, h - 3)]), Color("#3a2f22"))
			for k in range(3):
				canvas.draw_arc(Vector2(w * 0.12, h - 20), 8.0 + k * 3.0, 0, TAU, 14, Color("#7a6746"), 2.0, true)
			canvas.draw_arc(Vector2(w * 0.5, 16), 8.0, 0, PI, 10, IRON, 3.0, true)
		4: # Cinders, scorch marks and a stoker's shovel.
			for i in range(12):
				var at := Vector2(w * Shapes.noise(seed_value + 3, i), h * (0.5 + 0.48 * Shapes.noise(seed_value + 4, i)))
				canvas.draw_circle(at, 1.8 + Shapes.noise(seed_value + 8, i), Palette.AMBER.darkened(0.2 + 0.4 * Shapes.noise(seed_value + 7, i)), true, -1.0, true)
			for side in [0.17, 0.83]:
				canvas.draw_rect(Rect2(w * side - 52, h * 0.3, 104, 6), worn)
			_bar(canvas, Vector2(w * 0.5, h - 4), Vector2(w * 0.56, h * 0.52), 4.0, TIMBER)
			_poly(canvas, PackedVector2Array([Vector2(w * 0.5 - 8, h - 4), Vector2(w * 0.5 + 8, h - 4), Vector2(w * 0.5 + 6, h - 16), Vector2(w * 0.5 - 6, h - 16)]), IRON)
		5: # Cracks across the dais, braziers and runes on the plinths.
			for side in [0.4, 0.6]:
				_bar(canvas, Vector2(w * side, h - 4), Vector2(w * side, h - 22), 5.0, IRON)
				canvas.draw_circle(Vector2(w * side, h - 27), 5.0, Palette.AMBER.darkened(0.2), true, -1.0, true)
			for i in range(5):
				var x := w * (0.2 + 0.15 * i)
				canvas.draw_line(Vector2(x, h - 3), Vector2(x + 8 * Shapes.noise(seed_value, i) - 4, h - 12), Palette.VOID, 1.5)
			for side in [0.13, 0.87]:
				canvas.draw_line(Vector2(w * side - 6, h * 0.5), Vector2(w * side + 6, h * 0.5), Palette.AMBER.darkened(0.35), 2.0)
				canvas.draw_line(Vector2(w * side, h * 0.5 - 6), Vector2(w * side, h * 0.5 + 6), Palette.AMBER.darkened(0.35), 2.0)

# The moving part. `time` stays at zero under Reduced motion.
static func animate(canvas: CanvasItem, place: int, area: Vector2, time: float) -> void:
	var w := area.x
	var h := area.y
	match place:
		0: # The unlit lamp sways.
			var hang := Vector2(w * 0.34, 26)
			var lamp := hang + Vector2.from_angle(PI / 2 + sin(time * 1.1) * 0.13) * 46.0
			canvas.draw_line(hang, lamp, IRON, 2.0, true)
			_poly(canvas, PackedVector2Array([lamp + Vector2(-5, 0), lamp + Vector2(5, 0), lamp + Vector2(11, 8), lamp + Vector2(8, 24), lamp + Vector2(-8, 24), lamp + Vector2(-11, 8)]), IRON)
			canvas.draw_rect(Rect2(lamp + Vector2(-5, 9), Vector2(10, 11)), Color("#15191b"))
		1: # Root tips stir.
			for i in [1, 3, 5]:
				var at := Vector2(w * (0.04 + 0.153 * i) + 14, h * 0.1)
				var tip := at + Vector2(sin(time * 0.8 + i) * 5.0, 26)
				canvas.draw_polyline(PackedVector2Array([at, (at + tip) / 2 + Vector2(4, 0), tip]), ROOT.lightened(0.12), 2.0, true)
		2: # Slow drips, and a ripple where each lands.
			var surface := h - 19.0
			for i in 2:
				var x: float = w * (0.2 if i == 0 else 0.8)
				var share := fposmod(time * 0.42 + i * 0.5, 1.0)
				var from := h * 0.14 + 36.0
				if share < 0.7:
					canvas.draw_circle(Vector2(x, lerpf(from, surface, pow(share / 0.7, 2.0))), 2.5, Palette.TEAL, true, -1.0, true)
				else:
					var ring := (share - 0.7) / 0.3
					canvas.draw_line(Vector2(x - 24 * ring, surface), Vector2(x + 24 * ring, surface), Color(Palette.TEAL, 1.0 - ring), 2.0, true)
		3: # The rope swings from the pulley.
			var hub := Vector2(w * 0.74 + 25, h * 0.15)
			var low := hub + Vector2.from_angle(PI / 2 + sin(time * 0.9) * 0.07) * (h * 0.34)
			canvas.draw_line(hub, low, Color("#7a6746"), 3.0, true)
			canvas.draw_arc(low + Vector2(0, 7), 7.0, -PI * 0.5, PI, 16, IRON.lightened(0.15), 3.0, true)
		4: # The ember slits brighten and dim.
			for i in 2:
				var x: float = w * (0.17 if i == 0 else 0.83)
				var glow := 0.5 + 0.5 * sin(time * 1.3 + i * 1.9)
				canvas.draw_rect(Rect2(x - 22, h - 23.0, 44, 4), Color(Palette.AMBER, 0.25 + 0.6 * glow))
		5: # The banner edges move.
			for side in [0.31, 0.69]:
				var x: float = w * side
				var edge := PackedVector2Array()
				for step in range(5):
					edge.append(Vector2(x - 19 + 9.5 * step, h * (0.34 if step % 2 == 0 else 0.30) + sin(time * 1.4 + step + side * 9.0) * 3.0))
				canvas.draw_polyline(edge, Palette.VIOLET.darkened(0.25), 2.5, true)

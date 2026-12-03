extends RefCounted
## What grows on a guardian and what moves around it. The ten with a layer in the
## mine are themed on its ore. The rest take one of eight art-only themes, ten
## guardians to each, since the mine has nothing below them yet. Shapes are shaded by the one
## light in art/lit.gd. Everything is a function of the time given, so one
## time always draws the same picture and Reduced motion can hold a single frame.
const P = preload("res://art/palette.gd")
const Materials = preload("res://content/materials.gd")
const Guardians = preload("res://domains/mining/guardians.gd")
const Organic = preload("res://art/organic.gd")

const PER_THEME: int = 10
enum {FROST, VENOM, STORM, TIDE, BLOOM, ASH, STARS, AETHER}

# Unit shapes, drawn through a transform so that no shape is rebuilt each frame.
static var DIAMOND := Organic.soften(PackedVector2Array([Vector2(0,-1), Vector2(0.6,0), Vector2(0,1), Vector2(-0.6,0)]))
static var HEX := Organic.soften(PackedVector2Array([Vector2(-1,0), Vector2(-0.5,-0.7), Vector2(0.5,-0.7), Vector2(1,0), Vector2(0.5,0.7), Vector2(-0.5,0.7)]))
static var SPIKE := Organic.soften(PackedVector2Array([Vector2(-0.35,0.2), Vector2(0,-1), Vector2(0.35,0.2)]))
static var PRISM := Organic.soften(PackedVector2Array([Vector2(-0.3,0.25), Vector2(-0.3,-0.65), Vector2(0,-1), Vector2(0.3,-0.65), Vector2(0.3,0.25)]))
static var CLUMP := Organic.soften(PackedVector2Array([Vector2(-1,0.2), Vector2(-0.7,-0.35), Vector2(-0.2,-0.5), Vector2(0.2,-0.3), Vector2(0.65,-0.45), Vector2(1,0.15), Vector2(0.4,0.45), Vector2(-0.45,0.4)]))
static var FLAKE := Organic.soften(PackedVector2Array([Vector2(-0.9,-0.3), Vector2(0.2,-0.7), Vector2(0.9,0.2), Vector2(-0.1,0.6)]))
static var WISP := Organic.soften(PackedVector2Array([Vector2(-1,0.03), Vector2(-0.72,-0.08), Vector2(-0.5,-0.05), Vector2(-0.28,-0.17), Vector2(-0.02,-0.09), Vector2(0.24,-0.14), Vector2(0.46,-0.04), Vector2(0.7,-0.08), Vector2(1,0.01), Vector2(0.62,0.08), Vector2(0.3,0.05), Vector2(0.04,0.11), Vector2(-0.34,0.06), Vector2(-0.66,0.1)]))
static var STAR := Organic.soften(PackedVector2Array([Vector2(0,-1), Vector2(0.18,-0.18), Vector2(1,0), Vector2(0.18,0.18), Vector2(0,1), Vector2(-0.18,0.18), Vector2(-1,0), Vector2(-0.18,-0.18)]))

# Places on the body, as shares of its size. Each snaps to the nearest corner of
# the silhouette: both shoulders, the head, both hips and both feet.
const SPOTS: Array[Vector2] = [Vector2(-0.42,-0.18), Vector2(0.42,-0.18), Vector2(0.0,-0.5), Vector2(-0.34,0.16), Vector2(0.34,0.16), Vector2(-0.28,0.5), Vector2(0.28,0.5)]
static var _anchors: Dictionary = {}

## The art-only theme of a guardian below the mine, or -1 for one with a layer.
static func theme(index: int) -> int:
	return -1 if tier(index) >= 0 else clampi((index - Guardians.COUNT) / PER_THEME, 0, P.GUARDIAN_THEMES.size() - 1)

# Where a guardian stands among the ten of its theme.
static func step_of(index: int) -> int:
	return (index - Guardians.COUNT) % PER_THEME

## The element's colour: the ore's, or the theme's, shifted a little from one
## guardian to the next.
static func accent(index: int) -> Color:
	var item := tier(index)
	if item >= 0:
		return P.material(item)
	var base: Color = P.GUARDIAN_THEMES[theme(index)]
	var step := step_of(index)
	var shifted := Color.from_hsv(fposmod(base.h + (step - 4.5) * 0.011, 1.0), base.s, base.v)
	return shifted.darkened(0.12) if step % 2 == 1 else shifted

## The ore tier of a guardian's layer, or -1 where the mine has no layer yet.
static func tier(index: int) -> int:
	return Materials.tier_of(Guardians.floor_of(index)) if index >= 0 and index < Guardians.COUNT else -1

static func anchors(index: int, parts: Array) -> PackedVector2Array:
	if _anchors.has(index):
		return _anchors[index]
	var bounds := Rect2(parts[0].points[0], Vector2.ZERO)
	for part in parts:
		for point in part.points:
			bounds = bounds.expand(point)
	var result := PackedVector2Array()
	for spot in SPOTS:
		var wanted: Vector2 = bounds.get_center() + spot * bounds.size
		var best: Vector2 = parts[0].points[0]
		for part in parts:
			for point in part.points:
				if point.distance_squared_to(wanted) < best.distance_squared_to(wanted):
					best = point
		result.append(best)
	_anchors[index] = result
	return result

# One unit shape at a place in design space. `unit` is the length of 1.0 there.
static func _shape(art: CanvasItem, shape: PackedVector2Array, center: Vector2, unit: float, at: Vector2, size: float, turn: float, color: Color) -> void:
	art.draw_set_transform(center + at * unit, turn, Vector2.ONE * maxf(size * unit, 0.01))
	art.draw_colored_polygon(shape, color)
	art.draw_set_transform(Vector2.ZERO)

static func _line(art: CanvasItem, center: Vector2, unit: float, from: Vector2, to: Vector2, color: Color, width: float) -> void:
	var start := center + from * unit
	var end := center + to * unit
	var along := end - start
	if along.length() < 6.0:
		art.draw_line(start, end, color, width, true)
		return
	# Longer strokes curve, each its own way, so that none is ruler straight.
	var lean := sin(from.x * 57.3 + from.y * 31.9 + to.x * 13.7)
	var bend := start + along * 0.5 + Vector2(-along.y, along.x) * (0.1 + 0.12 * absf(lean)) * (1.0 if lean >= 0.0 else -1.0)
	var curve := PackedVector2Array()
	for step in range(9):
		curve.append(Organic._bezier(start, bend, end, step / 8.0))
	art.draw_polyline(curve, color, width, true)

# A fixed pseudo-random share, 0 to 1, for the nth of something.
static func _share(n: int, salt: int) -> float:
	return fposmod(sin(n * 12.9898 + salt * 78.233) * 43758.5453, 1.0)

static func _faded(color: Color, alpha: float) -> Color:
	return Color(color, clampf(alpha, 0.0, 1.0))

## The still part of the element: it stays on a beaten guardian, in dead colours.
static func growths(art: CanvasItem, item: int, spots: PackedVector2Array, center: Vector2, unit: float, color: Color, dim: Color) -> void:
	var head := spots[2]
	match item:
		0: # Cinderite: coal lumps split by ember seams.
			for i in [0, 1, 3, 6]:
				_shape(art, HEX, center, unit, spots[i], 0.065, _share(i, 1) - 0.5, dim)
				_line(art, center, unit, spots[i] + Vector2(-0.035,0.012), spots[i] + Vector2(0.0,-0.012), color, 2.0)
				_line(art, center, unit, spots[i] + Vector2(0.0,-0.012), spots[i] + Vector2(0.034,0.006), color, 2.0)
		1: # Mossiron: moss over the shoulders, head and feet, with a few sprigs.
			for i in [0, 1, 2, 5, 6]:
				_shape(art, CLUMP, center, unit, spots[i], 0.085 if i < 3 else 0.065, (_share(i, 2) - 0.5) * 0.5, color.darkened(0.35))
				_shape(art, CLUMP, center, unit, spots[i] + Vector2(0.02,-0.018), 0.045, 0.2, color)
			for i in [0, 1]:
				_shape(art, SPIKE, center, unit, spots[i] + Vector2(0,-0.03), 0.07, -0.35 if i == 0 else 0.35, color)
		2: # Palecopper: copper terminals that the sparks jump between.
			for i in [0, 1, 2, 3, 4]:
				_shape(art, HEX, center, unit, spots[i], 0.038, 0.0, color.darkened(0.25))
				_shape(art, DIAMOND, center, unit, spots[i], 0.018, 0.0, color)
		3: # Gloomsilver: blades of dull silver hanging from the shoulders and hips.
			for i in [0, 1, 3, 4]:
				for blade in range(3):
					_shape(art, SPIKE, center, unit, spots[i] + Vector2((blade-1)*0.035, 0.01), 0.11 - absf(blade-1)*0.035, PI, color.darkened(0.15 * blade))
		4: # Rustvein: veins running from the head, and scabs of rust.
			for i in [0, 1, 5, 6]:
				var last := spots[i]
				var across := (head - spots[i]).orthogonal().normalized()
				for step in range(1, 5):
					var next: Vector2 = spots[i].lerp(head, step * 0.13) + across * (0.035 if step % 2 == 0 else -0.035)
					_line(art, center, unit, last, next, color.darkened(0.15), 2.5 - step * 0.4)
					last = next
			for i in [0, 1, 4]:
				_shape(art, FLAKE, center, unit, spots[i], 0.06, _share(i, 4) * TAU, color.darkened(0.2))
		5: # Duskcobalt: cobalt studs set in the plates.
			for i in [0, 1, 3, 4, 5, 6]:
				_shape(art, DIAMOND, center, unit, spots[i], 0.045, 0.0, color.darkened(0.3))
				_shape(art, DIAMOND, center, unit, spots[i], 0.022, 0.0, color)
		6: # Boneglass: pale splinters of glass.
			for i in [0, 1, 2]:
				var out: float = -0.75 if i == 0 else (0.75 if i == 1 else 0.0)
				for blade in range(3):
					_shape(art, SPIKE, center, unit, spots[i], 0.14 - absf(blade-1)*0.05, out + (blade-1)*0.42, _faded(color, 0.9 - blade*0.2))
		7: # Emberquartz: clusters of red quartz.
			for i in [0, 1, 2]:
				var out: float = -0.5 if i == 0 else (0.5 if i == 1 else 0.0)
				for prism in range(3):
					_shape(art, PRISM, center, unit, spots[i] + Vector2((prism-1)*0.035, 0.0), 0.15 - absf(prism-1)*0.055, out + (prism-1)*0.3, color.darkened(0.2 * prism))
		8: # Voidtin: holes through the body, rimmed in violet.
			for i in [0, 1, 3, 4]:
				_shape(art, HEX, center, unit, spots[i], 0.055, PI/2, color)
				_shape(art, HEX, center, unit, spots[i], 0.034, PI/2, dim.darkened(0.75))
		9: # Hollowgold: a crown of gold wedges and gold on the shoulders.
			for ray in range(7):
				var angle := (ray - 3) * 0.34
				_shape(art, SPIKE, center, unit, head + Vector2(sin(angle), -cos(angle)) * 0.095 + Vector2(0,0.02), 0.085 - absf(ray-3)*0.009, angle, color)
			for i in [0, 1]:
				_shape(art, DIAMOND, center, unit, spots[i], 0.06, 0.0, color)
				for step in [1, 2]:
					_shape(art, DIAMOND, center, unit, spots[i].lerp(head + Vector2(0,0.2), step * 0.22), 0.034 - step * 0.007, 0.0, color.darkened(0.25))

## The moving part, drawn twice: `front` false lies behind the body, true over it.
static func motes(art: CanvasItem, item: int, spots: PackedVector2Array, center: Vector2, unit: float, color: Color, time: float, front: bool) -> void:
	var head := spots[2]
	var core := head + Vector2(0, 0.17)
	match item:
		0: # Embers rising and burning out.
			for n in range(18):
				if (n % 3 == 0) != front:
					continue
				var rise := fposmod(time * (0.16 + _share(n, 1) * 0.12) + _share(n, 2), 1.0)
				var x := (_share(n, 3) - 0.5) * 1.15 + sin(time * 1.7 + n) * 0.035
				_shape(art, DIAMOND, center, unit, Vector2(x, 0.55 - rise * 1.1), 0.038 * (1.0 - rise * 0.6), sin(time + n), _faded(color if n % 4 else P.AMBER, 1.0 - rise * rise))
		1: # Spores drifting slowly.
			for n in range(16):
				if (n % 2 == 0) != front:
					continue
				var drift := fposmod(time * 0.035 + _share(n, 2), 1.0)
				var x := (_share(n, 3) - 0.5) * 1.3 + sin(time * 0.6 + n * 2.0) * 0.06
				_shape(art, HEX, center, unit, Vector2(x, 0.55 - drift * 1.1), 0.019 + _share(n, 4) * 0.016, time * 0.4, _faded(color, sin(drift * PI)))
		2: # Sparks jumping between the terminals, a new pair several times a second.
			if not front:
				return
			var beat := int(time * 7.0)
			for n in range(3):
				if _share(beat + n * 31, 5) < 0.45:
					continue
				var pairs := [0, 2, 1, 4, 3, 0]
				var pick := int(_share(beat + n * 17, 6) * 5.99)
				var from := spots[pairs[pick]]
				var to := spots[pairs[(pick + 1) % 6]]
				var across := (to - from).orthogonal().normalized()
				var last := from
				for step in range(1, 6):
					var next := from.lerp(to, step / 5.0)
					if step < 5:
						next += across * (_share(beat * 5 + step + n, 7) - 0.5) * 0.11
					_line(art, center, unit, last, next, color.lightened(0.35), 1.5)
					last = next
		3: # Bands of mist sliding past, behind the body and about its feet.
			for n in range(8):
				if (n >= 5) != front:
					continue
				var slide := fposmod(time * (0.03 + _share(n, 1) * 0.03) + _share(n, 2), 1.0)
				var y := 0.34 + (n - 5) * 0.09 if front else -0.28 + n * 0.17
				_shape(art, WISP, center, unit, Vector2(slide * 1.8 - 0.9, y + sin(time * 0.5 + n) * 0.025), 0.24 + _share(n, 3) * 0.14, 0.0, _faded(color, sin(slide * PI) * (0.22 if front else 0.30)))
				_shape(art, WISP, center, unit, Vector2(slide * 1.8 - 0.79, y + 0.035 + sin(time * 0.7 + n) * 0.02), 0.15 + _share(n, 4) * 0.08, 0.0, _faded(color, sin(slide * PI) * 0.18))
		4: # Flakes of rust falling and turning.
			for n in range(16):
				if (n % 3 == 0) != front:
					continue
				var fall := fposmod(time * (0.09 + _share(n, 1) * 0.09) + _share(n, 2), 1.0)
				var x := (_share(n, 3) - 0.5) * 1.2 + sin(time * 1.1 + n) * 0.05
				_shape(art, FLAKE, center, unit, Vector2(x, -0.52 + fall * 1.1), 0.028 + _share(n, 4) * 0.024, time * (1.2 + _share(n, 5)) + n, _faded(color, sin(fall * PI) * 1.4))
		5: # Motes circling, passing behind and in front.
			for n in range(9):
				var angle := time * (0.55 + (n % 3) * 0.12) + n * TAU / 9.0
				if (sin(angle) > 0.0) != front:
					continue
				var radius := 0.58 + (n % 3) * 0.07
				var at := Vector2(cos(angle) * radius, sin(angle) * 0.15 - 0.18 + (n % 3) * 0.19)
				_shape(art, HEX, center, unit, at, 0.034 + sin(angle) * 0.012, 0.0, color)
				_shape(art, HEX, center, unit, at - Vector2(-sin(angle), cos(angle) * 0.26) * 0.09, 0.019, 0.0, _faded(color, 0.5))
		6: # Shards of glass turning about the guardian.
			for n in range(8):
				var angle := time * 0.38 + n * TAU / 8.0
				if (sin(angle) > 0.0) != front:
					continue
				var at := Vector2(cos(angle) * 0.66, sin(angle) * 0.18 + sin(time * 0.8 + n) * 0.04 - 0.02)
				_shape(art, DIAMOND, center, unit, at, 0.068 + sin(angle) * 0.018, time * 0.7 + n * 1.3, _faded(color, 0.75 if front else 0.45))
		7: # Flames licking up from the quartz, and cinders above.
			if not front:
				for i in [0, 1, 2]:
					for tongue in range(3):
						var flick := 0.75 + 0.25 * sin(time * (7.0 + tongue * 2.3) + i * 2.0 + tongue)
						_shape(art, SPIKE, center, unit, spots[i] + Vector2((tongue-1)*0.05, -0.04), (0.25 - absf(tongue-1)*0.07) * flick, sin(time * 3.0 + tongue + i) * 0.22, _faded(P.EMBER if tongue != 1 else P.AMBER, 0.85))
				return
			for n in range(10):
				var rise := fposmod(time * (0.24 + _share(n, 1) * 0.18) + _share(n, 2), 1.0)
				var from := spots[n % 3]
				_shape(art, DIAMOND, center, unit, from + Vector2(sin(time * 2.0 + n) * 0.05, -0.08 - rise * 0.34), 0.028 * (1.0 - rise), 0.0, _faded(color.lightened(0.2), 1.0 - rise))
		8: # Rings drawn in to the core.
			if front:
				for n in range(10):
					var pull := fposmod(time * 0.22 + _share(n, 2), 1.0)
					var from := Vector2.from_angle(_share(n, 3) * TAU) * 0.75
					_shape(art, DIAMOND, center, unit, from.lerp(core, pull * pull), 0.034 * (1.0 - pull * 0.7), from.angle(), _faded(color, pull * 2.0))
				return
			for ring in range(4):
				var shrink := fposmod(time * 0.16 + ring * 0.25, 1.0)
				art.draw_arc(center + core * unit, maxf((0.78 * (1.0 - shrink)) * unit, 1.0), 0.0, TAU, 7, _faded(color, sin(shrink * PI)), 2.0, true)
		9: # A broken gold halo turning, and glints on the gold.
			if not front:
				for arc in range(3):
					var start := time * 0.3 + arc * TAU / 3.0
					art.draw_arc(center + (head + Vector2(0,0.04)) * unit, 0.2 * unit, start, start + 1.4, 12, color, 2.5, true)
				for n in range(12):
					var rise := fposmod(time * 0.06 + _share(n, 2), 1.0)
					_shape(art, DIAMOND, center, unit, Vector2((_share(n, 3) - 0.5) * 1.3, 0.55 - rise * 1.1), 0.022, time + n, _faded(color, sin(rise * PI) * 0.8))
				return
			for n in range(4):
				var cycle := time * 0.55 + n * 0.27
				var twinkle := sin(fposmod(cycle, 1.0) * PI)
				var at := spots[int(_share(int(cycle) + n * 13, 8) * 6.99)]
				_shape(art, STAR, center, unit, at, 0.075 * twinkle * twinkle, 0.0, color.lightened(0.55))

# The themes below the mine. Their motion is measured in `reach`, half the body's
# size, so that it surrounds the large deep guardians as it does the smaller ones.

# Which places carry growths: the shoulders always, then a set that changes with
# the step, and every place on the last of each ten.
static func _places(step: int) -> Array:
	if step == PER_THEME - 1:
		return [0, 1, 2, 3, 4, 5, 6]
	return [0, 1] + [[2], [3, 4], [5, 6]][step % 3] + ([2] if step >= 5 and step % 3 != 0 else [])

static func theme_growths(art: CanvasItem, kind: int, step: int, spots: PackedVector2Array, center: Vector2, unit: float, reach: float, color: Color, dim: Color) -> void:
	var size := (0.095 + step * 0.004) * (0.6 + reach * 0.6)
	var places := _places(step)
	for i: int in places:
		var at := spots[i]
		var side := signf(at.x) if absf(at.x) > 0.02 else 0.0
		match kind:
			FROST: # Icicles below, ice crystals above.
				var hangs: bool = i >= 3
				for blade in range(3):
					var turn := PI + (blade - 1) * 0.18 if hangs else side * 0.55 + (blade - 1) * 0.5
					_shape(art, PRISM if blade == 1 and not hangs else SPIKE, center, unit, at + Vector2((blade-1) * size * 0.3, 0), size * (1.35 - absf(blade-1) * 0.5), turn, _faded(color, 0.9 - blade * 0.15))
			VENOM: # Swollen sacs, with a drip under each.
				_shape(art, HEX, center, unit, at, size * 0.7, 0.3, color.darkened(0.4))
				_shape(art, HEX, center, unit, at + Vector2(-0.15,-0.2) * size, size * 0.32, 0.0, color)
				_shape(art, SPIKE, center, unit, at + Vector2(0, size * 0.75), size * 0.4, PI, color.darkened(0.15))
			STORM: # Rods that draw the lightning.
				var tip := at + Vector2(side * 0.4, -1.0) * size * 1.9
				_line(art, center, unit, at, tip, color.darkened(0.15), 3.5)
				for ring in [0.45, 0.72]:
					_line(art, center, unit, at.lerp(tip, ring) + Vector2(-size * 0.25, 0), at.lerp(tip, ring) + Vector2(size * 0.25, 0), color.darkened(0.2), 2.0)
				_shape(art, DIAMOND, center, unit, tip, size * 0.55, 0.0, color)
			TIDE: # Branching coral.
				for branch in range(3):
					var angle := side * 0.7 + (branch - 1) * 0.7
					var tip := at + Vector2(sin(angle), -cos(angle)) * size * (1.2 - absf(branch-1) * 0.3)
					_line(art, center, unit, at, tip, color.darkened(0.25), 3.0)
					_shape(art, HEX, center, unit, tip, size * 0.2, angle, color)
				_shape(art, CLUMP, center, unit, at, size * 0.6, 0.0, color.darkened(0.45))
			BLOOM: # Blossoms on thorns.
				for thorn in [-1, 1]:
					_shape(art, SPIKE, center, unit, at + Vector2(thorn * size * 0.55, 0), size * 0.65, thorn * 1.25, P.TEAL)
				for petal in range(5):
					var angle := petal * TAU / 5.0 + i
					_shape(art, DIAMOND, center, unit, at + Vector2(sin(angle), -cos(angle)) * size * 0.45, size * 0.45, angle, color if petal % 2 == 0 else color.darkened(0.2))
				_shape(art, HEX, center, unit, at, size * 0.22, 0.0, P.AMBER)
			ASH: # Charred plates, still hot in the cracks.
				_shape(art, FLAKE, center, unit, at, size * 1.05, _share(i + step, 3) * TAU, color.darkened(0.55))
				_shape(art, FLAKE, center, unit, at + Vector2(0.2,-0.15) * size, size * 0.65, _share(i + step, 4) * TAU, color.darkened(0.15))
				_line(art, center, unit, at + Vector2(-0.5,0.15) * size, at + Vector2(0,-0.1) * size, P.EMBER if color != P.TEXT_DIM else dim, 3.0)
				_line(art, center, unit, at + Vector2(0,-0.1) * size, at + Vector2(0.45,0.05) * size, P.EMBER if color != P.TEXT_DIM else dim, 3.0)
			STARS: # Stars set in the body, joined like a constellation.
				var next: int = places[(places.find(i) + 1) % places.size()]
				_line(art, center, unit, at, spots[next], _faded(color, 0.4), 1.0)
				_shape(art, STAR, center, unit, at, size * 0.8, 0.0, color)
			AETHER: # Rune stones held just off the body.
				var held := at + Vector2(side * size * 0.8, -size * 0.35)
				_shape(art, HEX, center, unit, held, size * 0.62, PI / 2, dim.darkened(0.3))
				_shape(art, DIAMOND, center, unit, held, size * 0.36, 0.0, color)
				_line(art, center, unit, held + Vector2(-0.25,0) * size, held + Vector2(0.25,0) * size, dim.darkened(0.6), 1.5)

static func theme_motes(art: CanvasItem, kind: int, step: int, spots: PackedVector2Array, center: Vector2, unit: float, reach: float, color: Color, time: float, front: bool) -> void:
	var wide := reach * 1.18
	var tall := reach * 1.08
	var grain := 0.6 + reach * 0.6
	var many := 12 + step
	var pace := 1.0 + step * 0.04
	match kind:
		FROST: # Snow falling.
			for n in range(many):
				if (n % 3 == 0) != front:
					continue
				var fall := fposmod(time * (0.07 + _share(n, 1) * 0.06) * pace + _share(n, 2), 1.0)
				var at := Vector2((_share(n, 3) - 0.5) * 2.0 * wide + sin(time * 0.9 + n) * 0.04, -tall + fall * 2.0 * tall)
				var arm := (0.018 + _share(n, 4) * 0.018) * grain
				for spoke in range(3):
					var out := Vector2.from_angle(spoke * PI / 3.0 + time * 0.5 + n) * arm
					_line(art, center, unit, at - out, at + out, _faded(color, sin(fall * PI) * 1.5), 1.5)
		VENOM: # Bubbles rising and bursting.
			for n in range(many):
				if (n % 3 == 0) != front:
					continue
				var rise := fposmod(time * (0.09 + _share(n, 1) * 0.09) * pace + _share(n, 2), 1.0)
				var at := Vector2((_share(n, 3) - 0.5) * 1.7 * wide + sin(time * 2.0 + n) * 0.025, tall - rise * 1.8 * tall)
				var round_ := (0.016 + _share(n, 4) * 0.024) * grain * (1.0 + maxf(rise - 0.85, 0.0) * 5.0)
				art.draw_arc(center + at * unit, round_ * unit, 0.0, TAU, 10, _faded(color, (1.0 - rise) * 5.0), 1.5, true)
		STORM: # Rain, and bolts that strike the rods.
			if not front:
				for n in range(many):
					var fall := fposmod(time * (0.7 + _share(n, 1) * 0.4) + _share(n, 2), 1.0)
					var at := Vector2((_share(n, 3) - 0.5) * 2.0 * wide - fall * 0.14, -tall + fall * 2.0 * tall)
					_line(art, center, unit, at, at + Vector2(-0.026, 0.12) * grain, _faded(color, 0.65), 1.5)
				return
			var places := _places(step)
			var beat := int(time * 9.0)
			for n in range(2):
				if _share(beat / 2 + n * 41, 5) < 0.7 - step * 0.015:
					continue
				var to := spots[places[int(_share(beat / 2 + n * 7, 6) * (places.size() - 0.01))]]
				var from := Vector2(to.x + (_share(beat / 2 + n, 7) - 0.5) * 0.5, -tall)
				var last := from
				for part in range(1, 7):
					var next := from.lerp(to, part / 6.0)
					if part < 6:
						next.x += (_share(beat * 3 + part + n, 8) - 0.5) * 0.13
					_line(art, center, unit, last, next, color.lightened(0.45), 2.0)
					if part == 3:
						_line(art, center, unit, next, next + Vector2((_share(beat + n, 9) - 0.5) * 0.3, 0.12), _faded(color, 0.8), 1.0)
					last = next
		TIDE: # Rings spreading over water at its feet, and drops thrown up.
			if not front:
				for ring in range(4):
					var spread := fposmod(time * 0.2 * pace + ring * 0.25, 1.0)
					art.draw_set_transform(center + Vector2(0, reach * 0.93) * unit, 0.0, Vector2(1.0, 0.18))
					art.draw_arc(Vector2.ZERO, (0.25 + spread * 0.75) * wide * unit, 0.0, TAU, 28, _faded(color, 1.0 - spread), 4.0, true)
					art.draw_set_transform(Vector2.ZERO)
				return
			for n in range(many):
				var flight := fposmod(time * (0.28 + _share(n, 1) * 0.18) + _share(n, 2), 1.0)
				var at := Vector2((_share(n, 3) - 0.5) * 1.7 * wide + (_share(n, 4) - 0.5) * flight * 0.25, reach * 0.93 - sin(flight * PI) * reach * (0.35 + _share(n, 5) * 0.6))
				_shape(art, HEX, center, unit, at, 0.016 * grain, 0.0, _faded(color, 1.0 - flight * flight))
		BLOOM: # Petals carried round it on the wind.
			for n in range(many):
				var angle := time * (0.35 + _share(n, 1) * 0.25) * pace + _share(n, 2) * TAU
				if (sin(angle) > 0.0) != front:
					continue
				var height := fposmod(_share(n, 3) + time * 0.045, 1.0)
				var at := Vector2(cos(angle) * wide * (0.65 + _share(n, 4) * 0.4), -tall + height * 2.0 * tall + sin(angle) * 0.09)
				_shape(art, DIAMOND, center, unit, at, 0.032 * grain, angle * 2.0 + n, _faded(color, sin(height * PI) * 1.6))
		ASH: # Smoke climbing from it, with cinders in it.
			for n in range(many):
				if (n % 4 == 0) != front:
					continue
				var rise := fposmod(time * (0.07 + _share(n, 1) * 0.05) * pace + _share(n, 2), 1.0)
				var from := spots[n % 3]
				var at := from + Vector2(sin(time * 0.8 + n + rise * 4.0) * 0.09 * rise, -rise * (from.y + tall))
				_shape(art, CLUMP, center, unit, at, (0.045 + rise * 0.12) * grain, sin(n + time * 0.3), _faded(color, (1.0 - rise) * 0.65))
				if n % 2 == 0:
					_shape(art, DIAMOND, center, unit, at + Vector2(0.06, 0.05), 0.032 * grain, time + n, _faded(P.EMBER, 1.3 - rise))
		STARS: # Stars twinkling around it, and one that falls now and then.
			for n in range(many + 4):
				if (n % 4 == 0) != front:
					continue
				var at := Vector2((_share(n, 3) - 0.5) * 2.0 * wide, (_share(n, 4) - 0.5) * 2.0 * tall)
				var twinkle := 0.5 + 0.5 * sin(time * (1.1 + _share(n, 1) * 1.8) + n * 2.1)
				_shape(art, STAR, center, unit, at, (0.014 + 0.028 * twinkle) * grain, 0.0, _faded(color, 0.25 + twinkle * 0.75))
			if front:
				return
			var cycle := time * 0.3 * pace
			var fall := fposmod(cycle, 1.0) * 2.0
			if fall < 1.0:
				var start := Vector2(wide * (0.3 + _share(int(cycle), 5) * 0.7), -tall)
				var at := start + Vector2(-1.5 * wide, 1.0 * tall) * fall
				for tail in range(5):
					_shape(art, DIAMOND, center, unit, at + Vector2(0.06, -0.04) * tail, (0.026 - tail * 0.004) * grain, 0.0, _faded(color, (1.0 - fall) * (1.0 - tail * 0.18)))
		AETHER: # Ribbons winding up around it.
			var ribbons := 2 + step / 4
			for ribbon in range(ribbons):
				var tint := color if ribbon % 2 == 0 else P.VIOLET.lightened(0.15)
				var last := Vector2.ZERO
				for part in range(40):
					var along := part / 39.0
					var angle := along * TAU * 1.6 + time * 0.9 * pace + ribbon * TAU / ribbons
					var next := Vector2(cos(angle) * wide * (0.55 + along * 0.4), tall - along * 2.0 * tall + sin(angle) * 0.07)
					if part > 0 and (sin(angle) > 0.0) == front:
						_line(art, center, unit, last, next, _faded(tint, sin(along * PI)), 2.0)
					last = next
			if front:
				for n in range(step + 4):
					var rise := fposmod(time * 0.09 + _share(n, 2), 1.0)
					_shape(art, DIAMOND, center, unit, Vector2((_share(n, 3) - 0.5) * 2.0 * wide, tall - rise * 2.0 * tall), 0.018 * grain, time + n, _faded(color, sin(rise * PI)))

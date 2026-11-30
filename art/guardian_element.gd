extends RefCounted
## What grows on a guardian and what moves around it, themed on the ore layer it
## closes. Only guardians with a layer in the mine have an element. Flat shapes only:
## no gradients, blur or glow. Everything is a function of the time given, so one
## time always draws the same picture and Reduced motion can hold a single frame.
const P = preload("res://art/palette.gd")
const Materials = preload("res://content/materials.gd")
const Guardians = preload("res://domains/mining/guardians.gd")

# Unit shapes, drawn through a transform so that no shape is rebuilt each frame.
static var DIAMOND := PackedVector2Array([Vector2(0,-1), Vector2(0.6,0), Vector2(0,1), Vector2(-0.6,0)])
static var HEX := PackedVector2Array([Vector2(-1,0), Vector2(-0.5,-0.7), Vector2(0.5,-0.7), Vector2(1,0), Vector2(0.5,0.7), Vector2(-0.5,0.7)])
static var SPIKE := PackedVector2Array([Vector2(-0.35,0.2), Vector2(0,-1), Vector2(0.35,0.2)])
static var PRISM := PackedVector2Array([Vector2(-0.3,0.25), Vector2(-0.3,-0.65), Vector2(0,-1), Vector2(0.3,-0.65), Vector2(0.3,0.25)])
static var CLUMP := PackedVector2Array([Vector2(-1,0.2), Vector2(-0.7,-0.35), Vector2(-0.2,-0.5), Vector2(0.2,-0.3), Vector2(0.65,-0.45), Vector2(1,0.15), Vector2(0.4,0.45), Vector2(-0.45,0.4)])
static var FLAKE := PackedVector2Array([Vector2(-0.9,-0.3), Vector2(0.2,-0.7), Vector2(0.9,0.2), Vector2(-0.1,0.6)])
static var WISP := PackedVector2Array([Vector2(-1,0.03), Vector2(-0.72,-0.08), Vector2(-0.5,-0.05), Vector2(-0.28,-0.17), Vector2(-0.02,-0.09), Vector2(0.24,-0.14), Vector2(0.46,-0.04), Vector2(0.7,-0.08), Vector2(1,0.01), Vector2(0.62,0.08), Vector2(0.3,0.05), Vector2(0.04,0.11), Vector2(-0.34,0.06), Vector2(-0.66,0.1)])
static var STAR := PackedVector2Array([Vector2(0,-1), Vector2(0.18,-0.18), Vector2(1,0), Vector2(0.18,0.18), Vector2(0,1), Vector2(-0.18,0.18), Vector2(-1,0), Vector2(-0.18,-0.18)])

# Places on the body, as shares of its size. Each snaps to the nearest corner of
# the silhouette: both shoulders, the head, both hips and both feet.
const SPOTS: Array[Vector2] = [Vector2(-0.42,-0.18), Vector2(0.42,-0.18), Vector2(0.0,-0.5), Vector2(-0.34,0.16), Vector2(0.34,0.16), Vector2(-0.28,0.5), Vector2(0.28,0.5)]
static var _anchors: Dictionary = {}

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
	art.draw_line(center + from * unit, center + to * unit, color, width, true)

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

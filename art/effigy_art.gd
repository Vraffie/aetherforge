extends RefCounted
## Effigies and Colossi: cast figures on plinths. Unit-space polygons, deterministic (a hash of the key,
## never gameplay RNG). Every Effigy gets its own build from its key: a body, a head and a held piece.
## The tier shows in the finish: cast is plain iron, tempered adds the world's colour, hallowed adds a
## gold head and a halo. Colour is never the only cue: the build changes too (a crest, a halo).
const Palette = preload("res://art/palette.gd")
const Lit = preload("res://art/lit.gd")
const Shapes = preload("res://art/shapes.gd")
const Gates = preload("res://content/region_gates.gd")
const IRON := Color("#6b655d")
const IRON_DARK := Color("#46413b")
const GOLD := Color("#e0b85a")
static var _cache: Dictionary = {}

static func _poly(coords: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(0, coords.size(), 2):
		out.append(Vector2(coords[i], coords[i + 1]))
	return out

static func _part(points: PackedVector2Array, fill: Color, line: Color = Color.TRANSPARENT) -> Dictionary:
	var loop := points.duplicate()
	loop.append(points[0])
	return {"points": points, "loop": loop, "fill": fill, "line": line, "shade": Lit.shade(points)}

## All Effigy keys in a fixed order: the Hollow's nine kinds, then every later world's own.
static func order() -> Array[String]:
	var out: Array[String] = []
	for k in Gates.EFFIGY_KINDS:
		out.append(k.key)
	for w in Gates.WORLD_EFFIGIES:
		out.append(w.key)
	return out

const COMBOS := 108 # 3 bodies x 3 heads x 4 held pieces x 3 chest marks.

## The look of one Effigy as a number below COMBOS. Stepping by 5 (coprime with 108) gives every
## Effigy in the list a different look.
static func combo(key: String) -> int:
	var n := order().find(key)
	return (maxi(n, 0) * 5) % COMBOS

static func _world_color(region: int) -> Color:
	return Palette.GUARDIAN_THEMES[(region - 1) % Palette.GUARDIAN_THEMES.size()] if region > 0 else Palette.EMBER

## The pieces of one Effigy. tier 0 cast, 1 tempered, 2 hallowed.
static func parts(key: String, region: int, tier: int) -> Array:
	var id := "%s:%d:%d" % [key, region, tier]
	if not _cache.has(id):
		_cache[id] = _build(key, region, tier)
	return _cache[id]

## A thin bar from a to b: seams, handles, folds and cords.
static func _bar(a: Vector2, b: Vector2, width: float, fill: Color) -> Dictionary:
	var n := (b - a).normalized().orthogonal() * width * 0.5
	return _part(PackedVector2Array([a + n, b + n, b - n, a - n]), fill)

static func _rect(x0: float, y0: float, x1: float, y1: float, fill: Color, line: Color = Color.TRANSPARENT) -> Dictionary:
	return _part(_poly([x0, y0, x1, y0, x1, y1, x0, y1]), fill, line)

static func _build(key: String, region: int, tier: int) -> Array:
	var h := combo(key)
	var world := _world_color(region)
	var body_fill := IRON if tier == 0 else IRON.lerp(world, 0.28)
	var trim := Color.TRANSPARENT if tier == 0 else world.lightened(0.25)
	var glow := GOLD if tier == 2 else world.lightened(0.35)
	var dark := body_fill.darkened(0.4)
	var out: Array = []
	var look_head := (h / 3) % 3
	var look_held := (h / 9) % 4
	var look_mark := (h / 36) % 3
	if tier == 2: # Halo: two rings, eight rays and four sparks.
		out.append(_part(Shapes.ring(18, 1.04, 0.0, Vector2(0, -0.28)), GOLD.darkened(0.55), GOLD))
		out.append(_part(Shapes.ring(18, 0.9, 0.0, Vector2(0, -0.28)), Palette.VOID))
		out.append(_part(Shapes.ring(18, 0.8, 0.0, Vector2(0, -0.28)), GOLD.darkened(0.7)))
		out.append(_part(Shapes.ring(18, 0.74, 0.0, Vector2(0, -0.28)), Palette.VOID))
		for i in range(8):
			var dir := Vector2.from_angle(TAU * i / 8.0 + 0.2)
			out.append(_bar(Vector2(0, -0.28) + dir * 0.9, Vector2(0, -0.28) + dir * 1.12, 0.05, GOLD))
		for i in range(4):
			var at := Vector2(0, -0.28) + Vector2.from_angle(TAU * i / 4.0 + 0.8) * 0.97
			out.append(_part(_poly([at.x, at.y - 0.07, at.x + 0.04, at.y, at.x, at.y + 0.07, at.x - 0.04, at.y]), GOLD.lightened(0.3)))
	# Plinth: three steps, corner studs and a name slot.
	out.append(_rect(-0.7, 0.9, 0.7, 0.98, IRON_DARK.darkened(0.2), trim))
	out.append(_rect(-0.62, 0.8, 0.62, 0.9, IRON_DARK, trim))
	out.append(_rect(-0.54, 0.72, 0.54, 0.8, IRON_DARK.lightened(0.08), trim))
	out.append(_rect(-0.16, 0.83, 0.16, 0.87, Palette.VOID))
	for x in [-0.6, 0.6, -0.5, 0.5]:
		out.append(_part(Shapes.ring(6, 0.025, 0.0, Vector2(x, 0.85 if absf(x) > 0.55 else 0.76)), body_fill.lightened(0.3)))
	match h % 3:
		0: # Robed: long skirt with folds, belt and hem.
			out.append(_part(_poly([-0.34, -0.1, 0.34, -0.1, 0.5, 0.72, -0.5, 0.72]), body_fill, trim))
			out.append(_part(_poly([0.0, -0.1, 0.34, -0.1, 0.5, 0.72, 0.0, 0.72]), dark))
			for x in [-0.3, -0.14, 0.14, 0.3]:
				out.append(_bar(Vector2(x * 0.45, 0.0), Vector2(x * 1.4, 0.7), 0.025, dark))
			out.append(_rect(-0.5, 0.64, 0.5, 0.72, body_fill.lightened(0.12), trim))
			out.append(_rect(-0.36, 0.0, 0.36, 0.06, dark))
			out.append(_part(_poly([-0.06, -0.1, 0.06, -0.1, 0.1, 0.3, 0.0, 0.34, -0.1, 0.3]), glow.darkened(0.15)))
		1: # Stocky: block with plated shoulders, rivets and a belt.
			out.append(_part(_poly([-0.5, -0.05, 0.5, -0.05, 0.46, 0.72, -0.46, 0.72]), body_fill, trim))
			out.append(_part(_poly([0.04, -0.05, 0.5, -0.05, 0.46, 0.72, 0.04, 0.72]), dark))
			out.append(_part(_poly([-0.68, -0.14, -0.28, -0.14, -0.26, 0.14, -0.7, 0.14]), body_fill.lightened(0.1), trim))
			out.append(_part(_poly([0.28, -0.14, 0.68, -0.14, 0.7, 0.14, 0.26, 0.14]), body_fill.lightened(0.04), trim))
			out.append(_rect(-0.5, 0.3, 0.5, 0.38, dark, trim))
			out.append(_rect(-0.08, 0.28, 0.08, 0.4, glow.darkened(0.2)))
			for x in [-0.4, -0.25, 0.25, 0.4]:
				out.append(_part(Shapes.ring(6, 0.03, 0.0, Vector2(x, 0.54)), body_fill.lightened(0.3)))
			for x in [-0.5, 0.5]:
				out.append(_bar(Vector2(x, 0.14), Vector2(x * 0.92, 0.6), 0.07, body_fill.darkened(0.15)))
		_: # Slender: waist cord, tassels, long sleeves.
			out.append(_part(_poly([-0.52, -0.1, 0.52, -0.1, 0.18, 0.2, 0.26, 0.72, -0.26, 0.72, -0.18, 0.2]), body_fill, trim))
			out.append(_part(_poly([0.0, -0.1, 0.52, -0.1, 0.18, 0.2, 0.26, 0.72, 0.0, 0.72]), dark))
			out.append(_bar(Vector2(-0.2, 0.2), Vector2(0.2, 0.2), 0.05, glow.darkened(0.25)))
			for x in [-0.12, 0.0, 0.12]:
				out.append(_bar(Vector2(x, 0.22), Vector2(x * 1.2, 0.42), 0.03, glow.darkened(0.25)))
			out.append(_bar(Vector2(-0.5, -0.08), Vector2(-0.4, 0.5), 0.08, body_fill.lightened(0.06)))
			out.append(_bar(Vector2(0.5, -0.08), Vector2(0.4, 0.5), 0.08, dark))
	# Collar and neck.
	out.append(_rect(-0.07, -0.16, 0.07, -0.08, dark))
	out.append(_part(_poly([-0.24, -0.1, 0.24, -0.1, 0.16, -0.18, -0.16, -0.18]), body_fill.lightened(0.14), trim))
	var head_fill := GOLD if tier == 2 else body_fill.lightened(0.18)
	match look_head:
		0: # Round head with a brow band.
			out.append(_part(Shapes.ring(10, 0.2, 0.0, Vector2(0, -0.32)), head_fill, trim))
			out.append(_rect(-0.19, -0.38, 0.19, -0.34, dark))
		1: # Helm: crest, cheek plates, visor slit.
			out.append(_part(_poly([-0.2, -0.16, -0.2, -0.44, 0.0, -0.58, 0.2, -0.44, 0.2, -0.16]), head_fill, trim))
			out.append(_part(_poly([-0.2, -0.3, -0.12, -0.3, -0.1, -0.16, -0.2, -0.16]), head_fill.darkened(0.2)))
			out.append(_part(_poly([0.2, -0.3, 0.12, -0.3, 0.1, -0.16, 0.2, -0.16]), head_fill.darkened(0.3)))
			out.append(_part(_poly([-0.04, -0.58, 0.04, -0.58, 0.1, -0.84, -0.1, -0.84]), (world if tier > 0 else IRON_DARK)))
			out.append(_part(_poly([-0.02, -0.84, 0.02, -0.84, 0.04, -0.94, -0.04, -0.94]), glow))
		_: # Hood: a point, with the folds of a cowl.
			out.append(_part(_poly([-0.24, -0.14, 0.0, -0.68, 0.24, -0.14]), head_fill, trim))
			out.append(_part(_poly([0.0, -0.68, 0.24, -0.14, 0.04, -0.14]), head_fill.darkened(0.3)))
			out.append(_bar(Vector2(-0.12, -0.2), Vector2(-0.02, -0.55), 0.025, dark))
	# Eyes: two small lights, brighter with the tier.
	if look_head != 1:
		out.append(_rect(-0.1, -0.3, -0.04, -0.27, glow if tier > 0 else dark))
		out.append(_rect(0.04, -0.3, 0.1, -0.27, glow if tier > 0 else dark))
	else:
		out.append(_rect(-0.12, -0.29, 0.12, -0.26, glow if tier > 0 else Palette.VOID))
	var held := world if tier > 0 else IRON.lightened(0.15)
	match look_held:
		0: # Pick: wrapped handle, head with a spike and a flat.
			out.append(_bar(Vector2(0.5, 0.5), Vector2(0.78, -0.52), 0.07, IRON_DARK))
			for t in [0.15, 0.3, 0.45]:
				out.append(_bar(Vector2(0.5, 0.5).lerp(Vector2(0.78, -0.52), t) + Vector2(-0.04, 0), Vector2(0.5, 0.5).lerp(Vector2(0.78, -0.52), t) + Vector2(0.04, 0), 0.025, trim if tier > 0 else IRON))
			out.append(_part(_poly([0.5, -0.6, 1.0, -0.42, 1.0, -0.3, 0.7, -0.44, 0.5, -0.4]), held, trim))
			out.append(_part(_poly([0.5, -0.6, 0.62, -0.58, 0.6, -0.42, 0.5, -0.4]), held.darkened(0.3)))
			out.append(_part(_poly([0.9, -0.5, 1.12, -0.38, 0.98, -0.34]), held.lightened(0.2)))
		1: # Shield: rim, boss, cross ribs.
			out.append(_part(_poly([-0.94, -0.12, -0.5, -0.12, -0.5, 0.3, -0.72, 0.6, -0.94, 0.3]), held.darkened(0.25), trim))
			out.append(_part(_poly([-0.88, -0.06, -0.56, -0.06, -0.56, 0.28, -0.72, 0.5, -0.88, 0.28]), held))
			out.append(_bar(Vector2(-0.72, -0.06), Vector2(-0.72, 0.5), 0.03, held.darkened(0.3)))
			out.append(_bar(Vector2(-0.88, 0.12), Vector2(-0.56, 0.12), 0.03, held.darkened(0.3)))
			out.append(_part(Shapes.ring(8, 0.07, 0.0, Vector2(-0.72, 0.12)), glow))
		2: # Orb: a cradle, a glow ring and four rays.
			out.append(_part(Shapes.ring(14, 0.27, 0.0, Vector2(0.78, -0.02)), glow.darkened(0.6)))
			out.append(_part(Shapes.ring(12, 0.19, 0.0, Vector2(0.78, -0.02)), held.lightened(0.2), trim))
			out.append(_part(Shapes.ring(8, 0.08, 0.0, Vector2(0.74, -0.06)), Color.WHITE.darkened(0.1 if tier > 0 else 0.5)))
			out.append(_part(_poly([0.46, 0.12, 0.6, 0.06, 0.66, 0.2, 0.5, 0.26]), body_fill))
			out.append(_part(_poly([0.62, 0.2, 0.92, 0.2, 0.86, 0.3, 0.68, 0.3]), IRON_DARK))
			for i in range(4):
				var d := Vector2.from_angle(TAU * i / 4.0 + 0.4)
				out.append(_bar(Vector2(0.78, -0.02) + d * 0.3, Vector2(0.78, -0.02) + d * 0.4, 0.03, glow))
		_: # Banner: pole with a finial, a swallow-tail flag, a sigil and tassels.
			out.append(_bar(Vector2(-0.73, 0.72), Vector2(-0.73, -0.8), 0.06, IRON_DARK))
			out.append(_part(_poly([-0.76, -0.8, -0.7, -0.8, -0.73, -0.92]), held.lightened(0.15)))
			out.append(_part(_poly([-0.7, -0.74, -0.2, -0.64, -0.3, -0.5, -0.2, -0.36, -0.7, -0.42]), held, trim))
			out.append(_part(_poly([-0.7, -0.74, -0.2, -0.64, -0.3, -0.5, -0.7, -0.58]), held.lightened(0.12)))
			out.append(_part(Shapes.ring(6, 0.06, 0.0, Vector2(-0.5, -0.55)), glow))
			for x in [-0.68, -0.6, -0.52]:
				out.append(_bar(Vector2(x, -0.42), Vector2(x - 0.01, -0.32), 0.02, held.darkened(0.3)))
	var mark := GOLD if tier == 2 else (world.lightened(0.2) if tier == 1 else IRON.lightened(0.3))
	match look_mark:
		1: # Chevron stack.
			out.append(_part(_poly([-0.16, 0.08, 0.0, 0.2, 0.16, 0.08, 0.16, 0.14, 0.0, 0.26, -0.16, 0.14]), mark))
			out.append(_part(_poly([-0.16, 0.2, 0.0, 0.32, 0.16, 0.2, 0.16, 0.26, 0.0, 0.38, -0.16, 0.26]), mark.darkened(0.2)))
		2: # Disc with a ring and a core.
			out.append(_part(Shapes.ring(10, 0.13, 0.0, Vector2(0, 0.22)), mark.darkened(0.3)))
			out.append(_part(Shapes.ring(10, 0.09, 0.0, Vector2(0, 0.22)), mark))
			out.append(_part(Shapes.ring(6, 0.035, 0.0, Vector2(0, 0.22)), Palette.VOID))
		_: # Three stripes.
			for i in range(3):
				out.append(_rect(-0.12 + i * 0.09, 0.14, -0.07 + i * 0.09, 0.32, mark.darkened(0.1 * i)))
	if tier >= 1: # Seams of the world's light along the sleeves, with a few rivets.
		out.append(_bar(Vector2(-0.34, -0.02), Vector2(-0.4, 0.5), 0.02, glow))
		out.append(_bar(Vector2(0.34, -0.02), Vector2(0.4, 0.5), 0.02, glow))
		for x in [-0.4, -0.2, 0.2, 0.4]:
			out.append(_part(Shapes.ring(5, 0.02, 0.0, Vector2(x, 0.68)), glow))
	if tier == 2: # Crown band and shoulder caps.
		out.append(_rect(-0.2, -0.46, 0.2, -0.42, GOLD.darkened(0.1)))
		for x in [-0.15, -0.05, 0.05, 0.15]:
			out.append(_part(_poly([x - 0.03, -0.46, x, -0.54, x + 0.03, -0.46]), GOLD))
		out.append(_part(Shapes.ring(8, 0.09, 0.0, Vector2(-0.46, -0.1)), GOLD.darkened(0.15)))
		out.append(_part(Shapes.ring(8, 0.09, 0.0, Vector2(0.46, -0.1)), GOLD.darkened(0.3)))
	return out

## One Colossus: a great piece with the world's own silhouette (region 0 to 8). Courses of stone,
## glowing openings, steps and finials; the world's colour runs through the seams.
static func colossus_parts(region: int) -> Array:
	var id := "colossus:%d" % region
	if not _cache.has(id):
		var world := _world_color(region)
		var line := world.lightened(0.25)
		var glow := world.lightened(0.4)
		var stone := IRON.lerp(world, 0.22)
		var dark := stone.darkened(0.4)
		var out: Array = [_rect(-1.0, 0.9, 1.0, 0.98, IRON_DARK.darkened(0.2), world), _rect(-0.94, 0.82, 0.94, 0.9, IRON_DARK, world), _rect(-0.88, 0.75, 0.88, 0.82, IRON_DARK.lightened(0.08), world)]
		match region % 3:
			0: # An arch: two piers, a curved head, keystone, courses, a lit doorway.
				out.append(_part(_poly([-0.8, 0.75, -0.8, -0.2, -0.3, -0.8, 0.3, -0.8, 0.8, -0.2, 0.8, 0.75, 0.45, 0.75, 0.45, -0.05, 0.0, -0.45, -0.45, -0.05, -0.45, 0.75]), stone, line))
				out.append(_part(_poly([0.0, -0.8, 0.3, -0.8, 0.8, -0.2, 0.8, 0.75, 0.45, 0.75, 0.45, -0.05, 0.0, -0.45]), dark))
				out.append(_part(_poly([0.0, -0.45, 0.45, -0.05, 0.45, 0.75, -0.45, 0.75, -0.45, -0.05]), Palette.VOID))
				out.append(_part(_poly([0.0, -0.36, 0.34, -0.02, 0.34, 0.75, -0.34, 0.75, -0.34, -0.02]), glow.darkened(0.7)))
				out.append(_part(_poly([-0.07, -0.86, 0.07, -0.86, 0.1, -0.62, -0.1, -0.62]), stone.lightened(0.15), line))
				for y in [0.0, 0.25, 0.5]:
					out.append(_bar(Vector2(-0.8, y), Vector2(-0.45, y), 0.025, dark))
					out.append(_bar(Vector2(0.45, y), Vector2(0.8, y), 0.025, stone.lightened(0.1)))
				out.append(_part(Shapes.ring(8, 0.05, 0.0, Vector2(0.0, -0.7)), glow))
			1: # A tower: tapering shaft, courses, windows, a roof, a lit lantern and a finial.
				out.append(_part(_poly([-0.4, 0.75, -0.3, -0.5, 0.3, -0.5, 0.4, 0.75]), stone, line))
				out.append(_part(_poly([0.04, 0.75, 0.04, -0.5, 0.3, -0.5, 0.4, 0.75]), dark))
				for y in [-0.3, -0.1, 0.1, 0.3, 0.5]:
					out.append(_bar(Vector2(-0.36 + (y + 0.5) * 0.05, y), Vector2(0.36 - (y + 0.5) * 0.05, y), 0.02, dark))
				for y in [-0.3, 0.05, 0.4]:
					out.append(_part(_poly([-0.05, y - 0.07, 0.05, y - 0.07, 0.05, y + 0.09, -0.05, y + 0.09]), glow.darkened(0.2 if y < 0 else 0.5)))
				out.append(_part(_poly([-0.52, -0.5, 0.52, -0.5, 0.46, -0.58, -0.46, -0.58]), stone.lightened(0.1), line))
				out.append(_part(_poly([-0.46, -0.58, 0.0, -1.0, 0.46, -0.58]), stone.lightened(0.1), line))
				out.append(_part(_poly([0.0, -1.0, 0.46, -0.58, 0.08, -0.58]), dark))
				out.append(_part(Shapes.ring(10, 0.13, 0.0, Vector2(0, -0.74)), glow))
				out.append(_bar(Vector2(0, -1.0), Vector2(0, -1.1), 0.03, line))
			_: # Standing stones: a ring of three around a lit core, with runes and a capstone.
				out.append(_part(_poly([-0.9, 0.75, -0.75, -0.4, -0.45, -0.4, -0.35, 0.75]), stone, line))
				out.append(_part(_poly([0.35, 0.75, 0.45, -0.55, 0.75, -0.55, 0.9, 0.75]), stone, line))
				out.append(_part(_poly([0.5, 0.75, 0.55, -0.55, 0.75, -0.55, 0.9, 0.75]), dark))
				out.append(_part(_poly([-0.28, 0.75, -0.22, -0.88, 0.22, -0.88, 0.28, 0.75]), stone.lightened(0.12), line))
				out.append(_part(_poly([0.04, 0.75, 0.08, -0.88, 0.22, -0.88, 0.28, 0.75]), dark))
				out.append(_part(_poly([-0.98, -0.4, -0.3, -0.4, -0.3, -0.5, -0.98, -0.5]), stone.lightened(0.2), line))
				for i in range(4):
					var y := -0.65 + i * 0.28
					out.append(_bar(Vector2(-0.08, y), Vector2(0.06, y + 0.08), 0.03, glow))
				for x in [-0.62, 0.62]:
					out.append(_part(_poly([x - 0.04, -0.2, x + 0.04, -0.2, x + 0.04, 0.0, x - 0.04, 0.0]), glow.darkened(0.3)))
				out.append(_part(Shapes.ring(8, 0.1, 0.0, Vector2(0, 0.55)), glow.darkened(0.2)))
		_cache[id] = out
	return _cache[id]

static func _draw_parts(canvas: CanvasItem, list: Array, center: Vector2, radius: float) -> void:
	if radius <= 0.0:
		return
	canvas.draw_set_transform(center, 0.0, Vector2(radius, radius))
	for part in list:
		canvas.draw_polygon(part.points, Lit.tones(part.fill, part.shade))
		if part.line.a > 0.0:
			canvas.draw_polyline(part.loop, part.line, 1.5 / radius)
	canvas.draw_set_transform(Vector2.ZERO)

static func draw(canvas: CanvasItem, key: String, region: int, tier: int, center: Vector2, radius: float) -> void:
	_draw_parts(canvas, parts(key, region, tier), center, radius)

static func draw_colossus(canvas: CanvasItem, region: int, center: Vector2, radius: float) -> void:
	_draw_parts(canvas, colossus_parts(region), center, radius)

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

static func _build(key: String, region: int, tier: int) -> Array:
	var h := combo(key)
	var world := _world_color(region)
	var body_fill := IRON if tier == 0 else IRON.lerp(world, 0.28)
	var trim := Color.TRANSPARENT if tier == 0 else world.lightened(0.25)
	var out: Array = []
	if tier == 2:
		out.append(_part(Shapes.ring(14, 0.98, 0.0, Vector2(0, -0.28)), GOLD.darkened(0.55), GOLD))
		out.append(_part(Shapes.ring(14, 0.84, 0.0, Vector2(0, -0.28)), Palette.VOID))
	out.append(_part(_poly([-0.62, 0.72, 0.62, 0.72, 0.56, 0.95, -0.56, 0.95]), IRON_DARK, trim))
	var build := h % 3
	var look_head := (h / 3) % 3
	var look_held := (h / 9) % 4
	var look_mark := (h / 36) % 3
	match build:
		0: # Robed: long skirt.
			out.append(_part(_poly([-0.36, -0.1, 0.36, -0.1, 0.5, 0.72, -0.5, 0.72]), body_fill, trim))
			out.append(_part(_poly([-0.2, 0.0, 0.2, 0.0, 0.26, 0.72, -0.26, 0.72]), body_fill.darkened(0.22)))
		1: # Stocky: broad block with shoulders.
			out.append(_part(_poly([-0.5, -0.05, 0.5, -0.05, 0.46, 0.72, -0.46, 0.72]), body_fill, trim))
			out.append(_part(_poly([-0.62, -0.12, -0.3, -0.12, -0.3, 0.1, -0.62, 0.1]), body_fill.lightened(0.1), trim))
			out.append(_part(_poly([0.3, -0.12, 0.62, -0.12, 0.62, 0.1, 0.3, 0.1]), body_fill.lightened(0.1), trim))
		_: # Slender: narrow waist, wide shoulders.
			out.append(_part(_poly([-0.52, -0.1, 0.52, -0.1, 0.18, 0.2, 0.26, 0.72, -0.26, 0.72, -0.18, 0.2]), body_fill, trim))
	var mark := GOLD if tier == 2 else (world.lightened(0.2) if tier == 1 else IRON.lightened(0.3))
	match look_mark:
		1: # A chevron on the chest.
			out.append(_part(_poly([-0.16, 0.12, 0.0, 0.26, 0.16, 0.12, 0.16, 0.2, 0.0, 0.34, -0.16, 0.2]), mark))
		2: # A disc on the chest.
			out.append(_part(Shapes.ring(8, 0.1, 0.0, Vector2(0, 0.24)), mark))
	var head_fill := GOLD if tier == 2 else body_fill.lightened(0.18)
	match look_head:
		0: # Round head.
			out.append(_part(Shapes.ring(8, 0.2, 0.0, Vector2(0, -0.3)), head_fill, trim))
		1: # Helm with a crest.
			out.append(_part(_poly([-0.2, -0.16, -0.2, -0.44, 0.0, -0.58, 0.2, -0.44, 0.2, -0.16]), head_fill, trim))
			out.append(_part(_poly([-0.04, -0.58, 0.04, -0.58, 0.1, -0.84, -0.1, -0.84]), (world if tier > 0 else IRON_DARK)))
		_: # Hood: a point.
			out.append(_part(_poly([-0.22, -0.14, 0.0, -0.66, 0.22, -0.14]), head_fill, trim))
	var held := world if tier > 0 else IRON.lightened(0.15)
	match look_held:
		0: # Pick, raised on the right.
			out.append(_part(_poly([0.5, 0.5, 0.58, 0.46, 0.8, -0.5, 0.72, -0.54]), IRON_DARK))
			out.append(_part(_poly([0.56, -0.6, 0.98, -0.42, 0.98, -0.3, 0.7, -0.44, 0.5, -0.4]), held, trim))
		1: # Shield on the left.
			out.append(_part(_poly([-0.9, -0.1, -0.5, -0.1, -0.5, 0.3, -0.7, 0.55, -0.9, 0.3]), held, trim))
		2: # Orb held out.
			out.append(_part(Shapes.ring(10, 0.18, 0.0, Vector2(0.72, 0.0)), held.lightened(0.2), trim))
			out.append(_part(_poly([0.46, 0.12, 0.6, 0.06, 0.62, 0.16, 0.48, 0.22]), body_fill))
		_: # Banner on a pole.
			out.append(_part(_poly([-0.76, 0.72, -0.7, 0.72, -0.7, -0.7, -0.76, -0.7]), IRON_DARK))
			out.append(_part(_poly([-0.7, -0.7, -0.3, -0.6, -0.7, -0.4]), held, trim))
	return out

## One Colossus: a great piece with the world's own silhouette (region 0 to 8).
static func colossus_parts(region: int) -> Array:
	var id := "colossus:%d" % region
	if not _cache.has(id):
		var world := _world_color(region)
		var out: Array = [_part(_poly([-0.95, 0.75, 0.95, 0.75, 0.88, 0.97, -0.88, 0.97]), IRON_DARK, world)]
		var stone := IRON.lerp(world, 0.22)
		match region % 3:
			0: # An arch.
				out.append(_part(_poly([-0.8, 0.75, -0.8, -0.2, -0.3, -0.8, 0.3, -0.8, 0.8, -0.2, 0.8, 0.75, 0.45, 0.75, 0.45, -0.05, 0.0, -0.45, -0.45, -0.05, -0.45, 0.75]), stone, world.lightened(0.25)))
			1: # A tower with a lit head.
				out.append(_part(_poly([-0.4, 0.75, -0.3, -0.5, 0.3, -0.5, 0.4, 0.75]), stone, world.lightened(0.25)))
				out.append(_part(_poly([-0.5, -0.5, 0.0, -0.95, 0.5, -0.5]), stone.lightened(0.1), world.lightened(0.25)))
				out.append(_part(Shapes.ring(8, 0.14, 0.0, Vector2(0, -0.2)), world.lightened(0.3)))
			_: # Standing stones around a core.
				out.append(_part(_poly([-0.85, 0.75, -0.7, -0.4, -0.45, -0.4, -0.35, 0.75]), stone, world.lightened(0.25)))
				out.append(_part(_poly([0.35, 0.75, 0.45, -0.55, 0.7, -0.55, 0.85, 0.75]), stone, world.lightened(0.25)))
				out.append(_part(_poly([-0.25, 0.75, -0.2, -0.85, 0.2, -0.85, 0.25, 0.75]), stone.lightened(0.12), world.lightened(0.25)))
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

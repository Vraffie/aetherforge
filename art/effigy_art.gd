extends RefCounted
## Effigies and Colossi: cast monuments on plinths. Unit-space polygons, no gameplay RNG. Every Effigy
## is one large object of its own. The tier shows in the finish: cast is plain iron, tempered adds the
## world's colour and lit studs, hallowed is gold with a halo, so colour is never the only cue.
const Hearthmark = preload("res://art/hearthmark.gd")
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

## A monument: one large object, the Effigy's own, on a plinth with a name slot. Cast is plain iron,
## tempered takes the world's colour and gets lit seams, hallowed turns gold under a halo.
static func _build(key: String, region: int, tier: int) -> Array:
	var world := _world_color(region)
	var body := IRON
	var glow := IRON.lightened(0.35)
	var trim := Color.TRANSPARENT
	if tier == 1:
		body = IRON.lerp(world, 0.45)
		glow = world.lightened(0.4)
		trim = world.lightened(0.25)
	elif tier >= 2:
		body = IRON.lerp(GOLD, 0.7)
		glow = world.lightened(0.45)
		trim = GOLD.lightened(0.2)
	var out: Array = []
	if tier >= 2: # Halo behind the object, with eight rays.
		var middle := Vector2(0, -0.12)
		out.append(_part(Shapes.ring(18, 0.86, 0.8, middle), GOLD))
		for i in range(8):
			var dir := Vector2.from_angle(TAU * i / 8.0 + 0.2)
			out.append(_bar(middle + dir * 0.9, middle + dir * 1.06, 0.05, GOLD))
	# Plinth: a cap, the block that carries the name, and a foot.
	out.append(_rect(-0.62, 0.62, 0.62, 0.7, IRON_DARK.lightened(0.1), trim))
	out.append(_rect(-0.72, 0.7, 0.72, 0.96, IRON_DARK, trim))
	out.append(_rect(-0.8, 0.96, 0.8, 1.04, IRON_DARK.darkened(0.2), trim))
	out.append(_rect(-0.66, 0.73, 0.66, 0.93, Palette.VOID))
	out.append_array(_object(key, body, glow))
	if tier >= 1: # Studs on the cap, in the tier's light.
		for x in [-0.5, -0.25, 0.25, 0.5]:
			out.append(_part(Shapes.ring(6, 0.025, 0.0, Vector2(x, 0.66)), glow))
	if tier >= 2: # Four sparks around the object.
		for at in [Vector2(-0.78, -0.55), Vector2(0.8, -0.4), Vector2(-0.84, 0.25), Vector2(0.78, 0.38)]:
			out.append(_part(_poly([at.x, at.y - 0.09, at.x + 0.045, at.y, at.x, at.y + 0.09, at.x - 0.045, at.y]), GOLD.lightened(0.3)))
	return out

## The object each Effigy is, matched to what it does. No two in one region share one.
const PROPS := {
	"strike": "pick", "ore": "cart", "xp": "book", "cogs": "gear", "speed": "glass", "armour": "shield",
	"crew": "flag", "charge": "bolt", "refine": "flask", "stoker": "flame", "vent": "pipe", "scout": "post",
	"marker": "flag", "tuner": "fork", "damper": "shield", "cartographer": "compass", "flare": "flame",
	"capacitor": "coil", "caster": "star", "foreman": "flag", "oiler": "flask", "editor": "scroll",
	"archivist": "book", "warden": "shield", "finisher": "hammer", "kiln": "coil", "ember": "lantern",
	"smith": "hammer", "quench": "flask", "pathfinder": "compass", "packer": "sack", "camp": "tent",
	"lookout": "eye", "resonator": "bell", "hush": "lantern", "chorister": "scroll", "seeker": "compass",
	"astronomer": "star", "phaser": "glass", "orrery": "orb", "gazer": "eye", "coil": "gear",
	"surger": "bolt", "arcist": "orb", "lineman": "pipe", "cogwright": "gear", "timer": "glass",
	"belt": "pipe", "tuner_g": "fork", "scribe": "hammer", "margin": "post", "proof": "eye",
	"binder": "key", "anvil": "anvil", "firstlight": "lantern", "heir": "key", "keeper": "star",
}

static func _object(key: String, body_fill: Color, glow: Color) -> Array:
	var kind: String = PROPS.get(key.trim_suffix("_0"), "pick")
	var metal := body_fill.lightened(0.22)
	var shade := body_fill.darkened(0.3)
	var list: Array = []
	var f := func(c: Array, col: Color) -> void: list.append(_part(_poly(c), col, Color(0, 0, 0, 0.35)))
	match kind:
		"pick":
			list.append(_bar(Vector2(0.1, 0.55), Vector2(-0.1, -0.55), 0.09, shade))
			f.call([-0.42, -0.5, -0.1, -0.62, 0.3, -0.5, 0.36, -0.42, 0.04, -0.52, -0.3, -0.38], metal)
		"cart":
			f.call([-0.4, -0.15, 0.4, -0.15, 0.3, 0.3, -0.3, 0.3], metal)
			f.call([-0.34, -0.25, 0.34, -0.25, 0.36, -0.15, -0.36, -0.15], shade)
			list.append(_part(Shapes.ring(8, 0.1, 0.0, Vector2(-0.2, 0.38)), shade))
			list.append(_part(Shapes.ring(8, 0.1, 0.0, Vector2(0.2, 0.38)), shade))
			list.append(_part(Shapes.ring(6, 0.1, 0.0, Vector2(0.0, -0.3)), glow))
		"book":
			f.call([-0.34, -0.3, 0.0, -0.24, 0.34, -0.3, 0.34, 0.3, 0.0, 0.36, -0.34, 0.3], metal)
			list.append(_bar(Vector2(0, -0.24), Vector2(0, 0.36), 0.04, shade))
			for y in [-0.1, 0.05, 0.2]:
				list.append(_bar(Vector2(-0.26, y), Vector2(-0.06, y), 0.025, glow))
		"gear":
			list.append(_part(Shapes.ring(12, 0.28, 0.0, Vector2.ZERO), metal))
			for i in range(8):
				var d := Vector2.from_angle(TAU * i / 8.0)
				list.append(_bar(d * 0.24, d * 0.4, 0.12, metal))
			list.append(_part(Shapes.ring(8, 0.1, 0.0, Vector2.ZERO), Palette.VOID))
		"glass":
			f.call([-0.26, -0.4, 0.26, -0.4, 0.04, 0.0, 0.26, 0.4, -0.26, 0.4, -0.04, 0.0], metal)
			f.call([-0.14, -0.3, 0.14, -0.3, 0.0, -0.06], glow)
			list.append(_bar(Vector2(-0.3, -0.43), Vector2(0.3, -0.43), 0.07, shade))
			list.append(_bar(Vector2(-0.3, 0.43), Vector2(0.3, 0.43), 0.07, shade))
		"shield":
			f.call([-0.34, -0.4, 0.34, -0.4, 0.34, 0.08, 0.0, 0.46, -0.34, 0.08], metal)
			f.call([0.0, -0.4, 0.34, -0.4, 0.34, 0.08, 0.0, 0.46], shade)
			list.append(_bar(Vector2(0, -0.3), Vector2(0, 0.3), 0.07, glow))
			list.append(_bar(Vector2(-0.2, -0.1), Vector2(0.2, -0.1), 0.07, glow))
		"flag":
			list.append(_bar(Vector2(-0.12, 0.55), Vector2(-0.12, -0.6), 0.06, shade))
			f.call([-0.1, -0.58, 0.4, -0.46, 0.18, -0.3, 0.4, -0.12, -0.1, -0.02], metal)
			list.append(_part(Shapes.ring(6, 0.06, 0.0, Vector2(0.1, -0.3)), glow))
		"bolt":
			f.call([0.1, -0.5, -0.24, 0.04, -0.02, 0.04, -0.12, 0.5, 0.26, -0.08, 0.04, -0.08], glow)
			list.append(_part(Shapes.ring(10, 0.42, 0.0, Vector2.ZERO), Color(glow, 0.18)))
		"flask":
			f.call([-0.08, -0.5, 0.08, -0.5, 0.1, -0.2, 0.32, 0.3, 0.2, 0.42, -0.2, 0.42, -0.32, 0.3, -0.1, -0.2], metal)
			f.call([-0.26, 0.12, 0.26, 0.12, 0.32, 0.3, 0.2, 0.42, -0.2, 0.42, -0.32, 0.3], glow)
		"flame":
			f.call([0.0, -0.55, 0.2, -0.2, 0.3, 0.1, 0.18, 0.4, -0.18, 0.4, -0.3, 0.1, -0.16, -0.2], glow.darkened(0.15))
			f.call([0.0, -0.2, 0.12, 0.1, 0.08, 0.34, -0.08, 0.34, -0.12, 0.1], glow.lightened(0.4))
			list.append(_rect(-0.22, 0.4, 0.22, 0.5, shade))
		"pipe":
			list.append(_rect(-0.1, -0.5, 0.1, 0.5, metal))
			list.append(_rect(-0.1, -0.5, 0.4, -0.38, metal))
			list.append(_rect(-0.18, 0.42, 0.18, 0.52, shade))
			for y in [-0.2, 0.1]:
				list.append(_rect(-0.14, y, 0.14, y + 0.06, shade))
			list.append(_part(Shapes.ring(6, 0.07, 0.0, Vector2(0.4, -0.58)), Color(glow, 0.5)))
		"post":
			list.append(_bar(Vector2(0, 0.55), Vector2(0, -0.55), 0.08, shade))
			f.call([0.04, -0.5, 0.42, -0.5, 0.5, -0.4, 0.42, -0.3, 0.04, -0.3], metal)
			f.call([-0.04, -0.2, -0.42, -0.2, -0.5, -0.1, -0.42, 0.0, -0.04, 0.0], metal)
		"fork":
			list.append(_bar(Vector2(0, 0.55), Vector2(0, -0.05), 0.08, shade))
			list.append(_bar(Vector2(-0.14, -0.05), Vector2(-0.14, -0.56), 0.07, metal))
			list.append(_bar(Vector2(0.14, -0.05), Vector2(0.14, -0.56), 0.07, metal))
			list.append(_bar(Vector2(-0.14, -0.05), Vector2(0.14, -0.05), 0.07, metal))
			list.append(_part(Shapes.ring(8, 0.5, 0.0, Vector2(0, -0.56)), Color(glow, 0.15)))
		"bell":
			f.call([-0.08, -0.4, 0.08, -0.4, 0.2, -0.1, 0.34, 0.3, -0.34, 0.3, -0.2, -0.1], metal)
			list.append(_part(Shapes.ring(6, 0.08, 0.0, Vector2(0, 0.38)), glow))
			list.append(_bar(Vector2(0, -0.55), Vector2(0, -0.4), 0.05, shade))
		"compass":
			list.append(_part(Shapes.ring(14, 0.4, 0.0, Vector2.ZERO), metal))
			list.append(_part(Shapes.ring(14, 0.3, 0.0, Vector2.ZERO), Palette.VOID))
			f.call([0.0, -0.3, 0.07, 0.0, 0.0, 0.3, -0.07, 0.0], glow)
			list.append(_bar(Vector2(-0.3, 0), Vector2(0.3, 0), 0.04, glow.darkened(0.3)))
		"coil":
			for i in range(5):
				list.append(_rect(-0.3, -0.45 + i * 0.2, 0.3, -0.37 + i * 0.2, metal if i % 2 == 0 else shade))
			list.append(_bar(Vector2(0, -0.5), Vector2(0, -0.62), 0.05, glow))
			list.append(_part(Shapes.ring(6, 0.1, 0.0, Vector2(0, -0.68)), glow))
		"star":
			var pts: Array = []
			for i in range(10):
				var d := Vector2.from_angle(TAU * i / 10.0 - PI / 2.0) * (0.45 if i % 2 == 0 else 0.18)
				pts.append(d.x)
				pts.append(d.y)
			f.call(pts, glow)
		"scroll":
			list.append(_rect(-0.28, -0.4, 0.28, 0.4, metal))
			list.append(_rect(-0.34, -0.46, 0.34, -0.36, shade))
			list.append(_rect(-0.34, 0.36, 0.34, 0.46, shade))
			for y in [-0.2, 0.0, 0.2]:
				list.append(_bar(Vector2(-0.18, y), Vector2(0.18, y), 0.03, glow))
		"hammer":
			list.append(_bar(Vector2(0.05, 0.55), Vector2(-0.05, -0.3), 0.09, shade))
			f.call([-0.38, -0.55, 0.3, -0.55, 0.3, -0.25, -0.38, -0.25], metal)
		"lantern":
			list.append(_bar(Vector2(0, -0.6), Vector2(0, -0.42), 0.04, shade))
			f.call([-0.18, -0.42, 0.18, -0.42, 0.26, -0.3, -0.26, -0.3], shade)
			f.call([-0.24, -0.3, 0.24, -0.3, 0.24, 0.26, -0.24, 0.26], Color(glow, 0.85))
			f.call([-0.26, 0.26, 0.26, 0.26, 0.2, 0.36, -0.2, 0.36], shade)
			list.append(_part(Shapes.ring(10, 0.5, 0.0, Vector2(0, 0.0)), Color(glow, 0.12)))
		"sack":
			f.call([-0.12, -0.4, 0.12, -0.4, 0.34, 0.1, 0.3, 0.4, -0.3, 0.4, -0.34, 0.1], metal)
			list.append(_bar(Vector2(-0.14, -0.34), Vector2(0.14, -0.34), 0.07, glow.darkened(0.2)))
		"tent":
			f.call([0.0, -0.45, 0.45, 0.4, -0.45, 0.4], metal)
			f.call([0.0, -0.45, 0.45, 0.4, 0.0, 0.4], shade)
			f.call([-0.08, 0.4, 0.08, 0.4, 0.0, 0.0], glow.darkened(0.3))
		"eye":
			f.call([-0.46, 0.0, -0.2, -0.22, 0.2, -0.22, 0.46, 0.0, 0.2, 0.22, -0.2, 0.22], metal)
			list.append(_part(Shapes.ring(10, 0.16, 0.0, Vector2.ZERO), glow))
			list.append(_part(Shapes.ring(6, 0.07, 0.0, Vector2.ZERO), Palette.VOID))
		"orb":
			list.append(_part(Shapes.ring(14, 0.24, 0.0, Vector2.ZERO), glow.darkened(0.2)))
			list.append(_part(Shapes.ring(14, 0.44, 0.38, Vector2.ZERO), metal))
			list.append(_part(Shapes.ring(6, 0.07, 0.0, Vector2(0.4, -0.1)), glow.lightened(0.4)))
		"key":
			list.append(_part(Shapes.ring(10, 0.2, 0.12, Vector2(0, -0.4)), metal))
			list.append(_bar(Vector2(0, -0.2), Vector2(0, 0.5), 0.08, metal))
			list.append(_rect(0.0, 0.3, 0.2, 0.37, metal))
			list.append(_rect(0.0, 0.44, 0.14, 0.5, metal))
		"anvil":
			f.call([-0.46, -0.3, 0.46, -0.3, 0.28, -0.12, 0.14, -0.12, 0.2, 0.2, 0.34, 0.4, -0.34, 0.4, -0.2, 0.2, -0.14, -0.12, -0.28, -0.12], metal)
			f.call([-0.46, -0.3, 0.46, -0.3, 0.4, -0.22, -0.4, -0.22], metal.lightened(0.2))
	# Scale the object to fill the space above the plinth and stand it on the cap. Faint auras do
	# not count towards its size.
	var box := Rect2()
	var first := true
	for p in list:
		if p.fill.a < 0.5:
			continue
		for v in p.points:
			if first:
				box = Rect2(v, Vector2.ZERO)
				first = false
			box = box.expand(v)
	var grow := minf(1.35 / box.size.y, 1.35 / box.size.x)
	var from := Vector2(box.get_center().x, box.end.y)
	var out: Array = []
	for p in list:
		if p.fill.a < 0.5:
			continue
		var pts := PackedVector2Array()
		for v in p.points:
			pts.append(Vector2(0, 0.62) + (v - from) * grow)
		out.append(_part(pts, p.fill, p.line))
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
		out.append_array(_colossus_base(region, world, line, glow, stone, dark))
		out.append_array(_colossus_variant(region, world, line, glow, stone, dark))
		out.append_array(_colossus_extras(region, world, line, glow, stone, dark))
		_cache[id] = out
	return _cache[id]

## The nine base forms, one for each Colossus name: Gate arch, Great chimney, Lantern cairn, Standing
## stone, Dome of charts, Spire of surges, Great escapement, Tablet of rules, The Last Anvil.
static func _colossus_base(region: int, world: Color, line: Color, glow: Color, stone: Color, dark: Color) -> Array:
	var out: Array = []
	var lit := stone.lightened(0.12)
	match region:
		0: # Gate arch: two piers, a curved head, keystone, courses, a lit doorway.
			out.append(_part(_poly([-0.8, 0.75, -0.8, -0.2, -0.3, -0.8, 0.3, -0.8, 0.8, -0.2, 0.8, 0.75, 0.45, 0.75, 0.45, -0.05, 0.0, -0.45, -0.45, -0.05, -0.45, 0.75]), stone, line))
			out.append(_part(_poly([0.0, -0.8, 0.3, -0.8, 0.8, -0.2, 0.8, 0.75, 0.45, 0.75, 0.45, -0.05, 0.0, -0.45]), dark))
			out.append(_part(_poly([0.0, -0.45, 0.45, -0.05, 0.45, 0.75, -0.45, 0.75, -0.45, -0.05]), Palette.VOID))
			out.append(_part(_poly([0.0, -0.36, 0.34, -0.02, 0.34, 0.75, -0.34, 0.75, -0.34, -0.02]), glow.darkened(0.7)))
			out.append(_part(_poly([-0.07, -0.86, 0.07, -0.86, 0.1, -0.62, -0.1, -0.62]), lit, line))
			for y in [0.0, 0.25, 0.5]:
				out.append(_bar(Vector2(-0.8, y), Vector2(-0.45, y), 0.025, dark))
				out.append(_bar(Vector2(0.45, y), Vector2(0.8, y), 0.025, lit))
		1: # Great chimney: a tall tapering stack with a flared mouth, a fire glow and smoke.
			out.append(_part(_poly([-0.42, 0.75, -0.26, -0.55, 0.26, -0.55, 0.42, 0.75]), stone, line))
			out.append(_part(_poly([0.05, 0.75, 0.05, -0.55, 0.26, -0.55, 0.42, 0.75]), dark))
			out.append(_part(_poly([-0.36, -0.55, -0.3, -0.7, 0.3, -0.7, 0.36, -0.55]), lit, line))
			out.append(_part(_poly([-0.26, -0.7, 0.26, -0.7, 0.2, -0.76, -0.2, -0.76]), glow))
			for y in [-0.4, -0.2, 0.0, 0.2, 0.4, 0.6]:
				out.append(_bar(Vector2(-0.4 + (y + 0.55) * 0.12, y), Vector2(0.4 - (y + 0.55) * 0.12, y), 0.02, dark))
			out.append(_part(_poly([-0.14, 0.75, -0.14, 0.45, 0.0, 0.34, 0.14, 0.45, 0.14, 0.75]), Palette.VOID))
			out.append(_part(_poly([-0.09, 0.75, -0.09, 0.5, 0.0, 0.42, 0.09, 0.5, 0.09, 0.75]), glow.darkened(0.3)))
			for i in range(4):
				out.append(_part(Shapes.ring(7, 0.1 + i * 0.03, 0.0, Vector2(0.06 * (i % 2 * 2 - 1) * (i + 1) * 0.5, -0.86 - i * 0.1)), world.lightened(0.1 * i).darkened(0.45)))
		2: # Lantern cairn: a heap of stacked stones with a lit lantern on top.
			var widths := [0.86, 0.68, 0.52, 0.38, 0.26]
			for i in range(widths.size()):
				var w: float = widths[i]
				var y1 := 0.75 - i * 0.2
				var tilt := 0.03 * (i % 2 * 2 - 1)
				out.append(_part(_poly([-w, y1, -w + 0.04, y1 - 0.2 + tilt, w - 0.05, y1 - 0.2 - tilt, w, y1]), stone.lightened(0.04 * i), line))
				out.append(_part(_poly([0.0, y1, 0.0, y1 - 0.2, w - 0.05, y1 - 0.2 - tilt, w, y1]), dark))
			out.append(_part(_poly([-0.14, -0.25, 0.14, -0.25, 0.12, -0.3, -0.12, -0.3]), lit, line))
			out.append(_part(_poly([-0.1, -0.3, -0.1, -0.52, 0.1, -0.52, 0.1, -0.3]), glow.darkened(0.2), line))
			out.append(_part(_poly([-0.06, -0.34, -0.06, -0.48, 0.06, -0.48, 0.06, -0.34]), Color.WHITE.darkened(0.2)))
			out.append(_part(_poly([-0.13, -0.52, 0.0, -0.66, 0.13, -0.52]), lit, line))
			out.append(_bar(Vector2(0, -0.66), Vector2(0, -0.8), 0.02, line))
			out.append(_part(Shapes.ring(8, 0.04, 0.0, Vector2(0, -0.84)), glow))
		3: # Standing stone: one great tall stone with a column of runes, two lesser stones at its foot.
			out.append(_part(_poly([-0.34, 0.75, -0.3, -0.5, -0.12, -0.92, 0.18, -0.96, 0.34, -0.45, 0.38, 0.75]), stone, line))
			out.append(_part(_poly([0.06, 0.75, 0.04, -0.94, 0.18, -0.96, 0.34, -0.45, 0.38, 0.75]), dark))
			for i in range(6):
				var y := -0.7 + i * 0.22
				out.append(_bar(Vector2(-0.1, y), Vector2(0.06, y + 0.1), 0.03, glow))
				out.append(_bar(Vector2(0.06, y + 0.1), Vector2(-0.02, y + 0.16), 0.02, glow.darkened(0.2)))
			out.append(_part(_poly([-0.9, 0.75, -0.82, 0.05, -0.55, -0.05, -0.45, 0.75]), stone.darkened(0.05), line))
			out.append(_part(_poly([0.5, 0.75, 0.58, 0.2, 0.84, 0.1, 0.92, 0.75]), stone.darkened(0.05), line))
			out.append(_part(_poly([0.7, 0.75, 0.72, 0.15, 0.84, 0.1, 0.92, 0.75]), dark))
			out.append(_part(Shapes.ring(6, 0.05, 0.0, Vector2(-0.68, 0.3)), glow.darkened(0.2)))
		4: # Dome of charts: a ribbed dome on a drum, with meridians, a star chart and a lit oculus.
			var dome: Array = []
			for i in range(0, 13):
				var a := PI * i / 12.0
				dome.append(Vector2(-cos(a) * 0.78, 0.1 - sin(a) * 0.78))
			out.append(_part(_poly([-0.82, 0.75, -0.82, 0.12, 0.82, 0.12, 0.82, 0.75]), stone, line))
			out.append(_part(_poly([0.1, 0.75, 0.1, 0.12, 0.82, 0.12, 0.82, 0.75]), dark))
			out.append(_part(PackedVector2Array(dome), lit, line))
			var right: Array = [Vector2(0.0, -0.68)]
			for i in range(6, 13):
				var a := PI * i / 12.0
				right.append(Vector2(-cos(a) * 0.78, 0.1 - sin(a) * 0.78))
			right.append(Vector2(0.0, 0.1))
			out.append(_part(PackedVector2Array(right), stone.darkened(0.12)))
			for dx in [-0.45, -0.18, 0.18, 0.45]:
				out.append(_bar(Vector2(dx * 0.4, -0.66 + absf(dx) * 0.2), Vector2(dx, 0.1), 0.02, dark))
			out.append(_bar(Vector2(-0.76, -0.2), Vector2(0.76, -0.2), 0.02, dark))
			out.append(_bar(Vector2(-0.6, -0.45), Vector2(0.6, -0.45), 0.02, dark))
			for i in range(5):
				var at := Vector2(-0.4 + 0.2 * i, -0.1 - 0.07 * sin(i * 1.7) - 0.2 * (i % 2))
				out.append(_part(Shapes.ring(4, 0.04, PI / 4, at), glow))
			out.append(_part(_poly([-0.08, -0.7, 0.08, -0.7, 0.07, -0.84, -0.07, -0.84]), glow.darkened(0.2), line))
			out.append(_bar(Vector2(0, -0.84), Vector2(0, -1.0), 0.02, line))
			for x in [-0.55, -0.3, 0.3, 0.55]:
				out.append(_part(_poly([x - 0.06, 0.62, x - 0.06, 0.3, x + 0.06, 0.3, x + 0.06, 0.62]), Palette.VOID))
		5: # Spire of surges: a slim needle with stacked coils and a lightning fork on its tip.
			out.append(_part(_poly([-0.3, 0.75, -0.1, -0.65, 0.1, -0.65, 0.3, 0.75]), stone, line))
			out.append(_part(_poly([0.03, 0.75, 0.03, -0.65, 0.1, -0.65, 0.3, 0.75]), dark))
			out.append(_part(_poly([-0.1, -0.65, 0.0, -0.98, 0.1, -0.65]), lit, line))
			for i in range(5):
				var y := 0.5 - i * 0.25
				var w := 0.28 - i * 0.045
				out.append(_part(_poly([-w - 0.12, y - 0.04, w + 0.12, y - 0.04, w + 0.12, y + 0.04, -w - 0.12, y + 0.04]), glow.darkened(0.25 + 0.08 * i), line))
			out.append(_part(_poly([-0.06, -0.98, 0.14, -1.1, 0.04, -1.1, 0.16, -1.2, -0.06, -1.1, 0.02, -1.1]), Color.WHITE.darkened(0.15)))
			for side in [-1.0, 1.0]:
				out.append(_bar(Vector2(side * 0.14, -0.3), Vector2(side * 0.5, -0.5), 0.02, glow))
				out.append(_bar(Vector2(side * 0.5, -0.5), Vector2(side * 0.44, -0.62), 0.02, glow))
				out.append(_part(_poly([side * 0.62, 0.75, side * 0.7, 0.35, side * 0.8, 0.75]), stone.darkened(0.1), line))
		6: # Great escapement: a huge toothed wheel with a pallet anchor over its rim.
			var wheel: Array = []
			var teeth := 16
			for i in range(teeth * 2):
				var a := TAU * i / (teeth * 2) - PI / 2
				var r := 0.7 if i % 2 == 0 else 0.58
				wheel.append(Vector2(cos(a), sin(a)) * r + Vector2(0, 0.0))
			out.append(_part(PackedVector2Array(wheel), stone, line))
			out.append(_part(Shapes.ring(20, 0.46, 0.0, Vector2.ZERO), dark))
			out.append(_part(Shapes.ring(20, 0.4, 0.0, Vector2.ZERO), Palette.VOID))
			for i in range(5):
				var a := TAU * i / 5.0 - PI / 2
				out.append(_bar(Vector2.ZERO, Vector2.from_angle(a) * 0.44, 0.06, stone.lightened(0.05)))
			out.append(_part(Shapes.ring(10, 0.13, 0.0, Vector2.ZERO), glow, line))
			out.append(_part(Shapes.ring(6, 0.05, 0.0, Vector2.ZERO), Color.WHITE.darkened(0.25)))
			out.append(_part(_poly([-0.3, -0.72, -0.2, -0.95, 0.0, -0.82, 0.2, -0.95, 0.3, -0.72, 0.12, -0.78, -0.12, -0.78]), lit, line))
			out.append(_bar(Vector2(0, -0.82), Vector2(0, -1.05), 0.03, line))
			out.append(_part(_poly([-0.3, 0.75, -0.2, 0.55, 0.2, 0.55, 0.3, 0.75]), dark, line))
		7: # Tablet of rules: a tall slab with ruled lines, lit runes and a cracked corner.
			out.append(_part(_poly([-0.55, 0.75, -0.55, -0.7, -0.4, -0.88, 0.4, -0.88, 0.55, -0.7, 0.55, 0.75]), stone, line))
			out.append(_part(_poly([0.2, 0.75, 0.2, -0.88, 0.4, -0.88, 0.55, -0.7, 0.55, 0.75]), dark))
			out.append(_part(_poly([-0.46, 0.66, -0.46, -0.66, -0.36, -0.78, 0.36, -0.78, 0.46, -0.66, 0.46, 0.66]), stone.darkened(0.12), line))
			for i in range(7):
				var y := -0.62 + i * 0.18
				var w := 0.34 - 0.12 * Shapes.noise(7, i)
				out.append(_bar(Vector2(-0.34, y), Vector2(-0.34 + w * 1.9, y), 0.025, glow.darkened(0.15 + 0.1 * (i % 2))))
				out.append(_part(Shapes.ring(4, 0.025, PI / 4, Vector2(0.36, y)), glow))
			out.append(_bar(Vector2(0.3, -0.7), Vector2(0.2, -0.5), 0.015, Palette.VOID))
			out.append(_part(_poly([-0.7, 0.75, -0.7, 0.6, 0.7, 0.6, 0.7, 0.75]), lit, line))
		_: # The Last Anvil: a vast anvil with horn, waist, a glowing seam and a hammer laid across it.
			out.append(_part(_poly([-0.35, 0.75, -0.25, 0.3, -0.18, 0.1, 0.18, 0.1, 0.25, 0.3, 0.35, 0.75]), dark, line))
			out.append(_part(_poly([-0.9, -0.1, -0.85, -0.3, 0.55, -0.3, 0.8, -0.2, 0.8, -0.05, 0.4, 0.1, -0.5, 0.1, -0.75, 0.02]), stone, line))
			out.append(_part(_poly([-0.9, -0.1, -0.85, -0.3, -0.55, -0.3, -0.5, 0.1, -0.75, 0.02]), lit))
			out.append(_part(_poly([0.1, 0.1, 0.4, 0.1, 0.8, -0.05, 0.8, -0.2, 0.55, -0.3, 0.1, -0.3]), dark.lightened(0.05)))
			out.append(_bar(Vector2(-0.6, -0.26), Vector2(0.5, -0.26), 0.03, glow))
			out.append(_bar(Vector2(-0.2, -0.1), Vector2(0.2, -0.1), 0.02, glow.darkened(0.25)))
			out.append(_part(_poly([-0.5, 0.75, -0.45, 0.62, 0.5, 0.62, 0.55, 0.75]), stone.darkened(0.1), line))
			out.append(_bar(Vector2(-0.2, -0.36), Vector2(0.5, -0.78), 0.04, dark.lightened(0.2)))
			out.append(_part(_poly([0.34, -0.9, 0.7, -0.68, 0.62, -0.52, 0.28, -0.74]), lit, line))
			out.append(_part(Shapes.ring(8, 0.05, 0.0, Vector2(0.48, -0.7)), glow))
	return out

## What keeps the nine Colossi from sharing a mark: a front emblem with region + 3 sides and as many rays.
static func _colossus_variant(region: int, world: Color, line: Color, glow: Color, stone: Color, dark: Color) -> Array:
	var out: Array = []
	var sides := region + 3
	out.append(_part(Shapes.ring(sides, 0.075, 0.0, Vector2(0, 0.62)), glow.darkened(0.1), line))
	for i in range(sides):
		var a := TAU * i / sides - PI / 2
		out.append(_bar(Vector2(0, 0.62) + Vector2.from_angle(a) * 0.09, Vector2(0, 0.62) + Vector2.from_angle(a) * 0.15, 0.015, glow))
	return out

## Around and on a Colossus: side braziers with flames, banners, cracks, lit seams, rubble and sparks.
static func _colossus_extras(region: int, world: Color, line: Color, glow: Color, stone: Color, dark: Color) -> Array:
	var out: Array = []
	var seed := region * 17 + 3
	for side in [-1.0, 1.0]:
		var x: float = side * 0.96
		out.append(_part(_poly([x - 0.06, 0.75, x - 0.04, 0.25, x + 0.04, 0.25, x + 0.06, 0.75]), stone.darkened(0.15), line))
		out.append(_part(_poly([x - 0.1, 0.25, x + 0.1, 0.25, x + 0.07, 0.15, x - 0.07, 0.15]), stone.lightened(0.1), line))
		out.append(_part(_poly([x - 0.06, 0.15, x, -0.04 - 0.04 * Shapes.noise(seed, int(side) + 5), x + 0.06, 0.15]), glow.darkened(0.15)))
		out.append(_part(_poly([x - 0.03, 0.15, x, 0.04, x + 0.03, 0.15]), Color.WHITE.darkened(0.25)))
		out.append(_bar(Vector2(x, -0.1), Vector2(x + side * 0.03, -0.22), 0.015, glow))
	# Cracks, lit seams and chips of rubble.
	for i in range(7):
		var at := Vector2(-0.7 + 1.4 * Shapes.noise(seed, i * 2), -0.5 + 1.2 * Shapes.noise(seed, i * 2 + 1))
		out.append(_bar(at, at + Vector2.from_angle(TAU * Shapes.noise(seed, i + 30)) * 0.08, 0.014, Palette.VOID))
	for i in range(4):
		var at := Vector2(-0.8 + 1.6 * Shapes.noise(seed, 50 + i), 0.78)
		out.append(_part(_poly([at.x - 0.05, 0.76, at.x + 0.05, 0.76, at.x + 0.02, 0.7, at.x - 0.03, 0.71]), stone.lightened(0.1 * i)))
	for i in range(6):
		var p := Vector2(-0.9 + 1.8 * Shapes.noise(seed, 70 + i), -1.0 + 1.3 * Shapes.noise(seed, 80 + i))
		out.append(_part(_poly([p.x, p.y - 0.04, p.x + 0.025, p.y, p.x, p.y + 0.04, p.x - 0.025, p.y]), glow.lightened(0.15)))
	out.append(_bar(Vector2(-0.8, 0.99), Vector2(0.8, 0.99), 0.03, world.darkened(0.2)))
	return out

static func _draw_parts(canvas: CanvasItem, list: Array, center: Vector2, radius: float) -> void:
	if radius <= 0.0:
		return
	canvas.draw_set_transform(center, 0.0, Vector2(radius, radius))
	for part in list:
		canvas.draw_polygon(part.points, Lit.tones(part.fill, part.shade))
		Hearthmark.draw(canvas, part.points, radius, Hearthmark.FORGED, part.fill)
		if part.line.a > 0.0:
			canvas.draw_polyline(part.loop, part.line, 1.5 / radius)
	canvas.draw_set_transform(Vector2.ZERO)

## A soft halo behind a figure, with a few rising sparks. Deterministic: no clock, no RNG.
static func _glow(canvas: CanvasItem, colour: Color, center: Vector2, radius: float, strength: float) -> void:
	Lit.halo(canvas, center, radius * 1.1, colour, strength)
	for i in range(7):
		var a := TAU * (i + 0.5) / 7.0
		var at := center + Vector2.from_angle(a) * radius * (0.7 + 0.25 * fmod(i * 0.37, 1.0))
		canvas.draw_circle(at, maxf(1.0, radius * 0.025), Color(colour.lightened(0.4), 0.7))

## Only hallowed Effigies and the Colossi glow, in their world's colour.
static func draw(canvas: CanvasItem, key: String, region: int, tier: int, center: Vector2, radius: float) -> void:
	if radius > 0.0 and tier >= 2:
		_glow(canvas, _world_color(region), center, radius, 0.55)
	_draw_parts(canvas, parts(key, region, tier), center, radius)

static func draw_colossus(canvas: CanvasItem, region: int, center: Vector2, radius: float) -> void:
	if radius > 0.0:
		_glow(canvas, _world_color(region), center, radius, 0.7)
	_draw_parts(canvas, colossus_parts(region), center, radius)

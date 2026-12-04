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
	if n < 0 and key.ends_with("_0"): # The Hollow's kinds are keyed with the region.
		n = order().find(key.trim_suffix("_0"))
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
	var back_at := out.size()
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
	var back := _back_layer(h, world, tier, body_fill)
	for i in range(back.size()):
		out.insert(back_at + i, back[i])
	out.append_array(_front_detail(key, h, world, tier, body_fill, look_held))
	out = _stance(out, key)
	out.append_array(_signature(key, h, tier, body_fill, glow))
	return out

## Each Effigy has its own stance: a lean and a width, from its key, so no two stand alike.
static func _stance(list: Array, key: String) -> Array:
	var hv := absi(key.trim_suffix("_0").hash())
	var lean := (float(hv % 9) - 4.0) * 0.02
	var wide := 0.92 + float((hv / 9) % 5) * 0.04
	var out: Array = []
	for p in list:
		var pts := PackedVector2Array()
		for v in p.points:
			pts.append(Vector2((v.x + (0.9 - v.y) * lean) * wide, v.y))
		var q := _part(pts, p.fill, p.line)
		out.append(q)
	return out

## The prop each Effigy carries, oversized and matched to what it does.
const PROPS := {
	"strike": "pick", "ore": "cart", "xp": "book", "cogs": "gear", "speed": "glass", "armour": "shield",
	"crew": "flag", "charge": "bolt", "refine": "flask", "stoker": "flame", "vent": "pipe", "scout": "post",
	"marker": "flag", "tuner": "fork", "damper": "bell", "cartographer": "compass", "flare": "flame",
	"capacitor": "coil", "caster": "star", "foreman": "flag", "oiler": "flask", "editor": "scroll",
	"archivist": "book", "warden": "shield", "finisher": "hammer", "kiln": "flame", "ember": "lantern",
	"smith": "hammer", "quench": "pipe", "pathfinder": "compass", "packer": "sack", "camp": "tent",
	"lookout": "eye", "resonator": "bell", "hush": "bell", "chorister": "fork", "seeker": "compass",
	"astronomer": "star", "phaser": "glass", "orrery": "orb", "gazer": "eye", "coil": "coil",
	"surger": "bolt", "arcist": "orb", "lineman": "pipe", "cogwright": "gear", "timer": "glass",
	"belt": "pipe", "tuner_g": "gear", "scribe": "book", "margin": "scroll", "proof": "eye",
	"binder": "key", "anvil": "anvil", "firstlight": "lantern", "heir": "key", "keeper": "star",
}

static func _signature(key: String, h: int, tier: int, body_fill: Color, glow: Color) -> Array:
	var kind: String = PROPS.get(key.trim_suffix("_0"), "pick")
	var side := -1.0 if (h / 2) % 2 == 0 else 1.0
	var metal := body_fill.lightened(0.22)
	var shade := body_fill.darkened(0.3)
	var at := Vector2(0.8 * side, 0.3)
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
	var scale := 1.25
	for p in list: # Shrink the prop until every corner is inside the unit disc's 1.15 margin.
		for v in p.points:
			while (at + v * scale).length() > 1.15 and scale > 0.5:
				scale -= 0.02
	var out: Array = []
	for p in list:
		var pts := PackedVector2Array()
		for v in p.points:
			pts.append(at + v * scale)
		out.append(_part(pts, p.fill, p.line))
	return out

## Behind the figure: a cape (or wings, or a standing slab) with folds, so the silhouette reads from afar.
static func _back_layer(h: int, world: Color, tier: int, body_fill: Color) -> Array:
	var cloth := body_fill.darkened(0.5)
	var out: Array = []
	match (h / 7) % 3:
		0: # Cape.
			out.append(_part(_poly([-0.42, -0.1, 0.42, -0.1, 0.62, 0.74, -0.62, 0.74]), cloth, Color.TRANSPARENT if tier == 0 else world.darkened(0.2)))
			for x in [-0.4, -0.2, 0.0, 0.2, 0.4]:
				out.append(_bar(Vector2(x * 0.5, -0.04), Vector2(x * 1.3, 0.72), 0.03, cloth.darkened(0.3)))
			out.append(_part(_poly([-0.62, 0.66, 0.62, 0.66, 0.62, 0.74, -0.62, 0.74]), cloth.lightened(0.12)))
		1: # Folded wings.
			out.append(_part(_poly([-0.3, -0.1, -0.86, -0.5, -0.8, 0.1, -0.5, 0.5, -0.3, 0.4]), cloth))
			out.append(_part(_poly([0.3, -0.1, 0.86, -0.5, 0.8, 0.1, 0.5, 0.5, 0.3, 0.4]), cloth.darkened(0.2)))
			for i in range(4):
				var y := -0.35 + i * 0.2
				out.append(_bar(Vector2(-0.34, -0.05 + i * 0.1), Vector2(-0.8, y), 0.025, cloth.lightened(0.14)))
				out.append(_bar(Vector2(0.34, -0.05 + i * 0.1), Vector2(0.8, y), 0.025, cloth.lightened(0.04)))
		_: # A standing slab behind, with a carved arch.
			out.append(_part(_poly([-0.5, 0.72, -0.5, -0.3, -0.25, -0.62, 0.25, -0.62, 0.5, -0.3, 0.5, 0.72]), cloth))
			out.append(_part(_poly([0.0, -0.62, 0.25, -0.62, 0.5, -0.3, 0.5, 0.72, 0.0, 0.72]), cloth.darkened(0.25)))
			out.append(_bar(Vector2(-0.38, 0.6), Vector2(-0.38, -0.25), 0.02, cloth.lightened(0.2)))
			out.append(_bar(Vector2(0.38, 0.6), Vector2(0.38, -0.25), 0.02, cloth.lightened(0.1)))
	return out

## In front of everything: hands, a brooch, rim light, chisel marks, cracks (more on cast, none on
## hallowed) and runes along the plinth. Scatter uses the art hash, never gameplay RNG.
static func _front_detail(key: String, h: int, world: Color, tier: int, body_fill: Color, look_held: int) -> Array:
	var out: Array = []
	var glow := GOLD if tier == 2 else world.lightened(0.35)
	var seed := h * 13 + 5
	# Hands: a fist at the held piece and an open hand on the other side.
	var fist := Vector2(0.5, 0.5) if look_held == 0 else (Vector2(-0.5, 0.2) if look_held == 1 else (Vector2(0.52, 0.16) if look_held == 2 else Vector2(-0.62, 0.3)))
	out.append(_part(Shapes.ring(6, 0.07, 0.0, fist), body_fill.lightened(0.2)))
	for i in range(3):
		out.append(_bar(fist + Vector2(-0.03 + i * 0.03, 0.03), fist + Vector2(-0.03 + i * 0.03, 0.09), 0.02, body_fill.darkened(0.2)))
	var open_hand := Vector2(-0.4, 0.5) if look_held != 1 and look_held != 3 else Vector2(0.4, 0.5)
	out.append(_part(Shapes.ring(5, 0.06, 0.0, open_hand), body_fill.lightened(0.14)))
	for i in range(4):
		out.append(_bar(open_hand + Vector2(-0.04 + i * 0.027, 0.02), open_hand + Vector2(-0.05 + i * 0.033, 0.1), 0.015, body_fill.darkened(0.1)))
	# Brooch at the throat.
	out.append(_part(Shapes.ring(6, 0.045, 0.0, Vector2(0, -0.07)), glow.darkened(0.1)))
	# Rim light: a bright thin edge down the left of the body and the plinth.
	out.append(_bar(Vector2(-0.36, -0.08), Vector2(-0.5, 0.7), 0.02, body_fill.lightened(0.45)))
	out.append(_bar(Vector2(-0.54, 0.74), Vector2(-0.54, 0.98), 0.015, body_fill.lightened(0.3)))
	# Chisel marks and cracks: many on cast iron, a few on tempered, none on hallowed.
	var count := 9 if tier == 0 else (4 if tier == 1 else 0)
	for i in range(count):
		var at := Vector2(-0.38 + 0.76 * Shapes.noise(seed, i * 3), -0.02 + 0.72 * Shapes.noise(seed, i * 3 + 1))
		var turn := TAU * Shapes.noise(seed, i * 3 + 2)
		out.append(_bar(at, at + Vector2.from_angle(turn) * (0.05 + 0.05 * Shapes.noise(seed, i + 40)), 0.012, body_fill.darkened(0.55)))
	if tier == 0: # One long crack across the plinth.
		out.append(_bar(Vector2(-0.4, 0.9), Vector2(-0.3, 0.97), 0.012, Palette.VOID))
	# Runes along the plinth: six small marks in the world's light, unique to the Effigy.
	for i in range(6):
		var on := Shapes.noise(seed, 60 + i) > 0.35
		var x := -0.5 + i * 0.2
		var c := glow if tier > 0 else IRON.lightened(0.05)
		if on:
			out.append(_bar(Vector2(x, 0.92), Vector2(x + 0.06, 0.96), 0.015, c))
			out.append(_bar(Vector2(x + 0.06, 0.92), Vector2(x, 0.96), 0.015, c))
		else:
			out.append(_bar(Vector2(x, 0.94), Vector2(x + 0.07, 0.94), 0.015, c))
	# Tempered and hallowed: a faint ring of light on the ground and sparks drifting up.
	if tier >= 1:
		out.append(_bar(Vector2(-0.66, 0.99), Vector2(0.66, 0.99), 0.03, glow.darkened(0.3)))
		for i in range(5):
			var p := Vector2(-0.8 + 1.6 * Shapes.noise(seed, 80 + i), -0.7 + 1.5 * Shapes.noise(seed, 90 + i))
			out.append(_part(_poly([p.x, p.y - 0.035, p.x + 0.02, p.y, p.x, p.y + 0.035, p.x - 0.02, p.y]), glow.lightened(0.15)))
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

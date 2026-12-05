extends RefCounted
# Code-drawn crops and provisions, in unit space. Each has its own outline, so
# they differ by shape and not only by colour. Art only.
const Palette = preload("res://art/palette.gd")
const Lit = preload("res://art/lit.gd")
const IDS: Array[String] = ["crop.embercap", "crop.ironroot", "crop.lampmoss", "crop.rimecap", "crop.sunthread", "item.meal", "item.tonic", "item.flask"]

static func parts(id: String) -> Array:
	match id:
		"crop.embercap":
			return _embercap()
		"crop.ironroot":
			return _ironroot()
		"crop.lampmoss":
			return _lampmoss()
		"crop.rimecap":
			return _rimecap()
		"crop.sunthread":
			return _sunthread()
		"item.meal":
			return _meal()
		"item.tonic":
			return _tonic()
		"item.flask":
			return _flask()
	return []

static func _part(points: PackedVector2Array, fill: Color, line: Color = Color.TRANSPARENT) -> Dictionary:
	var loop := points.duplicate()
	loop.append(points[0])
	return {"points": points, "loop": loop, "fill": fill, "line": line, "accent": false, "shade": Lit.shade(points)}

static func _poly(coords: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(0, coords.size(), 2):
		out.append(Vector2(coords[i], coords[i + 1]))
	return out

static func _oval(center: Vector2, rx: float, ry: float, sides: int = 10) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(sides):
		var angle := TAU * i / sides
		out.append(center + Vector2(cos(angle) * rx, sin(angle) * ry))
	return out

static func _bar(a: Vector2, b: Vector2, width: float) -> PackedVector2Array:
	var side := (b - a).orthogonal().normalized() * width * 0.5
	return PackedVector2Array([a - side, a + side, b + side, b - side])

# A squat mushroom: a broad dome over gills, shedding sparks.
static func _embercap() -> Array:
	var P := Palette
	var out: Array = [
		_part(_oval(Vector2(0, 0.86), 0.68, 0.12), P.SLATE),
		_part(_poly([-0.24, 0.05, 0.24, 0.05, 0.34, 0.84, -0.34, 0.84]), P.TEXT_DIM, P.TEXT),
		_part(_poly([-0.96, 0.08, -0.82, -0.34, -0.48, -0.62, 0, -0.72, 0.48, -0.62, 0.82, -0.34, 0.96, 0.08]), P.EMBER, P.AMBER),
		_part(_poly([-0.9, 0.08, 0.9, 0.08, 0.62, 0.26, -0.62, 0.26]), P.AMBER_DIM),
	]
	for i in range(7): # Gills.
		var x := -0.54 + 0.18 * i
		out.append(_part(_bar(Vector2(x, 0.1), Vector2(x * 0.82, 0.25), 0.035), P.VOID))
	for spot: Vector3 in [Vector3(-0.46, -0.24, 0.13), Vector3(0.06, -0.46, 0.1), Vector3(0.44, -0.18, 0.15), Vector3(-0.08, -0.12, 0.07)]:
		out.append(_part(_oval(Vector2(spot.x, spot.y), spot.z, spot.z * 0.72, 8), P.AMBER))
	for spark: Vector2 in [Vector2(-0.6, -0.82), Vector2(0.2, -0.96), Vector2(0.68, -0.74)]:
		out.append(_part(_poly([spark.x, spark.y - 0.12, spark.x + 0.06, spark.y, spark.x, spark.y + 0.12, spark.x - 0.06, spark.y]), P.AMBER))
	out.append(_part(_bar(Vector2(-0.1, 0.34), Vector2(-0.14, 0.78), 0.05), P.STONE))
	return out

# A knotted taproot under a leaf crown, banded like worked metal.
static func _ironroot() -> Array:
	var P := Palette
	var out: Array = [
		_part(_poly([-0.46, -0.34, 0.46, -0.34, 0.56, -0.04, 0.34, 0.12, 0.42, 0.34, 0.16, 0.56, 0.06, 1.0, -0.14, 0.62, -0.34, 0.4, -0.26, 0.2, -0.56, 0.02]), P.STONE, P.TEXT_DIM),
	]
	for root in [[Vector2(-0.4, 0.1), Vector2(-0.74, 0.36), Vector2(-0.82, 0.72)], [Vector2(0.38, 0.18), Vector2(0.7, 0.4), Vector2(0.9, 0.46)], [Vector2(-0.18, 0.46), Vector2(-0.42, 0.7), Vector2(-0.4, 0.92)]]:
		out.append(_part(_bar(root[0], root[1], 0.12), P.STONE_LIGHT))
		out.append(_part(_bar(root[1], root[2], 0.06), P.STONE_LIGHT))
	for band in [-0.2, 0.26]: # Bands with rivets.
		out.append(_part(_poly([-0.38, band, 0.36, band - 0.04, 0.35, band + 0.08, -0.37, band + 0.12]), P.NAVY, P.TEXT_DIM))
		for x in [-0.24, 0.0, 0.24]:
			out.append(_part(_oval(Vector2(x, band + 0.03), 0.045, 0.045, 6), P.TEXT))
	for leaf in [[-0.06, -0.34, -0.5, -0.62, -0.72, -0.94, -0.28, -0.76], [-0.08, -0.34, -0.1, -0.74, 0.04, -1.04, 0.14, -0.7], [0.08, -0.34, 0.34, -0.72, 0.76, -0.84, 0.46, -0.52]]:
		out.append(_part(_poly(leaf), P.TEAL_DIM, P.TEAL))
	out.append(_part(_bar(Vector2(-0.04, -0.4), Vector2(0.02, -0.9), 0.035), P.TEAL))
	return out

# A low cushion of moss holding lamps up on thin stalks.
static func _lampmoss() -> Array:
	var P := Palette
	var out: Array = [_part(_poly([-0.88, 0.78, -0.66, 0.6, 0.66, 0.6, 0.88, 0.78]), P.STONE, P.TEXT_DIM)]
	for stalk in [[Vector2(-0.46, 0.5), Vector2(-0.68, -0.1), Vector2(-0.56, -0.46)], [Vector2(0.02, 0.4), Vector2(0.1, -0.36), Vector2(-0.04, -0.72)], [Vector2(0.46, 0.5), Vector2(0.66, 0.02), Vector2(0.62, -0.26)]]:
		out.append(_part(_bar(stalk[0], stalk[1], 0.07), P.TEAL_DIM))
		out.append(_part(_bar(stalk[1], stalk[2], 0.055), P.TEAL_DIM))
		var tip: Vector2 = stalk[2]
		out.append(_part(_oval(tip, 0.21, 0.23), P.TEAL_DIM, P.TEAL))
		out.append(_part(_oval(tip, 0.12, 0.14), P.TEAL))
		out.append(_part(_oval(tip + Vector2(-0.04, -0.05), 0.045, 0.045, 6), P.TEXT))
		out.append(_part(_bar(tip + Vector2(-0.14, -0.2), tip + Vector2(0.14, -0.2), 0.06), P.SLATE))
	for tuft: Vector3 in [Vector3(-0.62, 0.62, 0.3), Vector3(0.6, 0.64, 0.32), Vector3(-0.2, 0.54, 0.36), Vector3(0.22, 0.58, 0.34)]:
		out.append(_part(_oval(Vector2(tuft.x, tuft.y), tuft.z, tuft.z * 0.6, 9), P.TEAL_DIM, P.TEAL))
		for i in range(3):
			out.append(_part(_oval(Vector2(tuft.x - 0.14 + 0.14 * i, tuft.y - 0.05 + 0.07 * (i % 2)), 0.04, 0.035, 5), P.TEAL))
	return out

# A tall pointed frost cap with icicles along the rim.
static func _rimecap() -> Array:
	var P := Palette
	var out: Array = [
		_part(_poly([-0.15, 0.12, 0.15, 0.12, 0.24, 0.86, -0.24, 0.86]), P.TEXT_DIM, P.TEXT),
		_part(_poly([0, -1.08, 0.3, -0.6, 0.5, -0.12, 0.76, 0.18, -0.76, 0.18, -0.5, -0.12, -0.3, -0.6]), P.VIOLET_DIM, P.VIOLET),
		_part(_poly([0, -1.08, 0.02, -0.5, -0.12, 0.16, -0.5, -0.12, -0.3, -0.6]), P.VIOLET, P.TEXT),
	]
	for i in range(6): # Icicles of uneven length.
		var x := -0.66 + 0.264 * i
		var drop: float = [0.28, 0.44, 0.22, 0.38, 0.26, 0.34][i]
		out.append(_part(_poly([x - 0.08, 0.17, x + 0.08, 0.17, x, 0.17 + drop]), P.TEXT, P.TEXT_DIM))
	for fleck: Vector2 in [Vector2(0.2, -0.4), Vector2(0.34, -0.02), Vector2(-0.2, -0.22), Vector2(0.08, -0.72)]:
		out.append(_part(_poly([fleck.x, fleck.y - 0.09, fleck.x + 0.055, fleck.y, fleck.x, fleck.y + 0.09, fleck.x - 0.055, fleck.y]), P.TEXT))
	for shard in [[-0.54, 0.9, -0.44, 0.46, -0.3, 0.9], [-0.74, 0.9, -0.69, 0.66, -0.58, 0.9], [0.34, 0.9, 0.54, 0.52, 0.64, 0.9]]:
		out.append(_part(_poly(shard), P.VIOLET, P.TEXT))
	out.append(_part(_bar(Vector2(-0.72, 0.9), Vector2(0.72, 0.9), 0.1), P.STONE))
	return out

# A sheaf of curved gold threads with seed heads, tied at the waist.
static func _sunthread() -> Array:
	var P := Palette
	var out: Array = []
	for i in range(7):
		var lean := (i - 3) / 3.0
		var waist := Vector2(lean * 0.1, 0.38)
		var bend := Vector2(lean * 0.44, -0.18)
		var tip := Vector2(lean * 0.74, -0.74 + 0.28 * lean * lean)
		out.append(_part(_bar(Vector2(lean * 0.42, 0.94), waist, 0.07), P.AMBER_DIM))
		out.append(_part(_bar(waist, bend, 0.065), P.AMBER_DIM))
		out.append(_part(_bar(bend, tip, 0.05), P.AMBER))
		var along := (tip - bend).normalized()
		var side := along.orthogonal() * 0.085
		out.append(_part(PackedVector2Array([tip - along * 0.1, tip + side + along * 0.04, tip + along * 0.24, tip - side + along * 0.04]), P.AMBER, P.TEXT))
	out.append(_part(_poly([-0.26, 0.28, 0.26, 0.28, 0.22, 0.5, -0.22, 0.5]), P.STONE_LIGHT, P.TEXT))
	for x in [-0.12, 0.12]:
		out.append(_part(_bar(Vector2(x, 0.29), Vector2(x, 0.49), 0.04), P.SLATE))
	out.append(_part(_poly([0.18, 0.42, 0.52, 0.62, 0.4, 0.72, 0.12, 0.48]), P.STONE_LIGHT))
	return out

# A full bowl under two curls of steam.
static func _meal() -> Array:
	var P := Palette
	var out: Array = [
		_part(_poly([-0.94, 0.02, 0.94, 0.02, 0.72, 0.5, 0.36, 0.74, -0.36, 0.74, -0.72, 0.5]), P.STONE, P.TEXT_DIM),
		_part(_poly([-0.34, 0.74, 0.34, 0.74, 0.42, 0.92, -0.42, 0.92]), P.STONE_LIGHT, P.TEXT_DIM),
		_part(_oval(Vector2(0, 0.02), 0.94, 0.22, 14), P.STONE_LIGHT, P.TEXT),
		_part(_oval(Vector2(0, 0.02), 0.78, 0.14, 14), P.AMBER_DIM),
	]
	for lump: Vector3 in [Vector3(-0.42, -0.04, 0.2), Vector3(0.02, -0.1, 0.24), Vector3(0.44, -0.03, 0.18)]:
		out.append(_part(_oval(Vector2(lump.x, lump.y), lump.z, lump.z * 0.55, 8), P.EMBER, P.AMBER))
	for x in [-0.28, 0.26]: # Steam.
		out.append(_part(_bar(Vector2(x, -0.3), Vector2(x - 0.12, -0.52), 0.08), P.TEXT_DIM))
		out.append(_part(_bar(Vector2(x - 0.12, -0.52), Vector2(x + 0.08, -0.76), 0.065), P.TEXT_DIM))
		out.append(_part(_bar(Vector2(x + 0.08, -0.76), Vector2(x, -0.96), 0.045), P.TEXT_DIM))
	out.append(_part(_bar(Vector2(-0.76, 0.3), Vector2(0.76, 0.3), 0.07), P.NAVY))
	for i in range(5):
		out.append(_part(_oval(Vector2(-0.52 + 0.26 * i, 0.3), 0.045, 0.045, 6), P.AMBER))
	return out

# A tall narrow vial, corked and half full.
static func _tonic() -> Array:
	var P := Palette
	var out: Array = [
		_part(_poly([-0.18, -0.62, 0.18, -0.62, 0.18, -0.34, 0.4, -0.08, 0.4, 0.78, 0.26, 0.96, -0.26, 0.96, -0.4, 0.78, -0.4, -0.08, -0.18, -0.34]), P.SLATE, P.TEXT_DIM),
		_part(_poly([-0.32, 0.14, 0.32, 0.14, 0.32, 0.76, 0.22, 0.88, -0.22, 0.88, -0.32, 0.76]), P.TEAL_DIM, P.TEAL),
		_part(_bar(Vector2(-0.32, 0.16), Vector2(0.32, 0.16), 0.07), P.TEAL),
		_part(_poly([-0.24, -0.76, 0.24, -0.76, 0.2, -0.6, -0.2, -0.6]), P.TEXT_DIM, P.TEXT),
		_part(_poly([-0.14, -0.98, 0.14, -0.98, 0.17, -0.76, -0.17, -0.76]), P.AMBER_DIM, P.AMBER),
		_part(_bar(Vector2(-0.25, -0.02), Vector2(-0.25, 0.66), 0.07), P.TEXT),
	]
	for bubble: Vector3 in [Vector3(0.12, 0.66, 0.08), Vector3(-0.04, 0.46, 0.055), Vector3(0.18, 0.34, 0.045)]:
		out.append(_part(_oval(Vector2(bubble.x, bubble.y), bubble.z, bubble.z, 7), P.TEAL))
	for y in [-0.3, -0.18]: # Twine at the neck.
		out.append(_part(_bar(Vector2(-0.26, y), Vector2(0.26, y + 0.03), 0.045), P.STONE_LIGHT))
	return out

# A round-bellied flask in a leather sling.
static func _flask() -> Array:
	var P := Palette
	var out: Array = [
		_part(_oval(Vector2(0, 0.24), 0.74, 0.7, 16), P.SLATE, P.TEXT_DIM),
		_part(_poly([-0.62, 0.22, 0.62, 0.22, 0.52, 0.58, 0.26, 0.8, -0.26, 0.8, -0.52, 0.58]), P.VIOLET_DIM, P.VIOLET),
		_part(_poly([-0.18, -0.74, 0.18, -0.74, 0.2, -0.4, -0.2, -0.4]), P.SLATE, P.TEXT_DIM),
		_part(_poly([-0.28, -0.86, 0.28, -0.86, 0.24, -0.72, -0.24, -0.72]), P.STONE_LIGHT, P.TEXT),
		_part(_oval(Vector2(0, -0.96), 0.14, 0.12, 8), P.VIOLET, P.TEXT),
		_part(_poly([-0.74, 0.14, 0.74, 0.14, 0.74, 0.34, -0.74, 0.34]), P.STONE, P.TEXT_DIM),
		_part(_poly([-0.14, 0.04, 0.14, 0.04, 0.14, 0.44, -0.14, 0.44]), P.STONE_LIGHT, P.TEXT),
		_part(_poly([0, 0.12, 0.08, 0.24, 0, 0.36, -0.08, 0.24]), P.AMBER, P.TEXT),
		_part(_bar(Vector2(-0.5, -0.06), Vector2(-0.3, -0.28), 0.07), P.TEXT),
	]
	for side in [-1.0, 1.0]:
		out.append(_part(_bar(Vector2(0.2 * side, -0.6), Vector2(0.68 * side, 0.14), 0.06), P.STONE_LIGHT))
		out.append(_part(_oval(Vector2(0.62 * side, 0.24), 0.045, 0.045, 6), P.TEXT))
	return out

extends RefCounted
## Material identity, shared by mine rocks and inventory icons. Unit-space
## polygons only; no scene state or gameplay RNG. A specimen varies its facets,
## while the material's silhouette and mineral structure stay recognizable.
const Palette = preload("res://art/palette.gd")
const Materials = preload("res://content/materials.gd")
const IDS: Array[String] = ["ore.cinderite", "ore.mossiron", "ore.palecopper", "ore.gloomsilver", "ore.rustvein", "ore.duskcobalt", "ore.boneglass", "ore.emberquartz", "ore.voidtin", "ore.hollowgold"]

static func id_for(tier: int) -> String:
	return "ore." + Materials.ORES[tier].to_lower()

static func _poly(coords: Array) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in range(0, coords.size(), 2):
		points.append(Vector2(coords[i], coords[i + 1]))
	return points

static func _part(points: PackedVector2Array, fill: Color, line: Color = Color.TRANSPARENT) -> Dictionary:
	var loop := points.duplicate()
	loop.append(points[0])
	return {"points": points, "loop": loop, "fill": fill, "line": line, "accent": false}

static func _face(out: Array, coords: Array, fill: Color, line: Color = Color.TRANSPARENT) -> void:
	out.append(_part(_poly(coords), fill, line))

static func _ring(center: Vector2, radius: Vector2, sides: int, turn: float = 0.0) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in range(sides):
		points.append(center + Vector2.from_angle(turn + TAU * i / sides) * radius)
	return points

static func _crystal(out: Array, at: Vector2, height: float, width: float, turn: float, color: Color) -> void:
	var shape := _poly([0,-1, width,-0.5, width,0.45, 0,0.65, -width,0.4, -width,-0.5])
	for i in range(shape.size()):
		shape[i] = at + shape[i].rotated(turn) * height
	out.append(_part(shape, color.darkened(0.25), color.lightened(0.2)))
	var face := _poly([0,-1, 0,0.65, -width,0.4, -width,-0.5])
	for i in range(face.size()):
		face[i] = at + face[i].rotated(turn) * height
	out.append(_part(face, color))
	# Extra facets: a deep right plane and a bright upper-left sliver, so the
	# gem reads as cut stone lit from the upper left.
	var right := _poly([0,-1, width,-0.5, width,0.45, 0,0.65])
	for i in range(right.size()):
		right[i] = at + right[i].rotated(turn) * height
	out.append(_part(right, color.darkened(0.42)))
	var glint := _poly([0,-1, -width * 0.55,-0.72, -width * 0.3,-0.05, 0,-0.2])
	for i in range(glint.size()):
		glint[i] = at + glint[i].rotated(turn) * height
	out.append(_part(glint, color.lightened(0.32)))

# The shapes a rock can take besides its tier's own boulder: spire, slab, twin peaks,
# overhang and leaning wedge. Each is [outline, shaded plane, mark offset, mark scale];
# the offset and scale seat the mineral on the new stone.
const FORMS: Array = [
	[[-0.55,0.82, -0.7,0.12, -0.38,-0.46, -0.13,-1.12, 0.13,-0.68, 0.36,-0.9, 0.64,-0.08, 0.73,0.82], [0.13,-0.68, 0.36,-0.9, 0.64,-0.08, 0.73,0.82, 0.3,0.82], Vector2(0.0,0.2), Vector2(0.62,0.82)],
	[[-1.13,0.28, -0.99,-0.12, -0.45,-0.34, 0.2,-0.22, 0.9,-0.36, 1.13,0.06, 0.98,0.7, -0.9,0.8], [0.9,-0.36, 1.13,0.06, 0.98,0.7, -0.9,0.8, -0.75,0.54, 0.7,0.4], Vector2(0.0,0.24), Vector2(0.96,0.62)],
	[[-1.06,0.42, -0.9,-0.42, -0.52,-0.74, -0.16,-0.36, -0.02,0.0, 0.18,-0.4, 0.58,-0.99, 0.95,-0.42, 1.06,0.46, 0.55,0.8, -0.6,0.82], [0.58,-0.99, 0.95,-0.42, 1.06,0.46, 0.55,0.8, 0.38,0.2], Vector2(0.0,0.3), Vector2(0.9,0.6)],
	[[-0.48,0.84, -0.38,0.28, -1.03,0.08, -0.99,-0.52, -0.42,-0.88, 0.44,-0.82, 1.09,-0.36, 0.94,0.1, 0.4,0.25, 0.54,0.84], [-1.03,0.08, -0.38,0.28, 0.4,0.25, 0.94,0.1, 1.09,-0.36, 0.5,0.0, -0.45,0.03], Vector2(0.0,-0.28), Vector2(0.9,0.66)],
	[[-0.92,0.8, -0.82,0.32, 0.32,-0.97, 0.78,-0.9, 0.7,-0.2, 1.04,0.4, 0.8,0.82], [0.78,-0.9, 0.7,-0.2, 1.04,0.4, 0.8,0.82, 0.36,0.82, 0.46,-0.3], Vector2(0.14,0.14), Vector2(0.66,0.74)],
]

## Which shape a specimen takes: 0 is the tier's own boulder, which the icons use.
static func form_of(specimen: int) -> int:
	return posmod(specimen, FORMS.size() + 1)

static func _fit(part: Dictionary, form: int) -> void:
	if form > 0:
		for i in range(part.points.size()):
			part.points[i] = part.points[i] * (FORMS[form - 1][3] as Vector2) + (FORMS[form - 1][2] as Vector2)

## How a specimen's mineral sits in its stone, so rocks of one floor do not repeat each other: one
## cluster, or a pair with a smaller one beside it, mirrored, tipped, sized and moved. Specimen 0
## keeps the tier's own arrangement, which the icons use.
static func _arrange(out: Array, first: int, specimen: int) -> void:
	if specimen == 0:
		return
	var flip := -1.0 if _mix(specimen, 3) < 0.5 else 1.0
	var turn := (_mix(specimen, 4) - 0.5) * 0.8
	var shift := Vector2(_mix(specimen, 6) - 0.5, _mix(specimen, 7) - 0.5) * Vector2(0.3, 0.22)
	var mineral := out.slice(first)
	if _mix(specimen, 8) < 0.5:
		var size := 0.82 + 0.28 * _mix(specimen, 5)
		for part in mineral:
			_move(part, flip, turn, size, shift)
		return
	var side := -1.0 if _mix(specimen, 9) < 0.5 else 1.0
	var small: Array = []
	for part in mineral:
		var copy: Dictionary = part.duplicate()
		_move(copy, -flip, -turn * 1.5, 0.46, shift + Vector2(0.43 * side, 0.2))
		small.append(copy)
		_move(part, flip, turn, 0.68, shift + Vector2(-0.22 * side, -0.1))
	out.append_array(small)

static func _move(part: Dictionary, flip: float, turn: float, size: float, shift: Vector2) -> void:
	var points := PackedVector2Array()
	for point in part.points:
		points.append(Vector2(point.x * flip, point.y).rotated(turn) * size + shift)
	part.points = points

static func parts(id: String, specimen: int = 0) -> Array:
	var tier := IDS.find(id)
	if tier < 0:
		return study(id, specimen)
	var c: Color = Palette.ORES[tier]
	var edge := Palette.STONE_LIGHT.lightened(0.18)
	var out: Array = []
	match tier:
		0: # Cinderite: a broken coal cluster, broad orange fissures.
			_face(out, [-0.94,0.2,-0.8,-0.48,-0.32,-0.84,0.12,-0.68,0.42,-0.88,0.9,-0.32,0.96,0.28,0.48,0.76,-0.35,0.85], Color("29282b"), edge)
			_face(out, [-0.8,-0.48,-0.32,-0.84,0.12,-0.68,-0.08,-0.06,-0.6,0.12], Color("51494a"))
			# Thin, branching fissures that leave the facets showing; they never cross.
			_face(out, [-0.52,-0.62,-0.4,-0.66,-0.22,-0.2,-0.12,0.0,-0.02,0.5,0.1,0.68,-0.02,0.72,-0.2,0.55,-0.26,0.05,-0.38,-0.25], c)
			_face(out, [-0.14,0.02,0.2,-0.18,0.66,-0.3,0.7,-0.18,0.24,-0.04,-0.06,0.16], c.darkened(0.1))
			_face(out, [-0.7,0.3,-0.45,0.2,-0.4,0.3,-0.68,0.42], c.darkened(0.2))
		1: # Mossiron: squat iron with rounded, overlapping moss scales.
			_face(out, [-0.98,-0.12,-0.67,-0.65,0.04,-0.67,0.74,-0.43,0.98,0.22,0.54,0.65,-0.5,0.67], Color("474a3e"), edge)
			for i in range(5):
				var at := Vector2(-0.58 + i * 0.26, -0.26 + sin(i * 1.7) * 0.19)
				out.append(_part(_ring(at, Vector2(0.28,0.22), 7, i * 0.5), c.darkened(0.12 + 0.07 * (i % 3)), c.lightened(0.1)))
			_face(out, [-0.63,0.45,-0.48,0.03,-0.36,0.02,-0.43,0.48], c.darkened(0.15))
		2: # Palecopper: stepped horizontal metallic plates, no crystal spikes.
			_face(out, [-0.97,-0.29,-0.62,-0.65,0.52,-0.65,0.95,-0.22,0.77,0.57,-0.55,0.74,-0.94,0.37], c.darkened(0.58), edge)
			for i in range(3):
				var y := -0.43 + i * 0.33
				_face(out, [-0.7,y,0.45-i*0.12,y-0.07,0.72,y+0.12,-0.57,y+0.25,-0.83,y+0.1], c.darkened(0.16 * i), c.lightened(0.2))
		3: # Gloomsilver: long spear-shaped silver blades.
			_face(out, [-0.83,0.54,-0.76,-0.03,-0.29,-0.35,0.51,-0.12,0.83,0.52,0.35,0.83,-0.46,0.78], Color("454853"), edge)
			for i in range(3):
				_crystal(out, Vector2(-0.42 + i * 0.4, 0.13), 0.68 if i == 1 else 0.5, 0.2, (i-1)*0.42, c)
		4: # Rustvein: a broad ochre slab crossed by jagged branching bands.
			_face(out, [-0.96,-0.42,-0.4,-0.78,0.71,-0.54,0.98,0.26,0.39,0.79,-0.77,0.56], Color("675044"), edge)
			_face(out, [-0.75,-0.38,-0.35,-0.21,-0.05,-0.49,0.21,-0.45,-0.13,0.03,0.66,0.4,0.49,0.56,-0.28,0.2,-0.52,0.55,-0.71,0.42,-0.44,0.01,-0.85,-0.12], c)
			_face(out, [-0.14,0.05,0.46,-0.29,0.64,-0.19,0.07,0.24], c.lightened(0.23))
		5: # Duskcobalt: dark lobed host with angular blue nodules.
			_face(out, [-0.93,0.14,-0.87,-0.42,-0.5,-0.63,-0.15,-0.49,0.18,-0.77,0.66,-0.57,0.91,-0.07,0.8,0.52,0.27,0.77,-0.35,0.67], Color("30394d"), edge)
			for i in range(4):
				var at := Vector2(-0.5 + (i%2)*0.8, -0.28 + (i/2)*0.69)
				out.append(_part(_ring(at, Vector2(0.3,0.26), 5, 0.2+i*0.6), c.darkened(0.24), c.lightened(0.16)))
				out.append(_part(_ring(at+Vector2(-0.05,-0.05), Vector2(0.13,0.11), 4), c))
		6: # Boneglass: pale translucent-looking broken fans, opaque flat faces.
			_face(out, [-0.82,0.54,-0.53,-0.21,0.13,-0.37,0.86,0.45,0.43,0.8,-0.43,0.74], Color("55534e"), edge)
			_face(out, [-0.48,0.47,-0.91,-0.42,-0.43,-0.7,-0.1,0.43], c.darkened(0.22), c)
			_face(out, [-0.08,0.55,-0.32,-0.89,0.14,-0.74,0.3,0.4], c, c.lightened(0.15))
			_face(out, [0.17,0.55,0.45,-0.66,0.87,-0.36,0.61,0.57], c.darkened(0.15), c)
			_face(out, [-0.24,-0.64,-0.12,-0.59,0.05,0.3,-0.07,0.24], Color("fff8e5"))
		7: # Emberquartz: thick hexagonal points, unlike thin silver blades.
			_face(out, [-0.88,0.44,-0.55,-0.19,0.43,-0.15,0.9,0.47,0.46,0.82,-0.51,0.76], Color("514044"), edge)
			_crystal(out, Vector2(-0.45,0.16), 0.55, 0.4, -0.42, c.darkened(0.12))
			_crystal(out, Vector2(0.0,0.02), 0.85, 0.38, 0.05, c)
			_crystal(out, Vector2(0.51,0.25), 0.48, 0.4, 0.5, c.lightened(0.16))
		8: # Voidtin: a pierced, pale metal crust with dark concentric cavities.
			_face(out, [-0.9,-0.3,-0.52,-0.8,0.09,-0.71,0.65,-0.56,0.92,0.08,0.64,0.7,-0.04,0.81,-0.75,0.5], Color("76707e"), edge)
			for i in range(3):
				var at := Vector2(-0.43+i*0.42, -0.16 + (0.38 if i==1 else 0.0))
				out.append(_part(_ring(at, Vector2(0.29,0.32), 8, 0.15), c, c.lightened(0.16)))
				out.append(_part(_ring(at, Vector2(0.17,0.2), 7, 0.15), Palette.VOID))
		9: # Hollowgold: a rounded dark boulder threaded by a branching gold web.
			_face(out, [-0.95,-0.12,-0.7,-0.66,-0.14,-0.8,0.64,-0.57,0.96,0.13,0.6,0.68,-0.1,0.84,-0.79,0.51], Color("504437"), edge)
			_face(out, [-0.72,-0.5,-0.58,-0.56,-0.1,-0.13,0.32,-0.59,0.46,-0.5,0.12,-0.04,0.78,0.15,0.72,0.31,0.05,0.15,-0.08,0.69,-0.25,0.66,-0.19,0.12,-0.73,0.31,-0.78,0.14,-0.29,-0.04], c, c.lightened(0.15))
			out.append(_part(_ring(Vector2(0.46,0.46), Vector2(0.2,0.13), 5), c))
	# Cinderite's second face shades its stone, so it stays where the stone is.
	_arrange(out, 2 if tier == 0 else 1, specimen)
	var form := form_of(specimen)
	if form > 0:
		for i in range(1, out.size()):
			_fit(out[i], form)
		var host := _part(_poly(FORMS[form - 1][0]), out[0].fill, edge)
		out[0] = host
		out.insert(1, _part(_poly(FORMS[form - 1][1]), host.fill.darkened(0.22)))
	_detail(out, tier, c, specimen)
	for part in out:
		for i in range(part.points.size()):
			if part.points[i].length() > 1.15:
				part.points[i] = part.points[i].normalized() * 1.15
		part.loop = part.points.duplicate()
		part.loop.append(part.points[0])
	# Small stable facet chips vary the specimen without replacing its identity.
	var chip := _ring(Vector2(-0.37 + _noise(specimen,1)*0.2,0.45), Vector2(0.07,0.04), 3, _noise(specimen,2))
	out.append(_part(chip, c.lightened(0.2)))
	return out

static func _bar(a: Vector2, b: Vector2, width: float, fill: Color) -> Dictionary:
	var across := (b - a).orthogonal().normalized() * width * 0.5
	return _part(PackedVector2Array([a - across, b - across, b + across, a + across]), fill)

static func _spark(at: Vector2, size: float, fill: Color) -> Dictionary:
	return _part(PackedVector2Array([at + Vector2(0, -size), at + Vector2(size * 0.35, 0), at + Vector2(0, size), at + Vector2(-size * 0.35, 0)]), fill)

## A second layer of detail over every ore: a ground shadow, a bright rim along the lit edge, hairline
## cracks and glints placed by the specimen, and a few marks that belong to that mineral alone.
static func _detail(out: Array, tier: int, c: Color, specimen: int) -> void:
	var dark := Color(0, 0, 0, 0.35)
	var n := func(i: int) -> float: return _noise(specimen, 10 + i)
	# Ground shadow and gravel chips along the base.
	out.insert(1, _part(_ring(Vector2(0.0, 0.84), Vector2(0.92, 0.1), 9), dark))
	for i in range(4):
		var x: float = -0.8 + 1.6 * n.call(i)
		out.append(_part(_poly([x - 0.05, 0.86, x + 0.05, 0.86, x + 0.02, 0.8, x - 0.03, 0.81]), Palette.STONE_LIGHT.darkened(0.15 * i)))
	# Rim light down the upper left of the stone.
	var form := form_of(specimen)
	if form == 0:
		out.append(_bar(Vector2(-0.9, 0.1), Vector2(-0.62, -0.6), 0.035, Palette.STONE_LIGHT.lightened(0.35)))
		out.append(_bar(Vector2(-0.62, -0.6), Vector2(-0.1, -0.78), 0.03, Palette.STONE_LIGHT.lightened(0.25)))
	else:
		# The same rim, along whichever edges of this shape face the light.
		var stone: PackedVector2Array = out[0].points
		for i in range(stone.size()):
			var a := stone[i]
			var b := stone[(i + 1) % stone.size()]
			var outward := (b - a).orthogonal().normalized()
			if Geometry2D.is_point_in_polygon((a + b) / 2.0 + outward * 0.02, stone):
				outward = -outward
			if outward.dot(Vector2(-0.6, -0.8)) > 0.55:
				out.append(_bar(a.lerp(b, 0.08) - outward * 0.04, a.lerp(b, 0.92) - outward * 0.04, 0.032, Palette.STONE_LIGHT.lightened(0.3)))
	var marks := out.size() # Everything from here on is seated on the shape.
	# Hairline cracks.
	for i in range(5):
		var at := Vector2(-0.7 + 1.4 * n.call(i + 4), -0.5 + 1.0 * n.call(i + 9))
		out.append(_bar(at, at + Vector2.from_angle(TAU * n.call(i + 14)) * (0.1 + 0.1 * n.call(i + 19)), 0.018, Color(0, 0, 0, 0.45)))
	match tier:
		0: # Embers: glowing seams, a few floating sparks and ash flecks.
			for i in range(3):
				var at := Vector2(-0.4 + 0.4 * i, -0.2 + 0.2 * n.call(i + 24))
				out.append(_bar(at, at + Vector2(0.14, 0.2), 0.03, c.lightened(0.3)))
			for i in range(4):
				out.append(_spark(Vector2(-0.7 + 1.4 * n.call(i + 28), -0.95 + 0.35 * n.call(i + 32)), 0.05, c.lightened(0.45)))
		1: # Moss: tufts and fine hairs on the scales.
			for i in range(6):
				var at := Vector2(-0.7 + 1.4 * n.call(i + 24), -0.55 + 0.4 * n.call(i + 30))
				for k in range(3):
					out.append(_bar(at, at + Vector2(-0.04 + 0.04 * k, -0.1), 0.015, c.lightened(0.2)))
		2: # Copper: rivet dots on each plate and a green patina streak.
			for i in range(3):
				for x in [-0.6, 0.55 - i * 0.1]:
					out.append(_part(_ring(Vector2(x, -0.43 + i * 0.33 + 0.03), Vector2(0.03, 0.03), 5), c.lightened(0.35)))
			out.append(_bar(Vector2(0.3, -0.5), Vector2(0.38, 0.5), 0.05, Color("4f8f78")))
		3: # Silver: a bright line along each blade and tiny star glints.
			for i in range(3):
				out.append(_bar(Vector2(-0.42 + i * 0.4, 0.5), Vector2(-0.42 + i * 0.4 + (i - 1) * 0.1, -0.2 - (0.1 if i == 1 else 0.0)), 0.02, Color.WHITE.darkened(0.15)))
			out.append(_spark(Vector2(0.1, -0.45), 0.09, Color.WHITE))
		4: # Rust: flaking scale, a dripping stain and branching hairlines.
			for i in range(4):
				var x := -0.55 + i * 0.3
				out.append(_part(_poly([x, 0.5, x + 0.12, 0.5, x + 0.06, 0.5 + 0.08 + 0.1 * n.call(i + 24)]), c.darkened(0.3)))
			out.append(_bar(Vector2(0.4, -0.2), Vector2(0.44, 0.35), 0.04, c.darkened(0.45)))
		5: # Cobalt: glints on each nodule and a fine blue frost along the base.
			for i in range(4):
				out.append(_spark(Vector2(-0.55 + (i % 2) * 0.8, -0.33 + (i / 2) * 0.69), 0.05, c.lightened(0.55)))
			out.append(_bar(Vector2(-0.8, 0.62), Vector2(0.75, 0.66), 0.03, c.darkened(0.2)))
		6: # Boneglass: fine growth lines across each fan and a white core flash.
			for i in range(5):
				out.append(_bar(Vector2(-0.6 + i * 0.3, 0.5), Vector2(-0.55 + i * 0.28, -0.5), 0.012, Color("fff8e5")))
			out.append(_spark(Vector2(0.0, -0.1), 0.12, Color.WHITE))
		7: # Emberquartz: internal glow at each point and a warm haze at the base.
			out.append(_part(_ring(Vector2(0.0, 0.3), Vector2(0.55, 0.14), 8), c.darkened(0.5).lerp(Color(1, 0.5, 0.3), 0.2)))
			for x in [-0.45, 0.0, 0.5]:
				out.append(_spark(Vector2(x, -0.05), 0.07, c.lightened(0.6)))
		8: # Voidtin: a pale lip round each cavity and drifting motes inside.
			for i in range(3):
				var at := Vector2(-0.43 + i * 0.42, -0.16 + (0.38 if i == 1 else 0.0))
				out.append(_bar(at + Vector2(-0.14, -0.2), at + Vector2(0.14, -0.2), 0.02, c.lightened(0.5)))
				out.append(_spark(at, 0.04, c.lightened(0.4)))
		9: # Hollowgold: tiny gold leaf flecks off the web and a warm shine.
			for i in range(7):
				out.append(_spark(Vector2(-0.8 + 1.6 * n.call(i + 24), -0.7 + 1.3 * n.call(i + 30)), 0.045, c.lightened(0.45)))
			out.append(_bar(Vector2(-0.55, -0.5), Vector2(0.2, -0.62), 0.03, c.lightened(0.5)))
	for i in range(marks, out.size()):
		_fit(out[i], form)

## Like _noise, but unrelated between neighbouring specimens, for choices that must not march in step.
static func _mix(key: int, salt: int) -> float:
	var n := (key * 374761393 + salt * 668265263) & 0x7fffffff
	n = ((n ^ (n >> 13)) * 1274126177) & 0x7fffffff
	return float((n ^ (n >> 16)) % 997) / 996.0

static func _noise(key: int, salt: int) -> float:
	var n := ((key * 374761393 + salt * 668265263) & 0x7fffffff)
	return float(n % 997) / 996.0

## Future materials use their own stable identity, never tier % 10. These are
## visual studies until named material content exists; they unlock nothing.
## The full key controls the outline, crystal arrangement and ore seam paths.
static func study(identity: String, specimen: int = 0) -> Array:
	var bytes := identity.sha256_buffer()
	var tone := Color.from_hsv(float(bytes[0])/255.0,0.28+float(bytes[1])/600.0,0.62+float(bytes[2])/900.0)
	var out: Array = []
	var sides := 7 + bytes[3] % 6
	var outline := PackedVector2Array()
	for i in range(sides):
		var angle := TAU * i / sides
		var reach := 0.67 + float(bytes[(i+4)%32])/1000.0
		outline.append(Vector2.from_angle(angle)*Vector2(reach,reach*(0.78+float(bytes[18])/1200.0)))
	out.append(_part(outline, tone.darkened(0.66), Palette.STONE_LIGHT.lightened(0.12)))
	# Individual facets cover the outline, creating a material-specific topology.
	var hub := Vector2(float(bytes[19])-128.0,float(bytes[20])-128.0)/900.0
	for i in range(sides):
		out.append(_part(PackedVector2Array([outline[i],outline[(i+1)%sides],hub]),tone.darkened(0.42+float(bytes[(i+21)%32])/900.0)))
	var count := 2 + bytes[21]%4
	var family := bytes[22]%12
	# Large structural differences, not a repeated stone with a tiny coloured gem.
	# Each identity also controls proportions, spacing, lean and facet topology.
	if family >= 4:
		out.clear()
		var width := 0.68+float(bytes[23])/1100.0
		var height := 0.62+float(bytes[24])/1000.0
		match family:
			4: # Upright crown, with independently leaning pillars.
				for i in range(count+1):
					var at := Vector2(lerpf(-width*0.65,width*0.65,float(i)/count),0.28)
					_crystal(out,at,height*(0.6+float(bytes[i+8])/700.0),0.23+float(bytes[i+12])/1800.0,(float(bytes[i+16])-128.0)/500.0,tone.darkened(i*0.04))
			5: # A fan of mineral blades, broad silhouette open at the top.
				for i in range(count+2):
					var turn := lerpf(-1.0,1.0,float(i)/(count+1))
					_crystal(out,Vector2(0,0.36),height,0.12+float(bytes[i+8])/2400.0,turn,tone.darkened(i*0.05))
			6: # Layered, offset tablets.
				for i in range(count+1):
					var y := -height*0.65+float(i)*height*1.2/count
					var x := (float(bytes[i+8])-128.0)/1000.0
					_face(out,[x-width,y,x-width*0.5,y-0.18,x+width*0.65,y-0.15,x+width,y+0.12,x+width*0.4,y+0.3,x-width*0.8,y+0.26],tone.darkened(0.1+0.07*i),tone.lightened(0.2))
			7: # Porous ore: linked nodules, each with a deep central pore.
				for i in range(count+2):
					var turn := TAU*i/(count+2)
					var at := Vector2.from_angle(turn)*Vector2(width*0.55,height*0.48)
					out.append(_part(_ring(at,Vector2(0.32,0.28),5+bytes[i+8]%4,turn),tone.darkened(float(i)/20.0),tone.lightened(0.2)))
					out.append(_part(_ring(at,Vector2(0.14,0.12),5,turn),Palette.VOID))
			8: # Jagged mineral sunburst with asymmetric arms.
				var star := PackedVector2Array()
				var points := 5+bytes[25]%5
				for i in range(points*2):
					var reach := (0.38 if i%2 else 0.75+float(bytes[(i+8)%32])/1500.0)
					star.append(Vector2.from_angle(TAU*i/(points*2))*Vector2(reach*width,reach*height))
				out.append(_part(star,tone.darkened(0.23),tone.lightened(0.2)))
				out.append(_part(_ring(hub,Vector2(0.25,0.23),5),tone))
			9: # Branching antler mineral; broad voids between the fingers.
				for i in range(count+1):
					var x := lerpf(-width*0.7,width*0.7,float(i)/count)
					var top := -height*(0.45+float(bytes[i+8])/550.0)
					_face(out,[-0.12,0.72,x-0.12,top+0.12,x,top,x+0.14,top+0.08,0.15,0.7],tone.darkened(i*0.06),tone.lightened(0.15))
			10: # Separated, broad glass plates tilted across a dark core.
				out.append(_part(_ring(Vector2(0,0.1),Vector2(width*0.66,height*0.62),7),tone.darkened(0.6)))
				for i in range(count+1):
					var x := lerpf(-width*0.6,width*0.5,float(i)/count)
					var lean := (float(bytes[i+8])-128.0)/600.0
					_face(out,[x-0.16,0.63,x-0.25+lean,-height*0.8,x+0.1+lean,-height,x+0.24,0.4],tone.darkened(float(i)/18.0),tone.lightened(0.25))
			11: # A hollow geode cut open, irregular contrasting rim and teeth.
				out.append(_part(outline,tone.darkened(0.35),tone.lightened(0.15)))
				out.append(_part(_ring(hub,Vector2(width*0.56,height*0.55),7+bytes[25]%4,0.2),Palette.VOID))
				for i in range(count+2):
					var turn := TAU*i/(count+2)
					var at := hub+Vector2.from_angle(turn)*Vector2(width*0.52,height*0.5)
					_crystal(out,at,0.24+float(bytes[i+8])/1800.0,0.32,turn-PI/2,tone)
		return out
	for i in range(count):
		var at := Vector2(float(bytes[(i*3+5)%32])-128.0,float(bytes[(i*3+6)%32])-128.0)/310.0
		var turn := float(bytes[(i*3+7)%32])/255.0*TAU
		match bytes[22]%4:
			0: _crystal(out,at,0.28+float(bytes[i+8])/900.0,0.2+float(bytes[i+12])/700.0,turn,tone)
			1:
				out.append(_part(_ring(at,Vector2(0.17+float(bytes[i+8])/2200.0,0.13),4+bytes[i+12]%4,turn),tone,tone.lightened(0.2)))
			2:
				var end := at+Vector2.from_angle(turn)*0.27
				var across := Vector2.from_angle(turn+PI/2)*0.07
				out.append(_part(PackedVector2Array([at-across,end-across,end+across,at+across]),tone,tone.lightened(0.2)))
			3:
				out.append(_part(_ring(at,Vector2(0.22,0.2),8,turn),tone))
				out.append(_part(_ring(at,Vector2(0.12,0.11),6,turn),Palette.VOID))
	out.append(_part(_ring(hub+Vector2(_noise(specimen,1)*0.1,0.26),Vector2(0.04,0.035),3),tone.lightened(0.25)))
	return out

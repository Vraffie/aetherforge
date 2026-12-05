extends RefCounted
## One creature for each Bastion threat, told apart by outline first and colour
## second. Unit-space polygons that face +X; no scene state or gameplay RNG.
## Up to MAX_ENEMIES of these are redrawn together, so each stays a handful of
## plates and only the body carries an outline.
const Palette = preload("res://art/palette.gd")
const IDS: Array[String] = ["enemy.normal", "enemy.elite", "enemy.boss", "enemy.skitter", "enemy.carapace", "enemy.veiler", "enemy.brood", "enemy.vampire", "enemy.ray", "enemy.gunner", "enemy.marksman", "enemy.titan", "enemy.siege"]
const REACH: float = 1.18 # Farthest any point lies from the middle.
const HUES: Dictionary = {"normal": Color("#c4564a"), "elite": Color("#b05a8c"), "boss": Color("#c8703c"), "skitter": Color("#d8b25c"), "carapace": Color("#8e98a8"), "veiler": Color("#9a7fd0"), "brood": Color("#6faf80"), "vampire": Color("#cf5578"), "ray": Color("#b9cc55"), "gunner": Color("#5f97c9"), "marksman": Color("#d99250"), "titan": Color("#ad8a6c"), "siege": Color("#d2523f")}

static func id_for(kind: String) -> String:
	return "enemy." + (kind if HUES.has(kind) else "normal")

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

# A limb or plate on one flank and its mirror image on the other.
static func _pair(out: Array, coords: Array, fill: Color, line: Color = Color.TRANSPARENT) -> void:
	_face(out, coords, fill, line)
	var other := coords.duplicate()
	for i in range(1, other.size(), 2):
		other[i] = -other[i]
	_face(out, other, fill, line)

static func _gem(out: Array, x: float, y: float, size: float, color: Color) -> void:
	_face(out, [x + size, y, x, y - size, x - size, y, x, y + size], color)

static func parts(id: String) -> Array:
	var kind := id.trim_prefix("enemy.")
	if not HUES.has(kind):
		return []
	var hue: Color = HUES[kind]
	var body := hue.darkened(0.42)
	var deep := hue.darkened(0.64)
	var plate := hue.darkened(0.18)
	var rim := hue.lightened(0.28)
	var eye := Palette.TEXT
	var out: Array = []
	match kind:
		"normal": # A wraith: barbed dart with a split tail.
			_pair(out, [-0.45,-0.2, -1.1,-0.46, -0.72,-0.06], plate)
			_face(out, [1,0, -0.3,-0.72, -0.14,-0.28, -0.85,0, -0.14,0.28, -0.3,0.72], body, rim)
			_pair(out, [0.72,-0.06, -0.22,-0.56, -0.08,-0.2], plate)
			_face(out, [0.9,0, -0.5,-0.08, -0.5,0.08], deep)
			_pair(out, [0.42,-0.14, 0.2,-0.22, 0.14,-0.1], eye)
			_gem(out, -0.2, 0, 0.12, rim)
		"elite": # A crowned wraith with a second pair of wings.
			_pair(out, [-0.2,-0.5, -1.05,-0.95, -0.7,-0.34], plate, rim)
			_pair(out, [-0.5,-0.15, -1.15,-0.3, -0.72,-0.02], plate)
			_face(out, [1,0, 0.1,-0.66, -0.55,-0.58, -0.4,-0.24, -0.8,0, -0.4,0.24, -0.55,0.58, 0.1,0.66], body, rim)
			_pair(out, [0.4,-0.36, 1.12,-0.5, 0.66,-0.16], rim)
			_pair(out, [0.55,-0.1, -0.12,-0.46, -0.2,-0.18], plate)
			_face(out, [0.8,0, 0,-0.14, -0.55,0, 0,0.14], deep)
			_pair(out, [0.55,-0.17, 0.28,-0.27, 0.26,-0.12], eye)
			_gem(out, -0.1, 0, 0.16, rim)
		"boss": # A horned maw under a heavy brow.
			_pair(out, [0.2,-0.62, 0.62,-1.02, 1.14,-0.78, 0.72,-0.74, 0.55,-0.48], plate, rim)
			_pair(out, [-0.55,-0.6, -1.05,-0.8, -0.82,-0.34], plate)
			_face(out, [0.75,-0.34, 0.42,-0.72, -0.3,-0.82, -0.82,-0.48, -0.95,0, -0.82,0.48, -0.3,0.82, 0.42,0.72, 0.75,0.34, 0.5,0], body, rim)
			_pair(out, [0.36,-0.62, -0.28,-0.7, -0.5,-0.3, 0.16,-0.24], plate)
			_face(out, [-0.5,-0.22, 0.1,-0.16, 0.1,0.16, -0.5,0.22], deep)
			_pair(out, [0.74,-0.3, 0.98,-0.12, 0.6,-0.1], Palette.TEXT_DIM)
			_pair(out, [0.46,-0.42, 0.2,-0.48, 0.22,-0.28], Palette.AMBER)
			_gem(out, -0.2, 0, 0.2, Palette.AMBER)
			_gem(out, -0.62, 0, 0.1, rim)
		"skitter": # Six hooked legs around a small shell.
			_pair(out, [0.2,-0.3, 0.72,-0.95, 1.05,-0.9, 0.74,-0.76, 0.38,-0.24], plate)
			_pair(out, [-0.08,-0.34, -0.1,-1.08, 0.18,-1.12, 0.02,-0.94, 0.1,-0.34], plate)
			_pair(out, [-0.3,-0.3, -0.85,-0.92, -1.1,-0.76, -0.8,-0.74, -0.44,-0.2], plate)
			_face(out, [0.55,0, 0.25,-0.42, -0.4,-0.46, -0.75,0, -0.4,0.46, 0.25,0.42], body, rim)
			_face(out, [0.3,0, -0.55,-0.1, -0.55,0.1], deep)
			_pair(out, [0.5,-0.08, 0.92,-0.26, 0.76,-0.02], rim)
			_pair(out, [0.34,-0.2, 0.18,-0.28, 0.14,-0.14], eye)
		"carapace": # A shield-browed beetle in overlapping plates.
			_pair(out, [0.15,-0.7, 0.42,-1.05, 0.5,-0.66], deep, rim)
			_pair(out, [-0.45,-0.7, -0.52,-1.08, -0.2,-0.72], deep, rim)
			_face(out, [0.62,-0.55, 0.3,-0.82, -0.5,-0.8, -0.95,-0.4, -0.95,0.4, -0.5,0.8, 0.3,0.82, 0.62,0.55], body, rim)
			_face(out, [0.82,-0.72, 1.02,-0.3, 1.02,0.3, 0.82,0.72, 0.6,0.5, 0.6,-0.5], plate, rim)
			for x in [0.14, -0.28, -0.7]:
				_pair(out, [x + 0.32,-0.62, x + 0.04,-0.7, x - 0.06,-0.06, x + 0.22,-0.06], plate)
				_gem(out, x + 0.1, -0.4, 0.06, rim)
			_pair(out, [0.9,-0.34, 0.76,-0.4, 0.76,-0.24], eye)
		"veiler": # A hooded crescent with a hollow face and trailing rags.
			_pair(out, [-0.35,-0.5, -1.15,-0.58, -0.62,-0.36], plate)
			_pair(out, [-0.45,-0.22, -1.05,-0.16, -0.5,-0.04], plate)
			_face(out, [0.45,-0.28, 0.86,-0.5, 0.5,-0.86, -0.1,-0.9, -0.55,-0.55, -0.7,0, -0.55,0.55, -0.1,0.9, 0.5,0.86, 0.86,0.5, 0.45,0.28, 0.22,0], body, rim)
			_pair(out, [0.55,-0.66, -0.06,-0.72, -0.4,-0.3, -0.1,-0.24, 0.12,-0.48], plate)
			_face(out, [0.2,0, 0.02,-0.3, -0.34,-0.2, -0.46,0, -0.34,0.2, 0.02,0.3], Palette.VOID)
			_pair(out, [0.04,-0.12, -0.14,-0.18, -0.12,-0.06], eye)
			_gem(out, 0.72, 0, 0.1, rim)
		"brood": # A swollen sac carrying two young.
			_pair(out, [0.3,-0.55, 0.7,-0.98, 0.98,-0.86, 0.66,-0.78, 0.48,-0.46], plate)
			_pair(out, [-0.4,-0.62, -0.7,-1.04, -0.98,-0.92, -0.72,-0.86, -0.6,-0.5], plate)
			_face(out, [0.55,-0.46, 0.2,-0.76, -0.45,-0.8, -0.92,-0.42, -1,0, -0.92,0.42, -0.45,0.8, 0.2,0.76, 0.55,0.46], body, rim)
			for y in [-0.34, 0.34]:
				_face(out, [0.06,y, -0.12,y - 0.24, -0.46,y - 0.2, -0.6,y, -0.46,y + 0.2, -0.12,y + 0.24], deep, rim)
				_gem(out, -0.26, y, 0.12, hue.lightened(0.45))
			_face(out, [1,0, 0.78,-0.26, 0.45,-0.3, 0.45,0.3, 0.78,0.26], plate, rim)
			_pair(out, [0.82,-0.12, 0.66,-0.18, 0.66,-0.06], eye)
		"vampire": # Broad scalloped wings and two fangs.
			_pair(out, [0.3,-0.2, 0.34,-0.7, 0.05,-1.12, -0.25,-0.74, -0.5,-0.96, -0.58,-0.55, -0.92,-0.66, -0.4,-0.18], body, rim)
			_pair(out, [0.24,-0.3, 0.05,-1.0, 0.06,-0.3], deep)
			_pair(out, [0.0,-0.3, -0.5,-0.86, -0.18,-0.26], deep)
			_face(out, [0.7,0, 0.45,-0.28, -0.3,-0.26, -0.75,0, -0.3,0.26, 0.45,0.28], plate, rim)
			_pair(out, [0.56,-0.2, 0.84,-0.46, 0.4,-0.28], plate)
			_pair(out, [0.62,-0.14, 1.04,-0.1, 0.66,-0.02], Palette.TEXT)
			_pair(out, [0.42,-0.16, 0.26,-0.2, 0.28,-0.08], eye)
			_gem(out, -0.15, 0, 0.12, hue.lightened(0.4))
		"ray": # A flat manta with a lens at its head and a long tail.
			_face(out, [-0.5,-0.07, -1.18,-0.02, -1.18,0.02, -0.5,0.07], plate)
			_pair(out, [-1.0,-0.02, -1.14,-0.24, -0.86,-0.04], rim)
			_face(out, [0.72,-0.3, 0.2,-0.5, -0.2,-1.1, -0.34,-0.46, -0.62,0, -0.34,0.46, -0.2,1.1, 0.2,0.5, 0.72,0.3], body, rim)
			_pair(out, [0.1,-0.4, -0.18,-0.9, -0.24,-0.34], plate)
			_pair(out, [0.66,-0.34, 1.08,-0.38, 0.8,-0.18], plate, rim)
			_face(out, [0.96,0, 0.8,-0.22, 0.52,-0.22, 0.38,0, 0.52,0.22, 0.8,0.22], Palette.VOID, rim)
			_gem(out, 0.68, 0, 0.15, hue.lightened(0.45))
			_gem(out, 0.0, 0, 0.1, rim)
		"gunner": # A squat walker with twin short barrels.
			_pair(out, [0.1,-0.62, 0.34,-1.0, -0.2,-1.05, -0.38,-0.62], deep, rim)
			_pair(out, [-0.5,-0.6, -0.62,-0.98, -1.0,-0.9, -0.8,-0.52], deep, rim)
			_face(out, [0.4,-0.5, 0.1,-0.68, -0.7,-0.62, -0.92,-0.2, -0.92,0.2, -0.7,0.62, 0.1,0.68, 0.4,0.5], body, rim)
			_pair(out, [0.36,-0.42, 1.08,-0.36, 1.08,-0.16, 0.36,-0.12], plate, rim)
			_pair(out, [0.94,-0.34, 1.06,-0.33, 1.06,-0.19, 0.94,-0.18], Palette.VOID)
			_face(out, [0.26,0, 0.02,-0.34, -0.4,-0.34, -0.6,0, -0.4,0.34, 0.02,0.34], plate, rim)
			_gem(out, -0.14, 0, 0.17, hue.lightened(0.45))
			_pair(out, [-0.68,-0.46, -0.84,-0.2, -0.72,-0.18], Palette.TEXT_DIM)
		"marksman": # A tripod with one long rail and a sight.
			_pair(out, [-0.2,-0.2, -0.56,-0.95, -0.34,-1.0, 0.02,-0.24], plate, rim)
			_face(out, [-0.5,-0.08, -1.12,-0.06, -1.12,0.06, -0.5,0.08], plate)
			_face(out, [0.24,0, 0.06,-0.4, -0.42,-0.42, -0.66,0, -0.42,0.42, 0.06,0.4], body, rim)
			_face(out, [0.1,-0.09, 1.16,-0.07, 1.16,0.07, 0.1,0.09], plate, rim)
			for x in [0.5, 0.8]:
				_face(out, [x,-0.18, x + 0.1,-0.18, x + 0.1,0.18, x,0.18], deep, rim)
			_face(out, [0.06,-0.2, 0.34,-0.46, -0.08,-0.54, -0.28,-0.3], deep, rim)
			_gem(out, 0.06, -0.38, 0.09, eye)
			_gem(out, -0.22, 0, 0.14, rim)
		"titan": # Shoulders and fists around a small sunken head.
			_pair(out, [0.2,-0.66, 0.9,-0.84, 1.12,-0.56, 0.96,-0.26, 0.62,-0.34, 0.4,-0.52], plate, rim)
			_face(out, [0.45,-0.55, 0.05,-0.82, -0.6,-0.74, -0.9,-0.36, -0.9,0.36, -0.6,0.74, 0.05,0.82, 0.45,0.55], body, rim)
			_pair(out, [0.3,-0.9, -0.18,-1.12, -0.62,-0.96, -0.5,-0.62, 0.12,-0.62], plate, rim)
			_pair(out, [-0.14,-1.02, -0.32,-1.18, -0.42,-0.98], Palette.TEXT_DIM)
			_pair(out, [0.72,-0.74, 1.0,-0.58, 0.9,-0.38, 0.68,-0.46], deep)
			_face(out, [0.72,-0.2, 0.84,0, 0.72,0.2, 0.36,0.26, 0.36,-0.26], deep, rim)
			_pair(out, [0.72,-0.14, 0.56,-0.2, 0.58,-0.06], eye)
			_face(out, [0.14,0, -0.14,-0.34, -0.52,-0.22, -0.52,0.22, -0.14,0.34], deep)
			_gem(out, -0.2, 0, 0.2, Palette.AMBER)
			_pair(out, [-0.62,-0.56, -0.8,-0.32, -0.58,-0.3], rim)
		"siege": # A spiked ram riding on two tracks.
			_pair(out, [0.46,-0.62, 0.46,-1.0, -0.88,-1.0, -0.88,-0.62], deep, rim)
			for x in [0.24, -0.18, -0.6]:
				_pair(out, [x,-0.94, x - 0.18,-0.94, x - 0.18,-0.7, x,-0.7], plate)
			_face(out, [0.5,-0.64, -0.8,-0.6, -0.98,0, -0.8,0.6, 0.5,0.64], body, rim)
			_face(out, [1.16,0, 0.62,-0.6, 0.34,-0.46, 0.34,0.46, 0.62,0.6], plate, rim)
			_pair(out, [0.66,-0.56, 1.06,-0.62, 0.84,-0.34], Palette.TEXT_DIM)
			_face(out, [0.94,0, 0.58,-0.22, 0.4,0, 0.58,0.22], deep)
			_face(out, [0.2,-0.28, -0.56,-0.24, -0.56,0.24, 0.2,0.28], deep, rim)
			_gem(out, -0.18, 0, 0.18, Palette.AMBER)
	return _fit(out)

# Creatures with long limbs are drawn whole, then drawn in to the art's bounds.
static func _fit(out: Array) -> Array:
	var most := REACH
	for part in out:
		for point in part.points:
			most = maxf(most, point.length())
	if most <= REACH:
		return out
	var fitted: Array = []
	for part in out:
		var points: PackedVector2Array = part.points.duplicate()
		for i in range(points.size()):
			points[i] *= REACH / most
		fitted.append(_part(points, part.fill, part.line))
	return fitted

extends RefCounted
# Code-drawn marks for the job cards, one for each kind of job, in unit space.
# Each has its own outline, so they differ by shape and not only by colour. Art only.
const Palette = preload("res://art/palette.gd")
const Draw = preload("res://art/farm_shapes.gd")
const IDS: Array[String] = ["job.spells", "job.parcels", "job.machines", "job.fuel", "job.expeditions", "job.digs", "job.visitors", "job.stars", "job.water"]

static func parts(id: String) -> Array:
	match id:
		"job.spells":
			return _spells()
		"job.parcels":
			return _parcels()
		"job.machines":
			return _machines()
		"job.fuel":
			return _fuel()
		"job.expeditions":
			return _expeditions()
		"job.digs":
			return _digs()
		"job.visitors":
			return _visitors()
		"job.stars":
			return _stars()
		"job.water":
			return _water()
	return []

static func _p(coords: Array, fill: Color, line: Color = Color.TRANSPARENT) -> Dictionary:
	return Draw._part(Draw._poly(coords), fill, line)

static func _o(x: float, y: float, rx: float, ry: float, fill: Color, line: Color = Color.TRANSPARENT) -> Dictionary:
	return Draw._part(Draw._oval(Vector2(x, y), rx, ry), fill, line)

static func _b(ax: float, ay: float, bx: float, by: float, width: float, fill: Color) -> Dictionary:
	return Draw._part(Draw._bar(Vector2(ax, ay), Vector2(bx, by), width), fill)

static func _spark(x: float, y: float, size: float, fill: Color) -> Dictionary:
	return _p([x, y - size, x + size * 0.28, y - size * 0.28, x + size, y, x + size * 0.28, y + size * 0.28, x, y + size, x - size * 0.28, y + size * 0.28, x - size, y, x - size * 0.28, y - size * 0.28], fill)

# An open book with written lines and a spark rising from it.
static func _spells() -> Array:
	var P := Palette
	var out: Array = [
		_p([-0.98, 0.02, 0, 0.3, 0.98, 0.02, 0.98, 0.62, 0, 0.92, -0.98, 0.62], P.VIOLET.darkened(0.35), P.VIOLET),
		_p([-0.88, -0.1, -0.05, 0.14, -0.05, 0.74, -0.88, 0.5], P.TEXT_DIM, P.TEXT),
		_p([0.05, 0.14, 0.88, -0.1, 0.88, 0.5, 0.05, 0.74], P.TEXT_DIM, P.TEXT),
	]
	for i in range(3):
		var y := 0.14 + 0.15 * i
		out.append(_b(-0.76, y - 0.07, -0.16, y + 0.1, 0.04, P.SLATE))
		out.append(_b(0.16, y + 0.1, 0.76, y - 0.07, 0.04, P.SLATE))
	out.append(_spark(0, -0.5, 0.42, P.VIOLET))
	out.append(_spark(0, -0.5, 0.2, P.TEXT))
	out.append(_spark(-0.56, -0.56, 0.16, P.TEAL))
	out.append(_spark(0.6, -0.4, 0.13, P.TEAL))
	return out

# A strapped crate with nailed boards and a tag.
static func _parcels() -> Array:
	var P := Palette
	var out: Array = [
		_o(0, 0.88, 0.8, 0.1, P.SLATE),
		_p([-0.78, -0.34, 0.78, -0.34, 0.74, 0.86, -0.74, 0.86], P.AMBER_DIM, P.AMBER),
		_p([-0.86, -0.62, 0.86, -0.62, 0.8, -0.34, -0.8, -0.34], P.AMBER_DIM.lightened(0.15), P.AMBER),
	]
	for y: float in [-0.04, 0.26, 0.56]:
		out.append(_b(-0.74, y, 0.74, y, 0.04, P.VOID))
	for x: float in [-0.46, 0.46]:
		out.append(_b(x, -0.62, x, 0.85, 0.14, P.STONE))
		for y: float in [-0.48, 0.12, 0.72]:
			out.append(_o(x, y, 0.045, 0.045, P.TEXT))
	out.append(_b(0, -0.34, 0.12, 0.08, 0.04, P.TEXT_DIM))
	out.append(_p([0.02, 0.06, 0.26, 0.02, 0.34, 0.4, 0.1, 0.44], P.TEXT, P.TEXT_DIM))
	out.append(_o(0.14, 0.13, 0.04, 0.04, P.VOID))
	return out

# A toothed wheel with spokes and a riveted hub.
static func _machines() -> Array:
	var P := Palette
	var out: Array = []
	for i in range(10):
		var out_dir := Vector2.from_angle(TAU * i / 10.0)
		out.append(Draw._part(Draw._bar(out_dir * 0.6, out_dir * 1.0, 0.26), P.STONE_LIGHT, P.TEXT_DIM))
	out.append(_o(0, 0, 0.74, 0.74, P.STONE_LIGHT, P.TEXT_DIM))
	out.append(_o(0, 0, 0.54, 0.54, P.SLATE))
	for i in range(5):
		var spoke := Vector2.from_angle(TAU * i / 5.0 - PI / 2)
		out.append(Draw._part(Draw._bar(spoke * 0.1, spoke * 0.56, 0.13), P.STONE))
		out.append(Draw._part(Draw._oval(spoke.rotated(TAU / 10.0) * 0.64, 0.05, 0.05, 8), P.TEXT))
	out.append(_o(0, 0, 0.24, 0.24, P.AMBER_DIM, P.AMBER))
	out.append(_o(0, 0, 0.09, 0.09, P.VOID))
	return out

# A footed brazier heaped with coals, three tongues of flame above.
static func _fuel() -> Array:
	var P := Palette
	var out: Array = [
		_p([-0.5, -0.02, -0.62, -0.46, -0.34, -0.3, -0.36, -0.64, -0.14, -0.34], P.EMBER, P.AMBER),
		_p([-0.26, -0.02, -0.28, -0.52, 0.04, -1.04, 0.1, -0.6, 0.32, -0.46, 0.24, -0.02], P.EMBER, P.AMBER),
		_p([0.18, -0.02, 0.34, -0.42, 0.62, -0.7, 0.56, -0.34, 0.68, -0.18, 0.54, -0.02], P.EMBER, P.AMBER),
		_p([-0.12, -0.04, -0.04, -0.54, 0.14, -0.04], P.AMBER),
	]
	for coal: Vector3 in [Vector3(-0.46, 0.02, 0.22), Vector3(-0.1, -0.06, 0.24), Vector3(0.26, 0.0, 0.2), Vector3(0.52, 0.06, 0.17)]:
		out.append(_o(coal.x, coal.y, coal.z, coal.z * 0.78, P.SLATE, P.EMBER))
		out.append(_o(coal.x - 0.03, coal.y - 0.03, coal.z * 0.3, coal.z * 0.2, P.AMBER))
	out.append(_p([-0.84, 0.1, 0.84, 0.1, 0.56, 0.56, -0.56, 0.56], P.STONE, P.STONE_LIGHT))
	out.append(_b(-0.88, 0.1, 0.88, 0.1, 0.13, P.STONE_LIGHT))
	for x: float in [-0.46, 0.0, 0.46]:
		out.append(_o(x, 0.32, 0.07, 0.07, P.TEXT_DIM))
	out.append(_b(-0.38, 0.54, -0.58, 0.92, 0.14, P.STONE_LIGHT))
	out.append(_b(0.38, 0.54, 0.58, 0.92, 0.14, P.STONE_LIGHT))
	out.append(_b(0, 0.54, 0, 0.86, 0.14, P.STONE))
	return out

# A caged hand lantern with its carrying ring.
static func _expeditions() -> Array:
	var P := Palette
	var out: Array = []
	for i in range(8): # The ring.
		var a := PI + PI * i / 8.0
		var b := PI + PI * (i + 1) / 8.0
		out.append(Draw._part(Draw._bar(Vector2(0, -0.62) + Vector2.from_angle(a) * 0.36, Vector2(0, -0.62) + Vector2.from_angle(b) * 0.36, 0.1), P.TEXT_DIM))
	out.append(_p([-0.34, -0.66, 0.34, -0.66, 0.58, -0.38, -0.58, -0.38], P.STONE_LIGHT, P.TEXT_DIM))
	out.append(_p([-0.46, -0.38, 0.46, -0.38, 0.56, 0.54, -0.56, 0.54], P.AMBER_DIM, P.AMBER))
	out.append(_o(0, 0.1, 0.34, 0.4, P.AMBER))
	out.append(_p([0, -0.18, 0.14, 0.16, 0, 0.34, -0.14, 0.16], P.TEXT))
	for x: float in [-0.5, -0.18, 0.18, 0.5]:
		out.append(_b(x * 0.9, -0.38, x * 1.08, 0.54, 0.07, P.STONE))
	out.append(_b(-0.54, 0.1, 0.54, 0.1, 0.06, P.STONE))
	out.append(_p([-0.68, 0.54, 0.68, 0.54, 0.58, 0.82, -0.58, 0.82], P.STONE_LIGHT, P.TEXT_DIM))
	return out

# A spade and a pick crossed over a heap of spoil.
static func _digs() -> Array:
	var P := Palette
	var out: Array = [
		_b(-0.6, -0.7, 0.34, 0.42, 0.12, P.AMBER_DIM),
		_p([0.2, 0.3, 0.46, 0.14, 0.74, 0.5, 0.68, 0.76, 0.4, 0.68], P.STONE_LIGHT, P.TEXT),
		_b(-0.76, -0.56, -0.46, -0.84, 0.1, P.TEXT_DIM),
		_b(0.6, -0.68, -0.4, 0.5, 0.12, P.AMBER_DIM),
		_p([0.14, -0.88, 0.58, -0.82, 0.88, -0.54, 0.94, -0.14, 0.7, -0.46, 0.46, -0.62], P.STONE_LIGHT, P.TEXT),
		_p([-0.84, 0.82, -0.68, 0.5, -0.34, 0.36, -0.02, 0.52, 0.3, 0.44, 0.62, 0.6, 0.84, 0.82], P.STONE, P.STONE_LIGHT),
	]
	for rock: Vector3 in [Vector3(-0.52, 0.68, 0.14), Vector3(-0.1, 0.72, 0.1), Vector3(0.4, 0.7, 0.13)]:
		out.append(_o(rock.x, rock.y, rock.z, rock.z * 0.7, P.STONE_LIGHT))
	out.append(_spark(-0.18, 0.52, 0.12, P.TEAL))
	return out

# A hooded traveller with lit eyes and a pack strap.
static func _visitors() -> Array:
	var P := Palette
	return [
		_p([-0.76, 0.9, -0.66, 0.16, -0.34, -0.06, 0.34, -0.06, 0.66, 0.16, 0.76, 0.9], P.VIOLET.darkened(0.45), P.VIOLET),
		_p([-0.58, 0.12, -0.6, -0.44, -0.3, -0.82, 0.04, -0.98, 0.36, -0.8, 0.6, -0.42, 0.56, 0.12, 0, 0.34], P.VIOLET.darkened(0.25), P.VIOLET),
		_o(0, -0.28, 0.36, 0.42, P.VOID),
		_o(-0.15, -0.32, 0.08, 0.06, P.AMBER),
		_o(0.15, -0.32, 0.08, 0.06, P.AMBER),
		_b(-0.5, 0.22, 0.52, 0.9, 0.14, P.AMBER_DIM),
		_o(0.04, 0.58, 0.12, 0.12, P.AMBER, P.TEXT),
		_b(-0.2, 0.36, -0.26, 0.9, 0.04, P.VOID),
		_b(0.32, 0.34, 0.4, 0.72, 0.04, P.VOID),
	]

# A falling star with a three-stranded tail.
static func _stars() -> Array:
	var P := Palette
	return [
		_p([-0.88, -0.7, 0.2, 0.0, 0.02, 0.18], P.TEAL_DIM),
		_p([-0.96, -0.16, 0.1, 0.16, 0.04, 0.32], P.TEAL_DIM),
		_p([-0.34, -0.92, 0.38, -0.02, 0.22, 0.1], P.TEAL_DIM),
		_spark(0.28, 0.24, 0.74, P.AMBER),
		_p([0.28, -0.1, 0.6, 0.24, 0.28, 0.58, -0.04, 0.24], P.AMBER, P.TEXT),
		_o(0.28, 0.24, 0.14, 0.14, P.TEXT),
		_spark(-0.5, 0.52, 0.16, P.TEXT),
		_spark(0.72, -0.62, 0.13, P.TEXT),
		_spark(-0.1, 0.8, 0.09, P.TEAL),
	]

# A float on a line over ripples, with a fish below.
static func _water() -> Array:
	var P := Palette
	var out: Array = [
		_b(0.66, -0.92, 0.1, -0.5, 0.05, P.TEXT_DIM),
		_o(0.1, -0.3, 0.22, 0.26, P.EMBER, P.AMBER),
		_p([-0.1, -0.28, 0.3, -0.28, 0.22, -0.12, 0.1, -0.04, -0.02, -0.12], P.TEXT),
		_b(0.1, -0.66, 0.1, -0.5, 0.07, P.TEXT),
	]
	for wave: Vector3 in [Vector3(-0.9, -0.04, 0.5), Vector3(0.4, -0.04, 0.5), Vector3(-0.5, 0.18, 0.34), Vector3(0.24, 0.18, 0.34)]:
		out.append(_b(wave.x, wave.y, wave.x + wave.z, wave.y, 0.07, P.TEAL))
	out.append(_p([-0.58, 0.58, -0.3, 0.38, 0.1, 0.36, 0.42, 0.56, 0.1, 0.78, -0.3, 0.76], P.TEAL_DIM, P.TEAL))
	out.append(_p([0.36, 0.56, 0.74, 0.34, 0.64, 0.56, 0.74, 0.8], P.TEAL_DIM, P.TEAL))
	out.append(_o(-0.36, 0.52, 0.06, 0.06, P.TEXT))
	out.append(_b(-0.18, 0.44, -0.18, 0.7, 0.04, P.VOID))
	return out

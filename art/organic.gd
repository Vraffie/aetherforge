extends RefCounted
## Turns straight-edged polygons into grown-looking ones for drawing: every edge
## bows a little, unevenly, and every corner is rounded. Sharp tips are rounded
## less, so spikes stay pointed and read as thorns and horns. The bends come from
## the corners' own positions, so a shape always comes out the same.

const CUT: float = 0.26
const TIP_CUT: float = 0.12
const STEPS: int = 6

static func soften(points: PackedVector2Array, bow: float = 0.07) -> PackedVector2Array:
	for strength in [bow, bow * 0.35, 0.0]:
		var soft := _curve(points, strength)
		# A deep bow can make a thin shape cross itself, which cannot be filled.
		if not Geometry2D.triangulate_polygon(soft).is_empty():
			return soft
	return points

## A slow sway across a whole figure, so that long limbs and spines bend as well as
## their edges. It is far too gentle to fold a shape over on itself.
static func sway(points: PackedVector2Array) -> PackedVector2Array:
	var result := PackedVector2Array()
	for at in points:
		result.append(at + Vector2(
				sin(at.y * 6.3 + 1.1) * 0.026 + sin(at.y * 13.0 + at.x * 4.0) * 0.009,
				sin(at.x * 7.1 + 0.4) * 0.032 + sin(at.x * 12.0 - at.y * 5.0) * 0.008))
	return result

static func _curve(points: PackedVector2Array, bow: float) -> PackedVector2Array:
	var count := points.size()
	var area := 0.0
	for i in range(count):
		area += points[i].cross(points[(i + 1) % count])
	var winding := signf(area)
	var bends := PackedVector2Array()
	for i in range(count):
		var from := points[i]
		var to := points[(i + 1) % count]
		var along := to - from
		var out := Vector2(along.y, -along.x) * winding
		var share := fposmod(sin(from.x * 91.7 + from.y * 47.3 + to.x * 23.9 + to.y * 67.1) * 43758.5453, 1.0)
		# Mostly swelling outward, now and then drawn in; the swell sits off centre.
		bends.append(from + along * (0.3 + share * 0.4) + out * bow * 2.0 * (share * 1.4 - 0.4))
	var result := PackedVector2Array()
	var cuts := PackedFloat32Array()
	for i in range(count):
		var back := points[(i + count - 1) % count] - points[i]
		var ahead := points[(i + 1) % count] - points[i]
		cuts.append(TIP_CUT if absf(back.angle_to(ahead)) < 0.9 else CUT)
	for i in range(count):
		var next := (i + 1) % count
		var last := (i + count - 1) % count
		var entry := _bezier(points[last], bends[last], points[i], 1.0 - cuts[i])
		var exit := _bezier(points[i], bends[i], points[next], cuts[i])
		for step in range(STEPS):
			result.append(_bezier(entry, points[i], exit, float(step) / STEPS))
		var reach := 1.0 - cuts[next]
		for step in range(STEPS):
			result.append(_bezier(points[i], bends[i], points[next], lerpf(cuts[i], reach, float(step) / STEPS)))
	return result

static func _bezier(from: Vector2, bend: Vector2, to: Vector2, t: float) -> Vector2:
	return from.lerp(bend, t).lerp(bend.lerp(to, t), t)

extends RefCounted
## One light for the whole game: a warm key from the upper left. A polygon is shaded
## by how far each corner sits toward the light, so a face is brighter at its upper
## left and darker at its lower right. Everything here is a pure function of the
## geometry and the colour, so art stays deterministic and tests can compare it.
const LIGHT := Vector2(-0.6, -0.8) # Where the light comes from, as a unit vector.
const LIFT := 0.16 # How much brighter the corner nearest the light is.
const DEEPEN := 0.26 # How much darker the corner farthest from it is.

## One value in -1..1 for each corner: +1 faces the light, -1 faces away. The corners
## are measured from the middle of the polygon and scaled by its widest reach, so a
## big shape and a small one are shaded alike.
static func shade(points: PackedVector2Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	if points.is_empty():
		return out
	var middle := Vector2.ZERO
	for point in points:
		middle += point
	middle /= points.size()
	var reach := 0.0001
	for point in points:
		reach = maxf(reach, point.distance_to(middle))
	for point in points:
		out.append(clampf((point - middle).dot(LIGHT) / reach, -1.0, 1.0))
	return out

## The colour at one shade value. The alpha is kept.
static func tone(colour: Color, value: float) -> Color:
	var shaded := colour.lightened(value * LIFT) if value >= 0.0 else colour.darkened(-value * DEEPEN)
	shaded.a = colour.a
	return shaded

## One colour per corner, for draw_polygon.
static func tones(colour: Color, values: PackedFloat32Array) -> PackedColorArray:
	var out := PackedColorArray()
	for value in values:
		out.append(tone(colour, value))
	return out

## A soft glow without a shader: stacked translucent discs, widest and faintest first.
## Callers pass the light's own colour; the strength is the alpha of the innermost disc.
static func halo(canvas: CanvasItem, at: Vector2, radius: float, colour: Color, strength: float = 0.16) -> void:
	for i in range(4):
		var t := float(i + 1) / 4.0
		canvas.draw_circle(at, radius * (1.25 - 0.7 * t + 0.0), Color(colour, strength * t * 0.6))

## Darkens the edges of a rectangle with four gradient bands, so the middle stays clear.
## `band` is the fraction of the shorter side the dark reaches in; `strength` is the edge alpha.
static func vignette(canvas: CanvasItem, area: Rect2, band: float = 0.22, strength: float = 0.5) -> void:
	var depth := minf(area.size.x, area.size.y) * band
	var dark := Color(0.0, 0.0, 0.0, strength)
	var clear := Color(0.0, 0.0, 0.0, 0.0)
	var a := area.position
	var b := area.end
	var corners := [
		[PackedVector2Array([a, Vector2(b.x, a.y), Vector2(b.x, a.y + depth), Vector2(a.x, a.y + depth)]), [dark, dark, clear, clear]],
		[PackedVector2Array([Vector2(a.x, b.y - depth), Vector2(b.x, b.y - depth), b, Vector2(a.x, b.y)]), [clear, clear, dark, dark]],
		[PackedVector2Array([a, Vector2(a.x + depth, a.y), Vector2(a.x + depth, b.y), Vector2(a.x, b.y)]), [dark, clear, clear, dark]],
		[PackedVector2Array([Vector2(b.x - depth, a.y), Vector2(b.x, a.y), b, Vector2(b.x - depth, b.y)]), [clear, dark, dark, clear]],
	]
	for band_part in corners:
		canvas.draw_polygon(band_part[0], PackedColorArray(band_part[1]))

extends StyleBox
# A forged block: a dark outline with cut corners, a deeper lip under the face and the
# Hearthmark surface on it. `sunk` turns it into a slot cut into the panel instead,
# shaded along the top. See docs/UI_DESIGN.md, "Depth".
const Palette = preload("res://art/palette.gd")
const Plate = preload("res://art/forged_plate.gd")
const OUTLINE := 2.0

var face: Color
var lip := 4.0 # How far the face stands above the surface. 0 is pressed flat.
var sunk := false
var radius := 6 # The size of the corner cut.
var outline: Color = Palette.VOID
var ember := false # The seam that marks a chosen or leading piece.
var detail := 1.0
var _box := StyleBoxFlat.new()

func _init(colour: Color = Palette.SLATE, height: float = 4.0) -> void:
	face = colour
	lip = height
	_box.corner_detail = 1

func _fill(canvas: RID, area: Rect2, colour: Color, corner: int) -> void:
	if area.size.x <= 0 or area.size.y <= 0:
		return
	_box.bg_color = colour
	_box.set_corner_radius_all(maxi(0, corner))
	_box.draw(canvas, area)

func _draw(canvas: RID, rect: Rect2) -> void:
	_fill(canvas, rect, outline, radius)
	var inner := rect.grow(-OUTLINE)
	if sunk:
		_fill(canvas, inner, face.darkened(0.45), radius - 2)
		_fill(canvas, inner.grow_side(SIDE_TOP, -3), face, radius - 2)
		Plate.draw(canvas, inner.grow_side(SIDE_TOP, -3), radius - 2, ember, detail * 0.6)
		return
	if lip > 0:
		_fill(canvas, inner, face.darkened(0.5), radius - 2)
	var top := inner.grow_side(SIDE_BOTTOM, -lip)
	_fill(canvas, top, face.lightened(0.16), radius - 2)
	_fill(canvas, top.grow_side(SIDE_TOP, -2), face, radius - 2)
	Plate.draw(canvas, top, radius - 2, ember, detail)
	if ember and top.size.x > 24.0 and top.size.y > 12.0:
		# A solid bar along the foot of the face, so a chosen piece reads as lit, not cracked.
		RenderingServer.canvas_item_add_rect(canvas, Rect2(top.position.x + 8.0, top.end.y - 4.0, top.size.x - 16.0, 3.0), Palette.AMBER)

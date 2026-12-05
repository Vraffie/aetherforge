extends "res://art/mine_floor.gd"
# Same input and state contract as MineFloor; original flat drafting geometry.
const HollowBackdrop = preload("res://art/hollow_backdrop.gd")
const Lit = preload("res://art/lit.gd")
var backdrop := HollowBackdrop.new()
var draws_notice: bool = false:
	set(value):
		if value != draws_notice:
			draws_notice = value
			queue_redraw()
var side_lane: float = 0.0: # Kept clear on each side for floating controls.
	set(value):
		if value != side_lane:
			side_lane = value
			queue_redraw()
func _init() -> void:
	super._init()
	add_child(backdrop)
func _cell() -> Vector2:
	var grid := lattice()
	return Vector2((size.x - 24 - 2 * side_lane) / grid.x, (size.y - 28 - bottom_lane) / grid.y)
func rock_position(index: int) -> Vector2:
	var columns := lattice().x
	var slot := _slot(index)
	var row := slot / columns
	var key := floor_number * 100 + index
	var jitter := Vector2(Shapes.noise(key,1)-0.5, Shapes.noise(key,2)-0.5) * 0.14
	jitter.x += 0.05 if row % 2 == 1 else -0.05
	return Vector2(12 + side_lane, 14) + _cell() * (Vector2(slot % columns, row) + Vector2(0.5,0.5) + jitter)
func _polygon(points: PackedVector2Array, fill: Color, edge: Color = Palette.EDGE) -> void:
	draw_colored_polygon(points, fill)
	var outline := points.duplicate()
	outline.append(points[0])
	draw_polyline(outline, edge, 1.0, true)
# The Hollow is drawn on its own layer behind this one.
func _draw_cave() -> void:
	backdrop.show_floor(floor_number)
func _draw() -> void:
	_draw_cave()
	var hovered := rock_at(pointer)
	var aimed: int = cursor if keyboard and has_focus() else hovered
	var reached: Array[int] = []
	if aimed >= 0 and aimed < nodes.size() and nodes[aimed] > 0:
		reached = footprint(aimed)
	var font := preload("res://art/fonts/Numbers.ttf")
	for i in shown():
		var r := rock_size(i)
		var at := rock_position(i)
		if nodes[i] <= 0:
			Shapes.draw(self, "ore.rubble", at, r * 0.8, floor_number * 100 + i)
			continue
		Shapes.draw(self, "ore.shadow", at + Vector2(0, r * 0.72), r)
		Lit.halo(self, at, r * 1.3, Palette.ORES[Materials.tier_of(floor_number)])
		var offset := Vector2.ZERO
		if shake.has(i) and not reduced_motion:
			offset.x = sin(shake[i] * 90.0) * 3.0
		Shapes.draw(self, Shapes.OreShapes.id_for(Materials.tier_of(floor_number)), at + offset, r, floor_number * 100 + i)
		if i in reached:
			draw_rect(Rect2(at-Vector2.ONE*(r+3),Vector2.ONE*(r+3)*2),Color(Palette.AMBER,0.45),false,1)
		if nodes[i] < max_hp:
			_draw_damage(at + offset,r,floor_number*100+i,nodes[i])
		if i < lode_marks.size() and lode_marks[i] >= 0:
			_draw_lode(at + offset,r,lode_marks[i])
		if i == hovered or (keyboard and has_focus() and cursor == i):
			draw_rect(Rect2(at-Vector2.ONE*(r+5),Vector2.ONE*(r+5)*2),Palette.AMBER,false,1)
			var track := Rect2(at+Vector2(-r,r+8),Vector2(r*2,2))
			draw_rect(track,Palette.EDGE)
			draw_rect(Rect2(track.position,Vector2(track.size.x*nodes[i]/max_hp,2)),Palette.TEAL)
	_draw_crew()
	if draws_notice and notice_left > 0.0:
		var width := size.x - 2 * (12 + side_lane)
		var line := Vector2(12 + side_lane, 22)
		var words := preload("res://art/fonts/Inter.ttf")
		# A dark plate, so the words can be read where they lie across lit rocks.
		var taken := words.get_multiline_string_size(notice, HORIZONTAL_ALIGNMENT_CENTER, width, 14)
		var plate := Rect2(line.x + (width - taken.x) / 2.0 - 10, line.y - words.get_ascent(14) - 6, taken.x + 20, taken.y + 12)
		draw_rect(plate, Color(Palette.VOID, 0.84))
		draw_rect(plate, Color(Palette.AMBER, 0.45), false, 1.0)
		draw_multiline_string_outline(words, line, notice, HORIZONTAL_ALIGNMENT_CENTER, width, 14, -1, 6, Palette.VOID)
		draw_multiline_string(words, line, notice, HORIZONTAL_ALIGNMENT_CENTER, width, 14, -1, Palette.AMBER)
	for popup in popups:
		var rise: float = 0.0 if reduced_motion else 24.0*popup.age/POPUP_LIFE
		var r := rock_size(popup.index)
		var at := rock_position(popup.index)+Vector2(-r,-r-8-rise)
		var alpha: float = 1.0-popup.age/POPUP_LIFE
		var size_px: int = 18 if popup.crit else 14
		draw_string_outline(font,at,popup.text,HORIZONTAL_ALIGNMENT_CENTER,r*2,size_px,4,Color(Palette.VOID,alpha))
		draw_string(font,at,popup.text,HORIZONTAL_ALIGNMENT_CENTER,r*2,size_px,Color(Palette.AMBER if popup.crit else Palette.TEXT,alpha))
func _draw_crew() -> void:
	for unit in range(automata_worn.size()):
		var at := automaton_position(unit)
		var r := clampf(rock_radius()*0.8,14,26)
		_polygon(PackedVector2Array([at+Vector2(-r*0.5,-r),at+Vector2(r*0.4,-r),at+Vector2(r*0.7,r*0.1),at+Vector2(-r*0.6,r*0.25)]),Palette.STONE,Palette.STONE_LIGHT)
		_polygon(PackedVector2Array([at+Vector2(-r*0.35,-r*1.6),at+Vector2(r*0.3,-r*1.7),at+Vector2(r*0.5,-r*1.1),at+Vector2(-r*0.4,-r)]),Palette.SLATE,Palette.STONE_LIGHT)
		# Broad metal limbs and a toothed boring arm, readable at phone scale.
		for side in [-1,1]:
			var step := sin(walk_clock*14.0+unit+side*PI/2)*r*0.2 if automaton_walking(unit) and not reduced_motion else 0.0
			_polygon(PackedVector2Array([at+Vector2(side*r*0.1,r*0.1),at+Vector2(side*r*0.55,r*0.1),at+Vector2(side*r*0.75,r+step),at+Vector2(side*r*0.9,r*1.3+step),at+Vector2(side*r*0.1,r*1.3+step),at+Vector2(side*r*0.3,r*0.8)]),Palette.SLATE,Palette.STONE_LIGHT.darkened(0.2))
		_polygon(PackedVector2Array([at+Vector2(r*0.45,-r*0.7),at+Vector2(r*1.1,-r*0.55),at+Vector2(r*1.25,r*0.2),at+Vector2(r*0.85,r*0.3)]),Palette.STONE,Palette.STONE_LIGHT)
		_polygon(PackedVector2Array([at+Vector2(r*0.85,r*0.25),at+Vector2(r*1.4,r*0.2),at+Vector2(r*1.1,r*0.9)]),Palette.TEXT_DIM,Palette.STONE_LIGHT)
		# A lit upper-left plane on the torso and a thicker ember visor give the body volume.
		_polygon(PackedVector2Array([at+Vector2(-r*0.5,-r),at+Vector2(r*0.1,-r),at+Vector2(-r*0.05,r*0.05),at+Vector2(-r*0.6,r*0.25)]),Palette.STONE_LIGHT,Palette.STONE_LIGHT)
		draw_line(at+Vector2(-r*0.2,-r*1.35),at+Vector2(r*0.25,-r*1.4),Palette.EMBER,3.0)

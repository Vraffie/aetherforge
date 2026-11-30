extends "res://art/mine_floor.gd"
# Same input and state contract as MineFloor; original flat drafting geometry.
func _cell() -> Vector2:
	var columns := 5
	var rows := 4 if size.x < 600 else 6
	return Vector2((size.x - 24) / columns, (size.y - 28 - bottom_lane) / rows)
func rock_position(index: int) -> Vector2:
	var columns := 5
	var slot := index if size.x < 600 else _slot(index)
	var key := floor_number * 100 + index
	var jitter := Vector2(Shapes.noise(key,1)-0.5, Shapes.noise(key,2)-0.5) * 0.15
	return Vector2(12, 14) + _cell() * (Vector2(slot % columns, slot / columns) + Vector2(0.5,0.5) + jitter)
func _polygon(points: PackedVector2Array, fill: Color, edge: Color = Palette.EDGE) -> void:
	draw_colored_polygon(points, fill)
	var outline := points.duplicate()
	outline.append(points[0])
	draw_polyline(outline, edge, 1.0, true)
func _draw_cave() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Palette.VOID)
	# Continuous cut walls, split into broad flat planes. No surface texture.
	for side in [0, 1]:
		var origin_x := 0.0 if side == 0 else size.x
		var inward := 1.0 if side == 0 else -1.0
		var inner := PackedVector2Array()
		for layer in range(7):
			var reach := size.x * (0.035 + Shapes.noise(floor_number + side * 37, layer) * 0.055)
			inner.append(Vector2(origin_x + inward * reach, size.y * layer / 6.0))
		var wall := PackedVector2Array([Vector2(origin_x, 0)])
		wall.append_array(inner)
		wall.append(Vector2(origin_x, size.y))
		draw_colored_polygon(wall, Palette.NAVY)
		for layer in range(6):
			var plane := PackedVector2Array([Vector2(origin_x, inner[layer].y), inner[layer], inner[layer+1]])
			draw_colored_polygon(plane, Palette.SLATE.darkened(0.15 if layer % 2 else 0.3))
func _draw() -> void:
	_draw_cave()
	var r := rock_radius()
	var hovered := rock_at(pointer)
	var font := preload("res://art/fonts/Numbers.ttf")
	for i in range(nodes.size()):
		var at := rock_position(i)
		if nodes[i] <= 0:
			draw_line(at-Vector2(r*0.4,0),at+Vector2(r*0.5,2),Palette.EDGE,1)
			continue
		var tilt := Shapes.noise(floor_number*100+i,7)
		var rock := PackedVector2Array([at+Vector2(-r,-r*0.35),at+Vector2(-r*(0.25+tilt*0.35),-r),at+Vector2(r*0.65,-r*0.8),at+Vector2(r,r*0.1),at+Vector2(r*(0.25+tilt*0.3),r),at+Vector2(-r*0.75,r*0.65)])
		_polygon(rock, Palette.STONE, Palette.STONE_LIGHT)
		draw_colored_polygon(PackedVector2Array([rock[0],rock[1],rock[2],at+Vector2(r*0.05,-r*0.1)]),Palette.STONE_LIGHT.darkened(0.15))
		draw_colored_polygon(PackedVector2Array([rock[2],rock[3],rock[4],at+Vector2(r*0.05,-r*0.1)]),Palette.SLATE)
		_polygon(PackedVector2Array([at+Vector2(-r*0.35,-r*0.6),at+Vector2(r*0.35,-r*0.45),at+Vector2(r*0.1,r*0.6),at+Vector2(-r*0.5,r*0.2)]),Palette.TEAL.darkened(0.2),Palette.TEAL)
		draw_line(at+Vector2(-r,-r*0.35),at+Vector2(r*0.1,0),Palette.VOID,1)
		draw_line(at+Vector2(r*0.1,0),at+Vector2(r*(0.25+tilt*0.3),r),Palette.VOID,1)
		if nodes[i] < max_hp:
			_draw_damage(at,r,floor_number*100+i,nodes[i])
		if i < lode_marks.size() and lode_marks[i] >= 0:
			_draw_lode(at,r,lode_marks[i])
		if i == hovered or (keyboard and has_focus() and cursor == i):
			draw_rect(Rect2(at-Vector2.ONE*(r+5),Vector2.ONE*(r+5)*2),Palette.AMBER,false,1)
			var track := Rect2(at+Vector2(-r,r+8),Vector2(r*2,2))
			draw_rect(track,Palette.EDGE)
			draw_rect(Rect2(track.position,Vector2(track.size.x*nodes[i]/max_hp,2)),Palette.TEAL)
	_draw_crew()
	for popup in popups:
		var at := rock_position(popup.index)+Vector2(-r,-r-8)
		var alpha: float = 1.0-popup.age/POPUP_LIFE
		draw_string(font,at,popup.text,HORIZONTAL_ALIGNMENT_CENTER,r*2,14,Color(Palette.TEXT,alpha))
func _draw_crew() -> void:
	for unit in range(automata_worn.size()):
		var at := automaton_position(unit)
		var r := clampf(rock_radius()*0.8,14,26)
		_polygon(PackedVector2Array([at+Vector2(-r*0.5,-r),at+Vector2(r*0.4,-r),at+Vector2(r*0.7,r*0.1),at+Vector2(-r*0.6,r*0.25)]),Palette.STONE,Palette.STONE_LIGHT)
		_polygon(PackedVector2Array([at+Vector2(-r*0.35,-r*1.6),at+Vector2(r*0.3,-r*1.7),at+Vector2(r*0.5,-r*1.1),at+Vector2(-r*0.4,-r)]),Palette.SLATE,Palette.STONE_LIGHT)
		# Broad metal limbs and a toothed boring arm, readable at phone scale.
		for side in [-1,1]:
			_polygon(PackedVector2Array([at+Vector2(side*r*0.1,r*0.1),at+Vector2(side*r*0.55,r*0.1),at+Vector2(side*r*0.75,r),at+Vector2(side*r*0.9,r*1.3),at+Vector2(side*r*0.1,r*1.3),at+Vector2(side*r*0.3,r*0.8)]),Palette.SLATE,Palette.STONE_LIGHT.darkened(0.2))
		_polygon(PackedVector2Array([at+Vector2(r*0.45,-r*0.7),at+Vector2(r*1.1,-r*0.55),at+Vector2(r*1.25,r*0.2),at+Vector2(r*0.85,r*0.3)]),Palette.STONE,Palette.STONE_LIGHT)
		_polygon(PackedVector2Array([at+Vector2(r*0.85,r*0.25),at+Vector2(r*1.4,r*0.2),at+Vector2(r*1.1,r*0.9)]),Palette.TEXT_DIM,Palette.STONE_LIGHT)
		draw_line(at+Vector2(-r*0.2,-r*1.35),at+Vector2(r*0.25,-r*1.4),Palette.EMBER,1.5)

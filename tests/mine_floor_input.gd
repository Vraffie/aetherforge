extends SceneTree
const MineFloor = preload("res://art/mine_floor.gd")

func _initialize() -> void:
	var failures: Array[String] = []
	var view = MineFloor.new()
	var hits: Array[int] = []
	view.strike_requested.connect(func(index: int): hits.append(index))
	var values: Array[float] = []
	values.resize(20)
	values.fill(8)
	# The last two leave room for a floating panel along the bottom.
	for case in [[Vector2(560, 380), 0.0], [Vector2(688, 520), 0.0], [Vector2(1200, 700), 0.0], [Vector2(560, 260), 40.0], [Vector2(688, 520), 40.0]]:
		var area: Vector2 = case[0]
		view.size = area
		view.bottom_lane = case[1]
		for floor_number in range(1, 11):
			view.show_state(values, 8, floor_number)
			for i in range(20):
				# The second face shows once the first ten are broken.
				values.fill(8)
				if i >= 10:
					for k in range(10):
						values[k] = 0
				view.show_state(values, 8, floor_number)
				var at: Vector2 = view.rock_position(i)
				if view.rock_at(at) != i:
					failures.append("hit test %s floor %d rock %d" % [area, floor_number, i])
				var open := Rect2(MineFloor.LEFT_LANE, 0, area.x - MineFloor.LEFT_LANE - MineFloor.RIGHT_LANE, area.y)
				if at.y + view.rock_radius() > area.y - view.bottom_lane:
					failures.append("rock under the bottom panel %s floor %d" % [area, floor_number])
				if not open.grow(-view.rock_radius()).has_point(at):
					failures.append("rock under a wall or control lane %s floor %d" % [area, floor_number])
				for j in range(i - i % 10, i):
					if at.distance_to(view.rock_position(j)) < view.rock_size(i) + view.rock_size(j):
						failures.append("rocks overlap %s floor %d" % [area, floor_number])
	view.bottom_lane = 0.0
	values.fill(8)
	view.show_state(values, 8, view.floor_number)
	if view.shown() != Array(range(0, 10), TYPE_INT, &"", null) or view.rock_at(view.rock_position(13)) == 13:
		failures.append("the second face shows early")
	for direction in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		for i in range(10):
			var next: int = view.neighbor(i, direction)
			if next != i and (view.rock_position(next) - view.rock_position(i)).dot(direction) <= 0:
				failures.append("keyboard moved the wrong way")
	var reached: Array[int] = [0]
	var scan := 0
	while scan < reached.size():
		for direction in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			var next: int = view.neighbor(reached[scan], direction)
			if next not in reached:
				reached.append(next)
		scan += 1
	if reached.size() != 10:
		failures.append("keyboard reaches only %d rocks" % reached.size())
	view.popups.clear()
	view.pointer = view.rock_position(3)
	view.advance_hold(10.0)
	if not hits.is_empty():
		failures.append("hit without holding")
	view.holding = true
	for i in range(20):
		view.advance_hold(0.125)
	if hits != [3, 3, 3, 3, 3]:
		failures.append("hold rate %s" % [hits])
	hits.clear()
	view.advance_hold(30.0)
	if hits.size() != 1:
		failures.append("stall burst")
	view.release()
	view.advance_hold(10.0)
	if hits.size() != 1:
		failures.append("hit after release")
	values[3] = 0
	view.show_state(values, 8, view.floor_number)
	if view.rock_at(view.rock_position(3)) == 3:
		failures.append("cleared rock still hittable")
	if view.popups.size() != 1:
		failures.append("damage feedback")
	view.free()
	for failure in failures.slice(0, 10):
		print(failure)
	print(JSON.stringify({"suite": "mine_floor_input", "passed": failures.is_empty()}))
	quit(0 if failures.is_empty() else 1)

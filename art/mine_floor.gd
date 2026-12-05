extends Control
# Cave floor view: scattered rocks, tap or hold to mine. It reports requested
# hits through a signal and reads node health; the simulation decides outcomes.
signal strike_requested(index: int)
const Design = preload("res://ui/design.gd")
const Shapes = preload("res://art/shapes.gd")
const Palette = preload("res://art/palette.gd")
const Materials = preload("res://content/materials.gd")
const Swing = preload("res://domains/mining/swing.gd")
const Swarm = preload("res://domains/automata/swarm.gd")
const Mine = preload("res://content/mine.gd")
# A face's rocks take a floor-seeded subset of a lattice, which leaves irregular gaps.
const NARROW := Vector2i(3, 4)
const WIDE := Vector2i(4, 3)
const NARROW_BELOW: float = 600.0
const LARGEST_ROCK: float = 60.0
const MAX_POPUPS: int = 24
const POPUP_LIFE: float = 0.7
const LEFT_LANE: float = 52.0 # Kept clear for the floating meters.
const RIGHT_LANE: float = 76.0 # Kept clear for the floating floor controls.
const TOP: float = 28.0
const WALL: float = 22.0
var compact: bool = false
var reduced_motion: bool = false
var nodes: Array[float] = []
var max_hp: float = 1.0
var floor_number: int = 0
var pointer := Vector2(-1000, -1000)
var holding: bool = false
var hold_time: float = 0.0
var hold_interval: float = Swing.hold_interval(0) # Seconds between held swings.
var width: int = 0: # How many rocks beside the target a swing also reaches.
	set(value):
		if value != width:
			width = value
			queue_redraw()
var time_scale: float = 1.0 # How fast the game clock runs; holding keeps up with it.
var swing: float = 0.0
var cursor: int = 0
var keyboard: bool = false # The cursor ring shows only during key use.
var popups: Array[Dictionary] = []
var shake: Dictionary = {}
var notice: String = "" # Short message, such as the contents of a chest.
var notice_left: float = 0.0
var lode_marks: Array[int] = [] # The Lode grade on each rock, -1 for none.
const LODE_COLORS: Array[Color] = [Palette.TEAL, Palette.VIOLET, Palette.AMBER]
# Height at the bottom covered by a floating panel. Rocks stay above it.
var bottom_lane: float = 0.0:
	set(value):
		if value != bottom_lane:
			bottom_lane = value
			queue_redraw()
# Automatons only walk to the rock they last hit; the session decides what they hit.
const PERCHES: Array[Vector2] = [Vector2(1.1, 0.25), Vector2(-1.1, 0.25), Vector2(1.0, -0.75), Vector2(-1.0, -0.75)]
const LUNGE: float = 0.2
var automata_worn: Array[String] = []
var automata_targets: Array = []
var lunge: float = 0.0
var _swings: int = 0
var automata_routes: Array = []
var route_elapsed: float = 0.0
var walk_clock: float = 0.0
var _slots := {} # Floor, face and lattice to the cells its rocks take.

func _init() -> void:
	custom_minimum_size = Vector2(0, 260) # Room for both chest meters.
	clip_contents = true
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

func show_state(values: Array[float], maximum: float, floor_value: int) -> void:
	if floor_value != floor_number or values.size() != nodes.size():
		popups.clear()
		shake.clear()
	else:
		for i in range(values.size()):
			if values[i] < nodes[i]:
				_feedback(i, nodes[i] - values[i])
			elif values[i] > nodes[i]:
				shake.erase(i)
	if values == nodes and floor_value == floor_number and maximum == max_hp:
		return
	nodes = values.duplicate()
	max_hp = maxf(1.0, maximum)
	floor_number = floor_value
	if not nodes.is_empty() and cursor not in shown():
		cursor = Mine.face_start(nodes)
	queue_redraw()

# The rocks on screen: one face of the floor at a time.
func shown() -> Array[int]:
	var first := Mine.face_start(nodes)
	var face: Array[int] = []
	face.assign(range(first, mini(nodes.size(), first + Mine.face_count)))
	return face

func show_automata(worn: Array[String], targets: Array, swings: int, routes: Array = []) -> void:
	if routes != automata_routes:
		automata_routes = routes.duplicate(true)
		route_elapsed = 0.0
		_redraw_moving(false)
	if swings != _swings:
		_swings = swings
		lunge = LUNGE
	elif worn == automata_worn and targets == automata_targets:
		return
	automata_worn = worn.duplicate()
	automata_targets = targets.duplicate(true)
	_redraw_moving(false)

# Map logical travel coordinates through the current layout's rock anchors.
# Bilinear interpolation keeps mid-trip retargets continuous on every layout.
func _floor_point(point: Vector2) -> Vector2:
	var x := clampf(point.x,0,4)
	var y := clampf(point.y,0,3)
	var left := mini(3,int(floor(x)))
	var top := mini(2,int(floor(y)))
	var upper := rock_position(top*5+left).lerp(rock_position(top*5+left+1),x-left)
	var lower := rock_position((top+1)*5+left).lerp(rock_position((top+1)*5+left+1),x-left)
	var at := upper.lerp(lower,y-top)
	if point.y>3:
		var entrance := Vector2(size.x/2+(x-2)*48,size.y-WALL-34-bottom_lane)
		at = at.lerp(entrance,clampf((point.y-3)/1.4,0,1))
	return at

func automaton_walking(unit: int) -> bool:
	return unit < automata_routes.size() and automata_routes[unit].left > route_elapsed*20

# The authoritative route determines position, including after loading mid-trip.
func automaton_position(unit: int) -> Vector2:
	var radius := rock_radius()
	if unit < automata_routes.size():
		var route: Dictionary = automata_routes[unit]
		var at := _floor_point(Swarm.route_point(route,route_elapsed*20))
		at += PERCHES[unit%PERCHES.size()]*radius
		return at.clamp(Vector2(20,26),Vector2(maxf(20,size.x-20),maxf(26,size.y-bottom_lane-22)))
	if unit < automata_targets.size() and not automata_targets[unit].is_empty():
		var perch := PERCHES[unit % PERCHES.size()]
		var reach: float = 0.0 if reduced_motion else 0.35 * lunge / LUNGE
		return rock_position(automata_targets[unit][0]) + perch * radius * (1.0 - reach)
	return Vector2(size.x / 2 + (unit - (automata_worn.size() - 1) / 2.0) * 48.0, size.y - WALL - 34 - bottom_lane)

func _draw_automata() -> void:
	var radius := clampf(rock_radius() * 0.62, 12.0, 24.0)
	for unit in range(automata_worn.size()):
		var shell: String = automata_worn[unit] if automata_worn[unit] != "" else "plain"
		Shapes.draw(self, "automaton." + shell, automaton_position(unit), radius)

func _feedback(index: int, amount: float) -> void:
	if popups.size() >= MAX_POPUPS:
		popups.pop_front()
	popups.append({"index": index, "text": "-%s" % Design.full(amount), "age": 0.0, "crit": false})
	shake[index] = 0.18

func show_lodes(grades: Array[int]) -> void:
	if grades != lode_marks:
		lode_marks = grades.duplicate()
		queue_redraw()

# One, two or three crystals above the rock, so the grade does not rest on colour.
func _draw_lode(at: Vector2, radius: float, grade: int) -> void:
	var half := clampf(radius * 0.36, 4.0, 11.0)
	for i in range(grade + 1):
		var middle := at + Vector2((i - grade / 2.0) * half * 2.1, -radius * 0.95)
		var points := PackedVector2Array([middle + Vector2(0, -half * 1.4), middle + Vector2(half, 0), middle + Vector2(0, half * 1.4), middle + Vector2(-half, 0)])
		draw_colored_polygon(points, LODE_COLORS[grade])
		points.append(points[0])
		draw_polyline(points, Palette.TEXT, 1.0, true)

func announce(message: String) -> void:
	notice = message
	notice_left = 3.0
	queue_redraw()

# The size the floor is laid out for; single rocks vary a little around it.
func rock_radius() -> float:
	var cell := _cell()
	return clampf(minf(cell.x, cell.y) * 0.4, 8.0, LARGEST_ROCK)

func rock_size(index: int) -> float:
	return rock_radius() * (0.86 + 0.26 * Shapes.noise(floor_number * 100 + index, 5))

func lattice() -> Vector2i:
	return NARROW if size.x < NARROW_BELOW else WIDE

func _cell() -> Vector2:
	var grid := lattice()
	return Vector2((size.x - 2 * WALL - (0.0 if compact else LEFT_LANE + RIGHT_LANE)) / grid.x, (size.y - 2 * WALL - TOP - bottom_lane) / grid.y)

func _slot(index: int) -> int:
	var grid := lattice()
	var face := index / Mine.face_count
	var key := Vector3i(floor_number, face, grid.x)
	if not _slots.has(key):
		if _slots.size() > 64:
			_slots.clear()
		var seed := floor_number * 7 + face + 300
		var order: Array = range(grid.x * grid.y)
		order.sort_custom(func(a: int, b: int) -> bool: return Shapes.noise(seed, a) < Shapes.noise(seed, b))
		var taken := order.slice(0, Mine.face_count)
		taken.sort() # Indices stay in reading order, matching automatic mining.
		_slots[key] = taken
	return _slots[key][index % Mine.face_count]

# Stable scattered position for a rock, inside its own cell so rocks never overlap.
func rock_position(index: int) -> Vector2:
	var cell := _cell()
	var columns := lattice().x
	var slot := _slot(index)
	var row := slot / columns
	var key := floor_number * 100 + index
	var jitter := Vector2(Shapes.noise(key, 1) - 0.5, Shapes.noise(key, 2) - 0.5) * 0.14
	jitter.x += 0.05 if row % 2 == 1 else -0.05
	return Vector2(WALL + (0.0 if compact else LEFT_LANE), WALL + TOP) + cell * (Vector2(slot % columns, row) + Vector2(0.5, 0.5) + jitter)

# The rocks a swing at this one also reaches, nearest first, as laid out here.
func footprint(index: int) -> Array[int]:
	if width <= 0:
		return []
	var cell := _cell()
	var places: Array[Vector2] = []
	var health: Array[float] = []
	var face := shown()
	for i in range(nodes.size()):
		places.append(rock_position(i) / cell)
		health.append(nodes[i] if i in face else 0.0)
	return Swing.around(places, health, index, width)

# The swing just shown was critical: say so over the rocks it hit.
func mark_crit() -> void:
	for popup in popups:
		if popup.age == 0.0 and not popup.text.ends_with("!"):
			popup.text += "!"
			popup.crit = true

# Nearest rock in a direction, for keyboard movement over the scattered layout.
func neighbor(from: int, direction: Vector2) -> int:
	var best := from
	var best_score := INF
	for i in shown():
		var offset := rock_position(i) - rock_position(from)
		var ahead := offset.dot(direction)
		var score := ahead + 2.0 * absf(offset.cross(direction))
		if ahead > 1.0 and score < best_score:
			best_score = score
			best = i
	return best

func rock_at(point: Vector2) -> int:
	var nearest := INF
	var found := -1
	for i in shown():
		var distance := point.distance_to(rock_position(i))
		if nodes[i] > 0 and distance <= maxf(24.0, rock_size(i) * 1.15) and distance < nearest:
			nearest = distance
			found = i
	return found

func _hit(index: int) -> void:
	if index >= 0:
		swing = 0.18
		strike_requested.emit(index)

func release() -> void:
	holding = false
	hold_time = 0.0

func advance_hold(delta: float) -> void:
	if not holding:
		return
	# At most one hit per update, so a stalled frame cannot release a burst.
	hold_time = minf(hold_time + delta, hold_interval)
	if hold_time >= hold_interval:
		var target := rock_at(pointer)
		if target >= 0:
			hold_time = 0.0
			_hit(target)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		pointer = event.position
		if event.pressed:
			keyboard = false
			holding = true
			hold_time = 0.0
			_hit(rock_at(pointer))
		else:
			release()
		queue_redraw()
		accept_event()
	elif event is InputEventMouseMotion:
		pointer = event.position
		queue_redraw()
	elif has_focus() and not nodes.is_empty():
		var direction := Vector2.ZERO
		if event.is_action_pressed("ui_left", true): direction = Vector2.LEFT
		elif event.is_action_pressed("ui_right", true): direction = Vector2.RIGHT
		elif event.is_action_pressed("ui_up", true): direction = Vector2.UP
		elif event.is_action_pressed("ui_down", true): direction = Vector2.DOWN
		if direction != Vector2.ZERO:
			keyboard = true
			cursor = neighbor(cursor, direction)
			accept_event()
			queue_redraw()
		elif event.is_action_pressed("ui_accept"):
			keyboard = true
			if nodes[cursor] > 0:
				_hit(cursor)
			accept_event()

func _notification(what: int) -> void:
	if what in [NOTIFICATION_MOUSE_EXIT, NOTIFICATION_VISIBILITY_CHANGED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		release()
		pointer = Vector2(-1000, -1000)
		queue_redraw()
	elif what in [NOTIFICATION_FOCUS_ENTER, NOTIFICATION_FOCUS_EXIT, NOTIFICATION_RESIZED]:
		queue_redraw()

func _process(delta: float) -> void:
	if notice_left > 0.0:
		notice_left -= delta
		if notice_left <= 0.0:
			queue_redraw()
	if not is_visible_in_tree():
		return
	advance_hold(delta * time_scale)
	route_elapsed += delta * time_scale
	walk_clock += delta * time_scale
	var walking := false
	for unit in range(automata_routes.size()):
		walking = walking or automaton_walking(unit)
	var busy := walking or holding or swing > 0.0 or lunge > 0.0 or not popups.is_empty() or not shake.is_empty()
	var struck := not shake.is_empty() # Before this frame's decay, so a rock settles back.
	lunge = maxf(0.0, lunge - delta)
	swing = maxf(0.0, swing - delta)
	for index in shake.keys():
		shake[index] -= delta
		if shake[index] <= 0.0:
			shake.erase(index)
	for popup in popups:
		popup.age += delta
	while not popups.is_empty() and popups[0].age >= POPUP_LIFE:
		popups.pop_front()
	if busy:
		_redraw_moving(struck)

# What to draw again while something moves. A view that keeps its moving things
# on a layer of their own can leave the still rocks alone.
func _redraw_moving(_struck: bool) -> void:
	queue_redraw()

func _draw() -> void:
	_draw_cave()
	var tier := Materials.tier_of(floor_number)
	var font := get_theme_default_font()
	var hovered := rock_at(pointer)
	for i in shown():
		var radius := rock_size(i)
		var at := rock_position(i)
		var variant := floor_number * 100 + i
		if nodes[i] <= 0:
			Shapes.draw(self, "ore.rubble", at, radius, variant)
			continue
		Shapes.draw(self, "ore.shadow", at + Vector2(0, radius * 0.72), radius)
		var offset := Vector2.ZERO
		if shake.has(i) and not reduced_motion:
			offset.x = sin(shake[i] * 90.0) * 3.0
		if i == hovered or (keyboard and has_focus() and i == cursor):
			draw_arc(at, radius + 6, 0, TAU, 40, Palette.VIOLET, 2.0, true)
		Shapes.draw(self, Shapes.OreShapes.id_for(tier), at + offset, radius, variant)
		if nodes[i] < max_hp:
			_draw_damage(at + offset, radius, variant, nodes[i])
		if i < lode_marks.size() and lode_marks[i] >= 0:
			_draw_lode(at + offset, radius, lode_marks[i])
		if nodes[i] < max_hp or i == hovered or (keyboard and has_focus() and i == cursor):
			var bar := Rect2(at + Vector2(-radius, radius + 6), Vector2(radius * 2, 4))
			draw_rect(bar, Palette.VOID)
			draw_rect(Rect2(bar.position, Vector2(bar.size.x * nodes[i] / max_hp, bar.size.y)), Palette.TEAL)
			draw_string_outline(font, bar.position + Vector2(0, -4), Design.full(nodes[i]), HORIZONTAL_ALIGNMENT_CENTER, bar.size.x, 14, 4, Palette.VOID)
			draw_string(font, bar.position + Vector2(0, -4), Design.full(nodes[i]), HORIZONTAL_ALIGNMENT_CENTER, bar.size.x, 14, Palette.TEXT)
	_draw_automata()
	for popup in popups:
		var radius := rock_size(popup.index)
		var rise: float = 0.0 if reduced_motion else 28.0 * popup.age / POPUP_LIFE
		var at := rock_position(popup.index) + Vector2(-radius, -radius - rise)
		var alpha: float = 1.0 - popup.age / POPUP_LIFE
		var size_px: int = 22 if popup.crit else 18
		draw_string_outline(font, at, popup.text, HORIZONTAL_ALIGNMENT_CENTER, radius * 2, size_px, 4, Color(Palette.VOID, alpha))
		draw_string(font, at, popup.text, HORIZONTAL_ALIGNMENT_CENTER, radius * 2, size_px, Color(Palette.TEXT if popup.crit else Palette.AMBER, alpha))
	if holding or swing > 0.0:
		var tilt := -0.5 if reduced_motion else -1.0 + 1.6 * (swing / 0.18)
		Shapes.draw(self, "icon.damage", pointer + Vector2(18, -18), 18.0, 0, tilt)
	var left := nodes.reduce(func(total: int, hp: float) -> int: return total + int(hp > 0), 0) as int
	var caption := "Floor %d  ·  %s  ·  %d rocks left" % [floor_number, Materials.ORES[tier], left] if left > 0 else "Floor %d  ·  %s  ·  cleared" % [floor_number, Materials.ORES[tier]]
	draw_string_outline(font, Vector2(0, 17), caption, HORIZONTAL_ALIGNMENT_CENTER, size.x, 14, 5, Palette.VOID)
	draw_string(font, Vector2(0, 17), caption, HORIZONTAL_ALIGNMENT_CENTER, size.x, 14, Palette.TEXT)
	if notice_left > 0.0:
		# Under the caption: on a short screen the bottom of the floor is scrolled
		# out of sight. Wrapped to the floor's width.
		var width := size.x - 2 * WALL
		var line := Vector2(WALL, 44)
		draw_multiline_string_outline(font, line, notice, HORIZONTAL_ALIGNMENT_CENTER, width, 17, -1, 6, Palette.VOID)
		draw_multiline_string(font, line, notice, HORIZONTAL_ALIGNMENT_CENTER, width, 17, -1, Palette.AMBER)

func _draw_damage(at: Vector2, radius: float, variant: int, hp: float) -> void:
	# One crack per fifth of durability lost, running from where this rock was first split.
	var start := at + Vector2(Shapes.noise(variant, 78) - 0.5, Shapes.noise(variant, 79) - 0.5) * radius * 0.4
	var turn := Shapes.noise(variant, 77)
	for i in range(int(ceil(5.0 * (max_hp - hp) / max_hp))):
		var angle := TAU * (turn + i / 5.0 + 0.2 * Shapes.noise(variant, 80 + i))
		var bend := 0.15 + 0.4 * Shapes.noise(variant, 90 + i)
		var middle := start + Vector2.from_angle(angle + (bend if i % 2 == 0 else -bend)) * radius * 0.34
		var end := at + Vector2.from_angle(angle) * radius * (0.55 + 0.28 * Shapes.noise(variant, 100 + i))
		draw_line(start, middle, Palette.VOID, 2.0, true)
		draw_line(middle, end, Palette.VOID, 1.5, true)

func _draw_cave() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Palette.SLATE.darkened(0.25))
	for i in range(220):
		var at := Vector2(Shapes.noise(11, i) * size.x, Shapes.noise(12, i) * size.y)
		draw_circle(at, 1.0 + 2.0 * Shapes.noise(13, i), Color(Palette.EDGE, 0.25 + 0.2 * Shapes.noise(14, i)))
	# Floor detail: cracks, pebble clusters, faint ore glints and a lit pool.
	for i in range(26):
		var start := Vector2(Shapes.noise(21, i) * size.x, Shapes.noise(22, i) * size.y)
		var path := PackedVector2Array([start])
		for k in range(1, 4):
			path.append(path[k - 1] + Vector2.from_angle(TAU * Shapes.noise(23, i * 4 + k)) * (14.0 + 18.0 * Shapes.noise(24, i * 4 + k)))
		draw_polyline(path, Color(Palette.VOID, 0.45), 1.5, true)
	for i in range(14):
		var at := Vector2(Shapes.noise(25, i) * size.x, Shapes.noise(26, i) * size.y)
		for k in range(3):
			draw_circle(at + Vector2(k * 6.0, 3.0 * Shapes.noise(27, i * 3 + k)), 2.5 + 2.0 * Shapes.noise(28, i * 3 + k), Color(Palette.EDGE, 0.5))
		draw_circle(at + Vector2(-2, -2), 1.5, Color(Palette.TEXT, 0.22))
	for i in range(6):
		var glow := Vector2(Shapes.noise(29, i) * size.x, Shapes.noise(30, i) * size.y)
		draw_circle(glow, 36.0 + 20.0 * Shapes.noise(31, i), Color(Palette.TEAL, 0.035))
		draw_circle(glow, 4.0, Color(Palette.TEAL, 0.5))
	# Boulder wall around the edge.
	var step := 26.0
	var index := 0
	for x in range(int(size.x / step) + 2):
		for y in [4.0, size.y - 4.0]:
			index += 1
			Shapes.draw(self, "cave.boulder", Vector2(x * step, y), 14.0 + 7.0 * Shapes.noise(15, index), index % 12)
	for y in range(1, int(size.y / step) + 1):
		for x in [4.0, size.x - 4.0]:
			index += 1
			Shapes.draw(self, "cave.boulder", Vector2(x, y * step), 12.0 + 6.0 * Shapes.noise(15, index), index % 12)

extends SceneTree
const BastionView = preload("res://art/bastion_view.gd")
const Bastion = preload("res://domains/bastion/prototype.gd")
const Shapes = preload("res://art/shapes.gd")
const FoeShapes = preload("res://art/foe_shapes.gd")

func _initialize() -> void:
	var failures: Array[String] = []
	var previous := 0.0
	for distance in range(Bastion.CORE_DISTANCE, Bastion.SPAWN_DISTANCE + 1, 50):
		var radius := BastionView.ring_radius(distance, 40.0, 200.0)
		if radius < previous or radius < 56.0 or radius > 190.0:
			failures.append("radius out of order at %d" % distance)
		previous = radius
	for kind in Bastion.KINDS:
		if not BastionView.ENEMY_SIZE.has(kind):
			failures.append("no size for %s" % kind)
	# Every threat is told apart by its own outline, not only by a tint.
	var outlines: Array = []
	for kind in Bastion.KINDS:
		var parts: Array = Shapes.parts("enemy." + kind)
		var outline := str(parts.map(func(part): return part.points))
		if parts.is_empty() or FoeShapes.id_for(kind) != "enemy." + kind or not Shapes.IDS.has("enemy." + kind):
			failures.append("no creature for %s" % kind)
		elif outline in outlines:
			failures.append("%s shares another creature's outline" % kind)
		outlines.append(outline)
	# Drawing reads the run but must never change it.
	var run = preload("res://simulation/world.gd").create_bastion()
	run.start()
	run.advance(200)
	var before: Array = [run.health(), run.kills(), run.charge(), run.clock(), run.enemies().duplicate(true)]
	var view := BastionView.new()
	view.size = Vector2(500, 400)
	root.add_child(view)
	view.show_state(run)
	view.notification(CanvasItem.NOTIFICATION_DRAW)
	if before != [run.health(), run.kills(), run.charge(), run.clock(), run.enemies()]:
		failures.append("view changed the run")
	# The floor is its own layer under the fight, so it is not redrawn every tick.
	var ground: Control = view.get_child(0)
	if not ground.show_behind_parent or ground.mouse_filter != Control.MOUSE_FILTER_IGNORE:
		failures.append("the floor covers the fight or takes its touches")
	if [ground.anchor_left, ground.anchor_top, ground.anchor_right, ground.anchor_bottom] != [0.0, 0.0, 1.0, 1.0]:
		failures.append("the floor does not follow the view's size")
	ground.notification(CanvasItem.NOTIFICATION_DRAW)
	# A shot records a crit and a split target, for the beam to draw.
	var fixture = preload("res://tests/component_fixture.gd")
	var armed = preload("res://simulation/world.gd").create_bastion()
	armed.start()
	fixture.bastion_path(armed, "run_levels", ["precision"], 60)
	fixture.bastion_path(armed, "run_levels", ["split"], 50)
	var crit_seen := false
	var split_seen := false
	for i in 3000:
		armed.advance(4)
		var shot: Dictionary = armed.last_shot()
		crit_seen = crit_seen or shot.get("crit", false)
		if shot.has("second"):
			split_seen = true
			if not (shot.second.has("angle") and shot.second.has("distance")):
				failures.append("second target lacks a position")
	if not crit_seen or not split_seen:
		failures.append("shots never recorded a crit (%s) or a split (%s)" % [crit_seen, split_seen])
	var armed_view := BastionView.new()
	armed_view.size = Vector2(500, 400)
	root.add_child(armed_view)
	armed_view.show_state(armed)
	armed_view.notification(CanvasItem.NOTIFICATION_DRAW)
	for failure in failures.slice(0, 10):
		push_error(failure)
	print(JSON.stringify({"suite": "bastion_view", "passed": failures.is_empty()}))
	quit(0 if failures.is_empty() else 1)

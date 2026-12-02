extends SceneTree
const BastionView = preload("res://art/bastion_view.gd")
const Bastion = preload("res://domains/bastion/prototype.gd")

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
	for failure in failures.slice(0, 10):
		push_error(failure)
	print(JSON.stringify({"suite": "bastion_view", "passed": failures.is_empty()}))
	quit(0 if failures.is_empty() else 1)

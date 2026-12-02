extends SceneTree
# The developer speed button runs the game clock faster and changes nothing else.
var failures: Array[String] = []

func check(ok: bool, what: String) -> void:
	if not ok:
		failures.append(what)

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var main = load("res://ui/main.tscn").instantiate()
	root.add_child(main)
	main.set_process(false) # Time passes only when this test says so.
	await process_frame
	var s = main.session
	preload("res://tests/component_fixture.gd").mining_edit(s.mining,"nodes","fill",[0]) # A cleared floor counts every tick until it refills.
	main.accumulator = 0.0
	main._process(0.1)
	check(main.dev_speed == 1 and s.mining.respawn_ticks() == 2, "normal speed by default")
	main.dev_button.button_pressed = true
	main._process(0.05)
	check(s.mining.respawn_ticks() == 12 and main.mine_floor.time_scale == 10.0, "ten times the ticks, and holding keeps up")
	main.dev_button.button_pressed = false
	main._process(0.05)
	check(s.mining.respawn_ticks() == 13 and main.mine_floor.time_scale == 1.0, "switches off again")
	check(main.dev_button.custom_minimum_size.y >= 48, "touch target")
	# Exercise mobile lifecycle notifications without touching the user's save slot.
	main.can_save = false
	main._notification(MainLoop.NOTIFICATION_APPLICATION_PAUSED)
	main._process(30)
	check(s.mining.respawn_ticks() == 13, "foreground clock stops during suspension")
	preload("res://tests/component_fixture.gd").persistence(main.codec.provider(),{"accounted_until":int(Time.get_unix_time_from_system()) - 2})
	main._notification(MainLoop.NOTIFICATION_APPLICATION_RESUMED)
	var after_resume: int = s.mining.deepest()
	check(after_resume == 2, "returning from suspension advances the offline clock")
	main._process(30)
	main._notification(MainLoop.NOTIFICATION_APPLICATION_RESUMED)
	check(main.accumulator < 0.05 and not main.skip_resume_delta, "resume delta and duplicate notification do not replay time")
	main.free()
	for failure in failures:
		push_error(failure)
	print(JSON.stringify({"suite": "dev_speed", "passed": failures.is_empty()}))
	quit(0 if failures.is_empty() else 1)

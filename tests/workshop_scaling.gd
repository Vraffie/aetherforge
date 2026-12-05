extends SceneTree
## Exercise the real canvas scaling path at physical phone/tablet resolutions.
class MemorySave extends "res://persistence/excavation_save.gd":
	func open_slots(_slot: String, _older: Array[String], _time: int) -> Dictionary:
		return {"loaded": {}, "can_save": false, "notice": ""}

var failures: Array[String] = []

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	var main = load("res://ui/workshop.tscn").instantiate()
	main.codec = MemorySave.new()
	root.add_child(main)
	main.set_process(false)
	for extent in [Vector2i(1206,2622), Vector2i(1170,2532), Vector2i(1080,2400), Vector2i(1640,2360), Vector2i(2360,1640), Vector2i(2048,2732), Vector2i(2732,2048)]:
		root.size = extent
		for i in range(8):
			await process_frame
		var shell = main.workshop
		var bounds: Rect2 = main.get_global_rect()
		for control in [shell.world_frame, shell.inspector, shell.bottom]:
			if control.is_visible_in_tree() and not bounds.grow(1).encloses(control.get_global_rect()):
				failures.append("%s / control outside scaled canvas" % extent)
		# Only tablets reach a landscape size; the canvas has to widen with them.
		if extent.x > extent.y and main.size.x < 1000:
			failures.append("%s / tablet landscape kept a narrow canvas: %s" % [extent, main.size])
		# Scaling must preserve logical tap targets and the mobile destinations.
		for entry in shell.mobile_buttons.values():
			if entry.visible and (entry.size.x < 48 or entry.size.y < 48):
				failures.append("%s / undersized mobile navigation" % extent)
		# A phone page keeps space at both sides; the mine art reaches the edges.
		if main.compact:
			for page in ["forge", "excavation"]:
				shell.refresh(main.session, page, page.capitalize(), "", "")
				for i in range(4):
					await process_frame
				var area: Rect2 = shell.pages_host.get_global_rect() if page == "forge" else shell.world_frame.get_global_rect()
				var left: float = area.position.x - bounds.position.x
				var right: float = bounds.end.x - area.end.x
				if page == "forge" and (left < 15 or right < 15):
					failures.append("%s / page touches the screen edge: %s %s" % [extent, left, right])
				if page == "excavation" and (left > 1 or right > 1):
					failures.append("%s / mine no longer reaches the edges: %s %s" % [extent, left, right])
	# Level-based preview and auto controls in the real scaled portrait canvas.
	root.size=Vector2i(1206,2622)
	preload("res://tests/component_fixture.gd").mining(main.session.mining,{"automation_unlocked":true})
	main.session.guide.restore(main.session.guide.encode().merged({"step":main.session.guide.DONE},true))
	preload("res://tests/component_fixture.gd").guardians(main.session.guardians,{"beaten":10})
	preload("res://tests/component_fixture.gd").bastion_path(main.session.bastion,"best",[0],1)
	for level in [14,30]:
		main.session.xp.restore(preload("res://domains/player_level.gd").total_for(level))
		main._workshop_screen("reforge")
		main._refresh()
		for i in range(8): await process_frame
		var page=main.reforge_page
		if page.get_combined_minimum_size().x>main.workshop.pages_host.size.x+1:
			failures.append("level-based Reforge overflows the phone page")
		for button in [page.start_button,page.lower_button,page.higher_button,page.wait_button]:
			if button.custom_minimum_size.y<48:
				failures.append("level-based Reforge target is below 48 logical px")
	# A section's own screen turned wide: the panel beside the mine takes it over.
	for id in ["tools", "finds", "crew"]:
		root.size=Vector2i(1080,2400)
		for i in range(8): await process_frame
		main._workshop_screen(id)
		for i in range(4): await process_frame
		root.size=Vector2i(2360,1640)
		for i in range(8): await process_frame
		var view: Control = main.workshop.get(id + "_view")
		if main._current_screen() != "excavation" or not view.is_visible_in_tree():
			failures.append("%s is blank after the window widens" % id)
	main.free()
	for failure in failures:
		push_error(failure)
	print(JSON.stringify({"suite":"workshop_scaling", "passed":failures.is_empty(), "failures":failures.size()}))
	quit(0 if failures.is_empty() else 1)

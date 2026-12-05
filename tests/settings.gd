extends SceneTree
# The Settings screen: choices kept on the device, and the state of the save.
const ContentCard = preload("res://ui/content_card.gd")
const Preferences = preload("res://persistence/preferences.gd")
const Save = preload("res://persistence/excavation_save.gd")
const Envelope = preload("res://persistence/save_envelope.gd")
const Session = preload("res://domains/excavation_session.gd")
const SCRATCH: String = "user://preferences_test.json"
var failures: Array[String] = []

func check(ok: bool, what: String) -> void:
	if not ok:
		failures.append(what)

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	_file()
	await _screen()
	await _recovery()
	for failure in failures:
		push_error(failure)
	print(JSON.stringify({"suite": "settings", "passed": failures.is_empty()}))
	quit(0 if failures.is_empty() else 1)

func _put(text: String) -> void:
	var file := FileAccess.open(SCRATCH, FileAccess.WRITE)
	file.store_string(text)
	file.close()

func _file() -> void:
	_remove(SCRATCH)
	check(Preferences.read(SCRATCH) == Preferences.DEFAULTS, "no file gives the defaults")
	check(Preferences.write({"reduced_motion": true}, SCRATCH) and Preferences.read(SCRATCH).reduced_motion, "a choice is read back")
	for bad in ["", "not json", "[true]", "{\"reduced_motion\":\"yes\"}", "{\"reduced_motion\":1}", "{\"reduced_motion\":true,\"pad\":\"%s\"}" % "x".repeat(Preferences.MAX_BYTES)]:
		_put(bad)
		check(Preferences.read(SCRATCH) == Preferences.DEFAULTS, "a bad file gives the defaults: " + bad.left(40))
	_put("{\"reduced_motion\":true,\"later\":5}")
	check(Preferences.read(SCRATCH) == Preferences.DEFAULTS.merged({"reduced_motion": true}, true), "unknown keys are ignored")
	check(Preferences.DEFAULTS.reduced_motion == false, "reading never changes the defaults")
	_remove(SCRATCH)

func _remove(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)

func _open():
	var main = load("res://ui/main.tscn").instantiate()
	root.add_child(main)
	main.set_process(false)
	await process_frame
	return main

func _screen() -> void:
	_remove(Preferences.PATH)
	var main = await _open()
	var page = main.settings_page
	main._open_screen("settings")
	await process_frame # Godot 4.4 shows the new tab a frame later.
	check(main._current_screen() == "settings" and page.is_visible_in_tree(), "Settings is its own screen")
	check(main.status.text == "Settings", "and is named in the header")
	check(not page.motion_toggle.button_pressed and not main.mine_floor.reduced_motion, "motion is on to start with")
	check(not FileAccess.file_exists(Preferences.PATH), "opening the screen writes nothing")
	page.motion_toggle.button_pressed = true
	check(main.mine_floor.reduced_motion and main.bastion_view.reduced_motion, "both views are stilled")
	check(Preferences.read().reduced_motion, "the choice is written")
	for control in [page.motion_toggle, page.save_button, page.guide_toggle, page.dev_button]:
		check(control.custom_minimum_size.y >= 48, "touch targets")
		var holder: Node = control
		while holder != null and not holder is ContentCard:
			holder = holder.get_parent()
		check(holder != null, "every choice sits on a card")
	main._save()
	check(not main.save_failed and page.save_label.text == "Saved just now." and not main.save_retry.visible, "a save is reported: " + page.save_label.text)
	page.save_button.pressed.emit()
	check(not main.save_failed, "Save now saves")
	main.free()
	main = await _open()
	page = main.settings_page
	check(page.motion_toggle.button_pressed and main.mine_floor.reduced_motion and main.bastion_view.reduced_motion, "reduced motion holds after a restart")
	page.motion_toggle.button_pressed = false
	check(not main.mine_floor.reduced_motion and not Preferences.read().reduced_motion, "and can be switched off")
	# A save that cannot be written: something else sits where the file goes.
	_clear_slot(main.SLOT)
	DirAccess.make_dir_recursive_absolute(main.SLOT + "/blocked")
	main._save()
	check(main.save_failed and main.save_retry.visible and page.save_button.text == "Try saving again", "a failed save shows and can be retried")
	DirAccess.remove_absolute(main.SLOT + "/blocked")
	DirAccess.remove_absolute(main.SLOT)
	main.save_retry.pressed.emit()
	check(not main.save_failed and not main.save_retry.visible, "the retry clears it")
	main.can_save = false
	main._refresh()
	check(page.save_button.disabled and page.save_label.text.begins_with("Saving is off"), "a session that must not save says so")
	main.free()
	_clear_slot("user://excavation_save.json")
	_remove(Preferences.PATH)

# A save whose Bastion run cannot be used asks first, and writes nothing until then.
func _recovery() -> void:
	var slot := "user://excavation_save.json"
	for use_backup in [true, false]:
		_clear_slot(slot)
		var codec := Save.new()
		var s := Session.new()
		preload("res://tests/component_fixture.gd").prestige(s.prestige,{"heirloom_seed":5})
		preload("res://tests/component_fixture.gd").bastion(s.bastion,{"marks":7})
		s.start_run()
		var now := int(Time.get_unix_time_from_system())
		codec.save_slot(slot, s, now)
		preload("res://tests/component_fixture.gd").bastion(s.bastion,{"marks":32})
		codec.save_slot(slot, s, now)
		var state: Dictionary = JSON.parse_string(codec.encode(s, now))
		state.bastion_runtime.run.rules = "f9"
		var spoilt: String = Envelope.pack(JSON.stringify(state), 3, s.clock.total(), s.clock.away())
		_put_at(slot, spoilt)
		var main = await _open()
		check(main.recovery_panel != null and main.game == null, "the player is asked before the game opens")
		main._process(60.0)
		main._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
		main._notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
		check(FileAccess.get_file_as_string(slot) == spoilt, "nothing is written while waiting")
		var buttons: Array = main.recovery_panel.find_children("*", "Button", true, false)
		check(buttons.size() == 2 and buttons.all(func(b): return b.custom_minimum_size.y >= 48), "two choices")
		buttons[0 if use_backup else 1].pressed.emit()
		check(main.game != null and main.recovery_panel == null and main.can_save, "the choice opens the game")
		var bastion = main.session.bastion
		if use_backup:
			check(bastion.marks() == 7 and bastion.status() == bastion.PAUSED and main.defense_start.text == "Resume run", "the earlier save comes back with its run paused")
		else:
			check(bastion.marks() == 32 and bastion.status() == bastion.IDLE, "the latest save goes on without the run")
		main.free()
		_remove_rejected()
	_clear_slot(slot)

func _put_at(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()

func _remove_rejected() -> void:
	for file in DirAccess.get_files_at("user://"):
		if file.begins_with("excavation_save.json") and file.contains(".rejected."):
			DirAccess.remove_absolute("user://" + file)

func _clear_slot(slot: String) -> void:
	for suffix in ["", ".bak", ".tmp"]:
		_remove(slot + suffix)

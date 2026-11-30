extends SceneTree
# The Settings screen: choices kept on the device, and the state of the save.
const Preferences = preload("res://persistence/preferences.gd")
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
	check(Preferences.read(SCRATCH) == {"reduced_motion": true}, "unknown keys are ignored")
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
	check(main._current_screen() == "settings" and page.is_visible_in_tree(), "Settings is its own screen")
	check(main.status.text == "Settings", "and is named in the header")
	check(not page.motion_toggle.button_pressed and not main.mine_floor.reduced_motion, "motion is on to start with")
	check(not FileAccess.file_exists(Preferences.PATH), "opening the screen writes nothing")
	page.motion_toggle.button_pressed = true
	check(main.mine_floor.reduced_motion and main.bastion_view.reduced_motion, "both views are stilled")
	check(Preferences.read().reduced_motion, "the choice is written")
	for control in [page.motion_toggle, page.save_button, page.guide_toggle, page.dev_button]:
		check(control.custom_minimum_size.y >= 48, "touch targets")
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

func _clear_slot(slot: String) -> void:
	for suffix in ["", ".bak", ".tmp"]:
		_remove(slot + suffix)

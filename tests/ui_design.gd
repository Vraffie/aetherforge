extends SceneTree
# Real screens at phone/desktop widths; all saves are intercepted in memory.
const Session = preload("res://domains/excavation_session.gd")
const Screens = preload("res://domains/screens.gd")
const Design = preload("res://ui/design.gd")
class MemorySave extends "res://persistence/excavation_save.gd":
	func open_slots(_slot: String, _older: Array[String], _time: int) -> Dictionary:
		return {"loaded": {}, "can_save": false, "notice": ""}

var failures: Array[String] = []
var main

func check(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)

func _initialize() -> void:
	_run.call_deferred()

func settle() -> void:
	for i in range(6):
		await process_frame

func _run() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	main = load("res://ui/main.tscn").instantiate()
	main.codec = MemorySave.new()
	root.add_child(main)
	main.set_process(false)
	await settle()
	_discovery()
	for progressed in [false, true]:
		var s = Session.new()
		s.guide.step = s.guide.DONE
		if progressed:
			s.reforges = 2
			s.automation_unlocked = true
			s.mining.deepest = 30
			s.mining.floor_number = 24
			s.guardians.beaten = 10
			s.chests.rocks_broken = 100
			s.research.done.assign(["survey", "lodes"])
			s.automata.cogs = 100000
			for i in range(4):
				s.automata.buy_automaton()
			for id in s.automata.SHELLS:
				s.automata.buy_shell(id)
			s.mining.ores.fill(123456789)
			s.refinery.stock.fill(123456789)
		main.session = s
		main._refresh()
		var before: String = main.codec.encode(s, 1)
		for extent in [Vector2i(360, 800), Vector2i(390, 844), Vector2i(720, 900), Vector2i(1280, 800)]:
			root.size = extent
			main.size = Vector2(extent)
			await settle()
			for page in range(main.tabs.get_tab_count()):
				main.tabs.current_tab = page
				main._refresh()
				await settle()
				_check_layout("%s / %s / progressed %s" % [extent, main.tabs.get_tab_title(page), progressed])
			main.tabs.current_tab = Screens.IDS.find("reforge")
			for view_button in [main.reforge_page.heirloom_tab, main.reforge_page.bench_tab, main.reforge_page.reforge_tab]:
				view_button.pressed.emit()
				await settle()
				_check_layout("%s / prestige view %s" % [extent, view_button.text])
			# Check expanded content as well as the default collapsed view.
			main.tabs.current_tab = 0
			main.equipment_toggle.button_pressed = true
			main.upgrades_archive.button_pressed = true
			check(main.shop_panel.visible, "equipment toggle reveals its controls")
			for title in main.menu_buttons:
				main.menu_buttons[title].pressed.emit()
				await settle()
				_check_layout("%s / equipment %s" % [extent, title])
			main.upgrades_archive.button_pressed = false
			main.equipment_toggle.button_pressed = false
			main.tabs.current_tab = 2
			main.forge_page.archive_button.pressed.emit()
			await settle()
			_check_layout("%s / material archive" % extent)
			main.forge_page.archive_button.pressed.emit()
			main.tabs.current_tab = Screens.IDS.size()
			main.menu_page.archive_button.pressed.emit()
			await settle()
			_check_layout("%s / future discoveries" % extent)
			main.menu_page.set_editing(true)
			await settle()
			_check_layout("%s / pin editing" % extent)
			main.menu_page.set_editing(false)
		check(before == main.codec.encode(s, 1), "resizing and browsing must preserve game state")
	check(Design.amount(123456789) == "123.5m", "large HUD balances stay compact")
	var safe: Dictionary = Design.safe_margins(Vector2(360, 800), Vector2i(1080, 2400), Rect2i(0, 138, 1080, 2160))
	check(safe.top == 62 and safe.bottom == 50, "physical safe areas map to logical margins")
	main.free()
	for failure in failures.slice(0, 60):
		push_error(failure)
	print(JSON.stringify({"suite": "ui_design", "passed": failures.is_empty(), "failures": failures.size()}))
	quit(0 if failures.is_empty() else 1)

func _discovery() -> void:
	var s = main.session
	main.tabs.current_tab = Screens.IDS.size()
	main._refresh()
	check(not main.menu_page.tiles.market.visible and main.menu_page.next_label.visible, "fresh menu previews one discovery")
	main.menu_page.archive_button.pressed.emit()
	check(main.menu_page.tiles.market.visible and main.menu_page.tiles.market.disabled, "catalog exposes locked goals")
	main.menu_page.archive_button.pressed.emit()
	check(main.forge_page.material_rows[0].visible and not main.forge_page.material_rows[1].visible, "fresh inventory shows discovered materials")
	s.refinery.stock[9] = 7
	main.forge_page.show_state(s)
	check(main.forge_page.material_rows[9].visible, "owned late material stays visible on an early floor")

func _check_layout(context: String) -> void:
	var area: Rect2 = main.get_global_rect()
	var nav: Rect2 = main.nav_bar.get_global_rect()
	check(area.encloses(nav), context + " / navigation remains on screen: " + str(nav))
	check(main.status.text == main.tabs.get_tab_title(main.tabs.current_tab), context + " / page has its own title")
	check(not main.page_context.text.is_empty(), context + " / page has context")
	for node in main.find_children("*", "Control", true, false):
		if not node.is_visible_in_tree():
			continue
		if node is ScrollContainer:
			for child in node.get_children():
				if child is Container and child.visible:
					check(child.size.x <= node.size.x + 1, context + " / horizontal overflow: " + str(child.size))
		if node is Button:
			check(node.size.x >= 47.5 and node.size.y >= 47.5, context + " / touch target: " + node.text + " " + str(node.size))
		if node is Label and not node.text.is_empty():
			check(node.size.x > 1 and node.size.y > 1, context + " / text has space: " + node.text)
		if node is Button or node is Label:
			var rect: Rect2 = node.get_global_rect()
			check(rect.position.x >= -0.5 and rect.end.x <= area.end.x + 0.5, context + " / content off screen: " + str(rect) + " " + str(node.get_path()))
	if main._current_screen() == "excavation":
		check(main.refine_button.get_global_rect().end.y <= nav.position.y, context + " / refining stays above navigation")

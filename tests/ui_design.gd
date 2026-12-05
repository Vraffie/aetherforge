extends SceneTree
const Game = preload("res://simulation/game.gd")
# Real screens at phone/desktop widths; all saves are intercepted in memory.
const Session = preload("res://domains/excavation_session.gd")
const Screens = preload("res://domains/screens.gd")
const Design = preload("res://ui/design.gd")
const FarmContent = preload("res://content/farm.gd")
const ContentCard = preload("res://ui/content_card.gd")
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
		s.guide.restore(s.guide.encode().merged({"step":s.guide.DONE},true))
		if progressed:
			preload("res://tests/component_fixture.gd").prestige(s.prestige,{"reforges":2})
			preload("res://tests/component_fixture.gd").mining(s.mining,{"automation_unlocked":true})
			preload("res://tests/component_fixture.gd").mining(s.mining,{"deepest":30})
			# The Tactics page with its Lab queue filled, so its rows are measured too.
			preload("res://tests/component_fixture.gd").bastion(s.bastion,{"marks":5000,"best":[25,25,25,25,25,25,25,25,25,25]})
			preload("res://tests/component_fixture.gd").tactics(s.tactics,{"cards":{"pierce":1}})
			Game.new(s).act("tactics",{"op":"research","id":"lab_hull"})
			Game.new(s).act("tactics",{"op":"research","id":"lab_ledger"})
			preload("res://tests/component_fixture.gd").mining(s.mining,{"floor_number":24})
			preload("res://tests/component_fixture.gd").guardians(s.guardians,{"beaten":10})
			preload("res://tests/component_fixture.gd").chests(s, "rocks", 100)
			preload("res://tests/component_fixture.gd").research_done(s.research,["survey", "lodes"],true)
			preload("res://tests/component_fixture.gd").automata(s.automata,{"cogs":100000})
			for i in range(4):
				s.automata.buy_automaton()
			for id in s.automata.SHELLS:
				s.automata.buy_shell(id)
			preload("res://tests/component_fixture.gd").mining_edit(s.mining,"ores","fill",[123456789])
			preload("res://tests/component_fixture.gd").forge_fill(s.refinery,123456789)
			_busy_farm(s)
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
				if main._current_screen() == "bastion":
					check(main.tier_label.get_line_count() <= 2, "%s / the tier is read in two lines: %d" % [extent, main.tier_label.get_line_count()])
				if progressed and main._current_screen() == "tactics":
					var found := false
					for label in main.find_children("*", "Label", true, false):
						found = found or (label.is_visible_in_tree() and label.text.begins_with("Queued, place 2"))
					check(found, "%s / the Lab queue is on the Tactics page" % extent)
				if progressed and main._current_screen() == "effigies":
					var shared := false
					for grid in main.effigy_page.body.find_children("*", "GridContainer", true, false):
						shared = shared or grid.columns > 1
					check(shared == (extent.x >= 720), "%s / Effigies lie one to a line only on a narrow page" % extent)
			main.tabs.current_tab = Screens.IDS.find("reforge")
			for view_button in [main.reforge_page.heirloom_tab, main.reforge_page.bench_tab, main.reforge_page.reforge_tab]:
				view_button.pressed.emit()
				await settle()
				_check_layout("%s / prestige view %s" % [extent, view_button.text])
				# A card must let a finger drag reach the scrolling page behind it.
				var cards := 0
				for card in main.reforge_page.find_children("*", "PanelContainer", true, false):
					if card.get_script() == ContentCard:
						cards += 1
						check(card.mouse_filter == Control.MOUSE_FILTER_PASS, "%s / a card passes drags on" % extent)
				check(cards >= 8, "%s / the Reforge views sit on cards: %d" % [extent, cards])
				if view_button == main.reforge_page.heirloom_tab:
					for row in main.reforge_page.rows.values():
						check(row.icon.get_global_rect().end.x <= row.title.get_global_rect().position.x, "%s / an Heirloom's picture is beside its name" % extent)
						var spare: bool = not row.buy.get_meta("offered")
						check(row.buy.visible == (not spare or not row.buy.get_parent().vertical), "%s / a spare button leaves no hole" % extent)
			if progressed:
				await _farm_states(extent)
			main.tabs.current_tab = Screens.IDS.find("statistics")
			main.statistics_page.areas_button.pressed.emit()
			await settle()
			_check_layout("%s / statistics areas" % extent)
			main.statistics_page.areas_button.pressed.emit()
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
			await settle()
			_check_layout("%s / menu tiles" % extent)
			main.menu_page.set_editing(true)
			await settle()
			_check_layout("%s / pin editing" % extent)
			main.menu_page.set_editing(false)
		check(before == main.codec.encode(s, 1), "resizing and browsing must preserve game state")
	check(Design.amount(123456789) == "123m" and Design.amount(12345678) == "12.3m" and Design.amount(999999) == "999k", "large HUD balances stay compact")
	var safe: Dictionary = Design.safe_margins(Vector2(360, 800), Vector2i(1080, 2400), Rect2i(0, 138, 1080, 2160))
	check(safe.top == 62 and safe.bottom == 50, "physical safe areas map to logical margins")
	await _badge_above_seam()
	main.free()
	for failure in failures.slice(0, 60):
		push_error(failure)
	print(JSON.stringify({"suite": "ui_design", "passed": failures.is_empty(), "failures": failures.size()}))
	quit(0 if failures.is_empty() else 1)

# A chosen bar button shows a lit bar at its foot: "New" must not lie under it.
func _badge_above_seam() -> void:
	var button = preload("res://ui/screen_button.gd").new("nav.menu", "Menu", 24.0, 64.0)
	button.size = Vector2(64, 64)
	root.add_child(button)
	button.set_note("New")
	await settle()
	var gap: float = button.get_global_rect().end.y - button.note.get_global_rect().end.y
	check(gap >= button.SEAM - 0.5, "a button's note stays above the chosen bar: %s" % gap)
	button.free()

# Planted and ripe plots, a full bench and a working meal and tonic.
func _busy_farm(s) -> void:
	var farm = s.ventures.farm
	preload("res://tests/component_fixture.gd").rank_levels(s.ventures,{"farm_plots": 3, "farm_burner": 2})
	preload("res://tests/component_fixture.gd").farm(farm,{"plots":[{"crop": "embercap", "left": 0}, {"crop": "ironroot", "left": 500000}, {"crop": "sunthread", "left": 2000000}, {}]})
	preload("res://tests/component_fixture.gd").farm(farm,{"crops":{"embercap": 999, "ironroot": 999, "lampmoss": 999, "rimecap": 999, "sunthread": 999}})
	for entry in FarmContent.ITEMS:
		preload("res://tests/component_fixture.gd").farm_value(farm,"held",entry.id,20)
	preload("res://tests/component_fixture.gd").farm_erase(farm,"held","hearth_pie")
	for id in ["deepsteel", "quickening", "moss_pottage"]:
		preload("res://tests/component_fixture.gd").farm_append(farm,"queue",{"id": id, "left": 1200, "cycle": 0, "tier": 9})
	preload("res://tests/component_fixture.gd").farm(farm,{"slots":{"meal": {"id": "hearth_pie", "left": 12000}, "tonic": {"id": "deepsteel", "left": 7200}}})
	preload("res://tests/component_fixture.gd").farm(farm,{"eaten":20})

# The farm screens with a confirmation waiting, and the screens naming what works.
func _farm_states(extent: Vector2i) -> void:
	for pair in [["cultivation", "Uproot? "], ["provisions", "Replace "], ["provisions", "Cancel? "]]:
		main.tabs.current_tab = Screens.IDS.find(pair[0])
		main._refresh()
		var page = main.venture_pages[pair[0]]
		var asked: Array = page.buttons.filter(func(button): return button.has_meta("words") and button.visible and not button.disabled and button.get_meta("words")[1].begins_with(pair[1]))
		check(not asked.is_empty(), "%s / a button asks '%s'" % [extent, pair[1]])
		if asked.is_empty():
			continue
		asked[0].pressed.emit()
		await settle()
		check(asked[0].text.begins_with(pair[1]), "%s / the question is shown: %s" % [extent, asked[0].text])
		_check_layout("%s / %s asking %s" % [extent, pair[0], pair[1]])
		page.disarm()
	var farm = main.session.ventures.farm
	var working: Dictionary = farm.state_view().slots.tonic.duplicate()
	for pair in [["excavation", "deepsteel"], ["guardians", "gatebreaker"], ["bastion", "bulwark"]]:
		preload("res://tests/component_fixture.gd").farm_nested(farm,"slots","tonic","id",pair[1])
		main.tabs.current_tab = Screens.IDS.find(pair[0])
		main._refresh()
		await settle()
		check(main.working_note.visible, "%s / %s names what is working" % [extent, pair[0]])
		_check_layout("%s / %s with a working note" % [extent, pair[0]])
	preload("res://tests/component_fixture.gd").farm_slot(farm,"tonic",working)

func _discovery() -> void:
	var s = main.session
	main.tabs.current_tab = Screens.IDS.size()
	main._refresh()
	var market = main.menu_page.tiles.market
	check(market.visible and market.locked and market.tooltip_text.contains("Locked: "), "a fresh menu shows locked goals")
	check(main.forge_page.material_rows[0].visible and not main.forge_page.material_rows[1].visible, "fresh inventory shows discovered materials")
	preload("res://tests/component_fixture.gd").forge_stock(s.refinery,9,7)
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

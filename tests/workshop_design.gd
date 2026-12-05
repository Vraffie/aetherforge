extends SceneTree
# Exercise the shipped scene, its real signals and the same action/save controller.
const PurchaseRow = preload("res://ui/purchase_row.gd")
const Session = preload("res://domains/excavation_session.gd")
const Screens = preload("res://domains/screens.gd")
const Upgrades = preload("res://domains/mining/upgrades.gd")
const UpgradeBalance = preload("res://content/balance/upgrades.gd")
class MemorySave extends "res://persistence/excavation_save.gd":
	func open_slots(_slot: String, _older: Array[String], _time: int) -> Dictionary:
		return {"loaded": {}, "can_save": false, "notice": ""}
const Design = preload("res://ui/design.gd")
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
func fixture(progressed: bool):
	var s := Session.new()
	s.guide.restore(s.guide.encode().merged({"step":s.guide.DONE},true))
	if progressed:
		preload("res://tests/component_fixture.gd").prestige(s.prestige,{"reforges":1})
		preload("res://tests/component_fixture.gd").guardians(s.guardians,{"beaten":10})
		preload("res://tests/component_fixture.gd").mining(s.mining,{"deepest":30})
		preload("res://tests/component_fixture.gd").mining(s.mining,{"automation_unlocked":true})
		s.xp.restore(preload("res://domains/player_level.gd").total_for(30))
		preload("res://tests/component_fixture.gd").forge_fill(s.refinery,9223372036854775807)
		preload("res://tests/component_fixture.gd").mining_edit(s.mining,"ores","fill",[9223372036854775807])
		s.navigation.restore_pins(["settings", "market", "reforge"])
	return s
func _run() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	main = load("res://ui/workshop.tscn").instantiate()
	main.codec = MemorySave.new()
	root.add_child(main)
	main.set_process(false)
	await settle()
	var shell = main.workshop
	for progressed in [false,true]:
		main.session = fixture(progressed)
		main.guardians_seen = main.session.guardians.beaten()
		main._refresh()
		var before: String = main.codec.encode(main.session,1)
		for extent in [Vector2i(360,800),Vector2i(375,667),Vector2i(390,844),Vector2i(412,915),Vector2i(430,932),Vector2i(667,375),Vector2i(844,390),Vector2i(932,430),Vector2i(720,900),Vector2i(768,1024),Vector2i(800,1280),Vector2i(820,1180),Vector2i(834,1194),Vector2i(1024,1366),Vector2i(1024,768),Vector2i(1180,820),Vector2i(1280,800),Vector2i(1366,1024),Vector2i(1280,720),Vector2i(1440,810),Vector2i(1920,1080)]:
			root.size = extent
			main.size = Vector2(extent)
			main._workshop_screen("excavation")
			await settle()
			check(main._current_screen() == "excavation","returning to Mine keeps the selected tab")
			var context := "%s / progressed %s" % [extent,progressed]
			if shell.mobile:
				check(shell.mobile_hud.is_visible_in_tree() and not shell.hud.is_visible_in_tree() and shell.mobile_hud.size.y <= 80,context+" / compact phone HUD %s" % shell.mobile_hud.size)
			else:
				check(shell.hud.size.y == 40 and not shell.mobile_hud.is_visible_in_tree(),context+" / slim HUD")
				check(shell.cap.text.ends_with("%d%%" % preload("res://content/balance/progression.gd").offline_percent),context+" / the away cap states the offline rate: "+shell.cap.text)
			check(shell.mobile == (extent.x < 1000),context+" / layout breakpoint")
			check(shell.rail.visible != shell.mobile and shell.bottom.visible == shell.mobile,context+" / one navigation")
			if shell.mobile:
				var shown: Array = shell.mobile_buttons.keys().filter(func(id): return shell.mobile_buttons[id].visible)
				check(shown.has("") and shown.size() >= 2 and shown.size() <= 5,context+" / bottom bar holds the menu and pins %s" % [shown])
				check(shell.work_area.vertical == not (extent.x >= 600 and extent.y < 600),context+" / compact landscape layout")
				check(main.get_global_rect().encloses(shell.bottom.get_global_rect()),context+" / fixed bar remains visible")
				for id in shell.mobile_buttons:
					var button = shell.mobile_buttons[id]
					if button.visible and button.caption.text != "":
						var words: float = button.caption.get_theme_font("font").get_string_size(button.caption.text, HORIZONTAL_ALIGNMENT_LEFT, -1, button.caption.get_theme_font_size("font_size")).x
						check(words <= button.size.x - button.SIDE * 2,context+" / a bar caption clears its frame: %s %s in %s" % [button.caption.text, words, button.size.x])
			else:
				check(shell.rail.size.x == 76 and absf(shell.inspector.size.x - clampf((extent.x - 76) * 0.35, 360, 480)) < 1,context+" / rail and inspector dimensions")
			check(main.get_global_rect().encloses(shell.world_frame.get_global_rect()),context+" / mine fits screen")
			check(main.get_global_rect().encloses(shell.inspector.get_global_rect()),context+" / inspector fits screen")
			check(shell.inspector.is_visible_in_tree() != shell.stacked,context+" / only a phone keeps the panel off the mine")
			for tab in ["Tools","Finds","Crew"]:
				shell.open_panel(tab)
				await settle()
				if shell.stacked:
					check(main._current_screen() == tab.to_lower() and shell.inspector.is_visible_in_tree() == false and main.get_global_rect().encloses(shell.pages_host.get_global_rect()),context+" / "+tab+" screen fits screen")
				else:
					check(shell.inspector.is_visible_in_tree() and main.get_global_rect().encloses(shell.inspector.get_global_rect()),context+" / "+tab+" panel fits screen")
				for category in Upgrades.MENUS:
					shell._show_equipment(category)
					await settle()
					layout(context+" / "+tab+" / "+category)
					if tab == "Tools":
						for id in shell.upgrade_cards:
							var expected: bool = UpgradeBalance.tracks[id].menu == category and (id != "drill" or progressed)
							check(shell.upgrade_cards[id].card.visible == expected,context+" / upgrade accessible "+id)
			shell.close_panel()
			main._workshop_screen("excavation")
			await settle()
			for i in main.mine_floor.shown():
				var position: Vector2 = main.mine_floor.rock_position(i)
				check(Rect2(Vector2.ZERO,main.mine_floor.size).has_point(position),context+" / rock reachable "+str(i))
				check(main.mine_floor.rock_at(position) == i,context+" / correct target "+str(i))
				if main.keg_button.visible:
					check(not main.keg_button.get_global_rect().grow(main.mine_floor.rock_radius()).has_point(main.mine_floor.get_global_transform() * position),context+" / tactical action does not cover rock "+str(i))
			# Secondary pages keep their layouts; exercise them at representative widths.
			if extent.x in [360,390,720,820,1280,1440]:
				for id in Screens.IDS:
					main.tabs.current_tab = Screens.IDS.find(id)
					main._refresh()
					await settle()
					layout(context+" / "+id)
					# A 360 px phone leaves a page 328 px; a wider one pushes the screen sideways.
					if extent.x == 360:
						var needed: float = main.tabs.get_combined_minimum_size().x
						check(needed <= extent.x - 32,context+" / "+id+" fits the width: "+str(needed))
					if id == "forge":
						check(main.forge_page.refine_button.is_visible_in_tree() and not main.refine_button.is_visible_in_tree(),context+" / one Refine all on Forge")
			main._workshop_screen("")
			await settle()
			if progressed:
				check(main.menu_page.tiles.settings.visible and main.menu_page.tiles.market.visible,context+" / old pins do not strand screens")
		check(before == main.codec.encode(main.session,1),"browsing and resizing preserve saved state")
		# A game update must not hide a bar button, even briefly: that drops a press.
		root.size = Vector2i(390,844)
		main.size = Vector2(390,844)
		main._workshop_screen("forge")
		await settle()
		var hidden: Array = []
		for id in shell.mobile_buttons:
			var button: Control = shell.mobile_buttons[id]
			if button.visible:
				var watch := func():
					if not button.visible:
						hidden.append(id)
				button.visibility_changed.connect(watch)
		main._refresh()
		main._refresh()
		check(hidden.is_empty(),"a game update leaves the bottom bar in place %s" % [hidden])
		var garden_open: bool = main.session.ventures.screen_open(main.session,"cultivation")
		check(shell.rail_buttons.cultivation.button.disabled != garden_open,"Garden opens only with cultivation")
	await _held_amounts()
	await _gain_popups()
	main.save_notice = "Newer save · writes are disabled"
	main._refresh()
	check(shell.warning.visible and shell.warning.text == main.save_notice,"save warning survives new shell")
	main.save_notice = ""
	await _garden()
	await _panel_from_menu()
	main._workshop_screen("excavation")
	await settle()
	check(not main.mine_guardian_button.is_visible_in_tree(),"guardian button waits until the dig has gone past floor 1")
	preload("res://tests/component_fixture.gd").mining(main.session.mining, {"deepest": 3})
	main._refresh()
	await settle()
	check(main.mine_guardian_button.is_visible_in_tree(),"guardian is accessible directly from the mine")
	main.mine_guardian_button.pressed.emit()
	await settle()
	check(main.guardian_screen.visible,"mine guardian button opens the encounter")
	main.guardian_screen.hide()
	await _actions()
	_preview()
	# Maximum workshop levels must not index a nonexistent fifth alloy.
	main.session = fixture(true)
	preload("res://tests/component_fixture.gd").mining(main.session.mining,{"damage":40})
	for id in main.session.mining.levels():
		if UpgradeBalance.tracks.has(id):
			preload("res://tests/component_fixture.gd").mining_path(main.session.mining,"levels",[id],UpgradeBalance.tracks[id].max)
	main._refresh()
	for id in shell.upgrade_cards:
		check(shell.upgrade_cards[id].buy.disabled,"maximum level disabled: "+id)
	main.free()
	for failure in failures.slice(0,50):
		push_error(failure)
	print(JSON.stringify({"suite":"workshop_design","passed":failures.is_empty(),"failures":failures.size()}))
	quit(0 if failures.is_empty() else 1)
# The longest amounts in every phone chip, with the Reforge cue on Temper.
func _held_amounts() -> void:
	root.size = Vector2i(360,800)
	main.size = Vector2(360,800)
	var held: String = Design.notation
	for notation in ["standard","scientific","engineering"]:
		for amount in [850000,999000000000]:
			Design.notation = notation
			var s = fixture(true)
			var F = preload("res://tests/component_fixture.gd")
			F.prestige(s.prestige,{"temper":amount})
			F.market(s.market,{"gold":amount})
			F.bastion(s.bastion,{"marks":amount})
			s.xp.restore(preload("res://domains/player_level.gd").total_for(60))
			main.session = s
			main._refresh()
			main._workshop_screen("excavation")
			await settle()
			main._refresh()
			await settle()
			var hud = main.workshop.mobile_hud
			check(hud.values.temper.text.ends_with("▲"),"a Reforge is on offer in the held amounts case")
			layout("360x800 / held amounts %s %d" % [notation,amount])
	Design.notation = held

# A rise in a held amount shows as "+N" under its phone chip.
func _gain_popups() -> void:
	root.size = Vector2i(360,800)
	main.size = Vector2(360,800)
	var F = preload("res://tests/component_fixture.gd")
	var s = fixture(true)
	F.market(s.market,{"gold":100})
	main.session = s
	main._refresh()
	main._workshop_screen("excavation")
	await settle()
	main._refresh()
	var hud = main.workshop.mobile_hud
	check(not hud.popups.has("gold"),"nothing is shown for what a game already held")
	F.market(s.market,{"gold":125})
	main._refresh()
	check(hud.popups.has("gold") and hud.popups.gold.text == "+25","a gain is shown under its chip")
	F.market(s.market,{"gold":150})
	main._refresh()
	F.market(s.market,{"gold":10})
	main._refresh()
	check(hud.popups.has("gold") and hud.popups.gold.text == "+50","gains add up while shown and spending adds nothing")
	await settle()
	if hud.popups.has("gold"):
		var area: Rect2 = hud.popups.gold.get_global_rect()
		check(area.position.x >= 0 and area.end.x <= 360,"the gain stays on screen %s" % area)
	var other = fixture(true)
	F.market(other.market,{"gold":900})
	main.session = other
	main._refresh()
	check(not hud.popups.has("gold"),"another game starts without a gain")

# Garden opens at its floor, and what is working is named in both layouts.
func _garden() -> void:
	var shell = main.workshop
	main.session = fixture(false)
	main._workshop_screen("excavation")
	main._refresh()
	check(shell.rail_buttons.cultivation.button.disabled,"Garden is locked in a new game")
	main.session = fixture(true)
	main.guardians_seen = main.session.guardians.beaten()
	preload("res://tests/component_fixture.gd").statistics(main.session, "best_floor", 30)
	main._refresh()
	check(not shell.rail_buttons.cultivation.button.disabled,"Garden opens once reached")
	var farm = main.session.ventures.farm
	preload("res://tests/component_fixture.gd").farm(farm,{"held":{"embercap_ration": 1}})
	for extent in [Vector2i(360,800),Vector2i(1440,810)]:
		root.size = extent
		main.size = Vector2(extent)
		shell.rail_buttons.cultivation.button.pressed.emit()
		await settle()
		check(main._current_screen() == "cultivation","Garden leads to Cultivation")
		layout("%s / garden" % extent)
		main._workshop_screen("excavation")
		if farm.state_view().slots.is_empty():
			main._refresh()
			check(not shell.preparations_box.visible,"nothing working, nothing named")
			main._do("provision_use",{"id":"embercap_ration","replace":false})
		main._refresh()
		await settle()
		check(shell.preparations_box.is_visible_in_tree() and shell.preparations.text.contains("Embercap ration"),"%s / the mine names the meal: %s" % [extent,shell.preparations.text])
		layout("%s / working" % extent)
	check(shell.buff.text == "1 active preparation","the top bar counts it")
	main._workshop_screen("forge")
	main._refresh()
	check(not shell.preparations_box.visible,"the Forge does not name it")
func layout(context: String) -> void:
	for node in main.workshop.find_children("*","Control",true,false):
		if not node.is_visible_in_tree():
			continue
		if node is ScrollContainer:
			for child in node.get_children():
				if child is Container and child.visible:
					check(child.size.x <= node.size.x+1,context+" / scroll overflow "+str(child.size))
		if node is PurchaseRow:
			check(node.size.y <= 56.5, context+" / compact purchase row")
		if node is Button:
			check(node.size.x >= 47.5 and node.size.y >= 47.5,context+" / touch target "+node.text+str(node.size))
		if (node is Label and node.autowrap_mode == TextServer.AUTOWRAP_OFF and node.text_overrun_behavior == TextServer.OVERRUN_NO_TRIMMING) and not node.text.contains("\n"):
			var font: Font = node.get_theme_font("font")
			var wide := font.get_string_size(node.text,HORIZONTAL_ALIGNMENT_LEFT,-1,node.get_theme_font_size("font_size")).x
			check(wide <= node.size.x+1.5 or node.clip_text == false and node.size.x >= wide-1.5,context+" / label text clips "+node.text+" "+str(node.size))
		if node is Button or node is Label:
			var rect: Rect2 = node.get_global_rect()
			check(rect.position.x >= -0.5 and rect.end.x <= main.size.x+0.5,context+" / horizontal bounds "+str(node.get_path()))
# On a phone the Tools, Finds and Crew panel is reached through Menu only.
func _panel_from_menu() -> void:
	var shell = main.workshop
	var menu = main.menu_page
	main.session = fixture(false)
	root.size = Vector2i(390,844)
	main.size = Vector2(390,844)
	main._workshop_screen("excavation")
	await settle()
	check(not shell.inspector.is_visible_in_tree() and shell.meters.is_visible_in_tree() and not shell.mobile_buttons.close.visible,"the mine screen is the mine alone")
	shell.mobile_buttons[""].pressed.emit()
	await settle()
	for tab in ["Tools","Finds","Crew"]:
		check(menu.panel_tiles[tab].is_visible_in_tree(),"Menu offers "+tab)
	check(menu.panels.get_index() < menu.headers.reforge.get_index() and menu.headers.reforge.get_index() < menu.headers.permanent.get_index() and menu.headers.permanent.get_index() < menu.headers.other.get_index(),"This Reforge sits just under At the mine")
	menu.panel_tiles.Crew.pressed.emit()
	await settle()
	check(main._current_screen() == "crew" and main.tabs.get_tab_title(main.tabs.current_tab) == "Crew" and shell.crew_view.is_visible_in_tree() and not shell.tools_view.is_visible_in_tree(),"a Menu entry opens its own screen")
	check(shell.mobile_buttons.close.visible and shell.mobile_buttons[""].button_pressed and not shell.mobile_buttons.excavation.button_pressed,"the screen belongs to Menu on the bar")
	check(main.status.text == "Crew" and not shell.inspector.is_visible_in_tree() and shell.pages_host.is_visible_in_tree(),"a section screen has a title and no panel")
	layout("screen from menu")
	for tab in ["Tools","Finds"]:
		menu.panel_tiles[tab].pressed.emit()
		await settle()
		check(main._current_screen() == tab.to_lower(),"Menu opens "+tab)
	main._refresh()
	main._refresh()
	check(main._current_screen() == "finds","a game update leaves the open screen in place")
	for leaving in ["close","excavation"]:
		shell.open_panel("Tools")
		main._refresh()
		shell.mobile_buttons[leaving].pressed.emit()
		await settle()
		check(not shell.inspector.is_visible_in_tree() and main._current_screen() == "excavation",leaving+" returns to the mine")
	shell.open_panel("Tools")
	main._workshop_screen("forge")
	main._workshop_screen("excavation")
	await settle()
	check(not shell.panel_open,"leaving the mine shuts the panel")
	shell.meters.get_child(1).pressed.emit()
	await settle()
	check(shell.finds_view.is_visible_in_tree(),"a find meter opens Finds")
	shell.close_panel()
	main._workshop_screen("")
	menu.edit_button.pressed.emit()
	check(menu.panel_tiles.Tools.disabled,"panel entries cannot be pinned")
	menu.edit_button.pressed.emit()
	root.size = Vector2i(1440,810)
	main.size = Vector2(1440,810)
	main._workshop_screen("")
	await settle()
	check(not menu.panels.visible,"a wide window keeps the panel beside the mine")
func _actions() -> void:
	main.session = fixture(false)
	main._workshop_screen("excavation")
	main.workshop._show_drawer("Tools")
	main.workshop._show_equipment("Upgrades")
	main._refresh()
	check(main.workshop.upgrade_cards.pickaxe.buy.disabled,"unaffordable purchase is disabled")
	preload("res://tests/component_fixture.gd").mining(main.session.mining,{"automation_unlocked":true})
	preload("res://tests/component_fixture.gd").forge_stock(main.session.refinery,0,1)
	main._refresh()
	check(is_equal_approx(main.workshop.upgrade_cards.drill.buy.funding, 1.0 / 3.0), "partial row shows real held/cost ratio")
	check(main.workshop.upgrade_cards.drill.buy.disabled, "partly funded row cannot purchase")
	check(main.workshop.upgrade_cards.pickaxe.buy.funding == 1.0 and not main.workshop.upgrade_cards.pickaxe.buy.disabled, "fully funded row is available")
	check(main.workshop.upgrade_cards.pickaxe.level.text == "1", "current level is displayed separately in monospace")
	var expected: int = main.session.strike_damage_at(2)
	main.workshop.upgrade_cards.pickaxe.buy.pressed.emit()
	check(main.session.mining.damage() == 2 and main.session.refinery.stock()[0] == 0,"real purchase signal spends exact cost")
	check(main.session.strike_damage() == expected,"displayed preview matches purchased damage")
	var hp: int = main.session.mining.nodes()[0]
	main.mine_floor.strike_requested.emit(0)
	check(main.session.mining.nodes()[0] < hp,"world hit routes through authoritative action")
	preload("res://tests/component_fixture.gd").mining_path(main.session.mining,"ores",[0],5)
	main._refresh()
	main.refine_button.pressed.emit()
	check(main.session.refinery.remaining() > 0 and main.session.mining.ores()[0] == 0,"refine action still starts a paid batch")
	main.workshop.repeat_button.button_pressed = true
	check(main.session.mining.repeating(),"repeat toggle retains action wiring")
	preload("res://tests/component_fixture.gd").mining(main.session.mining,{"automation_unlocked":true})
	main._refresh()
	main.workshop.auto_button.button_pressed = true
	check(main.session.mining.auto_enabled(),"auto toggle retains action wiring")
	main.workshop.claim_crew.pressed.emit()
	check(main.session.automata.count() == 1,"free automaton remains claimable")
	preload("res://tests/component_fixture.gd").chests(main.session, "rocks", 20)
	main._refresh()
	main.workshop.find_buttons.cache.pressed.emit()
	check(main.session.chests.count("caches") == 1,"Finds opens the real cache")
	main._workshop_screen("forge")
	check(main.forge_page.refine_button.is_visible_in_tree() and not main.refine_button.is_visible_in_tree(),"Forge shows one Refine all")
	main._workshop_screen("excavation")
	await settle()
	check(main._current_screen() == "excavation" and main.workshop.world_frame.is_visible_in_tree(),"Forge → Mine navigation is stable")
	check(main.refine_button.get_parent() == main.workshop.forge_actions,"refine stays in Tools")
	var shell = main.workshop
	check(shell.tabs_row.is_visible_in_tree() and shell.tools_view.get_parent() == shell.drawer_stack,"beside the mine the panel keeps its tabs")
	shell.drawer_buttons.Crew.pressed.emit()
	check(shell.crew_view.is_visible_in_tree() and not shell.tools_view.is_visible_in_tree() and main._current_screen() == "excavation","a tab shows its section beside the mine")
	shell.drawer_buttons.Tools.pressed.emit()
	check(shell.tools_view.is_visible_in_tree(),"pressing a tab shows that section")
	main.session.guide.restore(main.session.guide.encode().merged({"step":main.session.guide.CACHE},true))
	main._workshop_guide()
	check(main.workshop._tab == "Finds" and main.workshop.panel_open,"onboarding opens contextual drawer")
	main.session.guide.restore(main.session.guide.encode().merged({"step":main.session.guide.PREVIEW},true))
	main._workshop_screen("reforge")
	check(main.workshop.secondary_guide.visible,"guide completion is available outside Excavation")
	main.workshop.secondary_guide.pressed.emit()
	check(main.session.guide.step() == main.session.guide.DONE,"guide can finish from Reforge")
	main.mine_floor.reduced_motion = true
	var position: Vector2 = main.mine_floor.rock_position(0)
	main.mine_floor.lunge = main.mine_floor.LUNGE
	check(position == main.mine_floor.rock_position(0),"reduced motion never shifts hit targets")
func _preview() -> void:
	for level in [1,4,14,39]:
		for edge in [0,3,10]:
			var s = fixture(true)
			preload("res://tests/component_fixture.gd").mining(s.mining,{"damage":level})
			preload("res://tests/component_fixture.gd").mining_path(s.mining,"levels",["edge"],edge)
			preload("res://tests/component_fixture.gd").prestige_path(s.prestige,"heirlooms","maul",2)
			s.apply_bonuses()
			var before: String = main.codec.encode(s,1)
			var preview: int = s.strike_damage_at(level+1)
			check(before == main.codec.encode(s,1),"preview has no side effects")
			check(s.buy("pickaxe",1) == 1 and s.strike_damage() == preview,"preview includes bonuses and integer rounding")

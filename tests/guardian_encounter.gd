extends SceneTree
const Session = preload("res://domains/excavation_session.gd")
const Roster = preload("res://content/guardian_roster.gd")
const Art = preload("res://art/guardian_portrait.gd")
const Element = preload("res://art/guardian_element.gd")
const Materials = preload("res://content/materials.gd")
const Guardians = preload("res://domains/mining/guardians.gd")
const Screen = preload("res://ui/guardian_screen.gd")
const Orientation = preload("res://ui/orientation.gd")
class MemorySave extends "res://persistence/excavation_save.gd":
	func open_slots(_slot: String, _older: Array[String], _time: int) -> Dictionary:
		return {"loaded":{},"can_save":false,"notice":""}
var failures: Array[String] = []
var main
func check(ok: bool, note: String) -> void:
	if not ok:
		failures.append(note)
func _initialize() -> void:
	_run.call_deferred()
func settle() -> void:
	for frame in range(6):
		await process_frame
func _run() -> void:
	var names: Dictionary = {}
	var shapes: Dictionary = {}
	var last_height := 0.0
	var last_width := 0.0
	check(Roster.NAMES.size() == 90,"exactly 90 guardian names")
	for index in range(Roster.COUNT):
		var info := Roster.entry(index)
		if index < Guardians.COUNT:
			check(info.name == preload("res://domains/mining/ladder.gd").title(index),"existing guardian identity remains consistent")
		check(info.floor == (index+1)*3,"every third floor: "+str(index))
		check(not names.has(info.name),"unique guardian name: "+info.name)
		names[info.name] = true
		var parts := Art.geometry(index)
		var bounds := Rect2(parts[0].points[0],Vector2.ZERO)
		for part in parts:
			check(not Geometry2D.triangulate_polygon(part.points).is_empty(),"triangulatable polygon: "+str(index))
			for point in part.points:
				check(point.is_finite(),"finite geometry: "+str(index))
				bounds = bounds.expand(point)
		var grown := Art.grown(index)
		check(grown.size() == parts.size(),"every part is drawn: "+str(index))
		for i in range(grown.size()):
			# A part that fell back to its straight outline would keep its corner count.
			check(grown[i].points.size() > parts[i].points.size()*4,"organic outline: "+str(index))
			check(not Geometry2D.triangulate_polygon(grown[i].points).is_empty(),"fillable organic outline: "+str(index))
		check(bounds.size.y > last_height and bounds.size.x > last_width,"increasing silhouette presence: "+str(index))
		last_height = bounds.size.y
		last_width = bounds.size.x
		var signature := str(parts).sha256_text()
		check(not shapes.has(signature),"unique guardian geometry: "+str(index))
		shapes[signature] = true
	for index in range(Roster.COUNT):
		var expected: int = index if index < Guardians.COUNT else -1
		check(Element.tier(index) == expected,"ore element follows the mine layer: "+str(index))
		var themed: int = -1 if expected >= 0 else (index-Guardians.COUNT)/Element.PER_THEME
		check(Element.theme(index) == themed,"below the mine, ten guardians to a theme: "+str(index))
		check(Element.accent(index).a == 1.0,"every guardian has an element colour: "+str(index))
		if expected >= 0:
			check(Materials.tier_of(Roster.entry(index).floor) == expected,"element matches the ore on its floor: "+str(index))
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	main = load("res://ui/workshop.tscn").instantiate()
	main.codec = MemorySave.new()
	root.add_child(main)
	main.set_process(false)
	await settle()
	var s := Session.new()
	s.guide.restore(s.guide.encode().merged({"step":s.guide.DONE},true))
	preload("res://tests/component_fixture.gd").mining(s.mining,{"deepest":3})
	preload("res://tests/component_fixture.gd").mining(s.mining,{"floor_number":3})
	s.mining.reset_trial_nodes()
	preload("res://tests/component_fixture.gd").mining(s.mining,{"damage":10})
	s.apply_bonuses()
	main.session = s
	main._refresh()
	await settle()
	var view = main.guardian_screen
	check(not view.visible,"reaching a guardian never opens the screen by itself")
	check(ProjectSettings.get_setting("display/window/handheld/orientation") == DisplayServer.SCREEN_PORTRAIT,"the game is locked to portrait")
	for phone in [[Vector2i(1170,2532),460],[Vector2i(2532,1170),460],[Vector2i(1080,2400),420],[Vector2i(720,1600),320],[Vector2i(1080,2400),0]]:
		check(Orientation.wanted(phone[0],phone[1]) == DisplayServer.SCREEN_PORTRAIT,"a phone stays in portrait: %s" % [phone])
	for tablet in [[Vector2i(1640,2360),264],[Vector2i(2560,1600),280],[Vector2i(1200,1920),320]]:
		check(Orientation.wanted(tablet[0],tablet[1]) == DisplayServer.SCREEN_SENSOR,"a tablet rotates: %s" % [tablet])
	var saved: String = main.codec.encode(s,1)
	main.guardian_panel.open_button.pressed.emit()
	check(view.visible,"the panel opens the screen")
	check(view.title_label.text == Roster.NAMES[0],"first guardian identity")
	check(not view.challenge_button.disabled,"reached guardian can fight")
	check(view.chooser.item_count == Roster.COUNT+1,"the list holds the whole roster and one divider")
	# Every element draws, and only a living guardian on show moves.
	for index in range(Roster.COUNT):
		view._look(index)
		await process_frame
		check(view.art.moving(),"a living guardian moves: "+str(index))
	var before: float = view.art.clock
	await settle()
	check(view.art.clock > before,"the animation clock runs while shown")
	main._apply_motion(true)
	before = view.art.clock
	await settle()
	check(view.art.reduced_motion and not view.art.moving() and view.art.clock == before,"Reduced motion holds the guardian still")
	main._apply_motion(false)
	view.art.show_guardian(0,true)
	before = view.art.clock
	await settle()
	check(not view.art.moving() and view.art.clock == before,"a beaten guardian is still")
	view.close()
	check(not view.art.moving(),"a closed screen does not animate")
	main.guardian_panel.open_button.pressed.emit()
	for extent in [Vector2i(360,800),Vector2i(375,667),Vector2i(390,844),Vector2i(720,900),Vector2i(768,1024),Vector2i(820,1180),Vector2i(1024,768),Vector2i(1280,720),Vector2i(1440,810),Vector2i(1920,1080)]:
		root.size = extent
		main.size = Vector2(extent)
		for index in [0,9,10,44,89]:
			view._look(index)
			await settle()
			check(main.get_global_rect().encloses(view.frame.get_global_rect()),"popup bounds: %s / %d" % [extent,index])
			check(view.body.vertical == (extent.x < Screen.SIDE_BY_SIDE),"stacked only when narrow: %s" % extent)
			check(view.frame.get_global_rect().encloses(view.art.get_global_rect()) and view.art.size.y >= 150,"art is shown whole: %s / %s" % [extent,view.art.size])
			check(view.scroll.size.y >= 150,"room for the facts: %s / %s" % [extent,view.scroll.size])
			for button in [view.close_button,view.previous_button,view.next_button,view.chooser,view.challenge_button]:
				if button.is_visible_in_tree():
					check(button.size.x >= 48 and button.size.y >= 48,"touch target: %s" % extent)
					check(view.frame.get_global_rect().encloses(button.get_global_rect()),"control inside the screen: %s / %s" % [extent,button.get_global_rect()])
			for control in view.find_children("*","Control",true,false):
				if control.is_visible_in_tree() and (control is Label or control is Button):
					var rect: Rect2 = control.get_global_rect()
					check(rect.position.x >= 0 and rect.end.x <= main.size.x+1,"popup horizontal overflow: %s / %s" % [extent,control.get_path()])
			if index >= Guardians.TOTAL:
				check(not view.challenge_button.visible and view.state_label.text.begins_with("Not available yet"),"future roster is explicitly unavailable")
				check(not view.health_label.visible and not view.health_bar.visible and not view.fight_label.visible and not view.boost_label.visible and not view.reward_label.visible,"no invented numbers or rewards")
	check(main.codec.encode(s,1) == saved,"browsing all previews never changes save state")
	var font: Font = view.chooser.get_popup().get_theme_font("font")
	var entry_height: float = font.get_height(view.chooser.get_popup().get_theme_font_size("font_size")) + view.chooser.get_popup().get_theme_constant("v_separation")
	check(entry_height >= 48,"list entries are touch sized: %s" % entry_height)
	view.chooser.item_selected.emit(view.chooser.get_item_index(44))
	check(view.shown == 44 and view.title_label.text == Roster.NAMES[44],"the list picks the named guardian past the divider")
	view._look(0)
	view.challenge_button.pressed.emit()
	check(s.guardians.fight() > 0,"challenge uses real combat action")
	check(view.challenge_button.disabled and view.state_label.text.begins_with("Fighting"),"live fighting status")
	view.close()
	main._refresh()
	check(not view.visible,"dismissed screen stays closed")
	main.guardian_panel.open_button.grab_focus()
	main.guardian_panel.open_button.pressed.emit()
	await settle()
	view.close()
	check(not main.guardian_panel.open_button.is_visible_in_tree() or root.gui_get_focus_owner() == main.guardian_panel.open_button,"closing gives focus back")
	main.guardian_panel.open_button.pressed.emit()
	preload("res://tests/component_fixture.gd").guardians(s.guardians,{"dealt":Guardians.health(0)-1})
	preload("res://tests/component_fixture.gd").guardians(s.guardians,{"swing":s.strike_interval()-1})
	main.game.step(1,1)
	main._refresh()
	check(s.guardians.beaten() == 1 and view.state_label.text.begins_with("Beaten"),"win stays on defeated guardian and shows result")
	check(not view.challenge_button.visible,"defeated guardian cannot pay rewards twice")
	view._look(1)
	check(view.challenge_button.visible and view.challenge_button.disabled and view.state_label.text.begins_with("Dig to floor 6"),"unreached guardian cannot fight: "+view.state_label.text)
	view._look(89)
	view.challenge_button.pressed.emit()
	check(s.guardians.fight() == 0,"even a synthetic future challenge cannot target the current boss")
	# The hall is its own layer behind the guardian, so breathing does not redraw it.
	var art: Control = view.art
	var hall: Control = art.get_child(0)
	check(hall.show_behind_parent and hall.mouse_filter == Control.MOUSE_FILTER_IGNORE,"the hall covers the guardian or takes its touches")
	art.show_guardian(0,true)
	check(hall.defeated and hall.accent == Element.accent(0),"the hall's fires go out with a beaten guardian")
	art.show_guardian(9,false)
	check(not hall.defeated and hall.accent == Element.accent(9),"the hall takes the shown guardian's element")
	# With a deep guardian open, the page also offers the rank fight instead.
	view.art.show_guardian(0,false)
	check(not view.choice_button.visible,"no choice before a deep guardian is open")
	s.guardians.restore({"beaten":10,"dealt":"0","fight":0,"cooldown":0,"swing":0},30)
	s.guardians.configure_open_floor(60)
	view.open(s)
	for extent in [Vector2i(360,640),Vector2i(360,800),Vector2i(375,667),Vector2i(412,915),Vector2i(768,1024),Vector2i(1280,720),Vector2i(1920,1080)]:
		root.size = extent
		main.size = Vector2(extent)
		for pick in 2:
			await settle()
			var choice: Button = view.choice_button
			check(choice.is_visible_in_tree() and choice.size.x >= 48 and choice.size.y >= 48,"choice touch target: %s" % extent)
			check(view.frame.get_global_rect().encloses(choice.get_global_rect()),"choice inside the screen: %s" % extent)
			check(view.scroll.size.y >= 150,"room for the facts beside the choice: %s / %s" % [extent,view.scroll.size])
			var first: bool = s.guardians.rank_first()
			choice.pressed.emit()
			check(s.guardians.rank_first() != first and view.shown == s.guardians.target(),"the page turns to the picked fight: %s" % extent)
	main.free()
	for failure in failures.slice(0,40):
		push_error(failure)
	print(JSON.stringify({"suite":"guardian_encounter","passed":failures.is_empty(),"failures":failures.size(),"guardians":Roster.COUNT}))
	quit(0 if failures.is_empty() else 1)

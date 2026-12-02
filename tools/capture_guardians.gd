extends SceneTree
## Save-free capture of actual encounter UI and all 90 procedural silhouettes.
const Roster = preload("res://content/guardian_roster.gd")
const Art = preload("res://art/guardian_portrait.gd")
const Session = preload("res://domains/excavation_session.gd")
class MemorySave extends "res://persistence/excavation_save.gd":
	func open_slots(_slot:String,_older:Array[String],_time:int) -> Dictionary:
		return {"loaded":{},"can_save":false,"notice":""}
var destination: String
func _initialize() -> void:
	_run.call_deferred()
func shot(name: String) -> void:
	for frame in range(8):
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(destination.path_join(name+".png"))
func _run() -> void:
	var args := OS.get_cmdline_user_args()
	destination = args[0] if not args.is_empty() else "/tmp/aetherforge-guardians"
	DirAccess.make_dir_recursive_absolute(destination)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(1440,810)
	var main = load("res://ui/workshop.tscn").instantiate()
	main.codec = MemorySave.new()
	root.add_child(main)
	main.set_process(false)
	var s := Session.new()
	s.guide.restore(s.guide.encode().merged({"step":s.guide.DONE},true))
	preload("res://tests/component_fixture.gd").mining(s.mining,{"deepest":3})
	preload("res://tests/component_fixture.gd").mining(s.mining,{"floor_number":3})
	preload("res://tests/component_fixture.gd").mining(s.mining,{"damage":5})
	s.mining.reset_trial_nodes()
	main.session = s
	main._refresh()
	main.guardian_screen.open(s)
	await shot("guardian-desktop")
	# Phones in portrait only; tablets both ways; then more window sizes.
	for extent in [Vector2i(390,844),Vector2i(820,1180),Vector2i(1180,820),Vector2i(360,800)]:
		root.size = extent
		await shot("guardian-"+str(extent.x))
	for extent in [Vector2i(720,900),Vector2i(1280,720),Vector2i(1920,1080)]:
		root.size = extent
		await shot("guardian-"+str(extent.x))
	root.size = Vector2i(390,844)
	main.guardian_screen.chooser.show_popup()
	await shot("guardian-list-390")
	main.guardian_screen.chooser.get_popup().hide()
	main.guardian_screen._look(89)
	await shot("guardian-final-390")
	root.size = Vector2i(1440,810)
	await shot("guardian-final")
	main.free()
	# Nine sheets, ten guardians each, all at the exact same illustration scale.
	root.size = Vector2i(1600,800)
	var canvas := Control.new()
	canvas.theme = preload("res://art/theme.gd").build()
	root.add_child(canvas)
	canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var background := ColorRect.new()
	background.color = preload("res://art/palette.gd").VOID
	canvas.add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for sheet in range(9):
		var cells: Array[Control] = []
		for tile in range(10):
			var index := sheet*10+tile
			var cell := VBoxContainer.new()
			canvas.add_child(cell)
			cell.position = Vector2((tile%5)*320,(tile/5)*400)
			cell.size = Vector2(320,400)
			var portrait := Art.new()
			portrait.custom_minimum_size = Vector2(320,330)
			cell.add_child(portrait)
			portrait.show_guardian(index)
			var label := Label.new()
			label.text = "%02d · %s\nFloor %d" % [index+1,Roster.NAMES[index],Roster.entry(index).floor]
			label.add_theme_font_size_override("font_size",13)
			label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			cell.add_child(label)
			cells.append(cell)
		await shot("roster-%02d" % (sheet+1))
		for cell in cells:
			cell.free()
	canvas.free()
	# Fixture capture of the actual stepped offline progress view from b23b175.
	var catch_up := preload("res://ui/catch_up_view.gd").new()
	root.add_child(catch_up)
	catch_up.show_job({"seconds":28800,"left":144000})
	root.size = Vector2i(1440,810)
	await shot("catch-up-desktop")
	root.size = Vector2i(390,844)
	await shot("catch-up-phone")
	catch_up.free()
	quit()

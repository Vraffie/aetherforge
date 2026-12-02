extends SceneTree
# Fixture-only visual review. Does not read or write player saves.
# godot --path . --script res://tools/capture_workshop.gd -- /tmp/ui-previews
class MemorySave extends "res://persistence/excavation_save.gd":
	func open_slots(_slot:String,_older:Array[String],_time:int) -> Dictionary:
		return {"loaded":{},"can_save":false,"notice":""}
const Session = preload("res://domains/excavation_session.gd")
const Level = preload("res://domains/player_level.gd")
var main
var destination: String
func _initialize() -> void:
	_run.call_deferred()
func frames() -> void:
	for i in range(8):
		await process_frame
	await RenderingServer.frame_post_draw
func shot(name:String) -> void:
	await frames()
	root.get_texture().get_image().save_png(destination.path_join(name+".png"))
func _run() -> void:
	var arguments := OS.get_cmdline_user_args()
	destination = arguments[0] if not arguments.is_empty() else OS.get_user_data_dir().path_join("ui-previews")
	DirAccess.make_dir_recursive_absolute(destination)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(1440,810)
	main = load("res://ui/workshop.tscn").instantiate()
	main.codec = MemorySave.new()
	root.add_child(main)
	main.set_process(false)
	var s = Session.new()
	preload("res://tests/component_fixture.gd").prestige(s.prestige,{"heirloom_seed":77})
	s.guide.restore(s.guide.encode().merged({"step":s.guide.DONE},true))
	preload("res://tests/component_fixture.gd").guardians(s.guardians,{"beaten":4})
	preload("res://tests/component_fixture.gd").mining(s.mining,{"deepest":14})
	preload("res://tests/component_fixture.gd").mining(s.mining,{"floor_number":14})
	s.mining.reset_trial_nodes()
	preload("res://tests/component_fixture.gd").mining(s.mining,{"damage":14})
	s.xp.restore(Level.total_for(22))
	preload("res://tests/component_fixture.gd").mining(s.mining,{"automation_unlocked":true})
	preload("res://tests/component_fixture.gd").mining(s.mining,{"auto_enabled":true})
	preload("res://tests/component_fixture.gd").prestige(s.prestige,{"reforges":1})
	preload("res://tests/component_fixture.gd").mining_path(s.mining,"ores",[4],12450)
	preload("res://tests/component_fixture.gd").forge_fill(s.refinery,382)
	preload("res://tests/component_fixture.gd").forge_stock(s.refinery,0,1)
	s.refine_all()
	s.refinery.advance(24)
	preload("res://tests/component_fixture.gd").mining_path(s.mining,"ores",[4],12450)
	preload("res://tests/component_fixture.gd").market(s.market,{"gold":5120})
	preload("res://tests/component_fixture.gd").bastion(s.bastion,{"marks":94})
	preload("res://tests/component_fixture.gd").prestige(s.prestige,{"temper":85})
	preload("res://tests/component_fixture.gd").automata(s.automata,{"cogs":5000})
	s.automata.buy_automaton()
	s.automata.buy_automaton()
	preload("res://tests/component_fixture.gd").automata(s.automata,{"targets":[[6],[12]]})
	s.apply_bonuses()
	main.session = s
	main.guardians_seen = s.guardians.beaten()
	main._refresh()
	await shot("excavation-desktop")
	for extent in [Vector2i(1280,720),Vector2i(390,844),Vector2i(360,800),Vector2i(768,1024),Vector2i(820,1180),Vector2i(1024,768),Vector2i(844,390)]:
		root.size = extent
		await shot("excavation-"+str(extent.x))
	root.size = Vector2i(390,844)
	main.workshop._show_drawer("Finds")
	await shot("finds-mobile")
	main.workshop._show_drawer("Crew")
	await shot("crew-mobile")
	main.workshop._show_drawer("Tools")
	main._workshop_screen("forge")
	await shot("forge-mobile")
	main._workshop_screen("excavation")
	main.session = Session.new()
	main._refresh()
	root.size = Vector2i(390,844)
	await shot("excavation-fresh")
	main.free()
	quit()

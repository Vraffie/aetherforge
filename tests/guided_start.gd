extends SceneTree
const Session = preload("res://domains/excavation_session.gd")
const Save = preload("res://persistence/excavation_save.gd")
var failures: Array[String] = []

func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var main = load("res://ui/main.tscn").instantiate()
	main.can_save = false
	root.add_child(main)
	main.set_process(false)
	main.can_save = false
	main.session = Session.new()
	main._refresh()
	var s = main.session
	var g = s.guide
	var codec = Save.new()
	check(main.guide_panel.visible and g.step() == g.ORE, "new player sees the first objective")
	main.guide_toggle.pressed.emit()
	for index in range(5):
		while s.mining.nodes()[index] > 0:
			main.mine_floor.strike_requested.emit(index)
	check(g.paused() and g.step() == g.ORE, "skipping allows normal play")
	var loaded: Dictionary = codec.decode(codec.encode(s, 10))
	check(loaded.session.guide.paused(), "skip persists")
	main.guide_toggle.pressed.emit()
	check(g.step() == g.BAR, "resume credits prior progress")
	main.refine_button.pressed.emit()
	main._process(3.0)
	check(g.step() == g.PICK, "finished batch advances guide")
	main.shop.pickaxe.button.pressed.emit()
	check(g.step() == g.HELPER, "first purchase recognized")
	main.guide_go.pressed.emit()
	check(main.tabs.get_tab_title(main.tabs.current_tab) == "Automatons", "opens helper tab")
	main.automata_page.buy_button.pressed.emit()
	main.guide_go.pressed.emit()
	main.defense_start.pressed.emit()
	main._process(30.0)
	check(g.step() == g.CACHE and s.bastion.best()[0] == 1, "first wave credited")
	main.guide_go.pressed.emit()
	for index in range(s.mining.nodes().size()):
		while s.mining.nodes()[index] > 0:
			main.mine_floor.strike_requested.emit(index)
	main.cache_meter.pressed.emit()
	check(g.step() == g.DRILL, "opened cache credited")
	for minute in range(12):
		if s.bastion.marks() >= 10:
			break
		if not s.bastion.running():
			main.defense_start.pressed.emit()
		main._process(60.0)
	check(s.bastion.marks() >= 10 and g.destination(s) == "Excavation", "earned research cost during guided session")
	main.research_button.pressed.emit()
	main.auto.button_pressed = true
	main._refresh()
	check(g.step() == g.PREVIEW, "automatic pickaxe enabled")
	loaded = codec.decode(codec.encode(s, 20))
	check(loaded.session.guide.step() == g.PREVIEW and not loaded.session.guide.paused(), "active step resumes")
	main.guide_go.pressed.emit()
	check(main.tabs.get_tab_title(main.tabs.current_tab) == "Reforge" and main.guide_go.text == "Finish", "finish requires opening the preview")
	main.guide_go.pressed.emit()
	check(not main.guide_panel.visible and s.prestige.reforges() == 0, "finish dismisses guidance without resetting progress")
	check(codec.decode(codec.encode(s, 30)).session.guide.step() == g.DONE, "completion survives reload")
	var old: Dictionary = JSON.parse_string(codec.encode(s, 30))
	old.erase("guided_start")
	check(codec.decode(JSON.stringify(old)).session.guide.paused(), "existing players can opt in")
	old.guided_start = {"step": 999, "paused": false}
	check(codec.decode(JSON.stringify(old)).session.guide.paused(), "bad guide data preserves playable save")
	main.free()
	for message in failures:
		push_error(message)
	print(JSON.stringify({"suite": "guided_start", "passed": failures.is_empty()}))
	quit(0 if failures.is_empty() else 1)

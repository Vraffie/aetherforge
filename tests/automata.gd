extends SceneTree
const Session = preload("res://domains/excavation_session.gd")
const Save = preload("res://persistence/excavation_save.gd")
const Swarm = preload("res://domains/automata/swarm.gd")
const AutomataBalance = preload("res://content/balance/automata.gd")
const SkillTree = preload("res://domains/skills/skill_tree.gd")
const Reforge = preload("res://domains/prestige/reforge.gd")
const Shapes = preload("res://art/shapes.gd")
const MineFloor = preload("res://art/mine_floor.gd")
const AutomataPage = preload("res://ui/automata_page.gd")
var failures: Array[String] = []

func check(ok: bool, what: String) -> void:
	if not ok:
		failures.append(what)

# A session with this many automatons, paid for out of a large pile of Cogs.
func with_automata(count: int):
	var s = Session.new()
	preload("res://tests/component_fixture.gd").automata(s.automata,{"cogs":100000})
	for i in range(count):
		s.automata.buy_automaton()
	preload("res://tests/component_fixture.gd").automata(s.automata,{"cogs":0})
	return s

func advance(s, ticks: int) -> void:
	while ticks > 0:
		s.advance(mini(ticks, 1200))
		ticks -= mini(ticks, 1200)

func missing_health(s) -> int:
	var total := 0
	for health in s.mining.nodes():
		total += s.mining.node_health() - health
	return total

func _initialize() -> void:
	_buying()
	_mining()
	_cogs_and_shells()
	_skills()
	_kept_and_saved()
	await _views()
	for failure in failures:
		push_error(failure)
	print(JSON.stringify({"suite": "automata", "passed": failures.is_empty()}))
	quit(0 if failures.is_empty() else 1)

func _buying() -> void:
	var s = Session.new()
	var a = s.automata
	check(a.count() == 0 and a.automaton_price() == 0, "first automaton is free")
	check(not a.buy_upgrade("power") and not a.buy_shell("breaker") and not a.wear(0, ""), "nothing to upgrade yet")
	advance(s, 600)
	check(a.cogs() == 0 and missing_health(s) == 0, "no automaton, no mining")
	check(a.buy_automaton() and a.count() == 1 and a.cogs() == 0 and a.worn() == ([""] as Array[String]), "claimed")
	check(a.automaton_price() == AutomataBalance.count_prices[1] and not a.buy_automaton() and not a.buy_upgrade("power") and not a.buy_shell("hauler"), "the rest cost Cogs")
	preload("res://tests/component_fixture.gd").automata(a,{"cogs":100000})
	check(a.upgrade_price("power") == 20 and a.buy_upgrade("power") and a.upgrade_price("power") == 35 and a.cogs() == 99980 and a.power_percent() == 30, "power")
	check(a.buy_upgrade("speed") and s.automaton_interval() == 28, "speed")
	for price in AutomataBalance.reach_prices:
		check(a.upgrade_price("reach") == price and a.buy_upgrade("reach"), "reach %d" % price)
	check(a.upgrade_price("reach") == -1 and not a.buy_upgrade("reach") and a.rocks_per_swing() == 4, "reach stops")
	check(not a.buy_upgrade("nothing") and not a.buy_shell("nothing"), "unknown refused")
	while a.buy_automaton():
		pass
	check(a.count() == Swarm.MAX_COUNT and a.automaton_price() == -1 and a.worn().size() == a.count(), "limit")
	check(AutomataBalance.track_prices.size() == AutomataBalance.tracks.power.max and AutomataBalance.track_prices.size() == AutomataBalance.tracks.speed.max and AutomataBalance.reach_prices.size() == AutomataBalance.tracks.reach.max and AutomataBalance.count_prices.size() == Swarm.MAX_COUNT, "a price for every level")
	check(not a.wear(0, "breaker"), "shell not owned")
	check(a.buy_shell("breaker") and not a.buy_shell("breaker"), "one of each shell")
	check(a.wear(0, "breaker") and a.wear(2, "breaker") and a.worn() == (["", "", "breaker", ""] as Array[String]), "a shell moves")
	check(a.wear(2, "") and a.worn()[2] == "" and not a.wear(4, ""), "taken off")

func _mining() -> void:
	var s = with_automata(1)
	s.advance(1)
	var chosen: int = s.automata.routes()[0].target
	var travel: int = s.automata.routes()[0].total
	check(chosen >= 0 and chosen < 20, "chooses a live random destination")
	s.advance(travel - 1)
	check(missing_health(s) == 0, "does not mine while walking")
	s.advance(s.automaton_interval() - 1)
	check(missing_health(s) == 0, "winds up after arriving")
	s.advance(1)
	check(missing_health(s) == 1 and s.automata.targets() == [[chosen]], "first swing hits the chosen destination")
	var wide = with_automata(2)
	preload("res://tests/component_fixture.gd").automata(wide.automata,{"cogs":100000})
	wide.automata.buy_upgrade("reach")
	wide.advance(1)
	check(wide.automata.routes()[0].target != wide.automata.routes()[1].target, "crew reserves different destinations when possible")
	var longest: int = maxi(wide.automata.routes()[0].total,wide.automata.routes()[1].total)
	wide.advance(longest + wide.automaton_interval() - 1)
	check(wide.automata.targets().size() == 2 and wide.automata.targets()[0].size() == 2 and wide.automata.targets()[1].size() == 2 and missing_health(wide) == 4, "reach hits near each chosen rock")
	var whole = with_automata(3)
	var pieces = with_automata(3)
	advance(whole, 6000)
	for i in range(6000):
		pieces.advance(1)
	check(Save.new().encode(whole, 1) == Save.new().encode(pieces, 1), "same result in any batch size")
	check(whole.chests.count("rocks") > 0 and whole.automata.cogs() == whole.chests.count("rocks"), "floor 1 pays 1 Cog a rock, counted by chests")
	var done = with_automata(1)
	preload("res://tests/component_fixture.gd").mining_edit(done.mining,"nodes","fill",[0])
	done.advance(10)
	check(done.automata.ticks() == 0 and done.automata.cogs() == 0, "idle on a cleared floor")
	var codec = Save.new()
	var offline = with_automata(1)
	codec.catch_up(offline, 0, 600)
	check(offline.automata.cogs() > 0, "mines while the game is closed")

func _cogs_and_shells() -> void:
	var a = preload("res://simulation/world.gd").create_automata()
	a.earn(10, 100)
	check(a.cogs() == 1, "floor 10 pays 1")
	a.earn(11, 100)
	check(a.cogs() == 3, "floor 11 pays 2")
	a.earn(1, 150)
	check(a.cogs() == 4 and a.cog_fraction() == 50, "part of a Cog is carried")
	a.earn(1, 150)
	check(a.cogs() == 6 and a.cog_fraction() == 0, "carried part is paid")
	preload("res://tests/component_fixture.gd").automata(a,{"cogs":Swarm.LIMIT})
	a.earn(30, 100)
	check(a.cogs() == Swarm.LIMIT, "no overflow")
	var s = with_automata(2)
	preload("res://tests/component_fixture.gd").mining(s.mining,{"damage":10})
	s.apply_bonuses()
	check(s.strike_damage() == 10 and s.automaton_damage(0) == 2, "a fifth of the pickaxe")
	preload("res://tests/component_fixture.gd").automata(s.automata,{"cogs":100000})
	s.automata.buy_shell("breaker")
	s.automata.buy_shell("hauler")
	s.automata.wear(0, "breaker")
	s.automata.wear(1, "hauler")
	check(s.automaton_damage(0) == 3 and s.automaton_damage(1) == 2, "only the Breaker hits harder")
	var plain = with_automata(1)
	var hauling = with_automata(1)
	preload("res://tests/component_fixture.gd").automata(hauling.automata,{"cogs":100000})
	hauling.automata.buy_shell("hauler")
	hauling.automata.wear(0, "hauler")
	preload("res://tests/component_fixture.gd").automata(hauling.automata,{"cogs":0})
	advance(plain, 12000)
	advance(hauling, 12000)
	check(plain.chests.count("rocks") > 1 and hauling.chests.count("rocks") == plain.chests.count("rocks"), "same rocks")
	check(hauling.mining.ores()[0] == plain.mining.ores()[0] * 150 / 100, "Hauler brings half as much again")

func _skills() -> void:
	var s = with_automata(1)
	preload("res://tests/component_fixture.gd").mining(s.mining,{"damage":100})
	s.apply_bonuses()
	preload("res://tests/component_fixture.gd").chests(s, "rocks", s.chests.coffer_total(33))
	while s.open_coffer() != "":
		pass
	var before: int = s.automaton_damage(0)
	var pickaxe: int = s.strike_damage()
	for id in ["spark", "claws"]:
		check(s.buy_skill(id), id)
	check(s.automaton_damage(0) > before and s.automaton_damage(0) == ((pickaxe + 1) * 20 * 125 + 9999) / 10000, "claws")
	check(s.automaton_interval() == 30 and s.buy_skill("springs") and s.automaton_interval() == 24, "springs")
	check(s.buy_skill("harvest"), "harvest")
	var rocks: int = s.chests.count("rocks")
	advance(s, 1200)
	var broken: int = s.chests.count("rocks") - rocks
	check(broken > 1 and s.automata.cogs() * 100 + s.automata.cog_fraction() == broken * 150, "harvest pays half as much again")

func _kept_and_saved() -> void:
	var s = with_automata(2)
	preload("res://tests/component_fixture.gd").automata(s.automata,{"cogs":100000})
	s.automata.buy_upgrade("power")
	s.automata.buy_shell("hauler")
	s.automata.wear(1, "hauler")
	preload("res://tests/component_fixture.gd").automata(s.automata,{"cogs":321})
	var codec = Save.new()
	var before: Dictionary = codec.encode_automata(s.automata).duplicate(true)
	preload("res://tests/component_fixture.gd").mining(s.mining,{"deepest":15})
	s.xp.restore(preload("res://domains/player_level.gd").total_for(15))
	preload("res://tests/component_fixture.gd").guardians(s.guardians,{"beaten":s.guardians.passed_by(15)})
	preload("res://tests/component_fixture.gd").bastion_path(s.bastion,"best",[0],1)
	check(Reforge.apply(s, Reforge.preview(s).revision) and codec.encode_automata(s.automata) == before, "Reforge keeps automatons")
	s.advance(17)
	var raw: String = codec.encode(s, 100)
	var loaded: Dictionary = codec.decode(raw)
	check(not loaded.is_empty() and codec.encode(loaded.session, 100) == raw, "round trip")
	if not loaded.is_empty():
		advance(s, 900)
		advance(loaded.session, 900)
		check(codec.encode(loaded.session, 100) == codec.encode(s, 100), "continues the same after loading")
	var data: Dictionary = JSON.parse_string(raw)
	var good: Dictionary = data.automata
	data.erase("automata")
	loaded = codec.decode(JSON.stringify(data))
	check(not loaded.is_empty() and loaded.session.automata.count() == 0 and loaded.session.automata.cogs() == 0, "save from before automatons")
	for change in [["cogs", "-1"], ["cogs", 5], ["fraction", 100], ["count", 5], ["count", 1], ["power", -1], ["reach", 1.5], ["speed", -1], ["ticks", -1], ["shells", ["nothing"]], ["shells", ["hauler", "hauler"]], ["shells", []], ["worn", ["hauler", "hauler"]], ["worn", [""]], ["worn", [1, ""]], ["worn", "hauler"]]:
		var bad: Dictionary = good.duplicate(true)
		bad[change[0]] = change[1]
		data.automata = bad
		check(codec.decode(JSON.stringify(data)).is_empty(), "accepted %s" % str(change))
	var none: Dictionary = codec.encode_automata(preload("res://simulation/world.gd").create_automata())
	none.power = 1
	for bad in [none, [], "x", null]:
		data.automata = bad
		check(codec.decode(JSON.stringify(data)).is_empty(), "accepted automata %s" % str(bad))

func _views() -> void:
	for id in ["plain"] + Swarm.SHELLS.keys():
		check(Shapes.IDS.has("automaton." + id), "shape for " + id)
	var s = Session.new()
	# Measure text at its real size. Godot 4.4.1 scales fonts by window width over design
	# width, and a headless window is a fixed 64x64, which about doubles every line height.
	# With stretch scaling off the font scale is 1, as in a window at the design size.
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	var page := AutomataPage.new()
	root.add_child(page)
	page.size = Vector2(680, 560)
	var asked: Array = []
	page.automaton_requested.connect(func(): asked.append("automaton"))
	page.upgrade_requested.connect(func(id: String): asked.append(id))
	page.shell_requested.connect(func(id: String): asked.append(id))
	page.wear_requested.connect(func(unit: int, id: String): asked.append([unit, id]))
	page.show_state(s)
	check(page.buy_button.text.contains("free") and not page.buy_button.disabled and page.upgrade_buttons.power.disabled and page.shell_buttons.breaker.disabled, "starts with the free claim")
	page.buy_button.pressed.emit()
	check(asked == ["automaton"] and s.automata.count() == 0, "page asks, session decides")
	s = with_automata(Swarm.MAX_COUNT)
	preload("res://tests/component_fixture.gd").automata(s.automata,{"cogs":100000})
	for id in Swarm.SHELLS:
		s.automata.buy_shell(id)
	page.show_state(s)
	check(not page.buy_button.visible and page.shell_buttons.hauler.disabled and page.shell_buttons.hauler.text.contains("Owned"), "full set")
	asked.clear()
	var wear: Button = page.wear_buttons[1].hauler
	wear.button_pressed = true
	wear.pressed.emit()
	s.automata.wear(1, "hauler")
	page.show_state(s)
	check(wear.button_pressed and page.icons[1].id == "automaton.hauler", "worn shell shown")
	wear.button_pressed = false
	wear.pressed.emit()
	check(asked == [[1, "hauler"], [1, ""]], "wear and take off")
	# The tallest it gets: three automatons and the button for the fourth.
	for count in [3, Swarm.MAX_COUNT]:
		var full = with_automata(count)
		preload("res://tests/component_fixture.gd").automata(full.automata,{"cogs":100000})
		for id in Swarm.SHELLS:
			full.automata.buy_shell(id)
		page.show_state(full)
		await process_frame
		await process_frame
		var needed := page.get_combined_minimum_size()
		var line: float = page.cogs_label.get_theme_font("font").get_height(16)
		check(line < 28, "fonts measured at real scale: a size 16 line is %.0f px in a %s window" % [line, str(root.size)])
		check(needed.x <= 680 and needed.y <= 560, "page fits with %d: %s" % [count, str(needed)])
	for button in page.find_children("*", "Button", true, false):
		if button.is_visible_in_tree():
			check(button.size.y >= 48 and button.size.x >= 48, "touch target " + button.text)
	page.queue_free()
	var floor_view := MineFloor.new()
	root.add_child(floor_view)
	floor_view.size = Vector2(700, 520)
	var busy = with_automata(Swarm.MAX_COUNT)
	var inside := Rect2(Vector2.ZERO, floor_view.size)
	for round_number in range(2):
		floor_view.show_state(busy.mining.nodes(), busy.mining.node_health(), busy.mining.floor_number())
		floor_view.show_automata(busy.automata.worn(), busy.automata.targets(), busy.automata.swings())
		for unit in range(Swarm.MAX_COUNT):
			check(inside.has_point(floor_view.automaton_position(unit)), "automaton %d stays on the floor" % unit)
		busy.advance(30)
	floor_view.queue_free()

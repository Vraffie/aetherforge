extends SceneTree
const Session = preload("res://domains/excavation_session.gd")
const Save = preload("res://persistence/excavation_save.gd")
const SkillTree = preload("res://domains/skills/skill_tree.gd")
const Reforge = preload("res://domains/prestige/reforge.gd")
const Shapes = preload("res://art/shapes.gd")
const Materials = preload("res://content/materials.gd")
const SkillPage = preload("res://ui/skill_page.gd")
var failures: Array[String] = []

func check(ok: bool, what: String) -> void:
	if not ok:
		failures.append(what)

# A session with this many Coffers opened.
func with_points(points: int):
	var s = Session.new()
	preload("res://tests/component_fixture.gd").chests(s, "rocks", s.chests.coffer_total(points))
	for i in range(points):
		s.open_coffer()
	forget_finds(s) # These checks are about skills alone.
	return s

func forget_finds(s) -> void:
	preload("res://tests/component_fixture.gd").finds_field(s.ventures,"owned",{})
	s.ventures.changed(s)

func buy_all(s) -> int:
	var bought := 0
	for id in SkillTree.SKILLS:
		if s.buy_skill(id):
			bought += 1
	return bought

func _initialize() -> void:
	_tree()
	_buying()
	_effects()
	_reforge()
	_saves()
	await _page()
	for failure in failures:
		push_error(failure)
	print(JSON.stringify({"suite": "skills", "passed": failures.is_empty()}))
	quit(0 if failures.is_empty() else 1)

func _tree() -> void:
	var seen: Array = []
	var places: Dictionary = {}
	for id in SkillTree.SKILLS:
		var skill: Dictionary = SkillTree.SKILLS[id]
		check(skill.cost > 0 and not skill.effects.is_empty(), id + " has a price and an effect")
		check((id == SkillTree.ROOT) == (skill.needs == "") and (skill.needs == "" or seen.has(skill.needs)), id + " follows its parent")
		check((id == SkillTree.ROOT) == (skill.branch == "") and (skill.branch == "" or SkillTree.BRANCHES.has(skill.branch)), id + " has a branch")
		var place := "%s %d" % [skill.branch, skill.tier]
		check(not places.has(place), id + " has its own place")
		places[place] = true
		seen.append(id)
	check(SkillTree.total_cost() == Session.new().chests.MAX_COFFERS, "the Coffers pay for the whole tree exactly")
	for state_name in ["owned", "ready", "short", "locked"]:
		check(Shapes.IDS.has("skill." + state_name), "shape for " + state_name)

func _buying() -> void:
	var s = with_points(0)
	check(SkillTree.available(s) == 0 and SkillTree.state(s, "spark") == "short" and not s.buy_skill("spark"), "nothing without points")
	s = with_points(3)
	check(SkillTree.state(s, "spark") == "ready" and SkillTree.state(s, "quiet") == "locked", "root first")
	check(not s.buy_skill("quiet") and not s.buy_skill("nothing") and s.skills.is_empty(), "locked and unknown refused")
	check(s.buy_skill("spark") and SkillTree.available(s) == 2, "point spent")
	check(not s.buy_skill("spark") and s.skills.size() == 1 and SkillTree.available(s) == 2, "bought once only")
	check(s.buy_skill("crucible") and SkillTree.available(s) == 0 and SkillTree.state(s, "claws") == "short", "any branch, then no points")
	s = with_points(33)
	check(buy_all(s) == SkillTree.SKILLS.size() and SkillTree.available(s) == 0, "whole tree")

# Automaton skills are covered by tests/automata.gd.
func _effects() -> void:
	var s = with_points(33)
	var plain = with_points(33)
	preload("res://tests/component_fixture.gd").mining(s.mining,{"deepest":9})
	preload("res://tests/component_fixture.gd").guardians(s.guardians,{"beaten":s.guardians.passed_by(9)})
	preload("res://tests/component_fixture.gd").mining(plain.mining,{"deepest":9})
	preload("res://tests/component_fixture.gd").guardians(plain.guardians,{"beaten":plain.guardians.passed_by(9)})
	var damage: int = plain.strike_damage()
	var ore: int = plain.mining.ore_percent()
	var duration: int = plain.refinery.duration()
	var edge: int = plain.cap("edge")
	check(s.buy_skill("spark") and s.strike_damage() == damage + 1, "spark")
	check(s.respawn_delay() == 20 and s.buy_skill("quiet") and s.respawn_delay() == 10 and s.strike_damage() == damage + 2, "quiet")
	preload("res://tests/component_fixture.gd").mining_edit(s.mining,"nodes","fill",[0])
	s.advance(9)
	check(s.mining.cleared(), "refill is not instant")
	s.advance(1)
	check(not s.mining.cleared(), "floor refills in half the time")
	check(s.mining.ore_percent() == ore and s.buy_skill("pockets") and s.mining.ore_percent() == ore * 110 / 100, "pockets ore")
	preload("res://tests/component_fixture.gd").chests(s, "caches", 0)
	var tier: int = Materials.tier_of(s.mining.deepest())
	var held: int = s.mining.ores()[tier]
	check(s.open_cache() == ["ore", 10] and s.mining.ores()[tier] == held + 10, "pockets doubles the cache and says so")
	check(s.buy_skill("motherlode") and s.mining.ore_percent() == ore * 132 / 100 and s.strike_damage() == ((damage + 2) * 110 + 99) / 100, "motherlode")
	check(s.refinery.duration() == duration and s.buy_skill("crucible") and s.refinery.duration() == duration * 75 / 100, "crucible")
	check(s.cap("edge") == edge and s.buy_skill("patterns") and s.cap("edge") == edge + 2 and s.cap("drill") == plain.cap("drill"), "patterns raises workshop limits only")
	preload("res://tests/component_fixture.gd").forge_fill(s.refinery,100000)
	check(s.buy("edge", 100) == edge + 2, "extra levels can be bought")
	preload("res://tests/component_fixture.gd").mining(s.mining,{"deepest":30})
	preload("res://tests/component_fixture.gd").guardians(s.guardians,{"beaten":s.guardians.passed_by(30)})
	check(s.cap("edge") == 19 and s.cap("bellows") == 10 and s.cap("seams") == 19, "patterns stops at the top level")
	check(s.refinery.cost() == 5 and s.buy_skill("mould") and s.refinery.cost() == 4, "mould")
	preload("res://tests/component_fixture.gd").mining_edit(s.mining,"ores","fill",[0])
	preload("res://tests/component_fixture.gd").mining_path(s.mining,"ores",[0],11)
	check(s.refine_all() == 2 and s.mining.ores()[0] == 3, "four ore per bar")

func _reforge() -> void:
	var s = with_points(12)
	for id in ["spark", "quiet", "crucible"]:
		s.buy_skill(id)
	preload("res://tests/component_fixture.gd").mining(s.mining,{"deepest":15})
	s.xp.restore(preload("res://domains/player_level.gd").total_for(15))
	preload("res://tests/component_fixture.gd").guardians(s.guardians,{"beaten":s.guardians.passed_by(15)})
	preload("res://tests/component_fixture.gd").bastion_path(s.bastion,"best",[0],1)
	check(Reforge.apply(s, Reforge.preview(s).revision), "reforged")
	check(s.skills.owned() == (["spark", "quiet", "crucible"] as Array[String]) and SkillTree.available(s) == 7 and s.chests.count("coffers") == 12, "skills and points kept")
	# Pickaxe 1, three Keen ranks, Spark Core and Quiet Strata. Temper adds nothing.
	check(s.strike_damage() == 6 and s.respawn_delay() == 10, "skills still work after a reforge")
	check(s.prestige.temper() == Reforge.temper_for(15, {}), "Temper is not spent on skills")

func _saves() -> void:
	var codec = Save.new()
	var s = with_points(12)
	for id in ["spark", "crucible", "patterns"]:
		s.buy_skill(id)
	preload("res://tests/component_fixture.gd").mining(s.mining,{"deepest":9})
	preload("res://tests/component_fixture.gd").guardians(s.guardians,{"beaten":s.guardians.passed_by(9)})
	preload("res://tests/component_fixture.gd").forge_fill(s.refinery,100000)
	s.buy("edge", 100)
	var raw: String = codec.encode(s, 100)
	var loaded: Dictionary = codec.decode(raw)
	check(not loaded.is_empty() and codec.encode(loaded.session, 100) == raw, "round trip")
	check(not loaded.is_empty() and loaded.session.skills.owned() == s.skills.owned() and loaded.session.refinery.duration() == s.refinery.duration() and loaded.session.cap("edge") == s.cap("edge"), "effects reload")
	var data: Dictionary = JSON.parse_string(raw)
	data.erase("tree")
	loaded = codec.decode(JSON.stringify(data))
	check(not loaded.is_empty() and loaded.session.skills.is_empty() and SkillTree.available(loaded.session) == 12, "save from before skills")
	# The first tree saved under "skills". It still loads, with every point back.
	data.skills = ["grip", "dust", "hauls", "veins", "pour"]
	loaded = codec.decode(JSON.stringify(data))
	check(not loaded.is_empty() and loaded.session.skills.is_empty() and SkillTree.available(loaded.session) == 12, "save from the first skill tree")
	data.erase("skills")
	for bad in [["nothing"], ["spark", "spark"], ["quiet"], [1], "spark", {}, null]:
		data.tree = bad
		check(codec.decode(JSON.stringify(data)).is_empty(), "accepted tree %s" % str(bad))

func _page() -> void:
	var s = with_points(1)
	var page := SkillPage.new()
	root.add_child(page)
	page.size = Vector2(680, 640)
	var asked: Array[String] = []
	page.buy_requested.connect(func(id: String): asked.append(id))
	page.show_state(s)
	await process_frame
	await process_frame
	check(page.selected == "spark" and not page.buy_button.disabled and page.buy_button.text == "Buy for 1 point", "affordable skill selected first")
	page.buy_button.pressed.emit()
	check(asked == (["spark"] as Array[String]) and s.skills.is_empty(), "page asks, session decides")
	s.buy_skill("spark")
	page.show_state(s)
	check(page.buy_button.disabled and page.buy_button.text == "Owned" and page.selected == "spark", "owned reads as done")
	page.map.nodes.pockets.pressed.emit()
	check(page.selected == "pockets" and page.name_label.text == "Deep Pockets" and page.buy_button.disabled and page.buy_button.text.contains("needs Quiet Strata"), "locked skill explains itself")
	page.map.nodes.crucible.pressed.emit()
	check(page.buy_button.disabled and page.buy_button.text.contains("2 more needed"), "shortfall shown")
	page.map.nodes.pockets.pressed.emit()
	check(page.effects_label.text.split("\n").size() == 2, "every effect listed")
	check(page.source_label.text.begins_with("Each Coffer gives 1 point."), "says where points come from")
	var boxes: Array[Rect2] = []
	for id in page.map.nodes:
		var button: Button = page.map.nodes[id]
		var box := Rect2(button.position, button.size)
		check(box.size.x >= 48 and box.size.y >= 48 and Rect2(Vector2.ZERO, page.map.size).encloses(box), id + " touch target fits")
		for other in boxes:
			check(not box.intersects(other), id + " touch target overlaps")
		boxes.append(box)
	page.queue_free()

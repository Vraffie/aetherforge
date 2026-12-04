extends SceneTree
const Session = preload("res://domains/excavation_session.gd")
const Research = preload("res://domains/research/research.gd")
const Materials = preload("res://content/materials.gd")
const Reforge = preload("res://domains/prestige/reforge.gd")
const Unlocks = preload("res://domains/unlocks.gd")
const Save = preload("res://persistence/excavation_save.gd")
const Envelope = preload("res://persistence/save_envelope.gd")
const PrestigeBalance = preload("res://content/balance/prestige.gd")
const ProgressionBalance = preload("res://content/balance/progression.gd")
var failures: Array[String] = []

func check(condition: bool, label: String) -> void:
	if not condition:
		failures.append(label)

func _init() -> void:
	_catalogue()
	_queueing()
	_progress()
	_cancelling()
	_effects()
	_reforge()
	_saves()
	_offline()
	for failure in failures.slice(0, 10):
		print(failure)
	print(JSON.stringify({"suite": "research", "passed": failures.is_empty()}))
	quit(0 if failures.is_empty() else 1)

func _rich():
	var s = Session.new()
	for item in range(s.refinery.stock().size()):
		preload("res://tests/component_fixture.gd").forge_stock(s.refinery,item,1000)
	preload("res://tests/component_fixture.gd").bastion(s.bastion,{"marks":1000})
	preload("res://tests/component_fixture.gd").guardians(s.guardians,{"beaten":10})
	return s

func _finish(s, ids: Array) -> void:
	for id in ids:
		preload("res://tests/component_fixture.gd").research_done(s.research,[id])
	s.apply_bonuses()

func _catalogue() -> void:
	var seen: Array[String] = []
	var effects: Array = Research.EFFECT_TEXT.keys()
	for project in Research.PROJECTS:
		check(not seen.has(project.id), "ids are unique")
		for need in project.needs:
			check(seen.has(need), "%s comes after what it needs" % project.id)
		seen.append(project.id)
		check(effects.has(project.effect) and project.amount > 0 and project.minutes > 0 and project.marks >= 0, "%s is well formed" % project.id)
		check(not project.bars.is_empty(), "%s has a price in bars" % project.id)
		for item in project.bars:
			check(item >= 0 and item < Session.new().refinery.stock().size() and project.bars[item] > 0, "%s asks for a real item" % project.id)
		check(Research.effect_text(project.id) != "", "effect has words")
	check(Research.PROJECTS.any(func(p: Dictionary) -> bool: return p.needs.size() > 1), "some project needs two others")

func _queueing() -> void:
	var s = Session.new()
	check(not s.start_research("survey"), "needs its price")
	preload("res://tests/component_fixture.gd").forge_stock(s.refinery,0,25)
	check(not s.start_research("nothing") and not s.start_research("tips"), "unknown or locked cannot start")
	check(s.start_research("survey") and s.refinery.stock()[0] == 5, "the price is taken at once")
	check(not s.start_research("survey"), "not twice")
	s = _rich()
	check(s.start_research("survey") and s.start_research("tips"), "a project can wait for one queued ahead of it")
	check(not s.start_research("strata"), "but needs every one of them")
	check(s.start_research("flues") and not s.start_research("tallies"), "the queue holds %d" % Research.QUEUE_MAX)
	check(s.bastion.marks() == 1000 and s.start_research("shift") == false, "a full queue takes nothing")
	s = _rich()
	s.start_research("survey")
	preload("res://tests/component_fixture.gd").bastion(s.bastion,{"marks":9})
	check(not s.start_research("shift"), "Marks are part of the price")
	preload("res://tests/component_fixture.gd").bastion(s.bastion,{"marks":10})
	check(s.start_research("shift") and s.bastion.marks() == 0, "and are taken with it")

func _progress() -> void:
	var s = _rich()
	s.start_research("survey")
	s.start_research("flues")
	var need := Research.ticks_for("survey")
	var left := need - 1
	while left > 0:
		var step := mini(1200, left)
		s.advance(step)
		left -= step
	check(s.research.state_view().done.is_empty() and s.research.state_view().progress == need - 1 and s.research.ticks_left() == 1, "one tick short is not done")
	s.advance(1)
	check(s.research.state_view().done == (["survey"] as Array[String]) and s.research.state_view().progress == 0, "the last tick finishes it")
	check(s.research.state_view().queue.size() == 1 and s.research.state_view().queue[0].id == "flues", "the next one starts")
	check(s.mining.ore_percent() == 110, "its bonus applies at once")
	s.advance(600)
	check(s.research.state_view().progress == 600, "only the first makes progress")

func _cancelling() -> void:
	var s = _rich()
	s.start_research("survey")
	s.start_research("tips")
	s.start_research("flues")
	s.advance(100)
	check(s.research.cancelled_with("survey") == (["survey", "tips"] as Array[String]), "dependents go too")
	check(s.cancel_research("tips") == 1 and s.research.state_view().progress == 100, "cancelling a waiting one keeps the progress ahead of it")
	check(s.refinery.stock()[2] == 1000, "its price comes back")
	s.start_research("tips")
	check(s.cancel_research("survey") == 2 and s.research.state_view().progress == 0, "cancelling the first loses its progress")
	check(s.refinery.stock()[0] == 1000 and s.refinery.stock()[2] == 1000, "both prices come back")
	check(s.research.state_view().queue.size() == 1 and s.research.state_view().queue[0].id == "flues", "an unrelated project stays")
	check(s.cancel_research("survey") == 0, "nothing to cancel")
	# A chain through two links.
	s = _rich()
	_finish(s, ["flues"])
	s.start_research("survey")
	s.start_research("shift")
	s.start_research("lamps")
	check(s.cancel_research("survey") == 3 and s.research.state_view().queue.is_empty() and s.bastion.marks() == 1000, "the whole chain goes, Marks returned")

func _effects() -> void:
	var s = Session.new()
	var damage: int = s.strike_damage()
	var duration: int = s.refinery.duration()
	_finish(s, ["survey", "flues", "tips"])
	check(s.mining.ore_percent() == 110, "ore")
	check(s.strike_damage() == (damage * 110 + 99) / 100, "pickaxe damage")
	check(s.refinery.duration() == duration * 90 / 100, "refine time")
	check(s.research.bonus("ore") == 10 and s.research.bonus("xp") == 0, "bonuses add by effect")
	_finish(s, ["tallies", "strata"])
	check(s.research.bonus("ore") == 25 and s.mining.ore_percent() == 125, "two projects of one kind add up")
	# XP and Cogs are given as rocks break and automatons work.
	var plain = Session.new()
	var learned = Session.new()
	_finish(learned, ["tallies", "gears"])
	for one in [plain, learned]:
		for rock in range(40):
			preload("res://tests/component_fixture.gd").mining_path(one.mining,"nodes",[0],1)
			one.strike(0)
			one.advance(600)
	check(learned.xp.total() > plain.xp.total(), "XP")
	for one in [plain, learned]:
		preload("res://tests/component_fixture.gd").automata(one.automata,{"cogs":0})
		one.automata.buy_automaton()
		for i in range(10):
			one.advance(1200)
	check(learned.automata.count() == 1 and one_cogs(learned) > one_cogs(plain), "Cogs")

func one_cogs(s) -> int:
	return s.stats.total("cogs")

func _reforge() -> void:
	var s = _rich()
	_finish(s, ["survey"])
	s.start_research("tips")
	s.advance(300)
	_gate(s)
	check(Reforge.apply(s, Reforge.revision(s)), "can reforge")
	check(s.research.state_view().done.has("survey") and s.research.state_view().progress == 300 and s.research.state_view().queue.size() == 1, "research is kept and goes on")
	check(s.mining.ore_percent() >= 110, "with its bonuses")
	var bars: int = s.refinery.stock()[2]
	check(s.cancel_research("tips") == 1 and s.refinery.stock()[2] == bars, "bars paid before a Reforge do not return")
	preload("res://tests/component_fixture.gd").forge_stock(s.refinery,2,30)
	check(s.start_research("tips") and s.cancel_research("tips") == 1 and s.refinery.stock()[2] == 30, "bars paid since then do")
	# The lock never closes again.
	var fresh = Session.new()
	check(not Unlocks.open(fresh, "research") and Unlocks.goal(fresh, "research") == "Beat the Rubble Warden on floor 3", "locked at the start")
	preload("res://tests/component_fixture.gd").guardians(fresh.guardians,{"beaten":1})
	check(Unlocks.open(fresh, "research"), "opens with the first guardian")
	_gate(fresh)
	Reforge.apply(fresh, Reforge.revision(fresh))
	check(fresh.prestige.reforges() == 1 and fresh.mining.deepest() < 4, "back near the top")
	check(Unlocks.open(fresh, "research"), "and stays open")

func _gate(s) -> void:
	preload("res://tests/component_fixture.gd").mining(s.mining,{"deepest":PrestigeBalance.gate_level})
	s.xp.restore(preload("res://domains/player_level.gd").total_for(PrestigeBalance.gate_level))
	preload("res://tests/component_fixture.gd").bastion_path(s.bastion,"best",[0],1)

func _saves() -> void:
	var save = Save.new()
	var s = _rich()
	_finish(s, ["survey", "flues"])
	s.start_research("tips")
	s.start_research("shift")
	s.advance(700)
	var text: String = save.encode(s, 1000)
	var back: Dictionary = save.decode(text)
	check(not back.is_empty() and back.session.research.encode() == s.research.encode(), "round trip")
	check(not back.is_empty() and back.session.mining.ore_percent() == s.mining.ore_percent() and back.session.refinery.duration() == s.refinery.duration(), "bonuses return with it")
	var data: Dictionary = JSON.parse_string(text)
	var old: Dictionary = data.duplicate(true)
	old.erase("research")
	var kept: Dictionary = save.decode(JSON.stringify(old))
	check(not kept.is_empty() and kept.session.research.state_view().done.is_empty(), "an earlier save has none")
	for bad in [7, "x", [], {"done": 5, "queue": "no", "progress": "many"}, {"done": ["tips", "nothing", 4], "queue": [["atlas", "0"], ["survey"], ["survey", "9"], ["survey", "-1"], ["survey", "x"], 3], "progress": 50}]:
		var broken: Dictionary = data.duplicate(true)
		broken.research = bad
		kept = save.decode(JSON.stringify(broken))
		check(not kept.is_empty() and kept.session.research.state_view().done.is_empty() and kept.session.research.state_view().queue.is_empty() and kept.session.research.state_view().progress == 0, "bad research is left out: %s" % [bad])
	for progress in [-1, 0.5, "700"]:
		var broken: Dictionary = data.duplicate(true)
		broken.research.progress = progress
		kept = save.decode(JSON.stringify(broken))
		check(not kept.is_empty() and kept.session.research.state_view().progress == 0 and kept.session.research.state_view().queue.size() == 2, "bad progress starts again: %s" % [progress])
	check(Envelope.CONTENT >= 4, "older builds are told to leave the save alone")

func _offline() -> void:
	var save = Save.new()
	var s = Session.new()
	var p: int = ProgressionBalance.offline_percent
	check(Save.offline_limit(s) == 8 * 3600, "eight hours to begin with")
	_finish(s, ["survey", "shift"])
	check(Save.offline_limit(s) == 10 * 3600, "two hours more")
	check(save.catch_up(s, 0, 100000) == 10 * 3600 * p / 100 and s.clock.away() == 10 * 72000 * p / 100, "and it is used, at offline_percent of twenty ticks a second")
	var lamps = Session.new()
	_finish(lamps, ["survey", "shift", "lamps"])
	check(Save.offline_limit(lamps) == 12 * 3600, "twelve with Lamp relays")
	var all = Session.new()
	_finish(all, ["survey", "flues", "shift", "tips", "tallies", "lamps", "strata", "draught", "gears", "bits", "watch"])
	check(Save.offline_limit(all) == 15 * 3600, "fifteen hours with all the research")
	preload("res://tests/component_fixture.gd").prestige(all.prestige,{"great_heirlooms":{"lantern": 2}})
	check(Save.offline_limit(all) == ProgressionBalance.offline_seconds_most, "sixteen with the Night Lantern")
	preload("res://tests/component_fixture.gd").prestige(all.prestige,{"great_heirlooms":{"lantern": 20}})
	check(Save.offline_limit(all) == 16 * 3600, "and never more")
	# Research finishes during time away.
	var away = _rich()
	away.start_research("survey")
	Save.new().catch_up(away, 0, Research.ticks_for("survey") * 100 / (20 * ProgressionBalance.offline_percent) + 1)
	check(away.research.state_view().done.has("survey"), "time away works on research")

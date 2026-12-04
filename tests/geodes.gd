extends SceneTree
const Session = preload("res://domains/excavation_session.gd")
const Chance=preload("res://core/chance.gd")
const GeodeContent=preload("res://content/geodes.gd")
const Geodes = preload("res://components/geodes/component.gd")
const Materials = preload("res://content/materials.gd")
const PlayerLevel = preload("res://domains/player_level.gd")
const Reforge = preload("res://domains/prestige/reforge.gd")
const Save = preload("res://persistence/excavation_save.gd")
const Envelope = preload("res://persistence/save_envelope.gd")
const DropBalance = preload("res://content/balance/drops.gd")
const PrestigeBalance = preload("res://content/balance/prestige.gd")
var failures: Array[String] = []

func check(condition: bool, label: String) -> void:
	if not condition:
		failures.append(label)

func _init() -> void:
	_fixed_results()
	_limits()
	_earning()
	_opening()
	_reforge()
	_saves()
	for failure in failures.slice(0, 10):
		print(failure)
	print(JSON.stringify({"suite": "geodes", "passed": failures.is_empty()}))
	quit(0 if failures.is_empty() else 1)

# Worked out outside the engine. A change here changes what existing saves hold.
func _fixed_results() -> void:
	var g = Geodes.new()
	var rocks: Array[int] = []
	for rock in range(1, 512):
		if g.record_rock(17):
			rocks.append(rock)
	check(rocks == [87, 169, 269, 344, 444, 511], "the same rocks hold geodes: %s" % [rocks])
	var results: Array = []
	preload("res://tests/component_fixture.gd").geodes(g, {"found":8})
	for i in range(8):
		results.append(g.open(17))
	check(results == [[1, "cogs"], [0, "cogs"], [0, "xp"], [1, "bars"], [0, "xp"], [0, "xp"], [0, "xp"], [0, "cogs"]], "the same geodes hold the same: %s" % [results])

func _limits() -> void:
	var total := 0
	for grade in DropBalance.geode_grades:
		total += grade.percent
	check(total == 100, "grade odds add up")
	var longest := 0
	var rocks := 0
	var finds := 0
	var worst_wait := 0
	var best := 0
	var opens := 0
	var counts := [0, 0, 0]
	var kinds := {"bars": 0, "cogs": 0, "xp": 0}
	for seed_value in range(1, 41):
		var g = Geodes.new()
		var wait := 0
		for rock in range(5000):
			wait += 1
			rocks += 1
			if g.record_rock(seed_value):
				longest = maxi(longest, wait)
				wait = 0
				finds += 1
		longest = maxi(longest, wait)
		var since := 0
		while g.waiting() > 0:
			var result: Array = g.open(seed_value)
			since += 1
			opens += 1
			counts[result[0]] += 1
			kinds[result[1]] += 1
			if result[0] == 2:
				worst_wait = maxi(worst_wait, since)
				since = 0
		worst_wait = maxi(worst_wait, since)
	check(longest == DropBalance.geode_find_limit, "no wait for a geode is longer than the limit: %d" % longest)
	check(worst_wait == DropBalance.geode_best_limit, "no wait for the best grade is longer than the limit: %d" % worst_wait)
	var average := float(rocks) / finds
	var shown: float = Chance.average_wait(DropBalance.geode_find_percent, DropBalance.geode_find_limit)
	check(absf(average - shown) < 1.5, "the shown average matches play: %f %f" % [average, shown])
	var long_run: Array[float] = GeodeContent.long_run_percents()
	for grade in range(3):
		var got: float = counts[grade] * 100.0 / opens
		check(absf(got - long_run[grade]) < 2.0, "the shown share matches play: %d %f %f" % [grade, got, long_run[grade]])
	for kind in kinds:
		check(absf(kinds[kind] * 100.0 / opens - 100.0 / 3.0) < 3.0, "rewards are about equally likely: " + kind)

func _ready_to_mine(s) -> void:
	preload("res://tests/component_fixture.gd").prestige(s.prestige,{"heirloom_seed":17})
	preload("res://tests/component_fixture.gd").mining(s.mining,{"damage":40})
	preload("res://tests/component_fixture.gd").automata(s.automata,{"cogs":100000})
	s.automata.buy_automaton()
	preload("res://tests/component_fixture.gd").automata(s.automata,{"cogs":0})

func _earning() -> void:
	var s = Session.new()
	s.strike(0)
	check(s.geodes.count("rolls") == 0, "a hit that breaks nothing has no chance")
	while s.mining.nodes()[0] > 0:
		s.strike(0)
	check(s.geodes.count("rolls") == 1, "a broken rock has one chance")
	var online = Session.new()
	var away = Session.new()
	_ready_to_mine(online)
	_ready_to_mine(away)
	for i in range(12000):
		online.advance(1)
	for i in range(10):
		away.advance(1200)
	check(online.geodes.count("rolls") == online.chests.count("rocks") and online.geodes.count("found") > 0, "automatons find geodes")
	check(online.geodes.encode() == away.geodes.encode(), "time away finds the same geodes")

func _opening() -> void:
	var s = Session.new()
	check(s.open_geode().is_empty(), "nothing to open")
	preload("res://tests/component_fixture.gd").prestige(s.prestige,{"heirloom_seed":17})
	preload("res://tests/component_fixture.gd").mining(s.mining,{"deepest":30})
	preload("res://tests/component_fixture.gd").guardians(s.guardians,{"beaten":10})
	var seen := {}
	var codec = Save.new()
	for i in range(40):
		preload("res://tests/component_fixture.gd").geodes(s.geodes, {"found":s.geodes.count("found") + 1, "rolls":s.geodes.count("rolls") + 1})
		var bars: int = s.refinery.stock()[Materials.tier_of(30)]
		var cogs: int = s.automata.cogs()
		var xp: int = s.xp.total()
		var reloaded: Dictionary = codec.decode(codec.encode(s, 100))
		var result: Array = s.open_geode()
		check(not reloaded.is_empty() and reloaded.session.open_geode() == result, "reloading does not change what is inside")
		var worth: int = DropBalance.geode_grades[result[0]].worth
		match result[1]:
			"bars": check(result[2] == worth and s.refinery.stock()[Materials.tier_of(30)] == bars + worth, "bars arrive")
			"cogs": check(result[2] == worth * 30 and s.automata.cogs() == cogs + worth * 30, "Cogs arrive")
			"xp": check(result[2] == worth * 10 * 27 and s.xp.total() == xp + result[2] * PlayerLevel.POINT, "XP arrives")
		seen[result[1]] = true
	check(seen.size() == 3, "all three rewards appear")
	var full = Session.new()
	preload("res://tests/component_fixture.gd").prestige(full.prestige,{"heirloom_seed":17})
	full.xp.restore(PlayerLevel.total_for(full.level_limit()))
	preload("res://tests/component_fixture.gd").geodes(full.geodes, {"found":20})
	while full.geodes.waiting() > 0:
		full.open_geode()
	check(full.xp.total() == PlayerLevel.total_for(full.level_limit()), "XP stops at the level limit")

func _reforge() -> void:
	var s = Session.new()
	_ready_to_mine(s)
	preload("res://tests/component_fixture.gd").mining(s.mining,{"automation_unlocked":true})
	preload("res://tests/component_fixture.gd").mining(s.mining,{"deepest":PrestigeBalance.gate_level})
	# Floor-15 rocks need a stronger swing than the shared start.
	preload("res://tests/component_fixture.gd").mining(s.mining,{"damage":160})
	s.xp.restore(preload("res://domains/player_level.gd").total_for(PrestigeBalance.gate_level))
	preload("res://tests/component_fixture.gd").bastion_path(s.bastion,"best",[0],1)
	for i in range(10):
		s.advance(1200)
	var before: Dictionary = s.geodes.encode()
	check(s.geodes.count("found") > 0 and Reforge.apply(s, Reforge.revision(s)), "reforges with geodes waiting")
	check(s.geodes.encode() == before, "a Reforge keeps geodes and their counts")

func _saves() -> void:
	var codec = Save.new()
	var s = Session.new()
	_ready_to_mine(s)
	for i in range(10):
		s.advance(1200)
	s.open_geode()
	var raw: String = codec.encode(s, 100)
	var loaded: Dictionary = codec.decode(raw)
	check(not loaded.is_empty() and loaded.session.geodes.encode() == s.geodes.encode(), "geodes reload")
	check(not loaded.is_empty() and codec.encode(loaded.session, 100) == raw, "reload changes nothing")
	var old: Dictionary = JSON.parse_string(raw)
	old.erase("geodes")
	var migrated: Dictionary = codec.decode(JSON.stringify(old))
	check(not migrated.is_empty() and migrated.session.geodes.count("rolls") == 0 and migrated.session.geodes.waiting() == 0, "earlier saves start with none")
	var bad_values := {
		"rolls": ["-1", "07", 5, null], "found": ["999999999", "x"], "opened": ["999999999"],
		"dry": [-1, 0.5, "1"], "since_best": [-1, "0"],
	}
	for key in bad_values:
		for bad in bad_values[key]:
			var copy: Dictionary = JSON.parse_string(raw)
			copy.geodes[key] = bad
			var kept: Dictionary = codec.decode(JSON.stringify(copy))
			check(not kept.is_empty() and kept.session.geodes.count("rolls") == 0 and kept.session.geodes.count("found") == 0, "bad %s starts again: %s" % [key, bad])
	check(Envelope.CONTENT >= 3, "older builds are told to leave the save alone")

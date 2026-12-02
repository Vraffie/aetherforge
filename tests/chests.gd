extends SceneTree
const Session = preload("res://domains/excavation_session.gd")
const Save = preload("res://persistence/excavation_save.gd")
const Openings = preload("res://ui/openings.gd")
var failures: Array[String] = []

func check(ok: bool, what: String) -> void:
	if not ok:
		failures.append(what)

func mine(s, rocks: int) -> void:
	var target: int = s.chests.count("rocks") + rocks
	while s.chests.count("rocks") < target:
		if s.mining.cleared():
			s.mining.repeat_floor()
		for i in range(20):
			while s.chests.count("rocks") < target and s.mining.nodes()[i] > 0:
				s.strike(i)

func forget_finds(s) -> void:
	preload("res://tests/component_fixture.gd").finds_field(s.ventures,"owned",{})
	s.ventures.changed(s)

func _initialize() -> void:
	var s = Session.new()
	check(s.open_cache().is_empty() and s.open_coffer() == "", "empty chests open")
	mine(s, 19)
	check(s.chests.caches_ready() == 0, "cache early")
	mine(s, 1)
	check(s.chests.caches_ready() == 1 and s.chests.coffers_ready() == 0, "first cache")
	var ore: int = s.mining.ores()[0]
	check(s.open_cache() == ["ore", 5] and s.mining.ores()[0] == ore + 5, "ore supply")
	check(s.open_cache().is_empty(), "cache opened twice")
	mine(s, 40)
	check(s.open_cache() == ["bars", 1] and s.refinery.stock()[0] == 1, "bar supply")
	check(s.open_cache() == ["marks", 5] and s.bastion.marks() == 5, "marks supply")
	check(s.open_coffer() == "keen" and s.strike_damage() == 2 and s.mining.damage() == 1, "keen sigil")
	mine(s, 480)
	check(s.chests.coffers_ready() == 8 and s.chests.coffer_progress() == 0.0, "nine sigil coffers")
	while s.open_coffer() != "":
		pass
	forget_finds(s) # These checks are about sigils alone.
	check(s.chests.rank("keen") == 3 and s.chests.rank("ember") == 3 and s.chests.rank("ward") == 3, "final ranks")
	check(s.refinery.duration() == 30 and s.bastion.ward() == 3, "sigil effects")
	# Past the last sigil a Coffer gives only a point and costs more rocks each time.
	check(s.chests.coffer_total(9) == 540 and s.chests.coffer_total(10) == 660 and s.chests.coffer_total(11) == 840, "later coffers cost more")
	mine(s, 119)
	check(s.chests.coffers_ready() == 0, "tenth coffer early")
	mine(s, 1)
	var waiting: int = s.chests.coffers_ready()
	var point: String = s.open_coffer()
	forget_finds(s)
	check(waiting == 1 and point == "point" and s.chests.rank("keen") == 3 and s.chests.rank("ward") == 3 and s.refinery.duration() == 30, "point coffer raises no sigil")
	preload("res://tests/component_fixture.gd").chests(s, "rocks", s.chests.coffer_total(33) + 100000)
	check(s.chests.coffers_earned() == 33 and s.chests.coffers_ready() == 23 and s.chests.coffer_progress() == 1.0, "coffers stop at the last point")
	preload("res://tests/component_fixture.gd").chests(s, "rocks", 660)
	preload("res://tests/component_fixture.gd").mining_edit(s.mining,"ores","fill",[0])
	preload("res://tests/component_fixture.gd").mining_path(s.mining,"ores",[0],5)
	check(s.refine_all() == 1 and s.refinery.remaining() == 30, "faster refining")
	var codec = Save.new()
	var raw: String = codec.encode(s, 100)
	var loaded: Dictionary = codec.decode(raw)
	check(not loaded.is_empty() and codec.encode(loaded.session, 100) == raw, "round trip")
	check(not loaded.is_empty() and loaded.session.refinery.duration() == 30 and loaded.session.bastion.ward() == 3, "sigils reload")
	var data: Dictionary = JSON.parse_string(raw)
	data.erase("chests")
	var old: Dictionary = codec.decode(JSON.stringify(data))
	check(not old.is_empty() and old.session.chests.count("rocks") == 0, "save without chests")
	for bad in [{"rocks": "19", "caches": "20", "coffers": 0}, {"rocks": "59", "caches": "0", "coffers": 60}, {"rocks": "659", "caches": "0", "coffers": -1}, {"rocks": "999999", "caches": "0", "coffers": 1.5}, {"rocks": "-1", "caches": "0", "coffers": 0}, "x"]:
		data.chests = bad
		check(codec.decode(JSON.stringify(data)).is_empty(), "accepted %s" % str(bad))
	_open_all()
	for failure in failures:
		push_error(failure)
	print(JSON.stringify({"suite": "chests", "passed": failures.is_empty()}))
	quit(0 if failures.is_empty() else 1)

# Everything at once gives exactly what one at a time gives.
func _open_all() -> void:
	var codec = Save.new()
	check(Session.new().open_all().is_empty(), "nothing waits in a new game")
	var s = Session.new()
	preload("res://tests/component_fixture.gd").prestige(s.prestige,{"heirloom_seed":17})
	preload("res://tests/component_fixture.gd").mining(s.mining,{"deepest":12})
	preload("res://tests/component_fixture.gd").chests(s, "rocks", 700) # 35 caches and 10 coffers.
	preload("res://tests/component_fixture.gd").geodes(s.geodes, {"rolls":40, "found":40})
	var raw: String = codec.encode(s, 100)
	s = codec.decode(raw).session # Both start from the same loaded game.
	var single = codec.decode(raw).session
	var ready: int = s.openable()
	check(ready == 35 + 10 + 40, "all three kinds wait: %d" % ready)
	var total: Dictionary = s.open_all()
	var supplies := {"ore": 0, "bars": 0, "marks": 0, "cogs": 0, "xp": 0}
	var supply: Array = single.open_cache()
	while not supply.is_empty():
		supplies[supply[0]] += supply[1]
		supply = single.open_cache()
	while single.open_coffer() != "":
		pass
	var inside: Array = single.open_geode()
	while not inside.is_empty():
		supplies[inside[1]] += inside[2]
		inside = single.open_geode()
	check(codec.encode(s, 100) == codec.encode(single, 100), "the same game as one at a time")
	for kind in supplies:
		check(total[kind] == supplies[kind], "%s adds up: %d" % [kind, total[kind]])
	check(total.caches == 35 and total.coffers == 10 and total.geodes == 40 and total.points == 10, "counts")
	check(total.grades[0] + total.grades[1] + total.grades[2] == 40, "every geode has a grade")
	check(total.sigils == {"keen": 3, "ember": 3, "ward": 3} and s.bastion.ward() == 3, "sigils are named once at their new rank")
	check(s.openable() == 0 and s.open_all().is_empty(), "nothing is left")
	var words: String = Openings.summary(total, 0)
	check(words.begins_with("Opened 35 caches, 10 coffers and 40 geodes.") and words.contains("10 skill points") and words.contains("Keen rank 3") and not words.contains("still waiting"), "the totals in words: " + words)
	var many = Session.new()
	preload("res://tests/component_fixture.gd").prestige(many.prestige,{"heirloom_seed":17})
	preload("res://tests/component_fixture.gd").chests(many, "rocks", 20 * (many.OPEN_ALL + 5))
	var first: Dictionary = many.open_all()
	check(first.caches == many.OPEN_ALL and many.chests.caches_ready() == 5, "one go has a limit")
	check(Openings.summary(first, many.openable()).contains("still waiting"), "and says what is left")
	check(many.open_all().caches == 5 and many.openable() == 0, "the next go finishes")
	var one := {"caches": 0, "coffers": 1, "geodes": 0}
	check(Openings.opened(one) == "Opened 1 coffer", "one kind: " + Openings.opened(one))

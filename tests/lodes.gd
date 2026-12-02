extends SceneTree
# Lode rocks, Lode upgrades and blast kegs.
const Session = preload("res://domains/excavation_session.gd")
const Save = preload("res://persistence/excavation_save.gd")
const Reforge = preload("res://domains/prestige/reforge.gd")
const Research = preload("res://domains/research/research.gd")
const Lodes = preload("res://components/lodes/component.gd")
const Kegs = preload("res://components/kegs/component.gd")
const Grid = preload("res://domains/mining/grid.gd")
const DropBalance = preload("res://content/balance/drops.gd")

var failures: int = 0

func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print(what)

# A session at floor 6, with Lode researched when asked.
func at_six(researched: bool = true) -> Session:
	var s := Session.new()
	preload("res://tests/component_fixture.gd").prestige(s.prestige,{"heirloom_seed":77})
	preload("res://tests/component_fixture.gd").guardians(s.guardians,{"beaten":1})
	if researched:
		preload("res://tests/component_fixture.gd").research_done(s.research,["survey", "lodes"],true)
	s.apply_bonuses()
	preload("res://tests/component_fixture.gd").mining(s.mining,{"floor_number":6})
	preload("res://tests/component_fixture.gd").mining(s.mining,{"deepest":6})
	s.mining.reset_trial_nodes()
	return s

# Breaks the rock in `slot` once and puts it back.
func break_rock(s: Session, slot: int) -> void:
	preload("res://tests/component_fixture.gd").mining_path(s.mining,"nodes",[slot],1)
	s.strike(slot)

func round_trip(s: Session) -> Session:
	var codec := Save.new()
	return codec.decode(codec.encode(s, 0)).session

func _initialize() -> void:
	_finding()
	_upgrades()
	_kegs()
	_keeping()
	print(JSON.stringify({"suite": "lodes", "passed": failures == 0}))
	quit(0 if failures == 0 else 1)

func _finding() -> void:
	var total := 0
	for grade in DropBalance.lode_grades:
		total += grade.percent
	check(total == 100, "grade chances add up")
	var project := Research.find("lodes")
	check(project.needs == ["survey"] and not project.bars.is_empty(), "Lode costs bars to research")
	var plain := at_six(false)
	for i in range(200):
		break_rock(plain, i % Grid.NODE_COUNT)
	check(plain.lodes.count("held") == 0 and plain.lodes.count("dry") == 0 and plain.lode_grades().max() == -1, "no Lode before the research")
	var s := at_six()
	check(s.lode_percent() == project.amount, "the research sets the chance")
	var before := s.lode_grades()
	s.mining.previous_floor()
	s.mining.next_floor()
	check(s.lode_grades() == before, "changing floors rerolls nothing")
	var longest := 0
	var since := 0
	var richest := 0
	var since_best := 0
	var matched := true
	var rich := 0
	for i in range(20000):
		var slot := i % Grid.NODE_COUNT
		var shown: int = s.lodes.grade(s.prestige.heirloom_seed(), slot, s.lode_percent())
		var held: int = s.lodes.count("held")
		break_rock(s, slot)
		var paid: int = s.lodes.count("held") - held
		if shown >= 0:
			# A marked rock pays at least what it showed; the limit can raise it.
			matched = matched and paid >= DropBalance.lode_grades[shown].yield
		since += 1
		if paid > 0:
			longest = maxi(longest, since)
			since = 0
			since_best += 1
			if paid == DropBalance.lode_grades[-1].yield:
				richest = maxi(richest, since_best)
				since_best = 0
			if paid > 1:
				rich += 1
	check(matched, "a marked rock pays what it shows")
	check(longest > 0 and longest <= DropBalance.lode_find_limit, "Lode is certain within the limit: %d" % longest)
	check(richest > 0 and richest <= DropBalance.lode_best_limit, "pure Lode is certain within the limit: %d" % richest)
	check(rich > 0, "richer rocks appear")
	var boosted := at_six()
	preload("res://tests/component_fixture.gd").mining_path(boosted.mining,"levels",["seams"],10)
	boosted.apply_bonuses()
	var normal := at_six()
	for i in range(500):
		break_rock(boosted, i % Grid.NODE_COUNT)
		break_rock(normal, i % Grid.NODE_COUNT)
	check(boosted.mining.ores()[1] > normal.mining.ores()[1] and boosted.lodes.count("held") == normal.lodes.count("held"), "ore bonuses leave Lode alone")

func _upgrades() -> void:
	var s := at_six()
	preload("res://tests/component_fixture.gd").mining(s.mining,{"damage":20})
	check(not s.buy_lode_upgrade("edge") and not s.buy_lode_upgrade("nothing"), "nothing is bought without Lode")
	preload("res://tests/component_fixture.gd").lodes(s.lodes, {"held":1000000})
	var strike: int = s.strike_damage()
	check(s.buy_lode_upgrade("edge") and s.lodes.count("held") == 1000000 - 3, "the first level costs the base")
	check(s.lodes.cost("edge") == 6 and s.strike_damage() > strike, "it adds damage and costs more next")
	for id in DropBalance.lode_upgrades:
		while s.buy_lode_upgrade(id):
			pass
		check(s.lodes.level(id) == DropBalance.lode_upgrades[id].max, "%s stops at its limit" % id)
	check(s.kegs.capacity(s.keg_effects()) == 8 and s.kegs.refill_ticks(s.keg_effects()) == 1800, "kegs hold more and refill sooner")

func _kegs() -> void:
	var early := Session.new()
	check(not early.kegs_open() and not early.throw_keg(), "no kegs before floor %d" % DropBalance.keg_unlock_floor)
	var s := at_six()
	preload("res://tests/component_fixture.gd").mining(s.mining,{"damage":1})
	var health: int = s.mining.node_health()
	var amount: int = s.keg_damage()
	check(amount == s.strike_damage() * DropBalance.keg_hits, "a keg is worth several hits")
	var gate_damage: int = s.guardians.dealt()
	check(s.throw_keg() and s.kegs.count("stored") == DropBalance.keg_capacity - 1, "a throw uses a keg")
	check(s.mining.nodes().all(func(hp: int) -> bool: return hp == maxi(0, health - amount)), "it hits every rock")
	check(s.guardians.dealt() == gate_damage and s.guardians.fight() == 0, "guardians are untouched")
	preload("res://tests/component_fixture.gd").mining(s.mining,{"damage":1000})
	var rocks: int = s.chests.count("rocks")
	check(s.throw_keg() and s.mining.cleared() and s.chests.count("rocks") == rocks + Grid.NODE_COUNT, "broken rocks count")
	check(not s.throw_keg() and s.kegs.count("stored") == 1, "nothing to hit, nothing used")
	s.advance(1200)
	s.advance(1200)
	s.advance(1200)
	check(s.kegs.count("stored") == 2 and s.kegs.count("progress") == 0, "a keg refills in three minutes")
	for i in range(10):
		s.advance(1200)
	check(s.kegs.count("stored") == DropBalance.keg_capacity and s.kegs.count("progress") == 0, "refilling stops when full")
	preload("res://tests/component_fixture.gd").kegs(s, {"stored":0})
	check(not s.can_throw_keg(), "none left")
	var lucky := at_six()
	preload("res://tests/component_fixture.gd").lode_level(lucky.lodes, "spare", 5)
	preload("res://tests/component_fixture.gd").kegs(lucky, {"stored":100000})
	var kept := 0
	for i in range(1000):
		kept += int(lucky.kegs.spend(lucky.prestige.heirloom_seed(), lucky.keg_effects()))
	check(kept > 120 and kept < 280, "about a fifth of throws keep the keg: %d" % kept)

func _keeping() -> void:
	var s := at_six()
	preload("res://tests/component_fixture.gd").lode_level(s.lodes, "satchel", 2)
	preload("res://tests/component_fixture.gd").lodes(s.lodes, {"held":12})
	preload("res://tests/component_fixture.gd").kegs(s, {"stored":5})
	preload("res://tests/component_fixture.gd").kegs(s, {"progress":40})
	preload("res://tests/component_fixture.gd").kegs(s, {"thrown":9})
	for i in range(30):
		break_rock(s, 3)
	var loaded := round_trip(s)
	check(loaded.lodes.encode() == s.lodes.encode() and loaded.kegs.encode() == s.kegs.encode(), "Lode and kegs are saved")
	check(loaded.lode_grades() == s.lode_grades(), "the same rocks are marked after loading")
	var bad := Lodes.new()
	bad.restore({"held": "999999999999999999999999", "broken": [1], "dry": -1, "since_best": 1.5, "levels": {"edge": -1, "nothing": 1}})
	check(bad.encode() == Lodes.new().encode(), "bad Lode values are left out")
	var keg := Kegs.new()
	keg.restore({"stored": -1, "progress": -4, "thrown": "x"}, {})
	check(keg.encode() == Kegs.new().encode(), "bad keg values are left out")
	preload("res://tests/component_fixture.gd").prestige(s.prestige,{"reforges":0})
	preload("res://tests/component_fixture.gd").bastion_path(s.bastion,"best",[0],1)
	preload("res://tests/component_fixture.gd").mining(s.mining,{"deepest":20})
	s.xp.restore(preload("res://domains/player_level.gd").total_for(20))
	var held: int = s.lodes.count("held")
	check(Reforge.apply(s, Reforge.preview(s).revision), "reforge")
	check(s.lodes.count("held") == held and s.lodes.level("satchel") == 2 and s.kegs.count("stored") == 5, "Lode and kegs are kept")
	check(s.kegs_open(), "kegs stay open after a Reforge")

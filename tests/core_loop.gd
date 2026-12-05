extends SceneTree
const Session = preload("res://domains/excavation_session.gd")
const Bastion = preload("res://domains/bastion/prototype.gd")
const Save = preload("res://persistence/excavation_save.gd")
var failures: Array[String] = []

func check(condition: bool, label: String) -> void:
	if not condition:
		failures.append(label)

func clear_floor(s) -> void:
	for i in range(20):
		while s.mining.nodes()[i] > 0:
			s.strike(i)

func _init() -> void:
	_floors()
	_battle()
	_upgrades()
	_milestones()
	_saves()
	for failure in failures.slice(0, 10):
		print(failure)
	print(JSON.stringify({"suite": "core_loop", "passed": failures.is_empty()}))
	quit(0 if failures.is_empty() else 1)

func _floors() -> void:
	var s = Session.new()
	check(not s.mining.previous_floor(), "no floor above the first")
	check(not s.mining.next_floor(), "next floor locked until cleared")
	clear_floor(s)
	s.advance(19)
	check(s.mining.floor_number() == 1 and s.mining.cleared(), "respawn waits one second")
	s.advance(1)
	check(s.mining.floor_number() == 2 and s.mining.deepest() == 2, "cleared floor moves deeper by default")
	check(s.mining.previous_floor() and s.mining.floor_number() == 1 and s.mining.repeating(), "going back repeats")
	clear_floor(s)
	s.advance(20)
	check(s.mining.floor_number() == 1 and not s.mining.cleared(), "repeating floor respawns in place")
	check(s.mining.next_floor() and s.mining.floor_number() == 2, "reached floor open without clearing")
	check(not s.mining.next_floor(), "unreached floor stays locked")
	preload("res://tests/component_fixture.gd").mining(s.mining,{"repeating":false})
	preload("res://tests/component_fixture.gd").guardians(s.guardians,{"beaten":s.guardians.COUNT})
	s.apply_bonuses()
	# Deep rocks need a stronger swing than the start, or this walk takes minutes.
	preload("res://tests/component_fixture.gd").mining(s.mining,{"damage":1000})
	for i in range(28):
		clear_floor(s)
		s.advance(20)
	check(s.mining.floor_number() == 30, "reaches the last floor")
	clear_floor(s)
	s.advance(20)
	check(s.mining.floor_number() == 30 and not s.mining.cleared(), "last floor repeats")
	var before: int = s.mining.ores()[9]
	var rocks: int = s.chests.count("rocks")
	clear_floor(s)
	check(s.mining.ores()[9] - before == 20 and s.chests.count("rocks") - rocks == 20, "deep rocks give the last ore")

func _battle() -> void:
	var a = preload("res://simulation/world.gd").create_bastion()
	var b = preload("res://simulation/world.gd").create_bastion()
	a.start()
	b.start()
	check(a.enemies().is_empty() and a.wave() == 1, "run starts empty")
	a.advance(1)
	check(a.enemies().size() == 1, "first enemy spawns at once")
	a.advance(299)
	check(a.kills() > 0 and a.charge() > 0, "enemies are destroyed and pay Charge")
	check(a.kills() + a.enemies().size() == a.spawned(), "every spawned enemy is alive or destroyed")
	for i in range(300):
		b.advance(1)
	a.advance(0)
	check(a.kills() == b.kills() and a.health() == b.health() and a.charge() == b.charge() and a.enemies() == b.enemies(), "batching does not change the run")
	a.advance(300)
	check(a.wave() == 2 and a.marks() == 1 and a.run_marks() == 1, "wave 1 pays one Mark")
	a.advance(200000)
	check(not a.running() and a.health() == 0 and a.wave() > 3, "an unupgraded run ends")
	check(a.marks() > 0 and a.best()[0] == a.wave() - 1, "earnings and best wave are kept")
	check(Bastion.enemy_kind(10, Bastion.enemy_count(10) - 1) == "elite" and Bastion.enemy_kind(25, Bastion.enemy_count(25) - 1) == "boss" and Bastion.enemy_kind(9, 0) == "normal", "elite and boss waves")
	check(Bastion.enemy_health(1, 1) == 8 and Bastion.enemy_health(1, 2) == 10 and Bastion.enemy_health(1, 2, "normal", "f6") == 11, "tiers raise enemy health")
	check(Bastion.enemy_count(1000) == 120, "spawn cap")

func _upgrades() -> void:
	var b = preload("res://simulation/world.gd").create_bastion()
	check(not b.upgrade("force"), "workshop needs Marks")
	preload("res://tests/component_fixture.gd").bastion(b,{"marks":100})
	check(b.upgrade("force") and b.marks() == 95 and b.weapon_damage() == 7, "workshop raises damage")
	check(not b.upgrade("nothing"), "unknown upgrade rejected")
	b.start()
	check(not b.upgrade("force"), "run upgrades need Charge, not Marks")
	preload("res://tests/component_fixture.gd").bastion(b,{"charge":10000})
	check(b.upgrade("bulwark") and b.max_health() == 120 and b.health() == 120 and b.marks() == 95, "run upgrade spends Charge")
	check(b.retire() and b.max_health() == 100, "run upgrades end with the run")
	b.start()
	check(b.run_levels().bulwark == 0 and b.workshop().force == 1 and b.health() == 100, "workshop persists across runs")
	check(b.damage_taken(100) == 100, "no armor, full damage")
	preload("res://tests/component_fixture.gd").bastion_path(b,"workshop",["plating"],10)
	check(b.damage_taken(100) == 50 and b.damage_taken(1) == 1, "armor reduces but never removes damage")

# A strong core clears waves, so milestones can be checked.
func _milestones() -> void:
	var s = Session.new()
	var b = s.bastion
	check(not b.select_tier(2), "tier 2 starts locked")
	preload("res://tests/component_fixture.gd").bastion(b,{"power":20})
	for stat in b.STATS:
		preload("res://tests/component_fixture.gd").bastion_path(b,"workshop",[stat],b.workshop_max())
	b.start()
	while b.running() and b.wave() <= 10:
		s.advance_bastion(1)
	var waves_paid := 0
	for w in range(1, 11):
		waves_paid += b.wave_reward(w, 1)
	check(b.running() and b.marks() == waves_paid + 20, "wave 10 milestone paid")
	while b.running() and b.wave() <= 25:
		s.advance_bastion(20)
	check(s.refinery.stock()[0] == 5 and b.pending_bars() == 0, "wave 25 milestone pays bars")
	check(b.unlocked_tier() == 2, "wave 25 unlocks tier 2")
	b.retire()
	var best: int = b.best()[0]
	var marks: int = b.marks()
	b.start()
	while b.running() and b.wave() <= 10:
		s.advance_bastion(20)
	var gained := 0
	for w in range(1, b.wave()):
		gained += b.wave_reward(w, 1)
	check(b.marks() - marks == gained and b.best()[0] == best, "milestones pay only once")
	b.retire()
	check(b.select_tier(2) and b.next_milestone() == b.MILESTONES[0], "tier 2 has its own milestones")

func _saves() -> void:
	var codec = Save.new()
	var s = Session.new()
	clear_floor(s)
	s.advance(20)
	s.mining.previous_floor()
	preload("res://tests/component_fixture.gd").bastion_path(s.bastion,"best",[0],30)
	preload("res://tests/component_fixture.gd").bastion(s.bastion,{"tier":2})
	preload("res://tests/component_fixture.gd").bastion_path(s.bastion,"workshop",["mend"],3)
	var raw: String = codec.encode(s, 100)
	var loaded: Dictionary = codec.decode(raw)
	check(not loaded.is_empty() and codec.encode(loaded.session, 100) == raw, "round trip")
	if not loaded.is_empty():
		var t = loaded.session
		check(t.mining.deepest() == 2 and t.mining.repeating() and t.bastion.tier() == 2 and t.bastion.workshop().mend == 3 and t.bastion.best()[0] == 30, "new fields restored")
	var old: Dictionary = JSON.parse_string(raw)
	old.erase("deepest")
	old.erase("repeat")
	old.erase("defense")
	old.version = 2
	old.ore = "0"
	old.bars = "0"
	old.floor = 3
	old.nodes = []
	old.nodes.resize(20)
	old.nodes.fill(12)
	var migrated: Dictionary = codec.decode(JSON.stringify(old))
	check(not migrated.is_empty() and migrated.session.mining.deepest() == 3 and migrated.session.bastion.tier() == 1, "older save loads")
	for broken in [["deepest", preload("res://content/region_gates.gd").LAST_FLOOR + 1], ["deepest", 0], ["repeat", 1], ["defense", {}]]:
		var bad: Dictionary = JSON.parse_string(raw)
		bad[broken[0]] = broken[1]
		check(codec.decode(JSON.stringify(bad)).is_empty(), "rejects bad %s %s" % broken)
	for tier in [0, Bastion.MAX_TIER + 1, 1.5]:
		var odd: Dictionary = JSON.parse_string(raw)
		odd.defense.tier = tier
		check(codec.decode(JSON.stringify(odd)).is_empty(), "rejects tier %s" % tier)

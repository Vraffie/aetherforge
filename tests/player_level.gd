extends SceneTree
const Session = preload("res://domains/excavation_session.gd")
const Upgrades = preload("res://domains/mining/upgrades.gd")
const PlayerLevel = preload("res://domains/player_level.gd")
const Statistics = preload("res://components/statistics/component.gd")
const Reforge = preload("res://domains/prestige/reforge.gd")
const Save = preload("res://persistence/excavation_save.gd")
const Envelope = preload("res://persistence/save_envelope.gd")
const UpgradeBalance = preload("res://content/balance/upgrades.gd")
const PrestigeBalance = preload("res://content/balance/prestige.gd")
const ProgressionBalance = preload("res://content/balance/progression.gd")
var failures: Array[String] = []

func check(condition: bool, label: String) -> void:
	if not condition:
		failures.append(label)

func _init() -> void:
	_rules()
	_earning()
	_gates()
	_effects()
	_reforge()
	_saves()
	for failure in failures.slice(0, 10):
		print(failure)
	print(JSON.stringify({"suite": "player_level", "passed": failures.is_empty()}))
	quit(0 if failures.is_empty() else 1)

func _rules() -> void:
	check(ProgressionBalance.rock_xp.size() == 10, "one XP value for each material")
	check(PlayerLevel.cost(1) == 15 and PlayerLevel.cost(2) == 21 and PlayerLevel.cost(3) == 29, "level costs")
	check(PlayerLevel.level_for(0) == 1 and PlayerLevel.level_for(-1) == 1, "starts at level 1")
	for level in range(2, PlayerLevel.MAX_LEVEL + 1):
		var needed: int = PlayerLevel.total_for(level)
		if PlayerLevel.level_for(needed) != level or PlayerLevel.level_for(needed - 1) != level - 1:
			check(false, "level %d starts at its total" % level)
	check(PlayerLevel.level_for(Statistics.LIMIT) == PlayerLevel.MAX_LEVEL, "levels stop at the maximum")

func _add_automaton(s) -> void:
	preload("res://tests/component_fixture.gd").automata(s.automata,{"cogs":100000})
	s.automata.buy_automaton()
	preload("res://tests/component_fixture.gd").automata(s.automata,{"cogs":0})

func _earning() -> void:
	var s = Session.new()
	s.strike(0)
	check(s.xp.total() == 0, "a hit that breaks nothing gives no XP")
	while s.mining.nodes()[0] > 0:
		s.strike(0)
	check(s.xp.total() == PlayerLevel.POINT, "one XP for a first-floor rock")
	var deep = Session.new()
	preload("res://tests/component_fixture.gd").mining(deep.mining,{"floor_number":30})
	preload("res://tests/component_fixture.gd").mining(deep.mining,{"deepest":30})
	deep.mining.reset_trial_nodes()
	preload("res://tests/component_fixture.gd").mining(deep.mining,{"damage":40})
	preload("res://tests/component_fixture.gd").mining_path(deep.mining,"levels",["edge"],17)
	while deep.mining.nodes()[0] > 0:
		deep.strike(0)
	check(deep.xp.total() == ProgressionBalance.rock_xp[9] * PlayerLevel.POINT, "deeper rocks give more")
	var noted = Session.new()
	preload("res://tests/component_fixture.gd").mining_path(noted.mining,"levels",["study"],3)
	while noted.mining.nodes()[0] > 0:
		noted.strike(0)
	check(noted.xp.total() == 130, "Field notes add parts of a point")
	check(PlayerLevel.limit(0) == 5 and PlayerLevel.limit(1) == 10 and PlayerLevel.limit(10) == 55, "five more levels for each guardian")
	var full = Session.new()
	full.xp.restore(PlayerLevel.total_for(full.level_limit()) - 1)
	while full.mining.nodes()[0] > 0:
		full.strike(0)
	check(full.player_level() == 5 and full.xp.total() == PlayerLevel.total_for(5), "XP stops at the level limit")
	preload("res://tests/component_fixture.gd").guardians(full.guardians,{"beaten":1})
	check(full.gain_xp(PlayerLevel.POINT) == PlayerLevel.POINT and full.level_limit() == 10, "a guardian raises the limit")
	# A level earned before the limit existed is kept, and gains nothing more.
	var veteran = Session.new()
	veteran.xp.restore(PlayerLevel.total_for(40) + 7)
	var codec = Save.new()
	var kept = codec.decode(codec.encode(veteran, 1)).session
	check(kept.player_level() == 40 and kept.gain_xp(PlayerLevel.POINT) == 0 and kept.xp.total() == veteran.xp.total(), "earned levels are kept")
	var idle = Session.new()
	_add_automaton(idle)
	idle.advance(600)
	check(idle.automata.count() == 1 and idle.stats.total("ore") > 0 and idle.xp.total() > 0, "automatons earn XP")

func _gates() -> void:
	var s = Session.new()
	preload("res://tests/component_fixture.gd").mining(s.mining,{"automation_unlocked":true})
	preload("res://tests/component_fixture.gd").mining(s.mining,{"deepest":30})
	preload("res://tests/component_fixture.gd").forge_fill(s.refinery,100000)
	for id in ["prospect", "study", "grease", "salvage"]:
		var needed: int = Upgrades.unlock_level(id)
		s.xp.restore(PlayerLevel.total_for(needed) - 1)
		check(s.cap(id) == 0 and s.buy(id, 100) == 0 and s.mining.levels()[id] == 0, id + " waits for its level")
		s.xp.restore(PlayerLevel.total_for(needed))
		check(s.cap(id) == UpgradeBalance.tracks[id].max and s.buy(id) == 1, id + " opens at its level")
	# Workshop upgrades and the first two Upgrades never wait.
	var fresh = Session.new()
	preload("res://tests/component_fixture.gd").mining(fresh.mining,{"automation_unlocked":true})
	preload("res://tests/component_fixture.gd").forge_fill(fresh.refinery,100000)
	for id in ["pickaxe", "drill", "edge", "seams", "bellows"]:
		check(fresh.cap(id) > 0, id + " is open at level 1")
	# An earlier save can own levels the player level does not yet allow.
	var owner = Session.new()
	preload("res://tests/component_fixture.gd").mining_path(owner.mining,"levels",["prospect"],4)
	owner.apply_bonuses()
	preload("res://tests/component_fixture.gd").forge_fill(owner.refinery,100000)
	check(owner.mining.ore_percent() == 140 and owner.buy("prospect") == 0 and owner.mining.levels().prospect == 4, "owned levels keep working")

func _effects() -> void:
	var s = Session.new()
	preload("res://tests/component_fixture.gd").mining(s.mining,{"damage":40})
	var before: int = s.automaton_damage(0)
	preload("res://tests/component_fixture.gd").mining_path(s.mining,"levels",["grease"],10)
	check(s.automaton_damage(0) >= before * 2 - 1 and s.automaton_damage(0) > before, "Gear grease strengthens automatons")
	var plain = Session.new()
	var greased = Session.new()
	preload("res://tests/component_fixture.gd").mining_path(greased.mining,"levels",["salvage"],10)
	for session in [plain, greased]:
		preload("res://tests/component_fixture.gd").mining(session.mining,{"damage":40})
		_add_automaton(session)
		session.advance(1200)
	check(plain.stats.total("cogs") > 0 and greased.stats.total("cogs") > plain.stats.total("cogs"), "Cog salvage brings more Cogs")

func _reforge() -> void:
	var s = Session.new()
	preload("res://tests/component_fixture.gd").mining(s.mining,{"automation_unlocked":true})
	preload("res://tests/component_fixture.gd").mining(s.mining,{"deepest":PrestigeBalance.gate_level})
	s.xp.restore(preload("res://domains/player_level.gd").total_for(PrestigeBalance.gate_level))
	preload("res://tests/component_fixture.gd").bastion_path(s.bastion,"best",[0],1)
	s.xp.restore(PlayerLevel.total_for(16))
	preload("res://tests/component_fixture.gd").forge_fill(s.refinery,100000)
	for id in ["prospect", "study", "grease", "salvage", "edge"]:
		s.buy(id, 2)
	check(s.best_level() == 16, "current level counts as the best")
	check(Reforge.apply(s, Reforge.revision(s)), "reforges")
	check(s.xp.total() == 0 and s.player_level() == 1, "a Reforge resets the player level")
	check(s.mining.levels().prospect == 0 and s.mining.levels().study == 0 and s.mining.levels().grease == 0 and s.mining.levels().salvage == 0 and s.mining.levels().edge == 2, "Upgrades reset, Workshop stays")
	check(s.cap("study") == 0, "level upgrades lock again")
	check(s.best_level() == 16, "highest level is remembered")

func _saves() -> void:
	var codec = Save.new()
	var s = Session.new()
	s.xp.restore(PlayerLevel.total_for(9) + 130)
	preload("res://tests/component_fixture.gd").mining_path(s.mining,"levels",["study"],2)
	preload("res://tests/component_fixture.gd").statistics(s, "best_level", 21)
	var raw: String = codec.encode(s, 100)
	var loaded: Dictionary = codec.decode(raw)
	check(not loaded.is_empty() and loaded.session.xp.total() == s.xp.total() and loaded.session.mining.levels().study == 2 and loaded.session.stats.view({}).best_level == 21, "level, XP and upgrades reload")
	check(not loaded.is_empty() and codec.encode(loaded.session, 100) == raw, "reload changes nothing")
	# A save from before player levels has none of these.
	var old: Dictionary = JSON.parse_string(raw)
	old.erase("xp")
	old.stats.erase("best_level")
	for id in Save.LATER_LEVELS:
		old.levels.erase(id)
	old.levels.prospect = 5
	var migrated: Dictionary = codec.decode(JSON.stringify(old))
	check(not migrated.is_empty() and migrated.session.xp.total() == 0 and migrated.session.mining.levels().study == 0 and migrated.session.mining.levels().prospect == 5 and migrated.session.stats.view({}).best_level == 1, "earlier saves start at level 1")
	for bad in [-1, "12", 1.5, null]:
		var copy: Dictionary = JSON.parse_string(raw)
		copy.xp = bad
		var kept: Dictionary = codec.decode(JSON.stringify(copy))
		check(not kept.is_empty() and kept.session.xp.total() == 0, "unreadable XP does not refuse a save: " + str(bad))
	check(Envelope.CONTENT >= 2, "older builds are told to leave the save alone")

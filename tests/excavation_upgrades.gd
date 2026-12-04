extends SceneTree
const Session = preload("res://domains/excavation_session.gd")
const Upgrades = preload("res://domains/mining/upgrades.gd")
const PlayerLevel = preload("res://domains/player_level.gd")
const Save = preload("res://persistence/excavation_save.gd")
const UpgradeBalance = preload("res://content/balance/upgrades.gd")
var failures: Array[String] = []

func check(condition: bool, label: String) -> void:
	if not condition:
		failures.append(label)

func _init() -> void:
	_queue()
	_buying()
	_effects()
	_saves()
	for failure in failures.slice(0, 10):
		print(failure)
	print(JSON.stringify({"suite": "excavation_upgrades", "passed": failures.is_empty()}))
	quit(0 if failures.is_empty() else 1)

# Saves before version 7 held rock health as numbers.
func _numbers(nodes: Array) -> Array:
	return nodes.map(func(text): return int(text))

func _queue() -> void:
	var s = Session.new()
	preload("res://tests/component_fixture.gd").mining_path(s.mining,"ores",[0],23)
	preload("res://tests/component_fixture.gd").mining_path(s.mining,"ores",[3],11)
	check(s.refine_all() == 6 and s.mining.ores()[0] == 3 and s.mining.ores()[3] == 1, "refine all takes every ore")
	preload("res://tests/component_fixture.gd").mining_path(s.mining,"ores",[0],13)
	check(s.refine_all() == 0 and s.mining.ores()[0] == 13, "one batch at a time")
	s.advance(59)
	check(s.refinery.stock()[0] == 0, "batch is not done early")
	s.advance(1)
	check(s.refinery.stock()[0] == 4 and s.refinery.stock()[3] == 2 and s.refinery.batch_size() == 0 and s.refinery.remaining() == 0, "whole batch arrives together")
	# A large stock must not take longer than a single bar.
	var big = Session.new()
	preload("res://tests/component_fixture.gd").mining_path(big.mining,"ores",[0],4020)
	big.refine_all()
	big.advance(60)
	check(big.refinery.stock()[0] == 804 and big.mining.ores()[0] == 0, "large batch takes one bar's time")
	preload("res://tests/component_fixture.gd").mining_path(s.mining,"ores",[0],50)
	s.advance(1200)
	check(s.mining.ores()[0] == 50 and s.refinery.batch_size() == 0, "nothing refines by itself")
	check(s.buy("feeder") == 0, "Auto-feed is no longer sold")
	_removed_feeder()

# A save from before Auto-feed was removed: it stops smelting and the price comes
# back once.
func _removed_feeder() -> void:
	var codec := Save.new()
	var s := Session.new()
	preload("res://tests/component_fixture.gd").forge_stock(s.refinery,0,3)
	preload("res://tests/component_fixture.gd").mining_path(s.mining,"ores",[0],40)
	var state: Dictionary = JSON.parse_string(codec.encode(s, 0))
	state.levels.feeder = 1
	state.auto_refine = true
	var loaded: Session = codec.decode(JSON.stringify(state)).session
	check(loaded.refinery.stock()[0] == 11, "Auto-feed is refunded")
	loaded.advance(1200)
	check(loaded.mining.ores()[0] == 40 and loaded.refinery.stock()[0] == 11, "and no longer smelts")
	var again: Dictionary = JSON.parse_string(codec.encode(loaded, 0))
	check(again.levels.feeder == 0 and again.auto_refine == false, "older builds find the fields they need")
	check(codec.decode(JSON.stringify(again)).session.refinery.stock()[0] == 11, "refunded only once")

func _buying() -> void:
	var one = Session.new()
	var bulk = Session.new()
	for session in [one, bulk]:
		preload("res://tests/component_fixture.gd").forge_fill(session.refinery,30)
		preload("res://tests/component_fixture.gd").mining(session.mining,{"deepest":30})
		preload("res://tests/component_fixture.gd").guardians(session.guardians,{"beaten":session.guardians.passed_by(30)})
	var bought := 0
	while one.buy("pickaxe") == 1:
		bought += 1
	check(bulk.buy("pickaxe", 100) == bought and bulk.mining.damage() == one.mining.damage() and bulk.refinery.stock() == one.refinery.stock(), "buy max equals single purchases")
	var s = Session.new()
	check(s.buy("pickaxe") == 0 and s.buy("nothing") == 0 and s.buy("prospect", -1) == 0, "nothing bought without bars")
	preload("res://tests/component_fixture.gd").forge_fill(s.refinery,100000)
	check(s.buy("edge", 100) == 3 and s.cap("edge") == 3, "workshop starts capped at 3")
	preload("res://tests/component_fixture.gd").mining(s.mining,{"deepest":9})
	preload("res://tests/component_fixture.gd").guardians(s.guardians,{"beaten":s.guardians.passed_by(9)})
	check(s.cap("edge") == 7 and s.buy("edge", 100) == 4, "depth raises workshop caps")
	preload("res://tests/component_fixture.gd").mining(s.mining,{"deepest":30})
	preload("res://tests/component_fixture.gd").guardians(s.guardians,{"beaten":s.guardians.passed_by(30)})
	check(s.cap("edge") == 17 and s.cap("bellows") == 10, "caps at the last floor")
	check(s.buy("drill") == 0, "drill waits for automatic mining")
	preload("res://tests/component_fixture.gd").mining(s.mining,{"automation_unlocked":true})
	check(s.buy("drill", 100) == 8 and s.strike_interval() == 2, "drill speeds automatic mining")
	check(s.buy("pickaxe", 100) == 39 and s.mining.damage() == 40, "pickaxe cap")
	# Only the material a cost names is spent.
	var exact = Session.new()
	preload("res://tests/component_fixture.gd").forge_stock(exact.refinery,1,100)
	check(exact.buy("pickaxe") == 0 and exact.refinery.stock()[1] == 100, "another bar does not pay")
	preload("res://tests/component_fixture.gd").forge_stock(exact.refinery,0,1)
	check(exact.buy("pickaxe") == 1 and exact.refinery.stock()[0] == 0 and exact.refinery.stock()[1] == 100, "the named bar pays")

func _effects() -> void:
	var s = Session.new()
	preload("res://tests/component_fixture.gd").forge_fill(s.refinery,100000)
	s.buy("edge")
	check(s.strike_damage() == 2, "first edge level adds damage")
	s.xp.restore(PlayerLevel.total_for(Upgrades.unlock_level("prospect")))
	s.buy("prospect")
	s.buy("seams")
	check(s.mining.ore_percent() == 121, "ore bonuses multiply")
	for i in range(20):
		while s.mining.nodes()[i] > 0:
			s.strike(i)
	check(s.mining.ores()[0] == 24 and s.mining.ore_fraction() == 20, "ore fractions carry over")
	s.buy("bellows")
	check(s.refinery.duration() == 58, "bellows shorten refining")
	check(s.mining.health_for(1) == 18 and s.mining.health_for(2) == 22 and s.mining.health_for(30) == 11374, "rock health curve")

func _saves() -> void:
	var codec = Save.new()
	var s = Session.new()
	preload("res://tests/component_fixture.gd").mining(s.mining,{"automation_unlocked":true})
	preload("res://tests/component_fixture.gd").mining(s.mining,{"deepest":12})
	preload("res://tests/component_fixture.gd").guardians(s.guardians,{"beaten":s.guardians.passed_by(12)})
	preload("res://tests/component_fixture.gd").forge_fill(s.refinery,200)
	s.xp.restore(PlayerLevel.total_for(15))
	for id in UpgradeBalance.tracks:
		check(s.buy(id, 2) > 0, "buys " + id)
	preload("res://tests/component_fixture.gd").mining_path(s.mining,"ores",[0],30)
	preload("res://tests/component_fixture.gd").mining_path(s.mining,"ores",[7],15)
	s.refine_all()
	preload("res://tests/component_fixture.gd").mining_path(s.mining,"ores",[9],4)
	preload("res://tests/component_fixture.gd").mining(s.mining,{"ore_fraction":37})
	var raw: String = codec.encode(s, 100)
	var loaded: Dictionary = codec.decode(raw)
	check(not loaded.is_empty() and codec.encode(loaded.session, 100) == raw, "levels, materials and batch reload")
	var data: Dictionary = JSON.parse_string(raw)
	check(int(data.version) == 7, "writes version 7")
	var short_list: Array = data.stock.slice(1)
	var negative: Array = data.ores.duplicate()
	negative[2] = "-1"
	var no_batch: Array = []
	no_batch.resize(10)
	no_batch.fill("0")
	for broken in [["levels", {}], ["ores", negative], ["ores", "0"], ["stock", short_list], ["batch", no_batch], ["remaining", 0], ["ore_fraction", 100], ["damage", 0], ["floor", 31]]:
		var copy := data.duplicate(true)
		copy[broken[0]] = broken[1]
		check(codec.decode(JSON.stringify(copy)).is_empty(), "rejects bad " + broken[0])
	# A version 3 save held one ore and one bar, with a queue behind the running bar.
	var third := data.duplicate(true)
	for key in ["ores", "stock", "batch"]:
		third.erase(key)
	third.version = 3
	third.nodes = _numbers(third.nodes)
	third.ore = "7"
	third.bars = "300"
	third.queued = "5"
	var migrated: Dictionary = codec.decode(JSON.stringify(third))
	check(not migrated.is_empty(), "version 3 loads")
	if not migrated.is_empty():
		var t = migrated.session
		check(t.mining.ores()[0] == 7 and t.refinery.stock()[0] == 300 and t.refinery.batch()[0] == 6 and t.refinery.batch_size() == 6, "old ore and bars become the first material")
		check(t.mining.damage() == s.mining.damage() and t.mining.levels() == s.mining.levels(), "levels are kept")
	# A version 2 save: ten floors and softer deep rock.
	var nodes: Array = []
	nodes.resize(20)
	nodes.fill(26)
	var old := {"version": 2, "marks": "4", "power": 2, "automation_unlocked": false, "saved_at": "100", "floor": 10, "nodes": nodes, "ore": "7", "bars": "3", "remaining": 0, "damage": 5, "auto": false, "auto_ticks": 0}
	migrated = codec.decode(JSON.stringify(old))
	check(not migrated.is_empty() and migrated.session.mining.damage() == 5 and migrated.session.mining.nodes()[0] == 26 and migrated.session.mining.ores()[0] == 7 and migrated.session.refinery.stock()[0] == 3 and migrated.session.refinery.batch_size() == 0, "version 2 loads")
	old.floor = 3
	old.nodes.fill(12) # The most a floor 3 rock had then, and less than it has now.
	migrated = codec.decode(JSON.stringify(old))
	check(not migrated.is_empty() and migrated.session.mining.nodes()[0] == 12, "old rock health is kept")

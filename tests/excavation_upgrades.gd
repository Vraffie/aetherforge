extends SceneTree
const Session = preload("res://domains/excavation_session.gd")
const Upgrades = preload("res://domains/mining/upgrades.gd")
const Save = preload("res://persistence/excavation_save.gd")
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

func _queue() -> void:
	var s = Session.new()
	s.mining.ore = 23
	check(s.refine_all() == 4 and s.mining.ore == 3 and s.refinery.queued == 3, "refine all takes the ore")
	s.mining.ore = 10
	check(s.refine_all() == 0 and s.mining.ore == 10, "one batch at a time")
	s.advance(59)
	check(s.refinery.bars == 0, "batch is not done early")
	s.advance(1)
	check(s.refinery.bars == 4 and s.refinery.queued == 0 and s.refinery.remaining == 0, "whole batch arrives together")
	# A large stock must not take longer than a single bar.
	var big = Session.new()
	big.mining.ore = 4020
	big.refine_all()
	big.advance(60)
	check(big.refinery.bars == 804 and big.mining.ore == 0, "large batch takes one bar's time")
	s.mining.ore = 50
	s.advance(120)
	check(s.mining.ore == 50, "nothing refines by itself without Auto-feed")
	s.refinery.bars = 8
	s.mining.deepest = 2
	check(s.buy("feeder") == 0, "Auto-feed waits for floor 3")
	s.mining.deepest = 3
	check(s.buy("feeder") == 1 and s.refinery.bars == 0 and s.auto_refine, "Auto-feed bought")
	s.advance(60)
	check(s.refinery.bars == 10 and s.mining.ore == 0, "Auto-feed refines all")
	s.auto_refine = false
	s.mining.ore = 40
	s.advance(120)
	check(s.refinery.bars == 10, "Auto-feed can be switched off")

func _buying() -> void:
	var one = Session.new()
	var bulk = Session.new()
	one.refinery.bars = 100
	bulk.refinery.bars = 100
	var bought := 0
	while one.buy("pickaxe") == 1:
		bought += 1
	check(bulk.buy("pickaxe", 100) == bought and bulk.damage == one.damage and bulk.refinery.bars == one.refinery.bars, "buy max equals single purchases")
	check(bought == 13 and one.refinery.bars == 9, "pickaxe costs its level")
	var s = Session.new()
	check(s.buy("pickaxe") == 0 and s.buy("nothing") == 0 and s.buy("prospect", -1) == 0, "nothing bought without bars")
	s.refinery.bars = 100000
	check(s.buy("edge", 100) == 3 and s.cap("edge") == 3, "workshop starts capped at 3")
	s.mining.deepest = 9
	check(s.cap("edge") == 7 and s.buy("edge", 100) == 4, "depth raises workshop caps")
	s.mining.deepest = 30
	check(s.cap("edge") == 17 and s.cap("bellows") == 10, "caps at the last floor")
	check(s.buy("drill") == 0, "drill waits for automatic mining")
	s.automation_unlocked = true
	check(s.buy("drill", 100) == 8 and s.strike_interval() == 2, "drill speeds automatic mining")
	check(s.buy("pickaxe", 100) == 39 and s.damage == 40, "pickaxe cap")

func _effects() -> void:
	var s = Session.new()
	s.refinery.bars = 100000
	s.buy("edge")
	check(s.strike_damage() == 2, "first edge level adds damage")
	s.buy("prospect")
	s.buy("seams")
	check(s.mining.ore_percent == 121, "ore bonuses multiply")
	for i in range(20):
		while s.mining.nodes[i] > 0:
			s.strike(i)
	check(s.mining.ore == 24 and s.mining.ore_fraction == 20, "ore fractions carry over")
	s.buy("bellows")
	check(s.refinery.duration == 58, "bellows shorten refining")
	check(s.mining.health_for(1) == 8 and s.mining.health_for(2) == 10 and s.mining.health_for(30) == 593, "rock health curve")

func _saves() -> void:
	var codec = Save.new()
	var s = Session.new()
	s.automation_unlocked = true
	s.mining.deepest = 12
	s.refinery.bars = 200
	for id in Upgrades.TRACKS:
		s.buy(id, 2)
	s.mining.ore = 30
	s.refine_all()
	s.mining.ore_fraction = 37
	var raw: String = codec.encode(s, 100)
	var loaded: Dictionary = codec.decode(raw)
	check(not loaded.is_empty() and codec.encode(loaded.session, 100) == raw, "levels and queue reload")
	var data: Dictionary = JSON.parse_string(raw)
	for broken in [["levels", {}], ["queued", "-1"], ["ore_fraction", 100], ["damage", 41], ["floor", 31], ["auto_refine", 1]]:
		var copy := data.duplicate(true)
		copy[broken[0]] = broken[1]
		check(codec.decode(JSON.stringify(copy)).is_empty(), "rejects bad " + broken[0])
	# A version 2 save: ten floors and softer deep rock.
	var nodes: Array = []
	nodes.resize(20)
	nodes.fill(26)
	var old := {"version": 2, "marks": "4", "power": 2, "automation_unlocked": false, "saved_at": "100", "floor": 10, "nodes": nodes, "ore": "7", "bars": "3", "remaining": 0, "damage": 5, "auto": false, "auto_ticks": 0}
	var migrated: Dictionary = codec.decode(JSON.stringify(old))
	check(not migrated.is_empty() and migrated.session.damage == 5 and migrated.session.mining.nodes[0] == 26 and migrated.session.refinery.queued == 0, "version 2 loads")
	old.floor = 3
	old.nodes.fill(12)
	migrated = codec.decode(JSON.stringify(old))
	check(not migrated.is_empty() and migrated.session.mining.nodes[0] == 11, "old rock health is clamped")

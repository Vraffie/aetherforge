extends SceneTree
# The pickaxe's swing: speed, width and critical hits, how they are bought, kept
# in saves and reset by a Reforge.
const Swing = preload("res://domains/mining/swing.gd")
const Upgrades = preload("res://domains/mining/upgrades.gd")
const Session = preload("res://domains/excavation_session.gd")
const Save = preload("res://persistence/excavation_save.gd")
const Mine = preload("res://art/workshop_mine.gd")
const UpgradeBalance = preload("res://content/balance/upgrades.gd")
var failures: Array[String] = []

func check(ok: bool, what: String) -> void:
	if not ok:
		failures.append(what)

func _init() -> void:
	_start()
	_width()
	_crit()
	_saves()
	_screen()
	for failure in failures.slice(0, 10):
		print(failure)
	print(JSON.stringify({"suite": "swing", "passed": failures.is_empty()}))
	quit(0 if failures.is_empty() else 1)

func _sturdy() -> Session:
	var s := Session.new()
	preload("res://tests/component_fixture.gd").mining_edit(s.mining,"nodes","fill",[1000.0])
	return s

func _hurt(s) -> Array:
	var out: Array = []
	for i in range(s.mining.nodes().size()):
		if s.mining.nodes()[i] < 1000.0:
			out.append(i)
	return out

func _start() -> void:
	var s := _sturdy()
	check(Swing.hold_interval(0) == 0.5 and Swing.rate(8) == 400, "two held swings a second, four at the top")
	check(s.strike(6, [1, 5, 7, 11]) and _hurt(s) == [6] and s.mining.crit().rolls == 0, "before any upgrade a swing hits one rock and draws nothing")
	check(not s.cap("swing") == 0 and s.cap("sweep") == 0 and s.cap("aim") == 0 and s.cap("impact") == 0, "speed is sold from the start, the rest wait for the player level")
	for id in ["swing", "sweep", "aim", "impact"]:
		for level in range(UpgradeBalance.tracks[id].max):
			var price: Dictionary = Upgrades.cost(id, level)
			check(price.item >= 0 and price.item < 10 and price.amount > 0, "%s level %d is paid in a bar" % [id, level])
	preload("res://tests/component_fixture.gd").forge_stock(s.refinery,0,100)
	check(s.buy("swing", 1) == 1 and s.level("swing") == 1 and s.refinery.stock()[0] == 97, "bars buy a swing level")

func _width() -> void:
	var places: Array[Vector2] = []
	for i in range(20):
		places.append(Vector2(i % 5, i / 5))
	var health: Array[float] = []
	health.resize(20)
	health.fill(5.0)
	check(Swing.around(places, health, 6, 8) == [1, 5, 7, 11, 0, 2, 10, 12], "the three by three block, nearest first")
	check(Swing.around(places, health, 0, 8) == [1, 5, 6], "a corner reaches fewer")
	check(Swing.around(places, health, 6, 2) == [1, 5] and Swing.around(places, health, 6, 0).is_empty(), "no more than the level allows")
	health[1] = 0.0
	check(not 1 in Swing.around(places, health, 6, 8), "broken rocks are passed over")
	var s := _sturdy()
	preload("res://tests/component_fixture.gd").mining_path(s.mining,"levels",["sweep"],2)
	check(s.strike(6, [6, 99, -1, "1", 1, 1, 5, 7]) and _hurt(s) == [1, 5, 6], "bad and repeated entries are skipped, and the level limits the rest")
	var damage: float = s.strike_damage()
	check(s.mining.nodes()[1] == 1000.0 - damage and s.mining.nodes()[6] == 1000.0 - damage, "every rock reached takes a full hit")

func _crit() -> void:
	check(Swing.crit_chance(10) == 40 and Swing.crit_force(0) == 150 and Swing.crit_force(10) == 250, "chance and force by level")
	check(Swing.certain_within(4) == 50 and Swing.certain_within(40) == 5 and Swing.certain_within(0) == 0, "certain within twice the average wait")
	for level in range(1, 11):
		var chance := Swing.crit_chance(level)
		var count := {"rolls": 0, "dry": 0}
		var wait := 0
		var longest := 0
		var hits := 0
		for swing in range(4000):
			wait += 1
			if Swing.draw_crit(count, 77, chance):
				hits += 1
				longest = maxi(longest, wait)
				wait = 0
		check(longest <= Swing.certain_within(chance), "level %d never waits longer than promised" % level)
		check(hits * 100 >= 4000 * chance and hits * 100 <= 4000 * chance * 3 / 2, "level %d is critical about as often as shown, never less: %d" % [level, hits])
	var s := _sturdy()
	preload("res://tests/component_fixture.gd").mining(s.mining,{"damage":10})
	preload("res://tests/component_fixture.gd").mining_path(s.mining,"levels",["aim"],10)
	preload("res://tests/component_fixture.gd").mining_path(s.mining,"levels",["impact"],10)
	var plain: float = s.strike_damage()
	var seen: Array[float] = []
	for swing in range(5):
		var before: float = s.mining.nodes()[0]
		s.strike(0)
		seen.append(before - s.mining.nodes()[0])
	check(s.mining.crit().rolls == 5 and floor(plain * 250 / 100) in seen, "a critical swing does the force shown: %s" % str(seen))

func _saves() -> void:
	var codec := Save.new()
	var s := Session.new()
	s.mining.levels().merge({"swing": 3, "sweep": 2, "aim": 4, "impact": 1}, true)
	preload("res://tests/component_fixture.gd").mining(s.mining,{"crit":{"rolls": 41, "dry": 7}})
	var text: String = codec.encode(s, 100)
	var loaded: Dictionary = codec.decode(text)
	check(not loaded.is_empty() and loaded.session.mining.levels() == s.mining.levels() and loaded.session.mining.crit() == s.mining.crit(), "levels and counts are kept")
	var data: Dictionary = JSON.parse_string(text)
	data.erase("crit")
	for id in ["swing", "sweep", "aim", "impact"]:
		data.levels.erase(id)
	var old: Dictionary = codec.decode(JSON.stringify(data))
	check(not old.is_empty() and old.session.level("sweep") == 0 and old.session.mining.crit() == {"rolls": 0, "dry": 0}, "a save from before them loads at level 0")
	data.crit = {"rolls": "-3", "dry": 5000}
	var odd: Dictionary = codec.decode(JSON.stringify(data))
	check(not odd.is_empty() and odd.session.mining.crit() == {"rolls": 0, "dry": 0}, "unreadable counts start over")

func _screen() -> void:
	var mine := Mine.new()
	mine.size = Vector2(360, 420)
	var health: Array[float] = []
	health.resize(20)
	health.fill(5.0)
	mine.nodes = health
	mine.floor_number = 1
	check(mine.footprint(6).is_empty(), "no width, no footprint")
	mine.width = 8
	var reached: Array[int] = mine.footprint(6)
	var near := func(i: int) -> bool:
		var offset := (mine.rock_position(i) - mine.rock_position(6)) / mine._cell()
		return i in mine.shown() and i != 6 and maxf(absf(offset.x), absf(offset.y)) <= preload("res://content/balance/mine.gd").swing_reach
	check(reached.size() >= 3 and reached.all(near), "the footprint follows the rocks as drawn: %s" % str(reached))
	mine.free()

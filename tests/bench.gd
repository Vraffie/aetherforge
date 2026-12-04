extends SceneTree
# The Bench bought with Temper, and automatic Reforge.
const Session = preload("res://domains/excavation_session.gd")
const Save = preload("res://persistence/excavation_save.gd")
const Reforge = preload("res://domains/prestige/reforge.gd")
const Bench = preload("res://domains/prestige/bench.gd")
const Grid = preload("res://domains/mining/grid.gd")
const Game = preload("res://simulation/game.gd")
const PrestigeBalance = preload("res://content/balance/prestige.gd")

var failures: int = 0

func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print(what)

# A session that has reforged `count` times and holds `temper`.
func reforged(count: int, temper: int) -> Session:
	var s := Session.new()
	preload("res://tests/component_fixture.gd").prestige(s.prestige,{"heirloom_seed":77})
	preload("res://tests/component_fixture.gd").prestige(s.prestige,{"reforges":count})
	preload("res://tests/component_fixture.gd").prestige(s.prestige,{"temper":temper})
	preload("res://tests/component_fixture.gd").guardians(s.guardians,{"beaten":7})
	return s

# Puts the dig on a floor past every guardian before it.
func deepen(s: Session, floor_number: int) -> void:
	preload("res://tests/component_fixture.gd").guardians(s.guardians,{"beaten":s.guardians.passed_by(floor_number)})
	s.apply_bonuses()
	preload("res://tests/component_fixture.gd").mining(s.mining,{"floor_number":floor_number})
	preload("res://tests/component_fixture.gd").mining(s.mining,{"deepest":floor_number})
	s.mining.reset_trial_nodes()
	s.xp.restore(preload("res://domains/player_level.gd").total_for(floor_number))

func _initialize() -> void:
	_buying()
	_effects()
	_automatic()
	_saving()
	print(JSON.stringify({"suite": "bench", "passed": failures == 0}))
	quit(0 if failures == 0 else 1)

func _buying() -> void:
	check(Bench.level_low() == PrestigeBalance.gate_level and Bench.LEVEL_HIGH == preload("res://domains/player_level.gd").MAX_LEVEL, "automatic level targets match the player-level range")
	var s := reforged(40, 0)
	check(not s.buy_bench("lessons") and not s.buy_bench("nothing"), "nothing without Temper")
	preload("res://tests/component_fixture.gd").prestige(s.prestige,{"temper":1000})
	check(s.buy_bench("edge") and s.prestige.temper() == 998 and s.bench.price("edge") == 4, "a level costs the base times its number")
	for id in PrestigeBalance.bench:
		while s.buy_bench(id):
			pass
		check(s.bench.level(id) == PrestigeBalance.bench[id].max and s.bench.price(id) == -1, "%s stops at its top" % id)
		check(Bench.effect(id, 1) != "", "%s says what it does" % id)
	check(1000 - s.prestige.temper() == s.bench.spent() and s.bench.spent() == 55 + 55 + 72 + 110 + 10, "all of it is counted: %d" % s.bench.spent())

func _effects() -> void:
	var plain := reforged(40, 0)
	var s := reforged(40, 0)
	preload("res://tests/component_fixture.gd").bench(s.bench,{"levels":{"lessons": 10, "scales": 10, "edge": 8, "breaker": 10}})
	for each in [plain, s]:
		preload("res://tests/component_fixture.gd").mining(each.mining,{"damage":30})
		preload("res://tests/component_fixture.gd").mining_path(each.mining,"nodes",[0],1)
		each.strike(0)
		preload("res://tests/component_fixture.gd").mining_path(each.mining,"ores",[0],100)
	check(s.xp.total() == plain.xp.total() * 2, "double XP at the top level")
	check(s.market.quote(s, 0, 100)[1] == plain.market.quote(plain, 0, 100)[1] * 2, "double Gold at the top level")
	var gold: int = s.market.quote(s, 0, 100)[1]
	check(s.sell_ore(0, 100) and s.market.balance() == gold, "the sale pays what it showed")
	check(s.guardians.blow(s) == s.guardians.blow(plain) * 2, "double damage to guardians at the top level")
	deepen(s, 20)
	preload("res://tests/component_fixture.gd").bastion_path(s.bastion,"best",[0],1)
	check(Reforge.apply(s, Reforge.preview(s).revision) and s.mining.damage() == 9, "the pickaxe starts higher")
	check(s.bench.level("edge") == 8, "the Bench is kept")

func _automatic() -> void:
	var s := reforged(10, 20)
	var game = Game.new(s)
	check(not s.set_auto_reforge(true, 20, 5), "locked without the Clockwork Hammer")
	check(s.buy_bench("clockwork") and not s.bench.auto_on(), "bought, and still off")
	check(not s.set_auto_reforge(true, 14, 5) and not s.set_auto_reforge(true, 101, 5) and not s.set_auto_reforge(true, 20, 1), "only offered settings")
	deepen(s, 20)
	preload("res://tests/component_fixture.gd").clock(s.clock,{"sim_ticks":1000000})
	check(game.step(1).is_empty() and s.mining.deepest() == 20, "nothing while off")
	check(s.set_auto_reforge(true, 20, 5) and not s.set_auto_reforge(true, 20, 5), "switched on once")
	check(game.step(1).is_empty(), "switching on never reforges at once")
	var wait := 5 * Bench.MINUTE_TICKS
	preload("res://tests/component_fixture.gd").clock(s.clock,{"sim_ticks":s.bench.since() + wait - 2})
	check(game.step(1).is_empty() and s.bench.waiting(s.clock.total()) == 1, "one tick short")
	deepen(s, 19)
	check(game.step(1).is_empty(), "one player level short")
	deepen(s, 20)
	var temper: int = s.prestige.temper()
	var expected: int = Reforge.preview(s).temper_gain
	var heard: Array = []
	game.acted.connect(func(event): heard.append(event))
	var result: Dictionary = game.step(1)
	check(result.get("ok", false) and result.save, "it reforges and asks to be saved")
	check(heard.size() == 1 and heard[0].action == "reforge", "through the same action as the button")
	check(s.prestige.reforges() == 11 and s.prestige.temper() == temper + expected and s.mining.deepest() == 1, "and pays the same")
	check(s.bench.auto_on() and s.bench.since() == s.clock.total(), "it stays on and the wait restarts")
	deepen(s, 25)
	check(game.step(1200 - 1).is_empty(), "not again before the wait")
	preload("res://tests/component_fixture.gd").bastion_path(s.bastion,"best",[0],0)
	preload("res://tests/component_fixture.gd").prestige(s.prestige,{"reforges":0})
	preload("res://tests/component_fixture.gd").clock(s.clock,{"sim_ticks":s.clock.total() + (wait)})
	check(game.step(1).is_empty(), "the first Reforge rules still hold")
	# Time away is credited straight to the session.
	var away := reforged(10, 20)
	away.buy_bench("clockwork")
	away.set_auto_reforge(true, 15, 5)
	deepen(away, 20)
	Save.new().catch_up(away, 1000000, 1000000 + 7200)
	check(away.prestige.reforges() == 10 and away.mining.deepest() >= 20, "nothing reforges while away")
	check(Game.new(away).step(0).is_empty(), "nor on a step without time")

func _saving() -> void:
	var codec := Save.new()
	var s := reforged(40, 100)
	s.buy_bench("clockwork")
	s.buy_bench("edge")
	preload("res://tests/component_fixture.gd").clock(s.clock,{"sim_ticks":5000})
	s.set_auto_reforge(true, 25, 60)
	var loaded: Dictionary = codec.decode(codec.encode(s, 0))
	check(not loaded.is_empty() and loaded.session.bench.encode() == s.bench.encode(), "the Bench is saved")
	var greedy := reforged(1, 0)
	preload("res://tests/component_fixture.gd").bench(greedy.bench,{"levels":{"breaker": 20}})
	var kept: Dictionary = codec.decode(codec.encode(greedy, 0))
	check(not kept.is_empty() and kept.session.bench.encode() == greedy.bench.encode(), "Bench levels the Reforges could not pay for today are kept")
	var bad := preload("res://simulation/world.gd").create_bench()
	bad.restore({"levels": {"edge": -1, "nothing": 1}, "on": true, "floor": "3", "wait": -7, "since": "x"})
	check(bad.encode() == preload("res://simulation/world.gd").create_bench().encode(), "bad values are left out")
	var old: Dictionary = JSON.parse_string(codec.encode(reforged(0, 0), 0))
	old.erase("bench")
	var before: Dictionary = codec.decode(JSON.stringify(old))
	check(not before.is_empty() and before.session.bench.encode() == preload("res://simulation/world.gd").create_bench().encode(), "an earlier save loads with an empty Bench")

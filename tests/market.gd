extends SceneTree
const Session = preload("res://domains/excavation_session.gd")
const Market = preload("res://domains/market/market.gd")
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
	_selling()
	_gear()
	_contracts()
	_reforge()
	_saves()
	for failure in failures.slice(0, 10):
		print(failure)
	print(JSON.stringify({"suite": "market", "passed": failures.is_empty()}))
	quit(0 if failures.is_empty() else 1)

func _selling() -> void:
	check(ProgressionBalance.market_prices.size() == Session.new().mining.ores().size(), "every ore has a price")
	check(Market.portion(0, 100) == 0 and Market.portion(1, 10) == 1 and Market.portion(101, 50) == 51 and Market.portion(200, 25) == 50, "portions round up")
	check(Market.portion(9000000000000000000, 100) == 9000000000000000000, "a huge pile does not overflow")
	var s = Session.new()
	check(not s.sell_ore(0, 100) and not s.sell_ore(-1, 100), "nothing to sell")
	preload("res://tests/component_fixture.gd").mining_path(s.mining,"ores",[0],100)
	preload("res://tests/component_fixture.gd").mining_path(s.mining,"ores",[2],10)
	check(not s.sell_ore(0, 33) and not s.sell_ore(-2, 100) and not s.sell_ore(10, 100), "only listed portions and ores")
	check(s.sell_ore(0, 25) and s.mining.ores()[0] == 75 and s.market.balance() == 25, "a quarter of one ore")
	check(s.sell_ore(-1, 100) and s.mining.ores()[0] == 0 and s.mining.ores()[2] == 0 and s.market.balance() == 25 + 75 + 30, "all of every ore")
	preload("res://tests/component_fixture.gd").market(s.market,{"gold":Market.GOLD_MAX - 10})
	preload("res://tests/component_fixture.gd").mining_path(s.mining,"ores",[2],10)
	check(s.sell_ore(2, 100) and s.mining.ores()[2] == 7 and s.market.balance() <= Market.GOLD_MAX, "Gold stops at its limit and no ore is wasted")

func _gear() -> void:
	var s = Session.new()
	check(not s.buy_gear("whetstone") and not s.buy_gear("nothing") and s.market.price("nothing") == 0, "no Gold, no gear")
	preload("res://tests/component_fixture.gd").market(s.market,{"gold":1000000})
	var prices: Array = []
	for level in range(3):
		prices.append(s.market.price("whetstone"))
		check(s.buy_gear("whetstone"), "bought")
	check(prices == [40, 120, 240] and s.market.balance() == 1000000 - 400, "each level costs more: %s" % str(prices))
	preload("res://tests/component_fixture.gd").mining(s.mining,{"damage":20})
	s.apply_bonuses()
	var plain: int = s.strike_damage() # With three Whetstone levels.
	preload("res://tests/component_fixture.gd").market_gear(s.market,"whetstone",0)
	check(s.strike_damage() == 20 and plain == 23, "Whetstone adds damage")
	var ore: int = s.mining.ore_percent()
	check(s.buy_gear("sacks") and s.mining.ore_percent() == ore * 104 / 100, "Deep Sacks add ore at once")
	preload("res://tests/component_fixture.gd").market_gear(s.market,"notes",10)
	var xp: int = s.xp.total()
	preload("res://tests/component_fixture.gd").mining(s.mining,{"damage":1000000})
	s._hit(0, s.mining.damage())
	var with_notes: int = s.xp.total() - xp
	preload("res://tests/component_fixture.gd").market_gear(s.market,"notes",0)
	xp = s.xp.total()
	s._hit(1, s.mining.damage())
	check(with_notes == (s.xp.total() - xp) * 150 / 100 and with_notes > 0, "Field Notes add XP")
	for id in ProgressionBalance.market_gear:
		while s.buy_gear(id):
			pass
		preload("res://tests/component_fixture.gd").market(s.market,{"gold":1000000})
		check(s.market.state_view().gear[id] == ProgressionBalance.market_gear[id].max and s.market.price(id) == 0, "%s stops at its limit" % id)

func _contracts() -> void:
	var s = Session.new()
	check(s.market.order_size() == 2 and s.market.state_view().wanted == 0 and not s.fill_contract(), "the first contract needs bars")
	preload("res://tests/component_fixture.gd").forge_stock(s.refinery,0,5)
	preload("res://tests/component_fixture.gd").mining(s.mining,{"damage":100})
	check(s.fill_contract() and s.refinery.stock()[0] == 3 and s.market.state_view().contracts == 1, "the bars are taken")
	check(s.market.order_size() == 3 and s.strike_damage() == 102, "the next asks more and damage rises")
	preload("res://tests/component_fixture.gd").mining(s.mining,{"deepest":12})
	var asked: Array = []
	preload("res://tests/component_fixture.gd").forge_fill(s.refinery,1000)
	for i in range(6):
		check(s.fill_contract(), "filled")
		asked.append(s.market.state_view().wanted)
		check(s.market.state_view().wanted <= preload("res://content/materials.gd").tier_of(12), "only reached materials are asked for")
	check(asked.max() > asked.min(), "contracts rotate: %s" % str(asked))
	preload("res://tests/component_fixture.gd").market(s.market,{"contracts":ProgressionBalance.contract_max})
	check(not s.fill_contract(), "contracts end")

func _reforge() -> void:
	var s = Session.new()
	preload("res://tests/component_fixture.gd").market(s.market,{"gold":500})
	preload("res://tests/component_fixture.gd").market_gear(s.market,"whetstone",3)
	preload("res://tests/component_fixture.gd").market(s.market,{"contracts":4})
	preload("res://tests/component_fixture.gd").market(s.market,{"wanted":1})
	preload("res://tests/component_fixture.gd").mining(s.mining,{"deepest":PrestigeBalance.gate_level})
	s.xp.restore(preload("res://domains/player_level.gd").total_for(PrestigeBalance.gate_level))
	preload("res://tests/component_fixture.gd").bastion_path(s.bastion,"best",[0],1)
	preload("res://tests/component_fixture.gd").guardians(s.guardians,{"beaten":4})
	check(Reforge.apply(s, Reforge.preview(s).revision), "reforged")
	check(s.market.balance() == 0 and s.market.state_view().gear.whetstone == 0 and s.market.state_view().contracts == 0 and s.market.state_view().wanted == 0 and s.market.bonus("damage") == 0, "Reforge resets the market")
	check(Unlocks.open(s, "market"), "and the market stays open")
	var fresh = Session.new()
	preload("res://tests/component_fixture.gd").guardians(fresh.guardians,{"beaten":1})
	check(not Unlocks.open(fresh, "market") and Unlocks.goal(fresh, "market") == "Beat the Ledger Golem on floor 6", "locked until the second guardian")
	preload("res://tests/component_fixture.gd").guardians(fresh.guardians,{"beaten":2})
	check(Unlocks.open(fresh, "market"), "open once it is beaten")

func _saves() -> void:
	var codec = Save.new()
	var s = Session.new()
	preload("res://tests/component_fixture.gd").market(s.market,{"gold":Market.GOLD_MAX})
	preload("res://tests/component_fixture.gd").market(s.market,{"gear":{"whetstone": 20, "sacks": 10, "notes": 3}})
	preload("res://tests/component_fixture.gd").market(s.market,{"contracts":7})
	preload("res://tests/component_fixture.gd").market(s.market,{"wanted":2})
	preload("res://tests/component_fixture.gd").mining(s.mining,{"deepest":12})
	s.apply_bonuses()
	var loaded = codec.decode(codec.encode(s, 1)).session
	check(loaded.market.encode() == s.market.encode() and loaded.mining.ore_percent() == s.mining.ore_percent() and loaded.strike_damage() == s.strike_damage(), "the market survives a reload")
	check(Envelope.CONTENT >= 5, "the content number covers the market")
	var bad = preload("res://simulation/world.gd").create_market()
	for saved in [null, 3, {}, {"gold": 5, "gear": [], "contracts": -1, "wanted": 0}, {"gold": "-4", "gear": {"whetstone": -1, "sacks": 1.5}, "contracts": 3, "wanted": 40}, {"gold": "99999999999999999999"}]:
		bad.restore(saved)
	check(bad.encode() == preload("res://simulation/world.gd").create_market().encode(), "values that cannot be right are ignored: %s" % str(bad.encode()))

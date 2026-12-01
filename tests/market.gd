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
	check(ProgressionBalance.market_prices.size() == Session.new().mining.ores.size(), "every ore has a price")
	check(Market.portion(0, 100) == 0 and Market.portion(1, 10) == 1 and Market.portion(101, 50) == 51 and Market.portion(200, 25) == 50, "portions round up")
	check(Market.portion(9000000000000000000, 100) == 9000000000000000000, "a huge pile does not overflow")
	var s = Session.new()
	check(not s.sell_ore(0, 100) and not s.sell_ore(-1, 100), "nothing to sell")
	s.mining.ores[0] = 100
	s.mining.ores[2] = 10
	check(not s.sell_ore(0, 33) and not s.sell_ore(-2, 100) and not s.sell_ore(10, 100), "only listed portions and ores")
	check(s.sell_ore(0, 25) and s.mining.ores[0] == 75 and s.market.gold == 25, "a quarter of one ore")
	check(s.sell_ore(-1, 100) and s.mining.ores[0] == 0 and s.mining.ores[2] == 0 and s.market.gold == 25 + 75 + 30, "all of every ore")
	s.market.gold = Market.GOLD_MAX - 10
	s.mining.ores[2] = 10
	check(s.sell_ore(2, 100) and s.mining.ores[2] == 7 and s.market.gold <= Market.GOLD_MAX, "Gold stops at its limit and no ore is wasted")

func _gear() -> void:
	var s = Session.new()
	check(not s.buy_gear("whetstone") and not s.buy_gear("nothing") and s.market.price("nothing") == 0, "no Gold, no gear")
	s.market.gold = 1000000
	var prices: Array = []
	for level in range(3):
		prices.append(s.market.price("whetstone"))
		check(s.buy_gear("whetstone"), "bought")
	check(prices == [40, 120, 240] and s.market.gold == 1000000 - 400, "each level costs more: %s" % str(prices))
	s.damage = 20
	s.apply_bonuses()
	var plain: int = s.strike_damage() # With three Whetstone levels.
	s.market.gear.whetstone = 0
	check(s.strike_damage() == 20 and plain == 23, "Whetstone adds damage")
	var ore: int = s.mining.ore_percent
	check(s.buy_gear("sacks") and s.mining.ore_percent == ore * 104 / 100, "Deep Sacks add ore at once")
	s.market.gear.notes = 10
	var xp: int = s.xp
	s.damage = 1000000
	s._hit(0, s.damage)
	var with_notes: int = s.xp - xp
	s.market.gear.notes = 0
	xp = s.xp
	s._hit(1, s.damage)
	check(with_notes == (s.xp - xp) * 150 / 100 and with_notes > 0, "Field Notes add XP")
	for id in ProgressionBalance.market_gear:
		while s.buy_gear(id):
			pass
		s.market.gold = 1000000
		check(s.market.gear[id] == ProgressionBalance.market_gear[id].max and s.market.price(id) == 0, "%s stops at its limit" % id)

func _contracts() -> void:
	var s = Session.new()
	check(s.market.order_size() == 2 and s.market.wanted == 0 and not s.fill_contract(), "the first contract needs bars")
	s.refinery.stock[0] = 5
	s.damage = 100
	check(s.fill_contract() and s.refinery.stock[0] == 3 and s.market.contracts == 1, "the bars are taken")
	check(s.market.order_size() == 3 and s.strike_damage() == 102, "the next asks more and damage rises")
	s.mining.deepest = 12
	var asked: Array = []
	s.refinery.stock.fill(1000)
	for i in range(6):
		check(s.fill_contract(), "filled")
		asked.append(s.market.wanted)
		check(s.market.wanted <= preload("res://content/materials.gd").tier_of(12), "only reached materials are asked for")
	check(asked.max() > asked.min(), "contracts rotate: %s" % str(asked))
	s.market.contracts = ProgressionBalance.contract_max
	check(not s.fill_contract(), "contracts end")

func _reforge() -> void:
	var s = Session.new()
	s.market.gold = 500
	s.market.gear.whetstone = 3
	s.market.contracts = 4
	s.market.wanted = 1
	s.mining.deepest = PrestigeBalance.gate_level
	s.xp = preload("res://domains/player_level.gd").total_for(PrestigeBalance.gate_level)
	s.bastion.best[0] = 1
	s.guardians.beaten = 4
	check(Reforge.apply(s, Reforge.preview(s).revision), "reforged")
	check(s.market.gold == 0 and s.market.gear.whetstone == 0 and s.market.contracts == 0 and s.market.wanted == 0 and s.market.bonus("damage") == 0, "Reforge resets the market")
	check(Unlocks.open(s, "market"), "and the market stays open")
	var fresh = Session.new()
	fresh.guardians.beaten = 1
	check(not Unlocks.open(fresh, "market") and Unlocks.goal(fresh, "market") == "Beat the Ledger Golem on floor 6", "locked until the second guardian")
	fresh.guardians.beaten = 2
	check(Unlocks.open(fresh, "market"), "open once it is beaten")

func _saves() -> void:
	var codec = Save.new()
	var s = Session.new()
	s.market.gold = Market.GOLD_MAX
	s.market.gear = {"whetstone": 20, "sacks": 10, "notes": 3}
	s.market.contracts = 7
	s.market.wanted = 2
	s.mining.deepest = 12
	s.apply_bonuses()
	var loaded = codec.decode(codec.encode(s, 1)).session
	check(loaded.market.encode() == s.market.encode() and loaded.mining.ore_percent == s.mining.ore_percent and loaded.strike_damage() == s.strike_damage(), "the market survives a reload")
	check(Envelope.CONTENT >= 5, "the content number covers the market")
	var bad = Market.new()
	for saved in [null, 3, {}, {"gold": 5, "gear": [], "contracts": -1, "wanted": 0}, {"gold": "-4", "gear": {"whetstone": -1, "sacks": 1.5}, "contracts": 3, "wanted": 40}, {"gold": "99999999999999999999"}]:
		bad.restore(saved)
	check(bad.encode() == Market.new().encode(), "values that cannot be right are ignored: %s" % str(bad.encode()))

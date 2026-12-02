extends RefCounted
## Market owns its run Gold, gear and contracts. Neighbours expose capabilities.
const Content=preload("res://content/market.gd")
const Materials=preload("res://content/materials.gd")
const Saved=preload("res://core/saved.gd")
const ProgressionBalance=preload("res://content/balance/progression.gd")
const Context=preload("res://contracts/market_context.gd")
const PORTIONS=Content.PORTIONS
const GOLD_MAX: int=Content.GOLD_MAX
var _gold: int = 0
var _gear: Dictionary = {"whetstone": 0, "sacks": 0, "notes": 0}
var _contracts: int = 0 # Filled since the last Reforge.
var _wanted: int = 0 # The bar the open contract asks for, set when it is offered.

func quote(context: Context, tier: int, percent: int) -> Array[int]:
	if tier < 0 or tier >= context.value("ore_count") or not PORTIONS.has(percent):
		return [0, 0] as Array[int]
	var count := mini(Content.portion(context.value("ore",tier), percent), (GOLD_MAX - _gold) / ProgressionBalance.market_prices[tier])
	var paid: int = count * ProgressionBalance.market_prices[tier] * (100 + context.value("scales")) / 100 * (100 + context.value("gold_bonus")) / 100
	return [count, mini(paid, GOLD_MAX - _gold)] as Array[int]

# Tier -1 sells that portion of every ore. Returns the Gold paid.

func sell(context: Context, tier: int, percent: int) -> int:
	if tier == -1:
		var total := 0
		for each in range(context.value("ore_count")):
			total += sell(context, each, percent)
		return total
	var offer := quote(context, tier, percent)
	if offer[0] == 0:
		return 0
	if not context.take_ore(tier,offer[0]): return 0
	_gold += offer[1]
	return offer[1]

# Rises by the base price with every level: 40, 120, 240, 400 for a base of 40.

func price(id: String) -> int:
	if not ProgressionBalance.market_gear.has(id) or _gear[id] >= ProgressionBalance.market_gear[id].max:
		return 0
	return ProgressionBalance.market_gear[id].cost * (_gear[id] + 1) * (_gear[id] + 2) / 2

func buy(id: String) -> bool:
	var cost := price(id)
	if cost == 0 or _gold < cost:
		return false
	_gold -= cost
	_gear[id] += 1
	return true

# What the gear, and for damage the filled contracts, add in percent.

func bonus(effect: String) -> int:
	var total := 0
	for id in ProgressionBalance.market_gear:
		if ProgressionBalance.market_gear[id].effect == effect:
			total += ProgressionBalance.market_gear[id].amount * _gear[id]
	if effect == "damage":
		total += ProgressionBalance.contract_damage * _contracts
	return total

func order_size() -> int:
	return ProgressionBalance.contract_first_order + _contracts

func can_fill(context: Context) -> bool:
	return _contracts < ProgressionBalance.contract_max and bool(context.value("mining_ready")) and context.bars.can_pay([[_wanted,order_size()]])

# The next one asks for the next material in turn, among those reached.

func fill(context: Context) -> bool:
	if not can_fill(context):
		return false
	if not context.bars.pay([[_wanted,order_size()]]): return false
	_contracts += 1
	_wanted = _contracts % (context.value("deepest_tier") + 1)
	return true

func encode() -> Dictionary:
	return {"gold": str(_gold), "gear": _gear.duplicate(true), "contracts": _contracts, "wanted": _wanted}

static func _whole(value: Variant, high: int) -> bool:
	return (typeof(value) == TYPE_FLOAT or typeof(value) == TYPE_INT) and value >= 0 and value <= high and value == floor(value)

# Missing in earlier saves. A value that cannot be right starts again from nothing:
# the market is never a reason to refuse a save.

func restore(saved: Variant) -> void:
	if not saved is Dictionary:
		return
	var held: Variant = saved.get("gold")
	if held is String and held.length() <= 16 and held.is_valid_int() and str(held.to_int()) == held and held.to_int() >= 0 and held.to_int() <= GOLD_MAX:
		_gold = held.to_int()
	var levels: Variant = saved.get("gear")
	if levels is Dictionary:
		for id in ProgressionBalance.market_gear:
			if Saved.level(levels.get(id)): # A level above today's top is kept.
				_gear[id] = int(levels[id])
	if Saved.level(saved.get("contracts")) and _whole(saved.get("wanted"), Materials.BARS - 1):
		_contracts = int(saved.contracts)
		_wanted = int(saved.wanted)

func state_view() -> Dictionary:
	return {"gold":_gold,"gear":_gear.duplicate(true),"contracts":_contracts,"wanted":_wanted}
func balance() -> int:
	return _gold
func gear_level(id: String) -> int:
	return _gear.get(id,0)
func actions() -> Array[String]:
	return ["sell_ore","buy_gear","fill_contract"]
func unlocked(access: bool = false) -> bool:
	return access
func advance(ticks: int, _away: bool = false) -> bool:
	return ticks>=0
func reforge_policy() -> Dictionary:
	return {"kept":[],"reset":[Content.SAVE_KEY]}

extends RefCounted
# The market: ore sells for Gold, Gold buys gear, and contracts take bars for
# pickaxe damage. A Reforge resets all of it. Every number here is a placeholder.
const Materials = preload("res://content/materials.gd")
const Saved = preload("res://core/saved.gd")

const PRICES: Array[int] = [1, 2, 3, 4, 6, 8, 11, 14, 18, 23] # Gold per ore, by tier.
const PORTIONS: Array[int] = [10, 25, 50, 100] # Percent of an ore sold at once.
const GOLD_MAX: int = 1000000000000000
const GEAR: Dictionary = {
	"whetstone": {"title": "Whetstone", "effect": "damage", "amount": 5, "max": 20, "cost": 40},
	"sacks": {"title": "Deep Sacks", "effect": "ore", "amount": 4, "max": 10, "cost": 60},
	"notes": {"title": "Field Notes", "effect": "xp", "amount": 5, "max": 10, "cost": 50},
}
const CONTRACT_DAMAGE: int = 2 # Percent of pickaxe damage for each one filled.
const CONTRACT_MAX: int = 200
const FIRST_ORDER: int = 2 # Bars the first contract asks for; each later one asks one more.

var gold: int = 0
var gear: Dictionary = {"whetstone": 0, "sacks": 0, "notes": 0}
var contracts: int = 0 # Filled since the last Reforge.
var wanted: int = 0 # The bar the open contract asks for, set when it is offered.

# How many of `held` ore a portion takes, rounded up so a small pile still sells.
static func portion(held: int, percent: int) -> int:
	return held / 100 * percent + (held % 100 * percent + 99) / 100

# What selling a portion of one ore would take and pay: [ore, gold].
func quote(s, tier: int, percent: int) -> Array[int]:
	if tier < 0 or tier >= s.mining.ores.size() or not PORTIONS.has(percent):
		return [0, 0] as Array[int]
	var count := mini(portion(s.mining.ores[tier], percent), (GOLD_MAX - gold) / PRICES[tier])
	var paid: int = count * PRICES[tier] * (100 + s.bench.bonus("scales")) / 100 * (100 + s.veins.bonus("gold")) / 100
	return [count, mini(paid, GOLD_MAX - gold)] as Array[int]

# Tier -1 sells that portion of every ore. Returns the Gold paid.
func sell(s, tier: int, percent: int) -> int:
	if tier == -1:
		var total := 0
		for each in range(s.mining.ores.size()):
			total += sell(s, each, percent)
		return total
	var offer := quote(s, tier, percent)
	if offer[0] == 0:
		return 0
	s.mining.ores[tier] -= offer[0]
	gold += offer[1]
	return offer[1]

# Rises by the base price with every level: 40, 120, 240, 400 for a base of 40.
func price(id: String) -> int:
	if not GEAR.has(id) or gear[id] >= GEAR[id].max:
		return 0
	return GEAR[id].cost * (gear[id] + 1) * (gear[id] + 2) / 2

func buy(id: String) -> bool:
	var cost := price(id)
	if cost == 0 or gold < cost:
		return false
	gold -= cost
	gear[id] += 1
	return true

# What the gear, and for damage the filled contracts, add in percent.
func bonus(effect: String) -> int:
	var total := 0
	for id in GEAR:
		if GEAR[id].effect == effect:
			total += GEAR[id].amount * gear[id]
	if effect == "damage":
		total += CONTRACT_DAMAGE * contracts
	return total

func order_size() -> int:
	return FIRST_ORDER + contracts

func can_fill(s) -> bool:
	return contracts < CONTRACT_MAX and s.refinery.stock[wanted] >= order_size()

# The next one asks for the next material in turn, among those reached.
func fill(s) -> bool:
	if not can_fill(s):
		return false
	s.refinery.stock[wanted] -= order_size()
	contracts += 1
	wanted = contracts % (Materials.tier_of(s.mining.deepest) + 1)
	return true

func encode() -> Dictionary:
	return {"gold": str(gold), "gear": gear, "contracts": contracts, "wanted": wanted}

static func _whole(value: Variant, high: int) -> bool:
	return (typeof(value) == TYPE_FLOAT or typeof(value) == TYPE_INT) and value >= 0 and value <= high and value == floor(value)

# Missing in earlier saves. A value that cannot be right starts again from nothing:
# the market is never a reason to refuse a save.
func restore(saved: Variant) -> void:
	if not saved is Dictionary:
		return
	var held: Variant = saved.get("gold")
	if held is String and held.length() <= 16 and held.is_valid_int() and str(held.to_int()) == held and held.to_int() >= 0 and held.to_int() <= GOLD_MAX:
		gold = held.to_int()
	var levels: Variant = saved.get("gear")
	if levels is Dictionary:
		for id in GEAR:
			if Saved.level(levels.get(id)): # A level above today's top is kept.
				gear[id] = int(levels[id])
	if Saved.level(saved.get("contracts")) and _whole(saved.get("wanted"), Materials.BARS - 1):
		contracts = int(saved.contracts)
		wanted = int(saved.wanted)

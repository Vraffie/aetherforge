extends RefCounted
# Heirlooms are permanent leveled upgrades bought with Temper, which Reforge pays.
# Unlocking one costs twice as much as the unlock before it. The first is always
# the maul; after that every locked one is equally likely, with no repeats.
# Every number here is a placeholder.
const FIRST: String = "maul"
const LEVEL_GROWTH: int = 125 # Percent of the level price before it.
# "per" is what one level adds, "base" the price of the first level after unlocking.
const ITEMS: Dictionary = {
	"maul": {"title": "Founder's Maul", "effect": "+%d%% pickaxe damage", "per": 15, "max": 20, "base": 2},
	"compass": {"title": "Lode Compass", "effect": "+%d%% ore from every rock", "per": 10, "max": 20, "base": 2},
	"coal": {"title": "Banked Coal", "effect": "refining takes %d%% less time", "per": 4, "max": 10, "base": 3},
	"pulse": {"title": "Deep Pulse", "effect": "cleared floors refill %d%% sooner", "per": 10, "max": 5, "base": 4},
	"spring": {"title": "Coiled Mainspring", "effect": "Automatons hit %d%% harder", "per": 10, "max": 20, "base": 2},
	"ledger": {"title": "Brass Ledger", "effect": "+%d%% Cogs", "per": 10, "max": 20, "base": 2},
	"quench": {"title": "Quench Stone", "effect": "+%d%% Temper from Reforge", "per": 10, "max": 10, "base": 4},
}
const SEED_MAX: int = 2000000000

static func level(owned: Dictionary, id: String) -> int:
	return owned.get(id, 0)

# What the levels add, as a percentage.
static func bonus(owned: Dictionary, id: String) -> int:
	return ITEMS[id].per * level(owned, id)

static func effect(id: String, at_level: int) -> String:
	return ITEMS[id].effect % (ITEMS[id].per * at_level)

static func locked(owned: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for id in ITEMS:
		if not owned.has(id):
			out.append(id)
	return out

# -1 when everything is unlocked.
static func unlock_price(owned: Dictionary) -> int:
	return 1 << owned.size() if owned.size() < ITEMS.size() else -1

# The price of going from this level to the next.
static func price_at(id: String, from: int) -> int:
	var scaled: int = ITEMS[id].base * 1000
	for step in range(from - 1):
		scaled = scaled * LEVEL_GROWTH / 100
	return scaled / 1000

# -1 when locked or at the top level.
static func upgrade_price(owned: Dictionary, id: String) -> int:
	var now := level(owned, id)
	return price_at(id, now) if now > 0 and now < ITEMS[id].max else -1

# Which one the next unlock gives. It follows from the saved seed and the number
# owned, so reloading cannot change it and no simulation randomness is used.
static func next_pick(owned: Dictionary, seed_value: int) -> String:
	var left := locked(owned)
	if owned.is_empty():
		return FIRST
	if left.is_empty():
		return ""
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 16 + owned.size()
	return left[rng.randi() % left.size()]

# Returns the unlocked id, or "" when it cannot be paid for. Starts at level 1.
static func unlock(s) -> String:
	var price := unlock_price(s.heirlooms)
	if price < 0 or s.temper < price:
		return ""
	var id := next_pick(s.heirlooms, s.heirloom_seed)
	s.temper -= price
	s.heirlooms[id] = 1
	s.apply_bonuses()
	return id

static func upgrade(s, id: String) -> bool:
	if not ITEMS.has(id):
		return false
	var price := upgrade_price(s.heirlooms, id)
	if price < 0 or s.temper < price:
		return false
	s.temper -= price
	s.heirlooms[id] += 1
	s.apply_bonuses()
	return true

# All Temper that went into what is owned.
static func spent(owned: Dictionary) -> int:
	var total := (1 << owned.size()) - 1
	for id in owned:
		for from in range(1, owned[id]):
			total += price_at(id, from)
	return total

# For loading: known ids with whole levels in range, and the first one first.
static func valid(saved: Variant) -> bool:
	if not saved is Dictionary or (not saved.is_empty() and not saved.has(FIRST)):
		return false
	for id in saved:
		if typeof(id) != TYPE_STRING or not ITEMS.has(id):
			return false
		var value: Variant = saved[id]
		if (typeof(value) != TYPE_INT and typeof(value) != TYPE_FLOAT) or value < 1 or value > ITEMS[id].max or value != floor(value):
			return false
	return true

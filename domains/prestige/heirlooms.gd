extends RefCounted
# Heirlooms are permanent leveled upgrades bought with Temper, which Reforge pays.
# Unlocking one costs twice as much as the unlock before it. The first is always
# the maul; after that every locked one is equally likely, with no repeats.
# The numbers are in content/balance/prestige.gd.
const Saved = preload("res://core/saved.gd")
const PrestigeBalance = preload("res://content/balance/prestige.gd")
const FIRST: String = "maul"
const SEED_MAX: int = 2000000000
# Most levels of one item a save may hold. Prices up to here still fit a number.
const SAVED_LEVELS: int = 100
# Great Heirlooms are a second set, opened by a late guardian. Nothing about them
# is random: any of them can be bought in any order.
const GREAT_GATE: String = "heirlooms.great" # The guardian ladder id.

static func level(owned: Dictionary, id: String) -> int:
	return owned.get(id, 0)

# What the levels add, as a percentage.
static func bonus(owned: Dictionary, id: String) -> int:
	return PrestigeBalance.heirlooms[id].per * level(owned, id)

static func item(id: String) -> Dictionary:
	return PrestigeBalance.heirlooms[id] if PrestigeBalance.heirlooms.has(id) else PrestigeBalance.great_heirlooms[id]

static func effect(id: String, at_level: int) -> String:
	return item(id).effect % (item(id).per * at_level)

# What the levels of a Great Heirloom add, in its own unit.
static func great_bonus(great: Dictionary, id: String) -> int:
	return PrestigeBalance.great_heirlooms[id].per * level(great, id)

# The price of the next level, the first included. -1 for an unknown or full one.
static func great_price(great: Dictionary, id: String) -> int:
	if not PrestigeBalance.great_heirlooms.has(id) or level(great, id) >= PrestigeBalance.great_heirlooms[id].max:
		return -1
	return first_great_price(id) if level(great, id) == 0 else price_at(id, level(great, id))

static func first_great_price(id: String) -> int:
	return PrestigeBalance.great_heirlooms[id].unlock * PrestigeBalance.heirloom_price_scale

# Unlocks or raises one. The guardian gate is the session's to check.
static func buy_great(s, id: String) -> bool:
	var price := great_price(s.great_heirlooms, id)
	if price < 0 or s.temper < price:
		return false
	s.temper -= price
	s.great_heirlooms[id] = level(s.great_heirlooms, id) + 1
	s.apply_bonuses()
	return true

# All Temper that went into the Great Heirlooms.
static func great_spent(great: Dictionary) -> int:
	var total := 0
	for id in great:
		total += first_great_price(id)
		for from in range(1, great[id]):
			total += price_at(id, from)
	return total

# For loading: what can be kept of a saved set. Anything wrong is left out.
static func restore_great(saved: Variant) -> Dictionary:
	var out := {}
	if saved is Dictionary:
		for id in PrestigeBalance.great_heirlooms:
			var value: Variant = saved.get(id)
			if Saved.whole(value, 1, SAVED_LEVELS): # A level above today's top is kept.
				out[id] = int(value)
	return out

static func locked(owned: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for id in PrestigeBalance.heirlooms:
		if not owned.has(id):
			out.append(id)
	return out

# -1 when everything is unlocked.
static func unlock_price(owned: Dictionary) -> int:
	return (1 << owned.size()) * PrestigeBalance.heirloom_price_scale if owned.size() < PrestigeBalance.heirlooms.size() else -1

# The price of going from this level to the next.
static func price_at(id: String, from: int) -> int:
	var scaled: int = item(id).base * 1000
	for step in range(from - 1):
		scaled = scaled * PrestigeBalance.heirloom_level_growth / 100
	return scaled / 1000 * PrestigeBalance.heirloom_price_scale

# -1 when locked or at the top level.
static func upgrade_price(owned: Dictionary, id: String) -> int:
	var now := level(owned, id)
	return price_at(id, now) if now > 0 and now < PrestigeBalance.heirlooms[id].max else -1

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
	if not PrestigeBalance.heirlooms.has(id):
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
	var total := ((1 << owned.size()) - 1) * PrestigeBalance.heirloom_price_scale
	for id in owned:
		for from in range(1, owned[id]):
			total += price_at(id, from)
	return total

# For loading: known ids with whole levels, and the first one first. A level above
# today's top is kept.
static func valid(saved: Variant) -> bool:
	if not saved is Dictionary or (not saved.is_empty() and not saved.has(FIRST)):
		return false
	for id in saved:
		if typeof(id) != TYPE_STRING or not PrestigeBalance.heirlooms.has(id):
			return false
		var value: Variant = saved[id]
		if not Saved.whole(value, 1, SAVED_LEVELS):
			return false
	return true

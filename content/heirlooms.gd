extends RefCounted
# Heirlooms are permanent leveled upgrades bought with Temper, which Reforge pays.
# Unlocking one costs twice as much as the unlock before it. The first is always
# the maul; after that every locked one is equally likely, with no repeats.
# The numbers are in content/balance/prestige.gd.
const Saved = preload("res://core/saved.gd")
const PrestigeBalance = preload("res://content/balance/prestige.gd")
const FIRST: String = "maul"
const SEED_MAX: int = 2000000000
const TICKS_PER_SECOND: int = 20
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
	if PrestigeBalance.heirlooms.has(id):
		return PrestigeBalance.heirlooms[id]
	return PrestigeBalance.great_heirlooms[id] if PrestigeBalance.great_heirlooms.has(id) else PrestigeBalance.tier_heirlooms[id]

static func effect(id: String, at_level: int) -> String:
	if item(id).has("every"):
		return item(id).effect % ("%.1f" % (float(item(id).every - item(id).per * at_level) / TICKS_PER_SECOND))
	return item(id).effect % (item(id).per * at_level)

# True when a throwing Heirloom is owned.
static func throws(owned: Dictionary) -> bool:
	for id in owned:
		if PrestigeBalance.tier_heirlooms[id].kind == "throw" and owned[id] > 0:
			return true
	return false

# Ticks between automatic carvings, or 0 when no carving Heirloom is owned.
static func carve_interval(owned: Dictionary) -> int:
	var out := 0
	for id in owned:
		var entry: Dictionary = PrestigeBalance.tier_heirlooms[id]
		if entry.kind == "carve" and owned[id] > 0:
			out = maxi(entry.per, entry.every - entry.per * mini(owned[id], tier_of(id).max))
	return out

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
static func great_spent(great: Dictionary) -> int:
	var total := 0
	for id in great:
		total = mini(total + first_great_price(id), Saved.HELD_MAX)
		for from in range(1, great[id]):
			total = mini(total + price_at(id, from), Saved.HELD_MAX)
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
	# A later set has one base price for all its Heirlooms.
	var scaled: int = (tier_of(id).base if PrestigeBalance.tier_heirlooms.has(id) else item(id).base) * 1000
	var growth := PrestigeBalance.heirloom_level_growth
	if PrestigeBalance.tier_heirlooms.has(id):
		growth = tier_of(id).growth
	for step in range(from - 1):
		scaled = mini(scaled, Saved.HELD_MAX) * growth / 100 # No overflow at any level.
	return scaled / 1000 * PrestigeBalance.heirloom_price_scale

# The set a later Heirloom belongs to.
static func tier_of(id: String) -> Dictionary:
	return PrestigeBalance.heirloom_tiers[PrestigeBalance.tier_heirlooms[id].tier]

static func tier_count(owned: Dictionary, tier: int) -> int:
	var count := 0
	for id in owned:
		if PrestigeBalance.tier_heirlooms[id].tier == tier:
			count += 1
	return count

static func _first_tier_price(tier: int, already: int) -> int:
	return (PrestigeBalance.heirloom_tiers[tier].unlock << already) * PrestigeBalance.heirloom_price_scale

# The unlock or the next level. -1 for an unknown or full one.
static func tier_price(owned: Dictionary, id: String) -> int:
	if not PrestigeBalance.tier_heirlooms.has(id):
		return -1
	var now := level(owned, id)
	if now == 0:
		var tier: int = PrestigeBalance.tier_heirlooms[id].tier
		return _first_tier_price(tier, tier_count(owned, tier))
	return price_at(id, now) if now < tier_of(id).max else -1

static func tier_spent(owned: Dictionary) -> int:
	var total := 0
	for tier in PrestigeBalance.heirloom_tiers:
		for already in range(tier_count(owned, tier)):
			total = mini(total + _first_tier_price(tier, already), Saved.HELD_MAX)
	for id in owned:
		for from in range(1, owned[id]):
			total = mini(total + price_at(id, from), Saved.HELD_MAX)
	return total

# What the later sets multiply one kind of effect by, as a percentage: levels add
# up inside a set, and the sets multiply each other.
static func tier_percent(owned: Dictionary, kind: String) -> int:
	var out := 100
	for tier in PrestigeBalance.heirloom_tiers:
		var added := 0
		for id in owned:
			var entry: Dictionary = PrestigeBalance.tier_heirlooms[id]
			if entry.tier == tier and entry.kind == kind:
				added += entry.per * owned[id]
		out = out * (100 + added) / 100
	return out

# For loading: what can be kept of the saved later sets. Anything wrong is left out.
static func restore_tiers(saved: Variant) -> Dictionary:
	var out := {}
	if saved is Dictionary:
		for id in PrestigeBalance.tier_heirlooms:
			var value: Variant = saved.get(id)
			if Saved.whole(value, 1, SAVED_LEVELS):
				out[id] = int(value)
	return out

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

static func spent(owned: Dictionary) -> int:
	var total := ((1 << owned.size()) - 1) * PrestigeBalance.heirloom_price_scale
	for id in owned:
		for from in range(1, owned[id]):
			total = mini(total + price_at(id, from), Saved.HELD_MAX)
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

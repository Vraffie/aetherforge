extends RefCounted
const Materials = preload("res://content/materials.gd")
const UpgradeBalance = preload("res://content/balance/upgrades.gd")
# Excavation purchases. "Upgrades" are tool levels, paid in bars of rising tiers.
# "Field kit" is the same, opened later by the player level.
# "Workshop" entries multiply them, are paid in alloys, and their level caps rise
# with the deepest floor reached.
# The pickaxe level is the session's mining damage. The numbers are in content/balance/upgrades.gd.
const MENUS: Array[String] = ["Upgrades", "Field kit", "Workshop"]

# The price of going from this level to the next: one material and an amount.
static func cost(id: String, level: int) -> Dictionary:
	var track: Dictionary = UpgradeBalance.tracks[id]
	if track.has("price"):
		var price: Dictionary = track.price
		# The pickaxe starts at level 1, everything else at 0.
		var bought := level - 1 if id == "pickaxe" else level
		var grown: int = bought / price.grow_every if price.grow_every > 0 else 0
		return {"item": mini(Materials.BARS - 1, price.bar + bought / price.levels),
			"amount": price.amount + price.step * (bought % price.levels) + grown}
	# Workshop tracks climb through the four alloys, restarting the count.
	var alloys := Materials.ALLOYS.size()
	var size: int = track.max
	var alloy := level * alloys / size
	var first := (alloy * size + alloys - 1) / alloys
	return {"item": Materials.BARS + alloy, "amount": track.base + level - first}

# The player level that must be reached before a track can be bought.
static func unlock_level(id: String) -> int:
	return UpgradeBalance.tracks[id].get("unlock", 1)

# The track that opens next after this player level, or "" when all are open.
static func next_unlock(player_level: int) -> String:
	var found := ""
	for id in UpgradeBalance.tracks:
		if unlock_level(id) > player_level and (found == "" or unlock_level(id) < unlock_level(found)):
			found = id
	return found

# Highest level that can be bought at this depth. `extra` raises the Workshop's
# depth limits, never the top level of a track.
static func cap(id: String, deepest: int, extra: int = 0) -> int:
	if UpgradeBalance.tracks[id].menu != "Workshop":
		return UpgradeBalance.tracks[id].max
	return mini(UpgradeBalance.tracks[id].max,
		UpgradeBalance.workshop_cap_base + (deepest - 1) / UpgradeBalance.workshop_cap_floors + extra)

# How many levels the stock buys from this level, and what they cost per material.
static func plan(id: String, level: int, deepest: int, stock: Array[int], limit: int, extra: int = 0) -> Dictionary:
	var count := 0
	var total: Dictionary = {}
	while count < limit and level + count < cap(id, deepest, extra):
		var price := cost(id, level + count)
		var spent: int = total.get(price.item, 0)
		if price.amount > stock[price.item] - spent:
			break
		total[price.item] = spent + price.amount
		count += 1
	return {"count": count, "cost": total}

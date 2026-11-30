extends RefCounted
const Materials = preload("res://content/materials.gd")
# Excavation purchases. "Upgrades" are tool levels, paid in bars of rising tiers.
# "Field kit" is the same, opened later by the player level.
# "Workshop" entries multiply them, are paid in alloys, and their level caps rise
# with the deepest floor reached.
# The pickaxe level is the session's mining damage. All numbers are provisional.
const TRACKS: Dictionary = {
	"pickaxe": {"menu": "Upgrades", "title": "Pickaxe", "max": 40},
	"drill": {"menu": "Upgrades", "title": "Drill speed", "max": 8},
	"swing": {"menu": "Upgrades", "title": "Swing speed", "max": 8},
	"sweep": {"menu": "Upgrades", "title": "Swing width", "max": 8, "unlock": 4},
	"aim": {"menu": "Upgrades", "title": "Critical chance", "max": 10, "unlock": 2},
	"impact": {"menu": "Upgrades", "title": "Critical force", "max": 10, "unlock": 5},
	"prospect": {"menu": "Upgrades", "title": "Prospecting", "max": 20, "unlock": 3},
	"study": {"menu": "Field kit", "title": "Field notes", "max": 10, "unlock": 7},
	"grease": {"menu": "Field kit", "title": "Gear grease", "max": 10, "unlock": 11},
	"salvage": {"menu": "Field kit", "title": "Cog salvage", "max": 10, "unlock": 15},
	"edge": {"menu": "Workshop", "title": "Tempered edge", "max": 20, "base": 1},
	"seams": {"menu": "Workshop", "title": "Rich seams", "max": 20, "base": 2},
	"bellows": {"menu": "Workshop", "title": "Bellows", "max": 10, "base": 1},
}
const MENUS: Array[String] = ["Upgrades", "Field kit", "Workshop"]

# The price of going from this level to the next: one material and an amount.
static func cost(id: String, level: int) -> Dictionary:
	match id:
		# Four levels per bar, from the first bar to the last.
		"pickaxe": return {"item": (level - 1) / 4, "amount": 1 + (level - 1) % 4}
		"drill": return {"item": level, "amount": 3 + level}
		"swing": return {"item": level / 2, "amount": 3 + 2 * (level % 2)}
		# A new bar for every extra rock.
		"sweep": return {"item": level, "amount": 5 + level / 2}
		"aim": return {"item": level / 2, "amount": 2 + 2 * (level % 2)}
		"impact": return {"item": 1 + level / 2, "amount": 3 + level % 2}
		"prospect": return {"item": level / 2, "amount": 2 + level % 2}
		"study": return {"item": 1 + level / 2, "amount": 3 + level % 2}
		"grease": return {"item": 2 + level / 2, "amount": 3 + level % 2}
		"salvage": return {"item": 3 + level / 2, "amount": 3 + level % 2}
	# The other workshop tracks climb through the four alloys, restarting the count.
	var alloys := Materials.ALLOYS.size()
	var size: int = TRACKS[id].max
	var alloy := level * alloys / size
	var first := (alloy * size + alloys - 1) / alloys
	return {"item": Materials.BARS + alloy, "amount": TRACKS[id].base + level - first}

# The player level that must be reached before a track can be bought.
static func unlock_level(id: String) -> int:
	return TRACKS[id].get("unlock", 1)

# The track that opens next after this player level, or "" when all are open.
static func next_unlock(player_level: int) -> String:
	var found := ""
	for id in TRACKS:
		if unlock_level(id) > player_level and (found == "" or unlock_level(id) < unlock_level(found)):
			found = id
	return found

# Highest level that can be bought at this depth. `extra` raises the Workshop's
# depth limits, never the top level of a track.
static func cap(id: String, deepest: int, extra: int = 0) -> int:
	if TRACKS[id].menu != "Workshop":
		return TRACKS[id].max
	return mini(TRACKS[id].max, 3 + (deepest - 1) / 2 + extra)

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

extends RefCounted
# Excavation purchases, all paid in bars. "upgrades" are tool levels; "workshop"
# entries multiply them and their level caps rise with the deepest floor reached.
# The pickaxe level is the session's mining damage. All numbers are provisional.
const TRACKS: Dictionary = {
	"pickaxe": {"menu": "Upgrades", "title": "Pickaxe", "max": 40},
	"drill": {"menu": "Upgrades", "title": "Drill speed", "max": 8},
	"prospect": {"menu": "Upgrades", "title": "Prospecting", "max": 20},
	"edge": {"menu": "Workshop", "title": "Tempered edge", "max": 20, "base": 3},
	"seams": {"menu": "Workshop", "title": "Rich seams", "max": 20, "base": 4},
	"bellows": {"menu": "Workshop", "title": "Bellows", "max": 10, "base": 3},
	"feeder": {"menu": "Workshop", "title": "Auto-feed", "max": 1, "base": 8},
}
const MENUS: Array[String] = ["Upgrades", "Workshop"]
const FEEDER_FLOOR: int = 3

static func cost(id: String, level: int) -> int:
	match id:
		"pickaxe": return level
		"drill": return 3 + 3 * level
		"prospect": return 2 + 2 * level
	return int(ceil(TRACKS[id].base * pow(1.35, level)))

# Highest level that can be bought at this depth.
static func cap(id: String, deepest: int) -> int:
	if TRACKS[id].menu == "Upgrades":
		return TRACKS[id].max
	if id == "feeder":
		return 1 if deepest >= FEEDER_FLOOR else 0
	return mini(TRACKS[id].max, 3 + (deepest - 1) / 2)

# How many levels the budget buys from this level, and what they cost in total.
static func plan(id: String, level: int, deepest: int, budget: int, limit: int) -> Dictionary:
	var count := 0
	var total := 0
	while count < limit and level + count < cap(id, deepest):
		var price := cost(id, level + count)
		if price > budget - total:
			break
		total += price
		count += 1
	return {"count": count, "cost": total}

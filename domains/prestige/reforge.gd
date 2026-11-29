extends RefCounted
# Reforge, the first prestige layer: restart the dig for Heat, a permanent bonus.
# Every number here is a placeholder.
const Grid = preload("res://domains/mining/grid.gd")
const Refinery = preload("res://domains/industry/refinery.gd")
const GATE_FLOOR: int = 15
const PERCENT_PER_HEAT: int = 5 # Added to pick damage and to ore per rock.
const HEAT_MAX: int = 10000
const COUNT_MAX: int = 1000000000

# Every session field is named in exactly one list, and tests/reforge.gd fails
# when a new field is in none, so nothing is reset or kept by accident.
const RESET: Dictionary = {
	"session": ["mining", "refinery", "damage", "respawn_ticks", "auto_ticks"],
	"levels": ["drill", "prospect"],
}
const KEPT: Dictionary = {
	"session": ["levels", "auto_refine", "auto_enabled", "automation_unlocked", "chests", "bastion", "heat", "reforges", "skills", "automata"],
	"levels": ["edge", "seams", "bellows", "feeder"],
}
const RESET_TEXT: Array[String] = ["Floor and deepest floor", "All ore, bars and alloys, and the running batch", "Pickaxe, Drill speed and Prospecting levels","Repeat floor, which is switched off"]
const KEPT_TEXT: Array[String] = ["Heat and its bonus", "Workshop levels and Auto-feed", "Sigils, chest progress and skills", "Automatons, Cogs, their upgrades and shells", "Automatic mining", "Bastion progress and Marks"]

static func percent(heat: int) -> int:
	return 100 + PERCENT_PER_HEAT * heat

# One Heat at the gate and one more for every floor past it.
static func heat_for(deepest: int) -> int:
	return maxi(0, deepest - GATE_FLOOR + 1)

# Changes whenever what a Reforge would pay changes. Held amounts are left out:
# mining keeps adding to them while the player reads the preview.
static func revision(s) -> String:
	return "%d:%d:%d" % [s.reforges, s.mining.deepest, s.heat]

# Reads the session and changes nothing.
static func preview(s) -> Dictionary:
	var gain := mini(heat_for(s.mining.deepest), HEAT_MAX - s.heat)
	return {
		"revision": revision(s),
		"available": gain > 0 and s.reforges < COUNT_MAX,
		"heat_gain": gain,
		"heat_after": s.heat + gain,
		"percent_now": percent(s.heat),
		"percent_after": percent(s.heat + gain),
		"reset": RESET_TEXT.duplicate(),
		"kept": KEPT_TEXT.duplicate(),
	}

# All or nothing, and only for the preview the player saw.
static func apply(s, seen: String) -> bool:
	var offer := preview(s)
	if not offer.available or offer.revision != seen:
		return false
	s.heat = offer.heat_after
	s.reforges += 1
	s.mining = Grid.new()
	s.refinery = Refinery.new()
	s.damage = 1
	s.respawn_ticks = 0
	s.automata.targets.clear() # The rocks they pointed at are gone.
	s.auto_ticks = 0
	for id in RESET.levels:
		s.levels[id] = 0
	s.apply_bonuses() # Rebuilds the values derived from what was kept.
	return true

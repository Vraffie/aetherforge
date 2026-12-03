extends RefCounted
## Changes balance numbers for one tool run: "mine.rock_percent:180,guardians.fight_ticks:400".
## Only single tunable numbers and switches ("true" or "false") can be changed. Structural numbers are consts, which
## this refuses, as it does unknown names. Nothing is written to any file.

const FILES: Dictionary = {
	"mine": preload("res://content/balance/mine.gd"),
	"guardians": preload("res://content/balance/guardians.gd"),
	"drops": preload("res://content/balance/drops.gd"),
	"upgrades": preload("res://content/balance/upgrades.gd"),
	"automata": preload("res://content/balance/automata.gd"),
	"chains": preload("res://content/balance/chains.gd"),
	"prestige": preload("res://content/balance/prestige.gd"),
	"progression": preload("res://content/balance/progression.gd"),
	"unlocks": preload("res://content/balance/unlocks.gd"),
}
# The game divides by these or stops working without them, so 0 is refused.
const ABOVE_ZERO: Array[String] = ["rock_base", "rock_growth", "rock_percent", "strike_ticks", "strike_ticks_min", "respawn_ticks", "power_max", "swing_base_rate", "health_rocks", "armour_share", "fight_ticks", "keg_refill_ticks", "keg_hits", "lode_find_limit", "lode_best_limit", "geode_find_percent", "geode_find_limit", "geode_best_limit", "cache_rocks", "coffer_rocks", "vein_rarity_base", "vein_alloy_rarity_base", "vein_certain", "workshop_cap_floors", "swing_ticks", "rock_cogs_floors", "gate_level", "pay_anchor_level", "level_cost_base", "refine_cost", "refine_ticks", "binder_yield", "binder_ticks", "jacket_binder", "jacket_cogs", "jacket_yield", "jacket_first_ticks", "jacket_later_ticks", "banked_fuel", "banked_binder", "banked_jackets", "banked_yield", "banked_ticks", "banked_tank", "combustion_levels", "combustion_percent", "combustion_first_ticks", "combustion_later_ticks", "combustion_fuel_base", "combustion_fuel_per", "combustion_cinder_per", "combustion_steel_per", "combustion_alloy_per"]

# The names in one balance file that can be changed.
static func tunables(file: String) -> Array[String]:
	var found: Array[String] = []
	var pattern := RegEx.create_from_string("(?m)^static var (\\w+)")
	for hit in pattern.search_all(FILES[file].source_code):
		var type := typeof(FILES[file].get(hit.get_string(1)))
		if type == TYPE_INT or type == TYPE_FLOAT or type == TYPE_BOOL:
			found.append(hit.get_string(1))
	return found

# Applies every pair, or none of them. Returns "" or why they were refused.
static func apply(text: String) -> String:
	var changes: Array = []
	for pair in text.split(","):
		var halves := pair.split(":")
		var path := halves[0].split(".")
		if halves.size() != 2 or path.size() != 2:
			return "'%s' is not file.name:value" % pair
		if not FILES.has(path[0]) or not tunables(path[0]).has(path[1]):
			return "'%s' is not a tunable number" % halves[0]
		var value: Variant = _parse(typeof(FILES[path[0]].get(path[1])), halves[1], ABOVE_ZERO.has(path[1]))
		if value == null:
			return "'%s' cannot be set to '%s'" % [halves[0], halves[1]]
		changes.append([FILES[path[0]], path[1], value])
	for change in changes:
		change[0].set(change[1], change[2])
	return ""

# `text` as a value of this type, or null when it is not one the game can use.
static func _parse(type: int, text: String, above_zero: bool) -> Variant:
	if type == TYPE_BOOL:
		return text == "true" if text == "true" or text == "false" else null
	var value: Variant = null
	if type == TYPE_INT:
		if text.is_valid_int():
			value = text.to_int()
	elif text.is_valid_float():
		value = text.to_float()
	if value == null or not is_finite(value) or value < 0 or (value == 0 and above_zero):
		return null
	return value

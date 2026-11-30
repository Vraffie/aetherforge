extends RefCounted
# Running totals that nothing else keeps. Counts the game already has, such as
# rocks broken or Reforges, are read where they are and not stored twice.
# They only count up, and Reforge keeps them.
const LIMIT: int = 9223372036854775807
const TOTALS: Array[String] = ["ore", "bars", "cogs", "marks"]
var ore: int = 0 # From breaking rocks, not from Salvage Caches.
var bars: int = 0 # Refined bars and alloys made.
var cogs: int = 0 # Brought back by automatons.
var marks: int = 0 # Paid by Bastion runs.
var best_floor: int = 1 # Deepest floor before an earlier Reforge reset it.
var best_level: int = 1 # Highest player level before an earlier Reforge reset it.

func add(total: String, amount: int) -> void:
	var held: int = get(total)
	set(total, held + clampi(amount, 0, LIMIT - held))

func encode() -> Dictionary:
	var out: Dictionary = {"best_floor": best_floor, "best_level": best_level}
	for total in TOTALS:
		out[total] = str(get(total))
	return out

# Missing in earlier saves. A total that cannot be read starts again from zero:
# no statistic is worth refusing a save over.
func restore(saved: Variant, floors: int, max_level: int) -> void:
	if not saved is Dictionary:
		return
	for total in TOTALS:
		var value: Variant = saved.get(total)
		if value is String and value.is_valid_int() and value.to_int() >= 0 and str(value.to_int()) == value:
			set(total, value.to_int())
	var floor_value: Variant = saved.get("best_floor")
	if (typeof(floor_value) == TYPE_FLOAT or typeof(floor_value) == TYPE_INT) and floor_value >= 1 and floor_value <= floors:
		best_floor = int(floor_value)
	var level_value: Variant = saved.get("best_level")
	if (typeof(level_value) == TYPE_FLOAT or typeof(level_value) == TYPE_INT) and level_value >= 1 and level_value <= max_level:
		best_level = int(level_value)

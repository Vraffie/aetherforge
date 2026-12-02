extends RefCounted
## Existing codec/backup policy; no saved format or content version change.
const MAX_BYTES: int = 262144
const NEWER_BYTES: int = 1048576
const LATER_LEVELS: Array[String] = ["swing", "sweep", "aim", "impact", "study", "grease", "salvage"] # Not in earlier saves.
const HEAT_MAX: int = 10000 # Most Heat a version 5 save could hold.
const BACKUPS: int = 5
const VERSION: int = 7 # The save version written here. 7 stores rock health as text.
const FEEDER_REFUND: int = 8 # Bars of the first material.
const BEST_TIERS_MAX: int = preload("res://content/bastion.gd").BEST_TIERS_MAX # Most Bastion tier records a save may hold.
const SNAPSHOT_TICKS: int = 12000 # Play kept between the older backups: ten minutes.


static func bounded(value: Variant, low: int, high: int) -> bool:
	return (typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT) and value >= low and value <= high and value == floor(value)
static func counter(value: Variant) -> bool:
	return value is String and value.is_valid_int() and value.to_int() >= 0 and str(value.to_int()) == value
static func counters(values: Array[int]) -> Array:
	return values.map(func(value: int) -> String: return str(value))

# Fills `into` from a saved list of the same length.
static func decode_counters(saved: Variant, into: Array[int]) -> bool:
	if not saved is Array or saved.size() != into.size():
		return false
	for i in range(into.size()):
		if not counter(saved[i]):
			return false
		into[i] = saved[i].to_int()
	return true

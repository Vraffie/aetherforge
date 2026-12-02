extends RefCounted
## Existing Bench presentation and automatic-Reforge bounds.
const PrestigeBalance=preload("res://content/balance/prestige.gd")
const LEVEL_HIGH:int=preload("res://content/level.gd").MAX_LEVEL
const FLOOR_HIGH:int=PrestigeBalance.LEGACY_AUTO_FLOOR_HIGH
const WAITS:Array[int]=[5,15,30,60]
const MINUTE_TICKS:int=1200
static func level_low() -> int:
	return mini(PrestigeBalance.gate_level, LEVEL_HIGH)

# Legacy payload bounds, independent of the new level gate.

static func floor_low() -> int:
	return PrestigeBalance.LEGACY_AUTO_FLOOR_LOW

static func effect(id: String, at_level: int) -> String:
	var item: Dictionary = PrestigeBalance.bench[id]
	return item.effect % (item.per * at_level) if item.max > 1 else item.effect

# The price of the next level, or -1 when there is none.

static func _whole(value: Variant, low: int, high: int) -> bool:
	return (typeof(value) == TYPE_FLOAT or typeof(value) == TYPE_INT) and value >= low and value <= high and value == floor(value)

# Missing in earlier saves. Bad values are left at their start; the loader still
# checks the Temper spent here against the number of Reforges.


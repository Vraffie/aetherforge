extends RefCounted

# The Bench: fixed upgrades bought with Temper, in any order, and the settings of
# automatic Reforge, which one of them unlocks. Nothing here is random.
# Every name and number here is a placeholder.
# The cost of the next level is `base` times its number.
const Saved = preload("res://core/saved.gd")

const ITEMS: Dictionary = {
	"lessons": {"title": "Old Lessons", "effect": "+%d%% player XP", "per": 10, "max": 10, "base": 1},
	"scales": {"title": "Honest Scales", "effect": "+%d%% Gold from selling ore", "per": 10, "max": 10, "base": 1},
	"edge": {"title": "Kept Edge", "effect": "after a Reforge the pickaxe starts +%d higher", "per": 1, "max": 8, "base": 2},
	"breaker": {"title": "Gatebreaker", "effect": "+%d%% damage to guardians", "per": 10, "max": 10, "base": 2},
	"clockwork": {"title": "Clockwork Hammer", "effect": "unlocks automatic Reforge", "per": 1, "max": 1, "base": 10},
}
const FLOOR_LOW: int = 15 # The Reforge floor; a test holds the two together.
const FLOOR_HIGH: int = 30
const WAITS: Array[int] = [5, 15, 30, 60] # Minutes between automatic Reforges.
const MINUTE_TICKS: int = 1200

var levels: Dictionary = {} # Item id to level.
var auto_on: bool = false
var auto_floor: int = 20
var auto_wait: int = 15
var since: int = 0 # The tick of the last Reforge or change of these settings.

func level(id: String) -> int:
	return levels.get(id, 0)

# The whole effect of an item at its current level.
func bonus(id: String) -> int:
	return level(id) * ITEMS[id].per

static func effect(id: String, at_level: int) -> String:
	var item: Dictionary = ITEMS[id]
	return item.effect % (item.per * at_level) if item.max > 1 else item.effect

# The price of the next level, or -1 when there is none.
func price(id: String) -> int:
	if not ITEMS.has(id) or level(id) >= ITEMS[id].max:
		return -1
	return ITEMS[id].base * (level(id) + 1)

# All Temper that went into what is owned.
func spent() -> int:
	var total := 0
	for id in levels:
		total += ITEMS[id].base * levels[id] * (levels[id] + 1) / 2
	return total

# False when locked, out of range or unchanged. A change restarts the wait, so
# switching this on never reforges at once.
func set_auto(on: bool, floor_number: int, minutes: int, now: int) -> bool:
	if level("clockwork") == 0 or floor_number < FLOOR_LOW or floor_number > FLOOR_HIGH or not WAITS.has(minutes):
		return false
	if on == auto_on and floor_number == auto_floor and minutes == auto_wait:
		return false
	auto_on = on
	auto_floor = floor_number
	auto_wait = minutes
	since = now
	return true

# Ticks still to wait before an automatic Reforge may happen.
func waiting(now: int) -> int:
	return maxi(0, auto_wait * MINUTE_TICKS - maxi(0, now - since))

# Whether the settings call for a Reforge. The Reforge rules still decide.
func due(now: int, deepest: int) -> bool:
	return auto_on and level("clockwork") > 0 and deepest >= auto_floor and waiting(now) == 0

func encode() -> Dictionary:
	return {"levels": levels.duplicate(), "on": auto_on, "floor": auto_floor, "wait": auto_wait, "since": str(since)}

static func _whole(value: Variant, low: int, high: int) -> bool:
	return (typeof(value) == TYPE_FLOAT or typeof(value) == TYPE_INT) and value >= low and value <= high and value == floor(value)

# Missing in earlier saves. Bad values are left at their start; the loader still
# checks the Temper spent here against the number of Reforges.
func restore(saved: Variant) -> void:
	if not saved is Dictionary:
		return
	var owned: Variant = saved.get("levels")
	if owned is Dictionary:
		for id in ITEMS:
			# A level above today's maximum was bought and stays.
			if Saved.level(owned.get(id), 1):
				levels[id] = int(owned[id])
	if Saved.level(saved.get("floor"), 1):
		auto_floor = clampi(int(saved.floor), FLOOR_LOW, FLOOR_HIGH)
	# A wait no longer offered becomes the next longer one.
	if Saved.whole(saved.get("wait"), 1, Saved.TICK_MAX):
		var kept_wait := int(saved.wait)
		var longer := WAITS.filter(func(minutes: int) -> bool: return minutes >= kept_wait)
		auto_wait = longer[0] if not longer.is_empty() else WAITS[-1]
	var on: Variant = saved.get("on")
	auto_on = on is bool and on and level("clockwork") > 0
	var tick: Variant = saved.get("since")
	if tick is String and tick.length() <= 18 and tick.is_valid_int() and tick.to_int() >= 0:
		since = tick.to_int()

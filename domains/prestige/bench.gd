extends RefCounted

# The Bench: fixed upgrades bought with Temper, in any order, and the settings of
# automatic Reforge, which one of them unlocks. Nothing here is random.
# The numbers are in content/balance/prestige.gd.
const Saved = preload("res://core/saved.gd")
const PrestigeBalance = preload("res://content/balance/prestige.gd")

const FLOOR_HIGH: int = PrestigeBalance.LEGACY_AUTO_FLOOR_HIGH # Legacy save payload only; never used for triggering.
const LEVEL_HIGH: int = preload("res://domains/player_level.gd").MAX_LEVEL
const WAITS: Array[int] = [5, 15, 30, 60] # Minutes between automatic Reforges.
const MINUTE_TICKS: int = 1200

var levels: Dictionary = {} # Item id to level.
var auto_on: bool = false
var auto_floor: int = 20 # Preserved legacy payload; new triggers use auto_level.
var auto_level: int = PrestigeBalance.AUTO_LEVEL_DEFAULT
var auto_wait: int = 15
var since: int = 0 # The tick of the last Reforge or change of these settings.

# The lowest player-level target: the first level that pays.
static func level_low() -> int:
	return mini(PrestigeBalance.gate_level, LEVEL_HIGH)

# Legacy payload bounds, independent of the new level gate.
static func floor_low() -> int:
	return PrestigeBalance.LEGACY_AUTO_FLOOR_LOW

func level(id: String) -> int:
	return levels.get(id, 0)

# The whole effect of an item at its current level.
func bonus(id: String) -> int:
	return level(id) * PrestigeBalance.bench[id].per

static func effect(id: String, at_level: int) -> String:
	var item: Dictionary = PrestigeBalance.bench[id]
	return item.effect % (item.per * at_level) if item.max > 1 else item.effect

# The price of the next level, or -1 when there is none.
func price(id: String) -> int:
	if not PrestigeBalance.bench.has(id) or level(id) >= PrestigeBalance.bench[id].max:
		return -1
	return PrestigeBalance.bench[id].base * (level(id) + 1)

# All Temper that went into what is owned.
func spent() -> int:
	var total := 0
	for id in levels:
		total += PrestigeBalance.bench[id].base * levels[id] * (levels[id] + 1) / 2
	return total

# False when locked, out of range or unchanged. A change restarts the wait, so
# switching this on never reforges at once.
func set_auto(on: bool, player_level: int, minutes: int, now: int) -> bool:
	if level("clockwork") == 0 or player_level < level_low() or player_level > LEVEL_HIGH or not WAITS.has(minutes):
		return false
	if on == auto_on and player_level == auto_level and minutes == auto_wait:
		return false
	auto_on = on
	auto_level = player_level
	auto_wait = minutes
	since = now
	return true

# Ticks still to wait before an automatic Reforge may happen.
func waiting(now: int) -> int:
	return maxi(0, auto_wait * MINUTE_TICKS - maxi(0, now - since))

# Whether the settings call for a Reforge. The Reforge rules still decide.
func due(now: int, player_level: int) -> bool:
	return auto_on and level("clockwork") > 0 and player_level >= auto_level and waiting(now) == 0

func encode() -> Dictionary:
	return {"levels": levels.duplicate(), "on": auto_on, "floor": auto_floor, "level": auto_level, "wait": auto_wait, "since": str(since)}

static func _whole(value: Variant, low: int, high: int) -> bool:
	return (typeof(value) == TYPE_FLOAT or typeof(value) == TYPE_INT) and value >= low and value <= high and value == floor(value)

# Missing in earlier saves. Bad values are left at their start; the loader still
# checks the Temper spent here against the number of Reforges.
func restore(saved: Variant) -> void:
	if not saved is Dictionary:
		return
	var owned: Variant = saved.get("levels")
	if owned is Dictionary:
		for id in PrestigeBalance.bench:
			# A level above today's maximum was bought and stays.
			if Saved.level(owned.get(id), 1):
				levels[id] = int(owned[id])
	if Saved.level(saved.get("floor"), 1):
		auto_floor = clampi(int(saved.floor), floor_low(), FLOOR_HIGH)
		auto_level = clampi(auto_floor, level_low(), LEVEL_HIGH)
	if Saved.level(saved.get("level"), 1):
		auto_level = clampi(int(saved.level), level_low(), LEVEL_HIGH)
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

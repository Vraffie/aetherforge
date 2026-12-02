extends RefCounted

# The Bench: fixed upgrades bought with Temper, in any order, and the settings of
# automatic Reforge, which one of them unlocks. Nothing here is random.
# The numbers are in content/balance/prestige.gd.
const Content=preload("res://content/bench.gd")
const Currency=preload("res://contracts/currency_port.gd")
const Saved = preload("res://core/saved.gd")
const PrestigeBalance = preload("res://content/balance/prestige.gd")

const FLOOR_HIGH: int = PrestigeBalance.LEGACY_AUTO_FLOOR_HIGH # Legacy save payload only; never used for triggering.
const LEVEL_HIGH: int = Content.LEVEL_HIGH
const WAITS: Array[int] = Content.WAITS # Minutes between automatic Reforges.
const MINUTE_TICKS: int = Content.MINUTE_TICKS

var _levels: Dictionary = {} # Item id to level.
var _auto_on: bool = false
var _auto_floor: int = 20 # Preserved legacy payload; new triggers use auto_level.
var _auto_level: int = PrestigeBalance.AUTO_LEVEL_DEFAULT
var _auto_wait: int = 15
var _since: int = 0 # The tick of the last Reforge or change of these settings.

# The lowest player-level target: the first level that pays.
static func level_low() -> int:
	return Content.level_low()

static func floor_low() -> int:
	return Content.floor_low()

func level(id: String) -> int:
	return _levels.get(id, 0)

# The whole effect of an item at its current level.
func bonus(id: String) -> int:
	return level(id) * PrestigeBalance.bench[id].per

static func effect(id: String, at_level: int) -> String:
	return Content.effect(id,at_level)

func price(id: String) -> int:
	if not PrestigeBalance.bench.has(id) or level(id) >= PrestigeBalance.bench[id].max:
		return -1
	return PrestigeBalance.bench[id].base * (level(id) + 1)

# All Temper that went into what is owned.
func spent() -> int:
	var total := 0
	for id in _levels:
		total += PrestigeBalance.bench[id].base * _levels[id] * (_levels[id] + 1) / 2
	return total

# False when locked, out of range or unchanged. A change restarts the wait, so
# switching this on never reforges at once.
func set_auto(on: bool, player_level: int, minutes: int, now: int) -> bool:
	if level("clockwork") == 0 or player_level < level_low() or player_level > LEVEL_HIGH or not WAITS.has(minutes):
		return false
	if on == _auto_on and player_level == _auto_level and minutes == _auto_wait:
		return false
	_auto_on = on
	_auto_level = player_level
	_auto_wait = minutes
	_since = now
	return true

# Ticks still to wait before an automatic Reforge may happen.
func waiting(now: int) -> int:
	return maxi(0, _auto_wait * MINUTE_TICKS - maxi(0, now - _since))

# Whether the settings call for a Reforge. The Reforge rules still decide.
func due(now: int, player_level: int) -> bool:
	return _auto_on and level("clockwork") > 0 and player_level >= _auto_level and waiting(now) == 0

func encode() -> Dictionary:
	return {"levels": _levels.duplicate(), "on": _auto_on, "floor": _auto_floor, "level": _auto_level, "wait": _auto_wait, "since": str(_since)}

static func _whole(value: Variant, low: int, high: int) -> bool:
	return Content._whole(value,low,high)

func restore(saved: Variant) -> void:
	if not saved is Dictionary:
		return
	var owned: Variant = saved.get("levels")
	if owned is Dictionary:
		for id in PrestigeBalance.bench:
			# A level above today's maximum was bought and stays.
			if Saved.level(owned.get(id), 1):
				_levels[id] = int(owned[id])
	if Saved.level(saved.get("floor"), 1):
		_auto_floor = clampi(int(saved.floor), floor_low(), FLOOR_HIGH)
		_auto_level = clampi(_auto_floor, level_low(), LEVEL_HIGH)
	if Saved.level(saved.get("level"), 1):
		_auto_level = clampi(int(saved.level), level_low(), LEVEL_HIGH)
	# A wait no longer offered becomes the next longer one.
	if Saved.whole(saved.get("wait"), 1, Saved.TICK_MAX):
		var kept_wait := int(saved.wait)
		var longer := WAITS.filter(func(minutes: int) -> bool: return minutes >= kept_wait)
		_auto_wait = longer[0] if not longer.is_empty() else WAITS[-1]
	var on: Variant = saved.get("on")
	_auto_on = on is bool and on and level("clockwork") > 0
	var tick: Variant = saved.get("since")
	if tick is String and tick.length() <= 18 and tick.is_valid_int() and tick.to_int() >= 0:
		_since = tick.to_int()

func buy(id:String,allowed:bool,currency:Currency)->bool:
	var cost:int=price(id)
	if cost<0 or currency.held("temper")<cost or not allowed:return false
	if not currency.take("temper",cost):return false
	_levels[id]=level(id)+1
	return true
func record_reforge(now:int)->void:_since=now
func levels()->Dictionary:return _levels.duplicate(true)
func auto_on()->bool:return _auto_on
func auto_floor()->int:return _auto_floor
func auto_level()->int:return _auto_level
func auto_wait()->int:return _auto_wait
func since()->int:return _since
func unlocked(gate_open:bool)->bool:return gate_open
func advance(_ticks:int)->bool:return false
func reforge_policy()->String:return "kept; restart automatic wait"

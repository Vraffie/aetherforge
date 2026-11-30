extends RefCounted
# Running totals that nothing else keeps. Counts the game already has, such as
# rocks broken or Reforges, are read where they are and not stored twice.
# They only count up, and Reforge keeps them.
const LIMIT: int = 9223372036854775807
const TOTALS: Array[String] = ["ore", "bars", "cogs", "marks", "temper"]
# What the current Reforge cycle is measured from: the totals when it began.
const CYCLE: Array[String] = ["ticks", "away", "rocks", "ore", "bars"]
var ore: int = 0 # From breaking rocks, not from Salvage Caches.
var bars: int = 0 # Refined bars and alloys made.
var cogs: int = 0 # Brought back by automatons.
var marks: int = 0 # Paid by Bastion runs.
var temper: int = 0 # Paid by Reforges.
var best_floor: int = 1 # Deepest floor before an earlier Reforge reset it.
var best_level: int = 1 # Highest player level before an earlier Reforge reset it.
var best_temper: int = 0 # The most one Reforge paid.
var fastest: int = 0 # Fewest ticks of play in one whole cycle, or 0 for none yet.
var cycle: Dictionary = _no_cycle() # Totals when the current cycle began.
var cycle_known: bool = true # False when a save from before this began a cycle.
var _unstarted: bool = false # A loaded save held no cycle start to read.

static func _no_cycle() -> Dictionary:
	var out := {}
	for key in CYCLE:
		out[key] = 0
	return out

func add(total: String, amount: int) -> void:
	var held: int = get(total)
	set(total, held + clampi(amount, 0, LIMIT - held))

# The cycle totals right now, in the same keys as `cycle`.
static func now(s) -> Dictionary:
	return {"ticks": s.sim_ticks, "away": s.offline_ticks, "rocks": s.chests.rocks_broken, "ore": s.stats.ore, "bars": s.stats.bars}

# How much of each has happened in the current cycle.
func this_cycle(s) -> Dictionary:
	var out := {}
	var current := now(s)
	for key in CYCLE:
		out[key] = maxi(0, current[key] - cycle[key])
	return out

# Ticks of play, time away left out, in the current cycle.
func cycle_played(s) -> int:
	var spent := this_cycle(s)
	return maxi(0, spent.ticks - spent.away)

# Called by a Reforge, after it is paid and before the dig is cleared.
func record_reforge(s, gain: int) -> void:
	add("temper", gain)
	best_temper = maxi(best_temper, gain)
	if cycle_known:
		var played := cycle_played(s)
		if played > 0 and (fastest == 0 or played < fastest):
			fastest = played
	cycle = now(s)
	cycle_known = true
	_unstarted = false

# A save from before cycles were recorded, with Reforges behind it: the cycle is
# counted from the load on and marked as partial until the next Reforge. The
# loader calls this again once it has set the clock.
func settle(s) -> void:
	if _unstarted:
		cycle = now(s)

func encode() -> Dictionary:
	var out: Dictionary = {"best_floor": best_floor, "best_level": best_level, "best_temper": str(best_temper), "fastest": str(fastest), "cycle_known": cycle_known}
	for total in TOTALS:
		out[total] = str(get(total))
	var start := {}
	for key in CYCLE:
		start[key] = str(cycle[key])
	out["cycle"] = start
	return out

static func _count(value: Variant) -> int:
	# Checked by length first, so a number too large is never read.
	if value is String and value.is_valid_int() and not value.begins_with("-") and (value.length() < 19 or (value.length() == 19 and value <= str(LIMIT))) and str(value.to_int()) == value:
		return value.to_int()
	return -1

# Missing in earlier saves. A total that cannot be read starts again from zero:
# no statistic is worth refusing a save over. `reforges` tells whether a save
# without a cycle start has one behind it.
func restore(saved: Variant, floors: int, max_level: int, reforges: int = 0) -> void:
	cycle_known = reforges <= 0
	_unstarted = not cycle_known
	if not saved is Dictionary:
		return
	for total in TOTALS:
		var value := _count(saved.get(total))
		if value >= 0:
			set(total, value)
	var floor_value: Variant = saved.get("best_floor")
	if (typeof(floor_value) == TYPE_FLOAT or typeof(floor_value) == TYPE_INT) and floor_value >= 1 and floor_value <= floors:
		best_floor = int(floor_value)
	var level_value: Variant = saved.get("best_level")
	if (typeof(level_value) == TYPE_FLOAT or typeof(level_value) == TYPE_INT) and level_value >= 1 and level_value <= max_level:
		best_level = int(level_value)
	best_temper = maxi(0, _count(saved.get("best_temper")))
	fastest = maxi(0, _count(saved.get("fastest")))
	var start: Variant = saved.get("cycle")
	if start is Dictionary:
		var read := {}
		for key in CYCLE:
			var value := _count(start.get(key))
			if value < 0:
				return
			read[key] = value
		cycle = read
		cycle_known = (typeof(saved.get("cycle_known")) == TYPE_BOOL and saved.cycle_known) or reforges <= 0
		_unstarted = false

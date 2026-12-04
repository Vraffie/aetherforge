extends RefCounted
# The player level: broken rocks give XP, and levels open Upgrades. A Reforge
# starts it over. Beaten guardians, and then guardian ranks, raise the level up to
# which XP is earned. XP is kept in hundredths so a part-point bonus is never lost.
# The numbers are in content/balance/progression.gd.
const ProgressionBalance = preload("res://content/balance/progression.gd")
const POINT: int = 100
const MAX_LEVEL: int = 100 # The most a save may hold.

# No XP is earned past this level. Levels already earned above it are kept.
static func limit(guardians_beaten: int, rank: int = 0) -> int:
	return mini(MAX_LEVEL, ProgressionBalance.level_first_limit + ProgressionBalance.level_limit_step * guardians_beaten + ProgressionBalance.rank_level_step * maxi(0, rank - 1))

# Points from this level to the next.
static func cost(level: int) -> int:
	var past := level - 1
	return ProgressionBalance.level_cost_base + ProgressionBalance.level_cost_step * past + ProgressionBalance.level_cost_curve * past * past

# The totals for levels 1 to MAX_LEVEL, added up once for each level cost.
static var _totals := PackedInt64Array()
static var _totals_for := Vector3i(-1, -1, -1)

static func _table() -> PackedInt64Array:
	var made_for := Vector3i(ProgressionBalance.level_cost_base, ProgressionBalance.level_cost_step, ProgressionBalance.level_cost_curve)
	if _totals_for != made_for:
		_totals_for = made_for
		_totals.clear()
		var total := 0
		for level in range(1, MAX_LEVEL + 1):
			_totals.append(total)
			total += cost(level) * POINT
	return _totals

# Hundredths needed to reach a level from nothing.
static func total_for(level: int) -> int:
	return _table()[clampi(level, 1, MAX_LEVEL) - 1]

static func level_for(xp: int) -> int:
	return clampi(_table().bsearch(xp, false), 1, MAX_LEVEL)

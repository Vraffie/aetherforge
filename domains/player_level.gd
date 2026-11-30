extends RefCounted
# The player level: broken rocks give XP, and levels open Upgrades. A Reforge
# starts it over. Beaten guardians raise the level up to which XP is earned. XP is kept in hundredths so a part-point bonus is never lost.
# All numbers are our own and provisional.
const POINT: int = 100
const MAX_LEVEL: int = 100 # The most a save may hold.
const FIRST_LIMIT: int = 5 # The limit before any guardian is beaten.
const LIMIT_STEP: int = 5 # Added by each beaten guardian.
# Points for one rock, by the material of its floor.
const ROCK_XP: Array[int] = [1, 2, 3, 4, 6, 8, 11, 15, 20, 27]

# No XP is earned past this level. Levels already earned above it are kept.
static func limit(guardians_beaten: int) -> int:
	return mini(MAX_LEVEL, FIRST_LIMIT + LIMIT_STEP * guardians_beaten)

# Points from this level to the next.
static func cost(level: int) -> int:
	var past := level - 1
	return 15 + 5 * past + past * past

# The totals for levels 1 to MAX_LEVEL, added up once.
static var _totals := PackedInt64Array()

static func _table() -> PackedInt64Array:
	if _totals.is_empty():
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

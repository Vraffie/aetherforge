extends RefCounted
# Reading saved numbers. Changing a number in the game must never reject a save
# or take away something the player owns, so what a save may hold is bounded by
# these corruption limits, not by today's prices, maximums or timers. A value of
# the wrong type, negative, fractional or absurd is still damage.
const LEVEL_MAX: int = 10000 # Levels, ranks, steps and slots bought one at a time.
const HELD_MAX: int = 1000000000000000 # Counted things.
const TICK_MAX: int = 1000000000 # Timers and bad-luck counts.

static func whole(value: Variant, low: int, high: int) -> bool:
	return (typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT) and value >= low and value <= high and value == floor(value)

# Something owned: kept as it is, even above today's top.
static func level(value: Variant, low: int = 0) -> bool:
	return whole(value, low, LEVEL_MAX)

# A timer or a bad-luck count: cut to today's limit, or -1 when it is damage.
static func cut(value: Variant, low: int, high: int) -> int:
	return mini(int(value), high) if whole(value, low, TICK_MAX) else -1

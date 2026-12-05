extends RefCounted
## Existing guardian metadata, rewards and save validation.
const Mine=preload("res://content/mine.gd")
const Materials=preload("res://content/materials.gd")
const GuardianBalance=preload("res://content/balance/guardians.gd")
const Large=preload("res://core/large.gd")
const SPACING=GuardianBalance.SPACING
const COUNT=GuardianBalance.COUNT
const TOTAL=GuardianBalance.TOTAL
static func floor_of(index: int) -> int:
	return SPACING * (index + 1)

static func health(index: int) -> float:
	var at := floor_of(index)
	if GuardianBalance.health_overrides.has(at):
		return float(GuardianBalance.health_overrides[at])
	return Large.bounded(GuardianBalance.health_rocks * Mine.base_health_for(at))

# Taken off every hit.

static func armour_of(index: int) -> float:
	return round(health(index) / GuardianBalance.armour_share)

# The same guardian fought again. Rank 1 is the first time.
static func health_at(index: int, rank: int) -> float:
	return Large.bounded(health(index) * pow(GuardianBalance.rank_health_growth, rank - 1))

static func armour_at(index: int, rank: int) -> float:
	return Large.bounded(round(armour_of(index) * pow(GuardianBalance.rank_armour_percent / 100.0, rank - 1)))

# How many guardians stand on floors above this one.

static func passed_by(floor_number: int) -> int:
	return clampi((floor_number - 1) / SPACING, 0, TOTAL)

# The deepest floor the dig may reach for now.

static func reward(index: int) -> Dictionary:
	return {"item": Materials.tier_of(floor_of(index)), "bars": GuardianBalance.reward_bars + GuardianBalance.reward_bars_each * (index + 1)}

# One tick. Returns the index of a guardian beaten on it, or -1.

static func _whole(value: Variant, high: int) -> bool:
	return (typeof(value) == TYPE_FLOAT or typeof(value) == TYPE_INT) and value >= 0 and value <= high and value == floor(value)

# `deepest` is the deepest floor ever reached: a game that dug past a guardian
# before they existed has beaten it. A bad value is left at its default. Returns
# false when saved damage cannot be read: the caller decides whether that rejects
# the save, so that progress is never replaced by zero without saying so.

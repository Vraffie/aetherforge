extends RefCounted
## Shared original mine health curves; no mutable simulation state.
const MineBalance=preload("res://content/balance/mine.gd")
const MAX_FLOOR=MineBalance.MAX_FLOOR
const NODE_COUNT=MineBalance.ROCKS_PER_SCREEN
static func base_health_for(value: int) -> float:
	return ceil(MineBalance.rock_base * pow(MineBalance.rock_growth, value - 1))

# Rocks hold a percentage of the curve, to set the pace of the mine. Guardians
# stay on the curve itself.

static func health_for(value: int) -> float:
	if MineBalance.rock_overrides.has(value):
		return float(MineBalance.rock_overrides[value])
	return ceil(base_health_for(value) * MineBalance.rock_percent / 100.0)

# Every rock on a floor holds the same ore; deeper floors hold better ore.

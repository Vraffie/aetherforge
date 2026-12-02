extends RefCounted
const Materials = preload("res://content/materials.gd")
const MineBalance = preload("res://content/balance/mine.gd")
const NODE_COUNT: int = MineBalance.ROCKS_PER_SCREEN
const MAX_FLOOR: int = MineBalance.MAX_FLOOR
var floor_number: int = 1
var deepest: int = 1 # Highest floor reached; any floor up to it can be revisited.
var repeating: bool = false # Stay on this floor instead of moving deeper.
var ceiling: int = MAX_FLOOR # Set by the session: an unbeaten guardian's floor.
var ores: Array[int] = [] # Raw ore held, one count per material.
var ore_percent: int = 100 # Bonus from upgrades; set by the session.
var ore_fraction: int = 0 # Hundredths of ore carried to the next rock.
var nodes: Array[float] = [] # Health left on each rock, always a whole number.

func _init() -> void:
	ores.resize(Materials.BARS)
	ores.fill(0)
	_reset_nodes()

func _reset_nodes() -> void:
	nodes.resize(NODE_COUNT)
	nodes.fill(node_health())

func node_health() -> float:
	return health_for(floor_number)

# Candidate curve from docs/GAME_DESIGN.md; its numbers are in content/balance.
static func base_health_for(value: int) -> float:
	return ceil(MineBalance.rock_base * pow(MineBalance.rock_growth, value - 1))

# Rocks hold a percentage of the curve, to set the pace of the mine. Guardians
# stay on the curve itself.
static func health_for(value: int) -> float:
	if MineBalance.rock_overrides.has(value):
		return float(MineBalance.rock_overrides[value])
	return ceil(base_health_for(value) * MineBalance.rock_percent / 100.0)

# Every rock on a floor holds the same ore; deeper floors hold better ore.
func tier() -> int:
	return Materials.tier_of(floor_number)

# What the next rock pays, including the carried fraction. `bonus` is a percentage
# for whoever breaks it.
func next_payout(bonus: int = 100) -> int:
	return (ore_percent * bonus / 100 + ore_fraction) / 100

# False also for a hit too small to change the health left, which is no damage.
func strike(index: int, damage: float = 1.0, bonus: int = 100) -> bool:
	if index < 0 or index >= nodes.size() or damage <= 0 or nodes[index] <= 0:
		return false
	if damage >= nodes[index] and ores[tier()] > 9223372036854775807 - next_payout(bonus):
		return false
	var left := maxf(0.0, nodes[index] - damage)
	if left == nodes[index]:
		return false
	nodes[index] = left
	if nodes[index] == 0:
		var total := ore_percent * bonus / 100 + ore_fraction
		ores[tier()] += total / 100
		ore_fraction = total % 100
	return true

func cleared() -> bool:
	return not nodes.any(func(hp: float) -> bool: return hp > 0)

# Open without clearing when the next floor has been reached before.
func can_descend() -> bool:
	return floor_number < MAX_FLOOR and (floor_number < deepest or (floor_number < ceiling and cleared()))

func next_floor() -> bool:
	if not can_descend():
		return false
	floor_number += 1
	deepest = maxi(deepest, floor_number)
	_reset_nodes()
	return true

# Going back is meant for staying there, so it turns repeating on.
func previous_floor() -> bool:
	if floor_number <= 1:
		return false
	floor_number -= 1
	repeating = true
	_reset_nodes()
	return true

func repeat_floor() -> bool:
	if not cleared():
		return false
	_reset_nodes()
	return true

# What a cleared floor does by itself: move deeper unless repeating or at the end.
func respawn() -> bool:
	if not cleared():
		return false
	if repeating or not can_descend():
		return repeat_floor()
	return next_floor()

func reset_trial_nodes() -> bool:
	nodes.fill(node_health())
	return true

extends RefCounted
## Shared original mine health curves; no mutable simulation state.
const MineBalance=preload("res://content/balance/mine.gd")
const Large=preload("res://core/large.gd")
const Gates=preload("res://content/region_gates.gd")
const MAX_FLOOR=MineBalance.MAX_FLOOR
const NODE_COUNT=MineBalance.ROCKS_PER_SCREEN
## A variable only so that traces recorded before faces can replay the whole floor at once.
static var face_count: int=MineBalance.ROCKS_PER_FACE
## The first rock of the face being worked: the one holding the first rock still standing.
static func face_start(nodes: Array) -> int:
	var first := maxi(0, nodes.size() - 1)
	for i in range(nodes.size()):
		if nodes[i] > 0:
			first = i
			break
	return first / face_count * face_count
static func base_health_for(value: int) -> float:
	return Large.bounded(ceil(MineBalance.rock_base * pow(MineBalance.rock_growth, value - 1)))

# Rocks hold a percentage of the curve, to set the pace of the mine. Guardians
# stay on the curve itself.

static func health_for(value: int) -> float:
	if MineBalance.rock_overrides.has(value):
		return float(MineBalance.rock_overrides[value])
	var health := Large.bounded(ceil(base_health_for(value) * MineBalance.rock_percent / 100.0))
	if value > MAX_FLOOR and Gates.is_deep(value):
		health = Large.bounded(health * DEEP_HEALTH)
	return health

# Rocks in the deep half of a region past the Hollow hold this many times the health.
const DEEP_HEALTH: float = 4.0

# Every rock on a floor holds the same ore; deeper floors hold better ore.

const AUTO_MARKS:int=10
const FARM_CRIT_PERCENT:int=preload("res://content/farm.gd").CRIT_PERCENT
const LIMIT:int=9223372036854775807
const LATER_LEVELS:Array[String]=["swing","sweep","aim","impact","study","grease","salvage"]
const RESET_LEVELS:Array[String]=["drill","swing","sweep","aim","impact","prospect","study","grease","salvage"]

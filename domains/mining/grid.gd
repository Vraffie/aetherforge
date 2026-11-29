extends RefCounted
const NODE_COUNT: int = 20
const MAX_FLOOR: int = 10
var floor_number: int = 1
var deepest: int = 1 # Highest floor reached; any floor up to it can be revisited.
var repeating: bool = false # Stay on this floor instead of moving deeper.
var ore: int = 0
var nodes: Array[int] = []

func _init() -> void:
	_reset_nodes()

func _reset_nodes() -> void:
	nodes.resize(NODE_COUNT)
	nodes.fill(node_health())

func node_health() -> int:
	return 8 + (floor_number - 1) * 2

# Deeper floors give more ore per rock, so they are worth the tougher rock.
func ore_yield() -> int:
	return 1 + (floor_number - 1) / 3

func strike(index: int, damage: int = 1) -> bool:
	if index < 0 or index >= nodes.size() or damage <= 0 or nodes[index] <= 0:
		return false
	if damage >= nodes[index] and ore > 9223372036854775807 - ore_yield():
		return false
	nodes[index] -= mini(nodes[index], damage)
	if nodes[index] == 0:
		ore += ore_yield()
	return true

func cleared() -> bool:
	return not nodes.any(func(hp: int) -> bool: return hp > 0)

# Open without clearing when the next floor has been reached before.
func can_descend() -> bool:
	return floor_number < MAX_FLOOR and (floor_number < deepest or cleared())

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
	if repeating or floor_number >= MAX_FLOOR:
		return repeat_floor()
	return next_floor()

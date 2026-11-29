extends RefCounted
const NODE_COUNT: int = 20
const MAX_FLOOR: int = 10
var floor_number: int = 1
var ore: int = 0
var nodes: Array[int] = []

func _init() -> void:
	_reset_nodes()

func _reset_nodes() -> void:
	nodes.resize(NODE_COUNT)
	nodes.fill(8 + (floor_number - 1) * 2)

func strike(index: int, damage: int = 1) -> bool:
	if index < 0 or index >= nodes.size() or damage <= 0 or nodes[index] <= 0:
		return false
	if damage >= nodes[index] and ore == 9223372036854775807:
		return false
	nodes[index] -= mini(nodes[index], damage)
	if nodes[index] == 0:
		ore += 1
	return true

func cleared() -> bool:
	return not nodes.any(func(hp: int) -> bool: return hp > 0)

func next_floor() -> bool:
	if not cleared() or floor_number >= MAX_FLOOR:
		return false
	floor_number += 1
	_reset_nodes()
	return true

func repeat_floor() -> bool:
	if not cleared():
		return false
	_reset_nodes()
	return true

extends RefCounted
# First excavation spike: integer damage, one node, no automatic progression.
var durability: int = 8
var ore: int = 0

func strike(damage: int) -> bool:
	if damage <= 0 or durability <= 0:
		return false
	if damage >= durability and ore == 9223372036854775807:
		return false
	durability -= mini(durability,damage)
	if durability == 0:
		ore += 1
	return true

func respawn() -> bool:
	if durability != 0:
		return false
	durability = 8
	return true

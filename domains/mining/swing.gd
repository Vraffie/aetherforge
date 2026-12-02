extends RefCounted
## Legacy metadata facade for Mining content.
const Content=preload("res://content/mining_swing.gd")
const Chance=Content.Chance
const MineBalance=Content.MineBalance
const MOST_NEAR=Content.MOST_NEAR
static func rate(speed_level: int) -> int:
	return Content.rate(speed_level)
static func hold_interval(speed_level: int) -> float:
	return Content.hold_interval(speed_level)
static func crit_chance(chance_level: int) -> int:
	return Content.crit_chance(chance_level)
static func crit_force(force_level: int) -> int:
	return Content.crit_force(force_level)
static func certain_within(chance: int) -> int:
	return Content.certain_within(chance)
static func draw_crit(count: Dictionary, seed_value: int, chance: int) -> bool:
	return Content.draw_crit(count,seed_value,chance)
static func around(places: Array[Vector2], health: Array[float], index: int, most: int) -> Array[int]:
	return Content.around(places,health,index,most)

extends RefCounted
## Legacy metadata facade for Mining content.
const Content=preload("res://content/mining_upgrades.gd")
const Materials=Content.Materials
const UpgradeBalance=Content.UpgradeBalance
const MENUS=Content.MENUS
static func cost(id: String, level: int) -> Dictionary:
	return Content.cost(id,level)
static func unlock_level(id: String) -> int:
	return Content.unlock_level(id)
static func next_unlock(player_level: int) -> String:
	return Content.next_unlock(player_level)
static func cap(id: String, deepest: int, extra: int = 0) -> int:
	return Content.cap(id,deepest,extra)
static func plan(id: String, level: int, deepest: int, stock: Array[int], limit: int, extra: int = 0) -> Dictionary:
	return Content.plan(id,level,deepest,stock,limit,extra)

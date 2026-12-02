extends RefCounted
# Automatons mine on their own and bring back Cogs, which pay for more automatons,
# their upgrades and their shells. The first one is free, because only automatons
# earn Cogs. Reforge keeps all of this, unless the balance setting resets the
# upgrade levels. The numbers are in content/balance/automata.gd.
const AutomataBalance = preload("res://content/balance/automata.gd")
const MAX_COUNT: int = 4
const REACH_RADIUS: float = 1.5 # Logical rock spacings; includes diagonals, not remote rocks.
const SHELLS: Dictionary = {
	"breaker": {"title": "Breaker"},
	"hauler": {"title": "Hauler"},
	"scholar": {"title": "Scholar"},
	"tinker": {"title": "Tinker"},
}
const LIMIT: int = 9223372036854775807

static func rock_point(index: int) -> Vector2:
	return Vector2(index % 5, index / 5)


static func route_point(route: Dictionary, ahead: float = 0.0) -> Vector2:
	var from := Vector2(route.origin[0],route.origin[1])
	if route.target < 0:
		return from
	var fraction := 1.0 if route.total == 0 else clampf(1.0 - maxf(0.0,route.left-ahead)/route.total,0.0,1.0)
	return from.lerp(rock_point(route.target),fraction)


static func shell_effect(id: String) -> String:
	match id:
		"breaker": return "hits %d%% harder" % (AutomataBalance.breaker_percent - 100)
		"hauler": return "%d%% more ore" % (AutomataBalance.hauler_percent - 100)
		"scholar": return "%d%% more XP" % (AutomataBalance.scholar_percent - 100)
		"tinker": return "%d%% more Cogs" % (AutomataBalance.tinker_percent - 100)
	return ""

# -1 when no more can be had.

static func rock_cogs(floor_number: int) -> int:
	return 1 + (floor_number - 1) / AutomataBalance.rock_cogs_floors

# Cogs for one rock on this floor, with `percent` from skills.

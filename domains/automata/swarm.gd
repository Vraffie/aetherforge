extends RefCounted
# Automatons mine on their own and bring back Cogs, which pay for more automatons,
# their upgrades and their shells. The first one is free, because only automatons
# earn Cogs. Reforge keeps all of this, unless the balance setting resets the
# upgrade levels. The numbers are in content/balance/automata.gd.
const AutomataBalance = preload("res://content/balance/automata.gd")
const RandomStream = preload("res://core/rng.gd")
const MAX_COUNT: int = 4
const REACH_RADIUS: float = 1.5 # Logical rock spacings; includes diagonals, not remote rocks.
const SHELLS: Dictionary = {
	"breaker": {"title": "Breaker"},
	"hauler": {"title": "Hauler"},
	"scholar": {"title": "Scholar"},
	"tinker": {"title": "Tinker"},
}
const LIMIT: int = 9223372036854775807

var cogs: int = 0
var cog_fraction: int = 0 # Hundredths of a Cog carried to the next rock.
var count: int = 0
var power: int = 0
var speed: int = 0
var reach: int = 0
var shells: Array[String] = [] # Bought shells.
var worn: Array[String] = [] # One entry per automaton: a shell id, or "".
var ticks: int = 0 # Counts up to the next swing.
# For the cave view only, never saved: the rocks each automaton hit last.
var targets: Array = []
var swings: int = 0
# Routes use a logical five-column floor, independent of screen pixels. The view
# maps these coordinates to its own rock positions. All work state is saved.
var work_floor: int = 0
var target_state: int = 0
var routes: Array[Dictionary] = []

static func rock_point(index: int) -> Vector2:
	return Vector2(index % 5, index / 5)

static func route_point(route: Dictionary, ahead: float = 0.0) -> Vector2:
	var from := Vector2(route.origin[0],route.origin[1])
	if route.target < 0:
		return from
	var fraction := 1.0 if route.total == 0 else clampf(1.0 - maxf(0.0,route.left-ahead)/route.total,0.0,1.0)
	return from.lerp(rock_point(route.target),fraction)

func reset_work() -> void:
	routes.clear()
	work_floor = 0
	targets.clear()

func prepare_floor(floor_number: int) -> void:
	if work_floor != floor_number:
		reset_work()
		work_floor = floor_number
	while routes.size() < count:
		var unit := routes.size()
		routes.append({"target":-1,"origin":[1.5+unit*0.35,4.4],"left":0,"total":0,"wait":0})
	while targets.size() < count:
		targets.append([])

func _choose(unit: int, nodes: Array[float], seed_value: int) -> bool:
	var alive: Array[int] = []
	var free: Array[int] = []
	for index in range(nodes.size()):
		if nodes[index] <= 0:
			continue
		alive.append(index)
		var reserved := false
		for other in range(routes.size()):
			if other != unit and routes[other].target == index:
				reserved = true
		if not reserved:
			free.append(index)
	if alive.is_empty():
		return false
	var choices := free if not free.is_empty() else alive
	var rng := RandomStream.new()
	rng.restore(target_state if target_state > 0 else (seed_value % (RandomStream.MODULUS-1))+1)
	var target: int = choices[rng.below(choices.size())]
	target_state = rng.state
	var from := route_point(routes[unit])
	var total := maxi(1,int(ceil(from.distance_to(rock_point(target))*AutomataBalance.walk_ticks_per_cell)))
	routes[unit] = {"target":target,"origin":[from.x,from.y],"left":total,"total":total,"wait":0}
	targets[unit] = []
	return true

# Returns a rock to strike only after arrival and the mining wind-up. A dead
# destination is replaced from the current position, never from the old target.
func work(unit: int, nodes: Array[float], seed_value: int, interval: int, effort: int) -> int:
	var route: Dictionary = routes[unit]
	if route.target < 0 or nodes[route.target] <= 0:
		if not _choose(unit,nodes,seed_value):
			return -1
		route = routes[unit]
	if route.left > 0:
		route.left = maxi(0,route.left-1)
		return -1
	route.wait += effort
	if route.wait < interval:
		return -1
	route.wait = 0
	return route.target

func encode_work() -> Dictionary:
	return {"floor":work_floor,"rng":target_state,"routes":routes}

# Optional extension: malformed route data resets movement only, never ownership.
func restore_work(value: Variant, max_floor: int, node_count: int) -> void:
	if not value is Dictionary or not _whole(value.get("floor"),0,max_floor) or not _whole(value.get("rng"),0,RandomStream.MODULUS-1):
		return
	var saved: Variant = value.get("routes")
	if not saved is Array or saved.size() > count or saved.size() > MAX_COUNT:
		return
	var restored: Array[Dictionary] = []
	for route in saved:
		if not route is Dictionary or not _whole(route.get("target"),-1,node_count-1) or not _whole(route.get("total"),0,60000) or not _whole(route.get("left"),0,route.total) or not _whole(route.get("wait"),0,60000):
			return
		var origin: Variant = route.get("origin")
		if not origin is Array or origin.size()!=2:
			return
		for axis in range(2):
			if not (origin[axis] is int or origin[axis] is float) or not is_finite(origin[axis]) or origin[axis]<0 or origin[axis]>(4.0 if axis==0 else 5.0):
				return
		restored.append({"target":int(route.target),"origin":[float(origin[0]),float(origin[1])],"left":int(route.left),"total":int(route.total),"wait":int(route.wait)})
	work_floor = int(value.floor)
	target_state = int(value.rng)
	routes = restored

static func _whole(value: Variant, low: int, high: int) -> bool:
	return (value is int or value is float) and is_finite(value) and value==floor(value) and value>=low and value<=high

func level(id: String) -> int:
	return {"power": power, "speed": speed, "reach": reach}[id]

# For a Reforge, when the balance setting asks for it.
func reset_levels() -> void:
	power = 0
	speed = 0
	reach = 0

# What a shell does, in words, from the balance numbers.
static func shell_effect(id: String) -> String:
	match id:
		"breaker": return "hits %d%% harder" % (AutomataBalance.breaker_percent - 100)
		"hauler": return "%d%% more ore" % (AutomataBalance.hauler_percent - 100)
		"scholar": return "%d%% more XP" % (AutomataBalance.scholar_percent - 100)
		"tinker": return "%d%% more Cogs" % (AutomataBalance.tinker_percent - 100)
	return ""

# -1 when no more can be had.
func automaton_price() -> int:
	return AutomataBalance.count_prices[count] if count < MAX_COUNT else -1

func upgrade_price(id: String) -> int:
	if not AutomataBalance.tracks.has(id) or level(id) >= AutomataBalance.tracks[id].max:
		return -1
	var prices := AutomataBalance.reach_prices if id == "reach" else AutomataBalance.track_prices
	return prices[mini(level(id), prices.size() - 1)]

func _pay(price: int) -> bool:
	if price < 0 or cogs < price:
		return false
	cogs -= price
	return true

func buy_automaton() -> bool:
	if not _pay(automaton_price()):
		return false
	count += 1
	worn.append("")
	return true

# Upgrades are shared by every automaton, so there must be one to upgrade.
func buy_upgrade(id: String) -> bool:
	if count == 0 or not _pay(upgrade_price(id)):
		return false
	set(id, level(id) + 1)
	return true

func buy_shell(id: String) -> bool:
	if count == 0 or not SHELLS.has(id) or shells.has(id) or not _pay(AutomataBalance.shell_price):
		return false
	shells.append(id)
	return true

# A shell is a single suit: putting it on one automaton takes it off any other.
# An empty id takes off whatever this automaton wears.
func wear(unit: int, id: String) -> bool:
	if unit < 0 or unit >= count or (id != "" and not shells.has(id)):
		return false
	if id != "":
		for other in range(count):
			if worn[other] == id:
				worn[other] = ""
	worn[unit] = id
	return true

func rocks_per_swing() -> int:
	return 1 + reach

func power_percent() -> int:
	return AutomataBalance.damage_percent + AutomataBalance.damage_step * power

# Cogs one rock on this floor is worth before any bonus.
static func rock_cogs(floor_number: int) -> int:
	return 1 + (floor_number - 1) / AutomataBalance.rock_cogs_floors

# Cogs for one rock on this floor, with `percent` from skills.
func earn(floor_number: int, percent: int) -> void:
	var total := rock_cogs(floor_number) * percent + cog_fraction
	cogs += mini(total / 100, LIMIT - cogs)
	cog_fraction = total % 100

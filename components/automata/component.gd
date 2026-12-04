extends RefCounted
# Automatons mine on their own and bring back Cogs, which pay for more automatons,
# their upgrades and their shells. The first one is free, because only automatons
# earn Cogs. Reforge keeps all of this, unless the balance setting resets the
# upgrade levels. The numbers are in content/balance/automata.gd.
const AutomataBalance = preload("res://content/balance/automata.gd")
const Content=preload("res://content/automata.gd")
const Mine=preload("res://content/mine.gd")
const Saved=preload("res://core/saved.gd")
const RandomStream = preload("res://core/rng.gd")
const MAX_COUNT=Content.MAX_COUNT
const REACH_RADIUS=Content.REACH_RADIUS
const SHELLS=Content.SHELLS
const LIMIT=Content.LIMIT

var _cogs: int = 0
var _cog_fraction: int = 0 # Hundredths of a Cog carried to the next rock.
var _count: int = 0
var _power: int = 0
var _speed: int = 0
var _reach: int = 0
var _shells: Array[String] = [] # Bought shells.
var _worn: Array[String] = [] # One entry per automaton: a shell id, or "".
var _ticks: int = 0 # Counts up to the next swing.
# For the cave view only, never saved: the rocks each automaton hit last.
var _targets: Array = []
var _swings: int = 0
# Routes use a logical five-column floor, independent of screen pixels. The view
# maps these coordinates to its own rock positions. All work state is saved.
var _work_floor: int = 0
var _target_state: int = 0
var _routes: Array[Dictionary] = []

func reset_work() -> void:
	_routes.clear()
	_work_floor = 0
	_targets.clear()

func prepare_floor(floor_number: int) -> void:
	if _work_floor != floor_number:
		reset_work()
		_work_floor = floor_number
	while _routes.size() < _count:
		var unit := _routes.size()
		_routes.append({"target":-1,"origin":[1.5+unit*0.35,4.4],"left":0,"total":0,"wait":0})
	while _targets.size() < _count:
		_targets.append([])

func _choose(unit: int, nodes: Array[float], seed_value: int) -> bool:
	var alive: Array[int] = []
	var free: Array[int] = []
	var first := Mine.face_start(nodes)
	for index in range(first, mini(nodes.size(), first + Mine.face_count)):
		if nodes[index] <= 0:
			continue
		alive.append(index)
		var reserved := false
		for other in range(_routes.size()):
			if other != unit and _routes[other].target == index:
				reserved = true
		if not reserved:
			free.append(index)
	if alive.is_empty():
		return false
	var choices := free if not free.is_empty() else alive
	var rng := RandomStream.new()
	rng.restore(_target_state if _target_state > 0 else (seed_value % (RandomStream.MODULUS-1))+1)
	var target: int = choices[rng.below(choices.size())]
	_target_state = rng.state
	var from := Content.route_point(_routes[unit])
	var total := maxi(1,int(ceil(from.distance_to(Content.rock_point(target))*AutomataBalance.walk_ticks_per_cell)))
	_routes[unit] = {"target":target,"origin":[from.x,from.y],"left":total,"total":total,"wait":0}
	_targets[unit] = []
	return true

# Returns a rock to strike only after arrival and the mining wind-up. A dead
# destination is replaced from the current position, never from the old target.
func work(unit: int, nodes: Array[float], seed_value: int, interval: int, effort: int) -> int:
	if unit<0 or unit>=_routes.size() or nodes.is_empty():return -1
	var route: Dictionary = _routes[unit]
	if route.target>=nodes.size():return -1
	var first := Mine.face_start(nodes)
	if route.target < first or route.target >= first + Mine.face_count or nodes[route.target] <= 0:
		if not _choose(unit,nodes,seed_value):
			return -1
		route = _routes[unit]
	if route.left > 0:
		route.left = maxi(0,route.left-1)
		return -1
	route.wait += effort
	if route.wait < interval:
		return -1
	route.wait = 0
	return route.target

func encode_work() -> Dictionary:
	return {"floor":_work_floor,"rng":_target_state,"routes":_routes.duplicate(true)}

# Optional extension: malformed route data resets movement only, never ownership.
func restore_work(value: Variant, max_floor: int, node_count: int) -> void:
	if not value is Dictionary or not _whole(value.get("floor"),0,max_floor) or not _whole(value.get("rng"),0,RandomStream.MODULUS-1):
		return
	var saved: Variant = value.get("routes")
	if not saved is Array or saved.size() > _count or saved.size() > MAX_COUNT:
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
	_work_floor = int(value.floor)
	_target_state = int(value.rng)
	_routes = restored

static func _whole(value: Variant, low: int, high: int) -> bool:
	return (value is int or value is float) and is_finite(value) and value==floor(value) and value>=low and value<=high

func level(id: String) -> int:
	return {"power": _power, "speed": _speed, "reach": _reach}[id]

# For a Reforge, when the balance setting asks for it.
func reset_levels() -> void:
	_power = 0
	_speed = 0
	_reach = 0

# What a shell does, in words, from the balance numbers.
func automaton_price() -> int:
	return AutomataBalance.count_prices[_count] if _count < MAX_COUNT else -1

func upgrade_price(id: String) -> int:
	if not AutomataBalance.tracks.has(id) or level(id) >= AutomataBalance.tracks[id].max:
		return -1
	var prices := AutomataBalance.reach_prices if id == "reach" else AutomataBalance.track_prices
	return prices[mini(level(id), prices.size() - 1)]

func _pay(price: int) -> bool:
	if price < 0 or _cogs < price:
		return false
	_cogs -= price
	return true

func buy_automaton() -> bool:
	if not _pay(automaton_price()):
		return false
	_count += 1
	_worn.append("")
	return true

# Upgrades are shared by every automaton, so there must be one to upgrade.
func buy_upgrade(id: String) -> bool:
	if _count == 0 or not _pay(upgrade_price(id)):
		return false
	set("_"+id, level(id) + 1)
	return true

func buy_shell(id: String) -> bool:
	if _count == 0 or not SHELLS.has(id) or _shells.has(id) or not _pay(AutomataBalance.shell_price):
		return false
	_shells.append(id)
	return true

# A shell is a single suit: putting it on one automaton takes it off any other.
# An empty id takes off whatever this automaton wears.
func wear(unit: int, id: String) -> bool:
	if unit < 0 or unit >= _count or (id != "" and not _shells.has(id)):
		return false
	if id != "":
		for other in range(_count):
			if _worn[other] == id:
				_worn[other] = ""
	_worn[unit] = id
	return true

func rocks_per_swing() -> int:
	return 1 + _reach

func power_percent() -> int:
	return AutomataBalance.damage_percent + AutomataBalance.damage_step * _power

# Cogs one rock on this floor is worth before any bonus.
func earn(floor_number: int, percent: int) -> void:
	var total := Content.rock_cogs(floor_number) * percent + _cog_fraction
	_cogs += mini(total / 100, LIMIT - _cogs)
	_cog_fraction = total % 100

func cogs()->int:return _cogs

func cog_fraction()->int:return _cog_fraction

func count()->int:return _count

func power()->int:return _power

func speed()->int:return _speed

func reach()->int:return _reach

func shells()->Array[String]:return _shells.duplicate()

func worn()->Array[String]:return _worn.duplicate()

func ticks()->int:return _ticks

func targets()->Array:return _targets.duplicate(true)

func swings()->int:return _swings

func work_floor()->int:return _work_floor

func target_state()->int:return _target_state

func routes()->Array[Dictionary]:return _routes.duplicate(true)

func credit_cogs(amount:int)->void:
	_cogs+=mini(amount,LIMIT-_cogs)
# Whole-amount payment and refund room for shared recipe inputs; same stock as the shells' prices.
func spend_cogs(amount:int)->bool:return _pay(amount)
func cogs_room()->int:return LIMIT-_cogs
func advance_clock(effort:int,interval:int)->void:
	_ticks=(_ticks+effort)%interval
func record_hits(unit:int,hit:Array)->void:
	if unit<0 or unit>=_targets.size():return
	_targets[unit]=hit.duplicate(true)
	_swings+=1
func encode()->Dictionary:
	return {"cogs":str(_cogs),"fraction":_cog_fraction,"count":_count,"power":_power,"speed":_speed,"reach":_reach,"shells":shells(),"worn":worn(),"ticks":_ticks,"work":encode_work()}
static func _counter(value:Variant)->bool:
	return value is String and value.is_valid_int() and value.to_int()>=0 and str(value.to_int())==value
func restore(saved:Variant,max_floor:int,node_count:int)->bool:
	if not saved is Dictionary or not _counter(saved.get("cogs")) or not Saved.whole(saved.get("fraction"),0,99) or not Saved.level(saved.get("count")):
		return false
	var ticks := Saved.cut(saved.get("ticks"),0,AutomataBalance.swing_ticks-1)
	if ticks < 0:
		return false
	for id in AutomataBalance.tracks:
		if not Saved.level(saved.get(id)):
			return false
	var shells: Variant = saved.get("shells")
	var worn: Variant = saved.get("worn")
	if not shells is Array or not worn is Array or worn.size() != int(saved.count):
		return false
	var owned: Dictionary = {}
	for id in shells:
		if typeof(id) != TYPE_STRING or not SHELLS.has(id) or owned.has(id):
			return false
		owned[id] = false # Not worn yet.
	for id in worn:
		if typeof(id) != TYPE_STRING or (id != "" and owned.get(id, true)):
			return false
		if id != "":
			owned[id] = true
	# Upgrades and shells need an automaton.
	if int(saved.count) == 0 and (not shells.is_empty() or int(saved.power)+int(saved.speed)+int(saved.reach) > 0):
		return false
	_cogs = int(saved.cogs)
	_cog_fraction = int(saved.fraction)
	_count = int(saved.count)
	_power = int(saved.power)
	_speed = int(saved.speed)
	_reach = int(saved.reach)
	_ticks = ticks
	_shells.assign(shells)
	_worn.assign(worn)
	restore_work(saved.get("work"),max_floor,node_count)
	return true

func unlocked(pickaxe_damage:int=0,reforges:int=0)->bool:return pickaxe_damage>1 or reforges>0 or _count>0
func reforge_policy()->String:return "kept; upgrade levels follow existing balance reset setting"

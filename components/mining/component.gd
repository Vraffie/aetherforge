extends RefCounted
const Materials = preload("res://content/materials.gd")
const Content=preload("res://content/mine.gd")
const Upgrades=preload("res://content/mining_upgrades.gd")
const Swing=preload("res://content/mining_swing.gd")
const UpgradeBalance=preload("res://content/balance/upgrades.gd")
const Large=preload("res://core/large.gd")
const Saved=preload("res://core/saved.gd")
const Context=preload("res://contracts/mining_context.gd")
const MineBalance = preload("res://content/balance/mine.gd")
const NODE_COUNT: int = MineBalance.ROCKS_PER_SCREEN
# The mine's last floor. Where the dig stops for now is the ceiling the session sets.
const MAX_FLOOR: int = preload("res://content/region_gates.gd").LAST_FLOOR
var _floor_number: int = 1
var _deepest: int = 1 # Highest floor reached; any floor up to it can be revisited.
var _repeating: bool = false # Stay on this floor instead of moving deeper.
var _ceiling: int = MineBalance.MAX_FLOOR # Set by the session: an unbeaten guardian's floor or the end of the open regions.
var _ores: Array[int] = [] # Raw ore held, one count per material.
var _ore_percent: int = 100 # Bonus from upgrades; set by the session.
var _ore_fraction: int = 0 # Hundredths of ore carried to the next rock.
var _nodes: Array[float] = [] # Health left on each rock, always a whole number.

func _init() -> void:
	_ores.resize(Materials.BARS)
	_ores.fill(0)
	_reset_nodes()

func _reset_nodes() -> void:
	_nodes.resize(NODE_COUNT)
	_nodes.fill(node_health())

func node_health() -> float:
	return health_for(_floor_number)

# Candidate curve from docs/GAME_DESIGN.md; its numbers are in content/balance.
static func base_health_for(value: int) -> float:
	return Content.base_health_for(value)
static func health_for(value: int) -> float:
	return Content.health_for(value)
func tier() -> int:
	return Materials.tier_of(_floor_number)

# What the next rock pays, including the carried fraction. `bonus` is a percentage
# for whoever breaks it.
func next_payout(bonus: int = 100) -> int:
	return (_ore_percent * bonus / 100 + _ore_fraction) / 100

# False also for a hit too small to change the health left, which is no damage.
func strike(index: int, amount: float = 1.0, bonus: int = 100) -> bool:
	if index < 0 or index >= _nodes.size() or amount <= 0 or _nodes[index] <= 0:
		return false
	if amount >= _nodes[index] and _ores[tier()] > 9223372036854775807 - next_payout(bonus):
		return false
	var left := maxf(0.0, _nodes[index] - amount)
	if left == _nodes[index]:
		return false
	_nodes[index] = left
	if _nodes[index] == 0:
		var total := _ore_percent * bonus / 100 + _ore_fraction
		_ores[tier()] += total / 100
		_ore_fraction = total % 100
	return true

func cleared() -> bool:
	return not _nodes.any(func(hp: float) -> bool: return hp > 0)

# Open without clearing when the next floor has been reached before.
func can_descend() -> bool:
	return _floor_number < MAX_FLOOR and (_floor_number < _deepest or (_floor_number < _ceiling and cleared()))

func next_floor() -> bool:
	if not can_descend():
		return false
	_floor_number += 1
	_deepest = maxi(_deepest, _floor_number)
	_reset_nodes()
	return true

# Going back is meant for staying there, so it turns repeating on.
func previous_floor() -> bool:
	if _floor_number <= 1:
		return false
	_floor_number -= 1
	_repeating = true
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
	if _repeating or not can_descend():
		return repeat_floor()
	return next_floor()

func reset_trial_nodes() -> bool:
	_nodes.fill(node_health())
	return true

func level(id: String) -> int:
	return _damage if id == "pickaxe" else _levels[id]

func cap(context:Context,id: String) -> int:
	# Drill speed only changes automatic mining, so it waits for that research.
	if id == "drill" and not _automation_unlocked:
		return 0
	# Levels already owned keep working below the player level; no more are sold.
	if context.number("player_level") < Upgrades.unlock_level(id):
		return 0
	return Upgrades.cap(id, _deepest, context.number("extra_cap"))

func plan(context:Context,id: String, limit: int = 1) -> Dictionary:
	if context.stock().size()<Materials.ITEMS:return {"count":0,"cost":{}}
	var allowed := clampi(cap(context,id) - level(id), 0, maxi(0, limit))
	return Upgrades.plan(id, level(id), _deepest, context.stock(), allowed, context.number("extra_cap"))

func buy(context:Context,id: String, limit: int = 1) -> int:
	if not context.purchase_ready():return 0
	if not UpgradeBalance.tracks.has(id):
		return 0
	var deal := plan(context,id, limit)
	if deal.count > 0:
		var costs:Array=[]
		for item in deal.cost:costs.append([item,deal.cost[item]])
		if not context.pay(costs):return 0
		if id == "pickaxe":
			_damage += deal.count
		else:
			_levels[id] += deal.count
		context.changed()
	return deal.count

# The simulation clock: every tick ever run, and the part of it that was credited
# for time away. It only counts up and never follows the device clock.

func unlock_automation(context:Context) -> bool:
	if _automation_unlocked or context.number("marks") < Content.AUTO_MARKS:
		return false
	if not context.take_marks(Content.AUTO_MARKS):return false
	_automation_unlocked = true
	return true

func strike_damage(context:Context) -> float:
	return strike_damage_at(context,_damage)

# Pure preview shared by gameplay and UI; never changes the session.

func strike_damage_at(context:Context,pickaxe_level: int) -> float:
	# Rounded up, so the first workshop level always adds something.
	var base: int = pickaxe_level + context.number("sharp") + context.number("keen") + context.number("spark") + context.number("quiet_damage")
	var vein: int = context.number("motherlode_damage",100)
	var factors: int = (100 + 10 * _levels.edge) * context.number("maul",100) * vein * context.number("research_damage",100)
	var dealt :=  Large.up(base, factors, 100000000)
	# Applied last, on the finished number, so the factors above stay a small whole number.
	dealt = Large.up(dealt, 100 + context.number("venture_damage"))
	dealt = Large.up(dealt, 100 + context.number("farm_damage"))
	dealt = Large.up(dealt, 100 + context.number("market_damage"))
	dealt = Large.up(dealt, 100 + context.number("lode_edge"))
	return context.restrict(Large.up(dealt, 100 + context.number("vein_damage")))

func respawn_delay(context:Context) -> int:
	var ticks: int = MineBalance.respawn_ticks * (100 - context.number("pulse")) / 100
	# Never zero, even for an owned level above today's top.
	return maxi(1, ticks / context.number("quiet_divisor",1))

func strike_interval() -> int:
	return maxi(MineBalance.strike_ticks_min, MineBalance.strike_ticks - _levels.drill)

# One swing of the pickaxe at a rock. `near` are the rocks beside it, nearest
# first: a wide swing also hits as many as its level allows, just as hard. The
# swing may be critical, by the pickaxe's own chance or a provision's, or both.
# A provision may also let it reach more rocks: the next ones still standing after
# this one take half.

func pick_strike(context:Context,index: int, near: Array = []) -> bool:
	if not context.ready():return false
	if index < 0 or index >= _nodes.size() or _nodes[index] <= 0:
		return false
	var amount := strike_damage(context)
	if Swing.draw_crit(_crit, context.number("seed"), Swing.crit_chance(_levels.aim)):
		amount = Large.down(amount, Swing.crit_force(_levels.impact))
	if context.roll("crit"):
		amount = Large.down(amount, Content.FARM_CRIT_PERCENT)
	if not _hit(context,index, amount):
		return false
	var struck: Array[int] = [index]
	for other in near:
		if struck.size() > _levels.sweep:
			break
		if other is int and other >= 0 and other < _nodes.size() and not other in struck and _nodes[other] > 0:
			_hit(context,other, amount)
			struck.append(other)
	var more: int = context.number("reach")
	var size: int = _nodes.size()
	for step in range(1, size):
		if more <= 0:
			break
		var other: int = (index + step) % size
		if not other in struck and _nodes[other] > 0:
			_hit(context,other, maxf(1.0, floor(amount / 2.0)))
			more -= 1
	return true

# One hit from the pickaxe or an automaton. A broken rock counts for the chests
# and has its chance of a geode.

func _hit(context:Context,index: int, amount: float, ore_bonus: int = 100, xp_bonus: int = 100) -> bool:
	if not context.ready():return false
	var tier: int = tier()
	var ore_before: int = _ores[tier]
	# Farm actions stay live through the context.
	if index >= 0 and index < _nodes.size() and _nodes[index] > 0:
		if amount >= _nodes[index] and context.roll("rich"):
			ore_bonus *= 3
		ore_bonus = ore_bonus * context.ore_percent(_floor_number) / 100
	if not strike(index, amount, ore_bonus):
		return false
	if _ores[tier] > ore_before:
		context.notify("rock",{"index":index,"tier":tier,"ore":_ores[tier]-ore_before,"xp_bonus":xp_bonus,"study":_levels.study})
	return true

var _damage:int=1
var _levels:Dictionary={"drill":0,"swing":0,"sweep":0,"aim":0,"impact":0,"prospect":0,"study":0,"grease":0,"salvage":0,"edge":0,"seams":0,"bellows":0}
var _crit:Dictionary={"rolls":0,"dry":0}
var _automation_unlocked:bool=false
var _auto_enabled:bool=false
var _auto_ticks:int=0
var _respawn_ticks:int=0
# Emberdeep's Scald: rocks broken toward the next vent, and ticks left of a vent's pause.
var _scald_rocks:int=0
var _scald_ticks:int=0

func floor_number()->int:return _floor_number

func deepest()->int:return _deepest

func repeating()->bool:return _repeating

func ceiling()->int:return _ceiling

func ore_percent()->int:return _ore_percent

func ore_fraction()->int:return _ore_fraction

func damage()->int:return _damage

func automation_unlocked()->bool:return _automation_unlocked

func auto_enabled()->bool:return _auto_enabled

func auto_ticks()->int:return _auto_ticks

func respawn_ticks()->int:return _respawn_ticks

func ores()->Array[int]:return _ores.duplicate(true)

func nodes()->Array[float]:return _nodes.duplicate(true)

func levels()->Dictionary:return _levels.duplicate(true)

func crit()->Dictionary:return _crit.duplicate(true)

func configure_ceiling(value:int)->void:_ceiling=value
func configure_ore_percent(value:int)->void:_ore_percent=value
func set_repeat(on:bool)->bool:
	_repeating=on
	return true
func set_auto(on:bool)->bool:
	_auto_enabled=on
	return true
func hit(context:Context,index:int,amount:float,ore_bonus:int=100,xp_bonus:int=100)->bool:
	return _hit(context,index,amount,ore_bonus,xp_bonus)
func credit_ore(tier_number:int,amount:int)->int:
	if tier_number<0 or tier_number>=_ores.size() or amount<0:return 0
	var paid:int=mini(amount,Content.LIMIT-_ores[tier_number])
	_ores[tier_number]+=paid
	return paid
# How much more of this tier fits before credit_ore would clamp; 0 for no such tier.
func ore_room(tier_number:int)->int:
	return Content.LIMIT-_ores[tier_number] if tier_number>=0 and tier_number<_ores.size() else 0
func _ore_costs(costs:Array)->Dictionary:
	var total:Dictionary={}
	for row in costs:
		if not row is Array or row.size()!=2 or not row[0] is int or not row[1] is int:return {"valid":false}
		var item:int=row[0]
		var amount:int=row[1]
		if item<0 or item>=_ores.size() or amount<0 or amount>Content.LIMIT-total.get(item,0):return {"valid":false}
		total[item]=total.get(item,0)+amount
	for item in total:
		if _ores[item]<total[item]:return {"valid":false}
	return {"valid":true,"costs":total}
func can_take_ores(costs:Array)->bool:return _ore_costs(costs).valid
func take_ores(costs:Array)->bool:
	var checked:Dictionary=_ore_costs(costs)
	if not checked.valid:return false
	for item in checked.costs:_ores[item]-=checked.costs[item]
	return true
func advance_refill(context:Context)->void:
	if not context.ready():return
	if cleared():
		_respawn_ticks+=1
		if _respawn_ticks>=respawn_delay(context):
			_respawn_ticks=0
			if respawn():context.notify("respawn",{})
	else:_respawn_ticks=0
# The same as `advance_refill` called `ticks` times, without the calls that
# only count the wait.
func skip_refill(context:Context,ticks:int)->void:
	if not context.ready():return
	while ticks>0:
		if not cleared():
			_respawn_ticks=0
			return
		var wait:int=maxi(0,respawn_delay(context)-1-_respawn_ticks)
		if ticks<=wait:
			_respawn_ticks+=ticks
			return
		_respawn_ticks+=wait
		ticks-=wait+1
		advance_refill(context)
func advance_auto(context:Context)->void:
	if not context.ready():return
	if _auto_enabled and _automation_unlocked and context.fact("auto_allowed")==true:
		_auto_ticks+=1+context.number("auto_extra")
		if _auto_ticks>=strike_interval():
			_auto_ticks=0
			for index in range(_nodes.size()):
				if _nodes[index]>0:
					pick_strike(context,index)
					break
func scald_rocks()->int:return _scald_rocks
func scald_ticks()->int:return _scald_ticks
# One rock broken on a floor that scalds; every `every`-th one starts a pause of `ticks`.
func scald_rock(every:int,ticks:int)->void:
	_scald_rocks+=1
	if _scald_rocks>=every:
		_scald_rocks=0
		_scald_ticks=ticks
# True while a vent pauses automatic mining; uses up one tick of the pause.
func scald_hold()->bool:
	if _scald_ticks<=0:return false
	_scald_ticks-=1
	return true
# These remain separate operations to preserve the original Reforge phase order.
func reset_grid()->void:
	_floor_number=1;_deepest=1;_repeating=false;_ceiling=MineBalance.MAX_FLOOR
	_ore_percent=100;_ore_fraction=0
	_ores.resize(Materials.BARS);_ores.fill(0)
	_reset_nodes()
func reset_damage(value:int)->void:_damage=value
func reset_respawn()->void:_respawn_ticks=0
func reset_auto_ticks()->void:_auto_ticks=0
func reset_scald()->void:
	_scald_rocks=0
	_scald_ticks=0
func reset_transient_levels()->void:
	for id in Content.RESET_LEVELS:_levels[id]=0
func unlocked()->bool:return true
func reforge_policy()->Dictionary:
	return {"reset":["grid","damage","respawn_ticks","auto_ticks","scald"],"reset_levels":Content.RESET_LEVELS.duplicate(),"kept":["crit","auto_enabled","automation_unlocked"],"kept_levels":["edge","seams","bellows"]}
func encode()->Dictionary:
	return {"crit":{"rolls":str(_crit.rolls),"dry":_crit.dry},"levels":_levels.merged({"feeder":0}),"automation_unlocked":_automation_unlocked,"damage":_damage,"auto":_auto_enabled,"auto_ticks":_auto_ticks,"ore_fraction":_ore_fraction,"floor":_floor_number,"nodes":_nodes.map(Large.to_text),"ores":_ores.map(func(value:int)->String:return str(value)),"deepest":_deepest,"repeat":_repeating,"respawn_ticks":_respawn_ticks}
# Restore fragments are invoked at the old aggregate codec points; validation and
# legacy order are kept even when the aggregate eventually rejects a later field.
static func decode_header(d:Dictionary,current:bool)->Dictionary:
	var floors:int=MAX_FLOOR if current else 10
	var auto_time:=Saved.cut(d.get("auto_ticks"),0,MineBalance.strike_ticks-1)
	var held:=Saved.level(d.get("damage"),1) if current else Saved.whole(d.get("damage"),1,20)
	if not Saved.whole(d.get("floor"),1,floors) or not held or auto_time<0 or typeof(d.get("auto"))!=TYPE_BOOL:return {"valid":false}
	var values:Variant=d.get("nodes")
	if not values is Array or values.size()!=20:return {"valid":false}
	var health:float=health_for(int(d.floor))
	var left:Array[float]=[]
	for hp in values:
		var value:float=-1.0
		if int(d.version)>=7:value=minf(Large.from_text(hp),health)
		elif Saved.whole(hp,0,Saved.HELD_MAX if current else 8+(int(d.floor)-1)*2):value=minf(float(int(hp)),health)
		if value<0:return {"valid":false}
		left.append(value)
	return {"valid":true,"floors":floors,"floor":int(d.floor),"nodes":left,"damage":int(d.damage),"auto_ticks":auto_time}
func restore_header(header:Dictionary)->void:
	_floor_number=header.floor
	_nodes.assign(header.nodes)
func restore_ores(saved:Variant)->bool:
	if not saved is Array or saved.size()!=_ores.size():return false
	for i in range(_ores.size()):
		if not _counter(saved[i]):return false
		_ores[i]=saved[i].to_int()
	return true
static func _counter(value:Variant)->bool:
	return value is String and value.is_valid_int() and value.to_int()>=0 and str(value.to_int())==value
func restore_automation(value:bool)->void:_automation_unlocked=value
func restore_auto(value:bool,ticks:int)->void:
	_auto_enabled=value and _automation_unlocked
	_auto_ticks=ticks
func restore_respawn(value:Variant,delay:int)->bool:
	var ticks:=Saved.cut(value,0,delay-1)
	if ticks<0:return false
	_respawn_ticks=ticks
	return true
func restore_depth(d:Dictionary,floors:int)->bool:
	if d.has("deepest") and not Saved.whole(d.deepest,int(d.floor),floors):return false
	_deepest=int(d.get("deepest",d.floor))
	if typeof(d.get("repeat",false))!=TYPE_BOOL:return false
	_repeating=d.get("repeat",false)
	return true
func restore_levels(d:Dictionary)->bool:
	var saved:Variant=d.get("levels")
	if not saved is Dictionary or not Saved.whole(d.get("ore_fraction"),0,99):return false
	for id in _levels:
		if not Saved.level(saved.get(id)):
			if id in Content.LATER_LEVELS:continue
			return false
		_levels[id]=int(saved[id])
	restore_crit(d.get("crit"))
	return true
func restore_ore_fraction(value:int)->void:_ore_fraction=value
func restore_crit(saved:Variant)->void:
	if not saved is Dictionary:return
	var drawn:Variant=saved.get("rolls")
	var dry:=Saved.cut(saved.get("dry"),0,Saved.LEVEL_MAX)
	if drawn is String and drawn.length()<=18 and drawn.is_valid_int() and drawn.to_int()>=0 and dry>=0:
		_crit={"rolls":drawn.to_int(),"dry":dry}

func restore(saved:Variant,context:Context,version:int=7)->bool:
	if not saved is Dictionary:return false
	var data:Dictionary=saved.duplicate(true)
	data.version=version
	var header:Dictionary=decode_header(data,version>=3)
	if not header.valid:return false
	restore_header(header)
	reset_damage(header.damage)
	if version>=4:
		if not restore_ores(data.get("ores")):return false
	else:
		if not _counter(data.get("ore")):return false
		credit_ore(0,data.ore.to_int())
	if version>=2:
		if typeof(data.get("automation_unlocked"))!=TYPE_BOOL:return false
		restore_automation(data.automation_unlocked)
	if version>=3:
		if not restore_levels(data):return false
		restore_ore_fraction(int(data.ore_fraction))
	if not restore_respawn(data.get("respawn_ticks",0),respawn_delay(context)) or not restore_depth(data,header.floors):return false
	restore_auto(data.auto,header.auto_ticks)
	return true
# Optional: saves from before Emberdeep's Scald, or with nothing pending, have no entry.
# The session saves it only when something is pending; a bad entry is refused here.
# Values past one vent (more rocks than lead to a vent, a longer pause) are cut to it.
func restore_scald(saved:Variant,most_rocks:int=999,most_ticks:int=9999)->bool:
	_scald_rocks=0
	_scald_ticks=0
	if saved==null:return true
	if not saved is Array or saved.size()!=2:return false
	var rocks:=Saved.cut(saved[0],0,most_rocks)
	var ticks:=Saved.cut(saved[1],0,most_ticks)
	if rocks<0 or ticks<0:return false
	_scald_rocks=rocks
	_scald_ticks=ticks
	return true

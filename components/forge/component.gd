extends RefCounted
const Materials = preload("res://content/materials.gd")
const ProgressionBalance = preload("res://content/balance/progression.gd")
const Content=preload("res://content/forge.gd")
const Saved=preload("res://core/saved.gd")
const LIMIT=Content.LIMIT
var _stock: Array[int] = [] # Finished bars and alloys, numbered as in Materials.
var _batch: Array[int] = [] # Bars in the running batch; their ore is already taken.
var _remaining: int = 0
var _duration: int = ProgressionBalance.refine_ticks
var _cost: int = ProgressionBalance.refine_cost # Ore per bar.

func _init() -> void:
	_stock.resize(Materials.ITEMS)
	_stock.fill(0)
	_batch.resize(Materials.BARS)
	_batch.fill(0)

func add(item: int, amount: int) -> void:
	_stock[item] += clampi(amount, 0, LIMIT - _stock[item])

func _bars_from(ores: Array[int], tier: int) -> int:
	return clampi(ores[tier] / _cost, 0, LIMIT - _stock[tier])

# How many bars a new batch from this ore would hold. One batch runs at a time.
func room(ores: Array[int]) -> int:
	if _remaining > 0 or ores.size()<Materials.BARS:
		return 0
	var total := 0
	for tier in range(Materials.BARS):
		total += mini(_bars_from(ores, tier), LIMIT - total)
	return total

# Starts one batch from every ore and takes the ore it uses out of `ores`.
# The whole batch finishes together, in the time of one bar.
func start(port)->int:
	if port==null:return 0
	var ores:Array[int]=port.snapshot()
	var total:=room(ores)
	if total>0:
		var made:Array[int]=[]
		var costs:Array=[]
		for tier in range(Materials.BARS):
			made.append(_bars_from(ores,tier))
			costs.append([tier,made[tier]*_cost])
		if not port.pay(costs):return 0
		_batch.assign(made)
		_remaining=_duration
	return total

func batch_size() -> int:
	var total := 0
	for amount in _batch:
		total += mini(amount, LIMIT - total)
	return total

func advance(ticks: int) -> bool:
	if ticks < 0:
		return false
	if _remaining > 0:
		_remaining -= mini(ticks, _remaining)
		if _remaining == 0:
			for tier in range(Materials.BARS):
				add(tier, _batch[tier])
				_batch[tier] = 0
	return true

# Public payment boundary for the existing Vein survey costs. No bar production.
func _stock_costs(costs: Array) -> Dictionary:
	var total: Dictionary={}
	for row in costs:
		if not row is Array or row.size()!=2 or not row[0] is int or not row[1] is int: return {"valid":false}
		var item: int=row[0]
		var amount: int=row[1]
		if item<0 or item>=_stock.size() or amount<0 or amount>LIMIT-total.get(item,0): return {"valid":false}
		total[item]=total.get(item,0)+amount
	return {"valid":true,"costs":total}
func can_take_stock(costs: Array) -> bool:
	var checked:=_stock_costs(costs)
	if not checked.valid: return false
	for item in checked.costs:
		if _stock[item]<checked.costs[item]: return false
	return true
func take_stock(costs: Array) -> bool:
	if not can_take_stock(costs): return false
	var checked:=_stock_costs(costs)
	for item in checked.costs: _stock[item]-=checked.costs[item]
	return true

func stock()->Array[int]:return _stock.duplicate()
func batch()->Array[int]:return _batch.duplicate()
func remaining()->int:return _remaining
func duration()->int:return _duration
func cost()->int:return _cost
func configure_duration(value:int)->bool:
	if value<1:return false
	_duration=value
	return true
func configure_cost(value:int)->bool:
	if value<1:return false
	_cost=value
	return true
func pending_room(item:int)->int:return LIMIT-_stock[item]-(_batch[item] if item<_batch.size() else 0)
func alloy_room(alloy:int)->int:
	var count:int=LIMIT-_stock[Materials.BARS+alloy]
	for part in Materials.ALLOYS[alloy].parts:count=mini(count,_stock[part])
	return count
func make_alloy(alloy:int,limit:int=1)->int:
	if alloy<0 or alloy>=Materials.ALLOYS.size():return 0
	var count:=clampi(alloy_room(alloy),0,maxi(0,limit))
	for part in Materials.ALLOYS[alloy].parts:_stock[part]-=count
	add(Materials.BARS+alloy,count)
	return count
func encode()->Dictionary:
	return {"stock":_stock.map(func(v):return str(v)),"batch":_batch.map(func(v):return str(v)),"remaining":_remaining}
static func _counter(value:Variant)->bool:
	return value is String and value.is_valid_int() and value.to_int()>=0 and str(value.to_int())==value
func restore(saved:Dictionary)->bool:
	var stock:Variant=saved.get("stock")
	var batch:Variant=saved.get("batch")
	var remaining:=Saved.cut(saved.get("remaining"),0,ProgressionBalance.refine_ticks)
	if remaining<0 or not stock is Array or stock.size()!=Materials.ITEMS or not batch is Array or batch.size()!=Materials.BARS:return false
	var held:Array[int]=[]
	var made:Array[int]=[]
	for amount in stock:
		if not _counter(amount):return false
		held.append(amount.to_int())
	var total:int=0
	for tier in range(batch.size()):
		if not _counter(batch[tier]):return false
		var amount:int=batch[tier].to_int()
		if amount>LIMIT-held[tier]:return false
		made.append(amount)
		total+=mini(amount,LIMIT-total)
	if (remaining>0)!=(total>0):return false
	_stock.assign(held)
	_batch.assign(made)
	_remaining=remaining
	return true
func restore_legacy(bars:Variant,queued:Variant,version:int,remaining:Variant)->bool:
	if not _counter(bars):return false
	var left:=Saved.cut(remaining,0,ProgressionBalance.refine_ticks)
	if left<0:return false
	var waiting:int=0
	if version==3:
		if not _counter(queued):return false
		waiting=queued.to_int()
	if left==0:
		if waiting!=0:return false
	elif waiting>=LIMIT-bars.to_int():return false
	var saved:Dictionary=encode()
	saved.stock[0]=bars
	saved.batch[0]=str(1+waiting) if left>0 else "0"
	saved.remaining=left
	return restore(saved)
func unlocked()->bool:return true
func reforge_policy()->String:return "reset"

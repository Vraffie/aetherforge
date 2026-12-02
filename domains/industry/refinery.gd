extends RefCounted
const Materials = preload("res://content/materials.gd")
const ProgressionBalance = preload("res://content/balance/progression.gd")
const LIMIT: int = 9223372036854775807
var stock: Array[int] = [] # Finished bars and alloys, numbered as in Materials.
var batch: Array[int] = [] # Bars in the running batch; their ore is already taken.
var remaining: int = 0
var duration: int = ProgressionBalance.refine_ticks
var cost: int = ProgressionBalance.refine_cost # Ore per bar.

func _init() -> void:
	stock.resize(Materials.ITEMS)
	stock.fill(0)
	batch.resize(Materials.BARS)
	batch.fill(0)

func add(item: int, amount: int) -> void:
	stock[item] += clampi(amount, 0, LIMIT - stock[item])

func _bars_from(ores: Array[int], tier: int) -> int:
	return clampi(ores[tier] / cost, 0, LIMIT - stock[tier])

# How many bars a new batch from this ore would hold. One batch runs at a time.
func room(ores: Array[int]) -> int:
	if remaining > 0:
		return 0
	var total := 0
	for tier in range(Materials.BARS):
		total += mini(_bars_from(ores, tier), LIMIT - total)
	return total

# Starts one batch from every ore and takes the ore it uses out of `ores`.
# The whole batch finishes together, in the time of one bar.
func start(ores: Array[int]) -> int:
	var total := room(ores)
	if total > 0:
		for tier in range(Materials.BARS):
			batch[tier] = _bars_from(ores, tier)
			ores[tier] -= batch[tier] * cost
		remaining = duration
	return total

func batch_size() -> int:
	var total := 0
	for amount in batch:
		total += mini(amount, LIMIT - total)
	return total

func advance(ticks: int) -> bool:
	if ticks < 0:
		return false
	if remaining > 0:
		remaining -= mini(ticks, remaining)
		if remaining == 0:
			for tier in range(Materials.BARS):
				add(tier, batch[tier])
				batch[tier] = 0
	return true

# Public payment boundary for the existing Vein survey costs. No bar production.
func _stock_costs(costs: Array) -> Dictionary:
	var total: Dictionary={}
	for row in costs:
		if not row is Array or row.size()!=2 or not row[0] is int or not row[1] is int: return {"valid":false}
		var item: int=row[0]
		var amount: int=row[1]
		if item<0 or item>=stock.size() or amount<0 or amount>LIMIT-total.get(item,0): return {"valid":false}
		total[item]=total.get(item,0)+amount
	return {"valid":true,"costs":total}
func can_take_stock(costs: Array) -> bool:
	var checked:=_stock_costs(costs)
	if not checked.valid: return false
	for item in checked.costs:
		if stock[item]<checked.costs[item]: return false
	return true
func take_stock(costs: Array) -> bool:
	if not can_take_stock(costs): return false
	var checked:=_stock_costs(costs)
	for item in checked.costs: stock[item]-=checked.costs[item]
	return true

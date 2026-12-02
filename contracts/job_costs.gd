extends RefCounted
## Adapter for the already-supported legacy job cost dictionary, not new recipes.
var _can_pay: Callable
var _pay: Callable
var _describe: Callable
func _init(check: Callable = Callable(), debit: Callable = Callable(), describe: Callable = Callable()) -> void:
	_can_pay=check
	_pay=debit
	_describe=describe
func can_pay(costs: Dictionary) -> bool:
	return _can_pay.is_valid() and _can_pay.call(costs.duplicate(true))==true
func pay(costs: Dictionary) -> bool:
	if not _pay.is_valid() or not can_pay(costs): return false
	return _pay.call(costs.duplicate(true))==true
func describe(costs: Dictionary) -> String:
	if _describe.is_valid(): return str(_describe.call(costs.duplicate(true)))
	var parts: Array[String]=[]
	for id in costs: parts.append("%s %s" % [str(costs[id]),id])
	return ", ".join(parts)

extends RefCounted
## Adapter for the legacy job cost dictionary and, through the shared resource ledger, a list
## of `{id, amount}` inputs. A cost is a Dictionary or an Array; anything else pays nothing.
var _can_pay: Callable
var _pay: Callable
var _describe: Callable
func _init(check: Callable = Callable(), debit: Callable = Callable(), describe: Callable = Callable()) -> void:
	_can_pay=check
	_pay=debit
	_describe=describe
func can_pay(costs: Variant) -> bool:
	if not (costs is Dictionary or costs is Array): return false
	return _can_pay.is_valid() and _can_pay.call(costs.duplicate(true))==true
func pay(costs: Variant) -> bool:
	if not _pay.is_valid() or not can_pay(costs): return false
	return _pay.call(costs.duplicate(true))==true
func describe(costs: Variant) -> String:
	if _describe.is_valid() and (costs is Dictionary or costs is Array): return str(_describe.call(costs.duplicate(true)))
	var parts: Array[String]=[]
	if costs is Dictionary:
		for id in costs: parts.append("%s %s" % [str(costs[id]),id])
	elif costs is Array:
		for row in costs: parts.append("%s %s" % [str(row.get("amount")) if row is Dictionary else "?",str(row.get("id")) if row is Dictionary else "?"])
	return ", ".join(parts)

extends RefCounted
## Public currency capability, without a balance map or owner implementation.
var _held: Callable
var _give: Callable
var _take: Callable
func _init(balance_query: Callable = Callable(), grant: Callable = Callable(), spend: Callable = Callable()) -> void:
	_held=balance_query
	_give=grant
	_take=spend
func held(currency: String) -> int:
	return int(_held.call(currency)) if _held.is_valid() else 0
func give(currency: String, amount: int) -> bool:
	if not _give.is_valid(): return false
	var result: Variant=_give.call(currency,amount)
	return result if result is bool else true
func take(currency: String, amount: int) -> bool:
	return _take.is_valid() and _take.call(currency,amount)==true

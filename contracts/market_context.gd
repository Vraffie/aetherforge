extends RefCounted
## Live ore/effect/floor facts, atomic ore debit and existing bar-payment port.
const Payment=preload("res://contracts/stock_payment.gd")
var bars: Payment
var _query: Callable
var _take_ore: Callable
func _init(query: Callable = Callable(), debit: Callable = Callable(), payment: Payment = null) -> void:
	_query=query
	_take_ore=debit
	bars=payment if payment!=null else Payment.new()
func value(key: String, tier: int = 0) -> int:
	return int(_query.call(key,tier)) if _query.is_valid() else 0
func take_ore(tier: int, amount: int) -> bool:
	return _take_ore.is_valid() and _take_ore.call(tier,amount)==true

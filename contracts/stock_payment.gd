extends RefCounted
## Narrow existing-stock payment port. No stocks or component objects exposed.
var _can_pay: Callable
var _pay: Callable
func _init(can_pay: Callable = Callable(), pay: Callable = Callable()) -> void:
	_can_pay=can_pay
	_pay=pay
func can_pay(costs: Array) -> bool:
	return _can_pay.is_valid() and _can_pay.call(costs.duplicate(true))==true
func pay(costs: Array) -> bool:
	return _pay.is_valid() and _pay.call(costs.duplicate(true))==true

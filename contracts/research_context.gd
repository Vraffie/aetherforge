extends RefCounted
## Existing project gate, epoch and synchronous bar/Marks payment/refund ties.
## Accepted preflight guarantees ordered refunds; refused debits mutate nothing.
var _gate: Callable
var _epoch: Callable
var _can_pay: Callable
var _pay: Callable
var _can_refund: Callable
var _refund: Callable
func _init(gate: Callable = Callable(), epoch: Callable = Callable(), check: Callable = Callable(), debit: Callable = Callable(), refundable: Callable = Callable(), refund: Callable = Callable()) -> void:
	_gate=gate
	_epoch=epoch
	_can_pay=check
	_pay=debit
	_can_refund=refundable
	_refund=refund
func has_epoch() -> bool:
	return _epoch.is_valid()
func epoch() -> int:
	return int(_epoch.call()) if _epoch.is_valid() else 0
func unlocked(id: String) -> bool:
	return _gate.is_valid() and _gate.call(id)==true
func can_pay(bars: Dictionary, marks: int) -> bool:
	return _can_pay.is_valid() and _can_pay.call(bars.duplicate(true),marks)==true
func pay(bars: Dictionary, marks: int) -> bool:
	return _pay.is_valid() and can_pay(bars,marks) and _pay.call(bars.duplicate(true),marks)==true
func can_refund(bars: Dictionary, marks: int) -> bool:
	return _can_refund.is_valid() and _refund.is_valid() and _can_refund.call(bars.duplicate(true),marks)==true
func refund(bars: Dictionary, marks: int) -> void:
	_refund.call(bars.duplicate(true),marks)

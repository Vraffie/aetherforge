extends RefCounted
## Read-only ore snapshot and atomic debit for a Forge action.
const Payment=preload("res://contracts/stock_payment.gd")
var _read:Callable
var _payment
func _init(read:Callable=Callable(),payment=null)->void:
	_read=read
	_payment=payment if payment!=null else Payment.new()
func snapshot()->Array[int]:
	var out:Array[int]=[]
	if _read.is_valid():
		var value:Variant=_read.call()
		if value is Array:out.assign(value)
	return out
func pay(costs:Array)->bool:return _payment.pay(costs)

extends RefCounted
## Live primitive Farm facts plus legacy payment, refund and provision actions.
## Accepted refund preflight guarantees synchronous grants; false actions mutate nothing.
const Costs=preload("res://contracts/job_costs.gd")
const Ledger=preload("res://contracts/resource_ledger.gd")
var costs: Costs
var ledger: Ledger # Shared stock lanes for recipes with `inputs`; empty when no composition gave any.
var _query: Callable
var _refund_ready: Callable
var _refund: Callable
var _operation: Callable
func _init(query: Callable = Callable(), payment: Costs = null, refundable: Callable = Callable(), refund: Callable = Callable(), operation: Callable = Callable(), stocks: Ledger = null) -> void:
	_query=query
	costs=payment if payment!=null else Costs.new()
	ledger=stocks if stocks!=null else Ledger.new()
	_refund_ready=refundable
	_refund=refund
	_operation=operation
func has_facts() -> bool:
	return _query.is_valid()
func value(key: String, id: String = "") -> int:
	return int(_query.call(key,id)) if _query.is_valid() else 0
func can_refund(cost: Dictionary, tier: int) -> bool:
	return cost.is_empty() or (_refund_ready.is_valid() and _refund.is_valid() and _refund_ready.call(cost.duplicate(true),tier)==true)
func refund(kind: String, amount: int, tier: int) -> void:
	_refund.call(kind,amount,tier)
func operation(kind: String, amount: int, apply: bool) -> bool:
	return _operation.is_valid() and _operation.call(kind,amount,apply)==true

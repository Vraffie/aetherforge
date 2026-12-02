extends RefCounted
## Live primitive job facts and existing payment/reward capabilities, never Session.
const Costs=preload("res://contracts/job_costs.gd")
const Rewards=preload("res://contracts/job_rewards.gd")
var _query: Callable
var costs: Costs
var rewards: Rewards
func _init(query: Callable = Callable(), payment: Costs = null, delivery: Rewards = null) -> void:
	_query=query
	costs=payment if payment!=null else Costs.new()
	rewards=delivery if delivery!=null else Rewards.new()
func value(key: String, id: String = "") -> int:
	return int(_query.call(key,id)) if _query.is_valid() else 0

extends RefCounted
## Live primitive observations and narrow actions; no Session or component objects.
const Metadata=preload("res://content/bastion.gd")
var _query:Callable
var _pay:Callable
var _credit:Callable
var _action:Callable
func _init(query:Callable=Callable(),pay:Callable=Callable(),credit:Callable=Callable(),action:Callable=Callable())->void:
	_query=query;_pay=pay;_credit=credit;_action=action
static func _fallback(key:String)->Variant:
	match key:
		"max_tier":return Metadata.OPEN_TIERS
		"raid_first":return Metadata.RAID_FIRST
		"raid_last":return Metadata.RAID_LAST
		"raid_elite":return Metadata.RAID_ELITE
		"perk_every":return Metadata.PERK_EVERY
		"shock_crowd":return Metadata.SHOCK_CROWD
		"threats":return Metadata.THREATS.duplicate(true)
		"best":return Metadata._no_best()
		"kit":return Metadata.NO_KIT.duplicate(true)
	return null
func value(key:String)->Variant:
	var out:Variant=_query.call(key) if _query.is_valid() else null
	if out==null:out=_fallback(key)
	return out.duplicate(true) if out is Dictionary or out is Array else out
func number(key:String)->int:
	var out:Variant=value(key)
	return int(out) if out is int or out is float else 0
func flag(key:String)->bool:return value(key)==true
func text(key:String)->String:
	var out:Variant=value(key)
	return out if out is String else ""
func list(key:String)->Array:
	var out:Variant=value(key)
	return out if out is Array else []
func map(key:String)->Dictionary:
	var out:Variant=value(key)
	return out if out is Dictionary else {}
func pay_marks(amount:int)->bool:return _pay.is_valid() and _pay.call(amount)==true
func ready_wave()->bool:return _credit.is_valid() and flag("wave_ready")
# Accepted readiness guarantees synchronous delivery, before subsequent notes.
func credit(amount:int,raid:bool)->void:
	if _credit.is_valid():_credit.call(amount,raid)
func action(op:String,id:String)->bool:return _action.is_valid() and _action.call(op,id)==true

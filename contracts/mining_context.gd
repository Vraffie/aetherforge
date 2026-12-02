extends RefCounted
## Live primitive effects/actions and atomic payment. Notifications are delivered
## synchronously before a later hit reads its effects.
var _query:Callable
var _roll:Callable
var _ore:Callable
var _notify:Callable
var _restrict:Callable
var _pay:Callable
var _marks:Callable
var _changed:Callable
func _init(query:Callable=Callable(),roll:Callable=Callable(),ore:Callable=Callable(),notify:Callable=Callable(),restrict_damage:Callable=Callable(),pay:Callable=Callable(),marks:Callable=Callable(),changed:Callable=Callable())->void:
	_query=query;_roll=roll;_ore=ore;_notify=notify;_restrict=restrict_damage;_pay=pay;_marks=marks;_changed=changed
func fact(key:String)->Variant:return _query.call(key) if _query.is_valid() else null
func number(key:String,fallback:int=0)->int:
	var out:Variant=fact(key)
	return int(out) if out is int or out is float else fallback
func ready()->bool:return _notify.is_valid() and fact("ready")==true
func purchase_ready()->bool:return ready() and _pay.is_valid() and _changed.is_valid()
func stock()->Array[int]:
	var out:Array[int]=[]
	var value:Variant=fact("stock")
	if value is Array:out.assign(value)
	return out
func pay(costs:Array)->bool:return _pay.is_valid() and _pay.call(costs)==true
func take_marks(amount:int)->bool:return _marks.is_valid() and _marks.call(amount)==true
func roll(kind:String)->bool:return _roll.is_valid() and _roll.call(kind)==true
func ore_percent(floor_number:int)->int:return _ore.call(floor_number) if _ore.is_valid() else 100
func notify(kind:String,event:Dictionary)->void:
	if _notify.is_valid():_notify.call(kind,event)
func restrict(amount:float)->float:return _restrict.call(amount) if _restrict.is_valid() else amount
func changed()->void:
	if _changed.is_valid():_changed.call()

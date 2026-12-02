extends RefCounted
## Live primitive facts and guaranteed synchronous effects/reset dispatch.
var _query:Callable
var _gate:Callable
var _changed:Callable
var _reset:Callable
var _bench:Callable
func _init(query:Callable=Callable(),gate:Callable=Callable(),changed:Callable=Callable(),reset:Callable=Callable(),bench:Callable=Callable())->void:
	_query=query;_gate=gate;_changed=changed;_reset=reset;_bench=bench
func value(key:String,id:String="")->Variant:
	var out:Variant=_query.call(key,id) if _query.is_valid() else null
	return out.duplicate(true) if out is Dictionary or out is Array else out
func number(key:String,id:String="",fallback:int=0)->int:
	var out:Variant=value(key,id)
	return int(out) if out is int or out is float else fallback
func flag(key:String)->bool:return value(key)==true
func list(key:String)->Array:
	var out:Variant=value(key)
	return out if out is Array else []
func gate(id:String)->bool:return _gate.is_valid() and _gate.call(id)==true
func effects_ready()->bool:return _changed.is_valid() and flag("ready")
func reset_ready()->bool:return _reset.is_valid() and flag("ready")
func changed()->void:
	if _changed.is_valid():_changed.call()
func reset_world(gain:int)->void:
	if _reset.is_valid():_reset.call(gain)
func can_restore_bench(saved:Variant)->bool:return saved==null or (_bench.is_valid() and flag("bench_ready"))
func restore_bench(saved:Variant)->bool:
	if not _bench.is_valid():return saved==null
	return _bench.call(saved)==true

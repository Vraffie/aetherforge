extends RefCounted
## Monotonic simulation counters. Wall time and save cursors belong to persistence.
var _ticks:int=0
var _offline:int=0
func total()->int:return _ticks
func away()->int:return _offline
func advance(ticks:int)->bool:
	if ticks<0:return false
	_ticks+=ticks
	return true
func credit_away(ticks:int)->bool:
	if ticks<0:return false
	_offline+=ticks
	return true
func encode()->Dictionary:
	return {"sim_ticks":str(_ticks),"offline_ticks":str(_offline)}
static func _counter(value:Variant)->bool:
	return value is String and value.is_valid_int() and value.to_int()>=0 and str(value.to_int())==value
func restore_counts(ticks:int,offline:int)->bool:
	if ticks<0 or offline<0 or offline>ticks:return false
	_ticks=ticks
	_offline=offline
	return true
func restore(saved:Variant)->bool:
	if saved==null:return true
	if not saved is Dictionary or not _counter(saved.get("sim_ticks")) or not _counter(saved.get("offline_ticks")):return false
	return restore_counts(saved.sim_ticks.to_int(),saved.offline_ticks.to_int())
func view()->Dictionary:return {"sim_ticks":_ticks,"offline_ticks":_offline}
func unlocked()->bool:return true
func reforge_policy()->String:return "kept"

extends RefCounted
## Standalone Statistics owner. Inputs are primitive facts; outputs are detached
## views or the existing save section. No Session, sibling owner or UI dependency.
const Saved = preload("res://core/saved.gd")
const Content = preload("res://content/statistics.gd")
const Frame = preload("res://contracts/statistics_frame.gd")
const LIMIT: int = 9223372036854775807
const TOTALS: Array[String] = Content.TOTALS
const CYCLE: Array[String] = Content.CYCLE
var _state: Dictionary = {
	"ore":0,"bars":0,"cogs":0,"marks":0,"temper":0,
	"best_floor":1,"best_level":1,"best_temper":0,"fastest":0,
	"cycle_known":true,"cycle":_no_cycle(),
}
var _unstarted: bool = false
static func _no_cycle() -> Dictionary:
	var out := {}
	for key in CYCLE: out[key]=0
	return out
func total(id: String) -> int:
	return _state[id] if id in TOTALS else 0
func recorded_floor() -> int:
	return _state.best_floor
func recorded_level() -> int:
	return _state.best_level
func add(id: String, amount: int) -> void:
	if id in TOTALS:
		_state[id]=total(id)+clampi(amount,0,LIMIT-total(id))
func _now(facts: Dictionary) -> Dictionary:
	return {"ticks":Frame.value(facts,"ticks"),"away":Frame.value(facts,"away"),"rocks":Frame.value(facts,"rocks"),"ore":total("ore"),"bars":total("bars")}
func this_cycle(facts: Dictionary) -> Dictionary:
	var out := {}
	var current := _now(facts)
	for key in CYCLE: out[key]=maxi(0,current[key]-_state.cycle[key])
	return out
func cycle_played(facts: Dictionary) -> int:
	var spent := this_cycle(facts)
	return maxi(0,spent.ticks-spent.away)
func view(facts: Dictionary = {}) -> Dictionary:
	var out := _state.duplicate(true)
	out["this_cycle"]=this_cycle(facts)
	out["cycle_played"]=cycle_played(facts)
	return out
# Called at the same pre-reset point as before; bests and cycle transition belong
# to this owner. No changed reward, rounding, clock or listener order.
func record_reforge(gain: int, facts: Dictionary, floor_value: int, level_value: int) -> void:
	if not Frame.valid(facts): return
	_state.best_floor=maxi(_state.best_floor,floor_value)
	_state.best_level=maxi(_state.best_level,level_value)
	add("temper",gain)
	_state.best_temper=maxi(_state.best_temper,gain)
	if _state.cycle_known:
		# Judged on all of the cycle's time, away included: floors and levels
		# gained away belong to the cycle, so a short return would look fast.
		var spent: int = this_cycle(facts).ticks
		if spent>0 and (_state.fastest==0 or spent<_state.fastest): _state.fastest=spent
	_state.cycle=_now(facts)
	_state.cycle_known=true
	_unstarted=false
func settle(facts: Dictionary) -> void:
	# Preserve the legacy call timing, including its partial-cycle semantics.
	# Do not add another settle after envelope clocks load during extraction.
	if _unstarted and Frame.valid(facts): _state.cycle=_now(facts)
func unlocked() -> bool:
	return true
func advance(ticks: int, _away: bool = false) -> bool:
	# Statistics counts explicit income notifications; clocks arrive as facts.
	# Advancing alone never invents counts, online or away.
	return ticks>=0
func actions() -> Array[String]:
	return [] # Statistics has no player mutation; its existing screen is read-only.
func reforge_policy() -> Dictionary:
	return {"kept":[Content.SAVE_KEY],"reset":[]}
func encode() -> Dictionary:
	var out: Dictionary={"best_floor":_state.best_floor,"best_level":_state.best_level,"best_temper":str(_state.best_temper),"fastest":str(_state.fastest),"cycle_known":_state.cycle_known}
	for id in TOTALS: out[id]=str(total(id))
	var start := {}
	for key in CYCLE: start[key]=str(_state.cycle[key])
	out["cycle"]=start
	return out
static func _count(value: Variant) -> int:
	if value is String and value.is_valid_int() and not value.begins_with("-") and (value.length()<19 or (value.length()==19 and value<=str(LIMIT))) and str(value.to_int())==value:
		return value.to_int()
	return -1
func restore(saved: Variant, reforges: int = 0) -> void:
	_state.cycle_known=reforges<=0
	_unstarted=not _state.cycle_known
	if not saved is Dictionary: return
	for id in TOTALS:
		var value := _count(saved.get(id))
		if value>=0: _state[id]=value
	var floor_value: Variant=saved.get("best_floor")
	if Saved.level(floor_value,1): _state.best_floor=int(floor_value)
	var level_value: Variant=saved.get("best_level")
	if Saved.level(level_value,1): _state.best_level=int(level_value)
	_state.best_temper=maxi(0,_count(saved.get("best_temper")))
	_state.fastest=maxi(0,_count(saved.get("fastest")))
	var start: Variant=saved.get("cycle")
	if start is Dictionary:
		var read := {}
		for key in CYCLE:
			var value := _count(start.get(key))
			if value<0: return
			read[key]=value
		_state.cycle=read
		_state.cycle_known=(typeof(saved.get("cycle_known"))==TYPE_BOOL and saved.cycle_known) or reforges<=0
		_unstarted=false

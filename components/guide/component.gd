extends RefCounted
const Content=preload("res://content/guide.gd")
const Saved=preload("res://core/saved.gd")
var _step:int=Content.ORE
var _paused:bool=false
func step()->int:return _step
func paused()->bool:return _paused
func set_paused(on:bool)->bool:
	_paused=on
	return true
func finish()->bool:
	if _step!=Content.PREVIEW:return false
	_step=Content.DONE
	return true
func encode()->Dictionary:return {"step":_step,"paused":_paused}
func restore(saved:Variant)->void:
	if saved is Dictionary and Saved.whole(saved.get("step"),0,Content.DONE) and typeof(saved.get("paused"))==TYPE_BOOL:
		_step=int(saved.step)
		_paused=saved.paused
	else:_paused=true
func instruction(facts:Dictionary)->String:return Content.instruction(_step,facts)
func advance(_ticks:int)->bool:return false
func unlocked()->bool:return true
func reforge_policy()->String:return "kept"
func destination(facts:Dictionary) -> String:
	match _step:
		Content.HELPER: return "Automatons"
		Content.WAVE: return "Bastion"
		Content.DRILL: return "Excavation" if facts.get("marks",0) >= 10 or facts.get("automation",false) else "Bastion"
		Content.PREVIEW: return "Reforge"
	return "Excavation"

func _met(facts:Dictionary) -> bool:
	match _step:
		Content.ORE: return facts.get("rocks",0) >= 5
		Content.BAR: return facts.get("bar",0) > 0 or facts.get("damage",0) > 1
		Content.PICK: return facts.get("damage",0) > 1
		Content.HELPER: return facts.get("crew",0) > 0
		Content.WAVE: return facts.get("wave",0) >= 1
		Content.CACHE: return facts.get("caches",0) > 0
		Content.DRILL: return facts.get("automation",false) and facts.get("auto",false)
	return false

func update(facts:Dictionary) -> bool:
	var before := _step
	while not _paused and _met(facts):
		_step += 1
	return before != _step

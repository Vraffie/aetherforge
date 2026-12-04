extends RefCounted
## Saved selections and notification marks. Unlock rules remain with producers.
const Screens=preload("res://content/screens.gd")
const Ladder=preload("res://content/ladder.gd")
var _pins:Array[String]=Screens.DEFAULT_PINS.duplicate()
var _access:Array[String]=[]
var _fresh:Array[String]=[]
var _opened:Array[String]=[] # Screens and ladder ids that stay open whatever the numbers become.
func pins()->Array[String]:return _pins.duplicate()
func access()->Array[String]:return _access.duplicate()
func fresh()->Array[String]:return _fresh.duplicate()
func has_access(id:String)->bool:return _access.has(id)
func is_fresh(id:String)->bool:return _fresh.has(id)
func opened()->Array[String]:return _opened.duplicate()
func is_opened(id:String)->bool:return _opened.has(id)
# Unknown and repeated ids are left out.
func restore_opened(saved:Variant)->void:
	_opened.clear()
	if saved is Array:
		for id in saved:
			if typeof(id)==TYPE_STRING and (Screens.IDS.has(id) or Ladder.rung_of(id)>0) and not _opened.has(id):_opened.append(id)
func set_pins(ids:Array)->bool:
	if not Screens.valid(ids) or Array(_pins)==ids:return false
	_pins.assign(ids)
	return true
func see_screen(id:String)->bool:
	if not _fresh.has(id):return false
	_fresh.erase(id)
	return true
func mark_openings(ids:Array)->void:
	for id in ids:
		var screen:=Ladder.screen_of(id)
		if not _access.has(id) and not _fresh.has(screen):_fresh.append(screen)
# Separate restore points preserve the aggregate codec's migration order.
func restore_pins(saved:Variant)->void:_pins=Screens.restore(saved)
func restore_access(saved:Variant)->void:_access=Ladder.restore(saved)
func restore_fresh(saved:Variant)->void:_fresh=Screens.known(saved)
func encode()->Dictionary:
	var out:={"pins":pins(),"access":access(),"fresh":fresh()}
	if not _opened.is_empty():out["opened"]=opened()
	return out
func restore(saved:Dictionary)->void:
	restore_pins(saved.get("pins"))
	restore_access(saved.get("access"))
	restore_fresh(saved.get("fresh"))
	restore_opened(saved.get("opened"))
func advance(_ticks:int)->bool:return false
func unlocked()->bool:return true
func reforge_policy()->String:return "kept"

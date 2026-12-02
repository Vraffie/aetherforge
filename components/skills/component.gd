extends RefCounted
## Purchased order is owned here. Entitlement is derived by the caller.
const Content=preload("res://content/skills.gd")
var _owned:Array[String]=[]
func owned()->Array[String]:return _owned.duplicate()
func size()->int:return _owned.size()
func is_empty()->bool:return _owned.is_empty()
func has(id:String)->bool:return _owned.has(id)
func pick(id:String,value:int,without:int)->int:return Content.pick(_owned,id,value,without)
func available(earned:int)->int:return earned-Content.spent(_owned)
func state(id:String,earned:int)->String:
	if _owned.has(id):return "owned"
	var needs:String=Content.SKILLS[id].needs
	if needs!="" and not _owned.has(needs):return "locked"
	return "ready" if available(earned)>=Content.SKILLS[id].cost else "short"
func buy(id:String,earned:int)->bool:
	if not Content.SKILLS.has(id) or state(id,earned)!="ready":return false
	_owned.append(id)
	return true
func encode()->Array[String]:return owned()
# Malformed trees refuse the enclosing save. Overbudget is a refund, not damage.
func restore(saved:Variant,earned:int)->bool:
	if not Content.sound(saved):return false
	if Content.spent(saved)<=earned:_owned.assign(saved)
	return true
func advance(_ticks:int)->bool:return false
func unlocked(coffers_earned:int)->bool:return coffers_earned>0 or not _owned.is_empty()
func reforge_policy()->String:return "kept"

extends RefCounted
## XP in hundredths. Guardian earning limits are supplied as primitive levels.
const Content=preload("res://content/level.gd")
const Saved=preload("res://core/saved.gd")
var _total:int=0
func total()->int:return _total
func level()->int:return Content.level_for(_total)
func gain(hundredths:int,earning_limit:int)->int:
	var added:=clampi(hundredths,0,maxi(0,Content.total_for(earning_limit)-_total))
	_total+=added
	return added
func encode()->int:return _total
func restore(saved:Variant)->void:
	if Saved.whole(saved,0,Saved.HELD_MAX):_total=int(saved)
func reset()->void:_total=0
func reforge_policy()->String:return "reset"
# No independent clock or player action; earning is synchronous at existing sites.
func advance(_ticks:int)->bool:return false
func unlocked()->bool:return true

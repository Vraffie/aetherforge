extends RefCounted
## Test-only legacy Bench scenarios.
static func patch(owner,updates:Dictionary)->void:
	for key in updates:
		assert(key in ["levels","auto_on","auto_floor","auto_level","auto_wait","since"])
		if key=="levels":owner.get("_levels").assign(updates[key])
		else:owner.set("_"+key,updates[key])
static func level(owner,id:String,value:int)->void:
	var levels:Dictionary=owner.levels();levels[id]=value
	patch(owner,{"levels":levels})

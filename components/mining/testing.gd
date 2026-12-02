extends RefCounted
## Test-only legacy scenarios, including states production restore must reject.
static func patch(owner,updates:Dictionary)->void:
	for key in updates:
		assert(key in ["floor_number","deepest","repeating","ceiling","ores","ore_percent","ore_fraction","nodes","damage","levels","crit","automation_unlocked","auto_enabled","auto_ticks","respawn_ticks"])
		var value:Variant=updates[key]
		var held:Variant=owner.get("_"+key)
		if held is Array or held is Dictionary:held.assign(value)
		else:owner.set("_"+key,value)
static func path(owner,field:String,keys:Array,value:Variant)->void:
	var copied:Variant=owner.call(field)
	var cursor:Variant=copied
	for i in range(keys.size()-1):cursor=cursor[keys[i]]
	cursor[keys.back()]=value
	patch(owner,{field:copied})
static func edit(owner,field:String,op:String,args:Array)->void:
	var copied:Variant=owner.call(field)
	match op:
		"fill":copied.fill(args[0])
		"assign":copied.assign(args[0])
		"clear":copied.clear()
		"append":copied.append(args[0])
		"erase":copied.erase(args[0])
		_:assert(false,"unknown Mining fixture edit")
	patch(owner,{field:copied})

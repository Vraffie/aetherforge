extends RefCounted
## Test-only legacy ownership, including states rejected by production saves.
static func patch(owner,updates:Dictionary)->void:
	for key in updates:
		assert(key in ["temper","reforges","heirlooms","great_heirlooms","tier_heirlooms","heirloom_seed"])
		if updates[key] is Dictionary:owner.get("_"+key).assign(updates[key])
		else:owner.set("_"+key,updates[key])
static func path(owner,field:String,id:String,value:Variant)->void:
	var copied:Dictionary=owner.call(field);copied[id]=value
	patch(owner,{field:copied})
static func edit(owner,field:String,op:String,args:Array)->void:
	var copied:Dictionary=owner.call(field)
	match op:
		"clear":copied.clear()
		"erase":copied.erase(args[0])
		"assign":copied.assign(args[0])
		_:assert(false,"unknown Prestige fixture edit")
	patch(owner,{field:copied})

extends RefCounted
## Test-only fixture/phase boundary. Never imported by production code.
const PHASES=["_clear_wave", "_fire", "_helpers", "_move_and_strike", "_pick", "_powers", "_spawn", "_tick"]
static func patch(owner,updates:Dictionary)->void:
	for key in updates:
		assert(key!="running" and key in owner._model.get_property_list().map(func(p):return p.name),"unknown Bastion fixture field")
		var value:Variant=updates[key]
		var current:Variant=owner._model.get(key)
		if current is Array:current.assign(value.duplicate(true))
		else:owner._model.set(key,value.duplicate(true) if value is Dictionary else value)
static func value(owner,field:String,key:Variant,value:Variant)->void:
	var copied:Variant=owner._model.get(field).duplicate(true)
	copied[key]=value
	patch(owner,{field:copied})
static func nested(owner,field:String,key:Variant,child:Variant,value:Variant)->void:
	var copied:Variant=owner._model.get(field).duplicate(true)
	copied[key][child]=value
	patch(owner,{field:copied})
static func edit(owner,field:String,op:String,args:Array)->void:
	var copied:Variant=owner._model.get(field).duplicate(true)
	match op:
		"append":copied.append(args[0])
		"assign":copied.assign(args[0])
		"fill":copied.fill(args[0])
		"resize":copied.resize(args[0])
		"clear":copied.clear()
		"pop_back":copied.pop_back()
		"erase":copied.erase(args[0])
		"append_array":copied.append_array(args[0])
		_:assert(false,"unknown fixture edit")
	patch(owner,{field:copied})
static func phase(owner,name:String,args:Array=[])->Variant:
	assert(name in PHASES,"unknown Bastion fixture phase")
	var result:Variant=owner._model.callv(name,args.duplicate(true))
	return result.duplicate(true) if result is Array or result is Dictionary else result

static func path(owner,field:String,keys:Array,value:Variant)->void:
	var copied:Variant=owner._model.get(field).duplicate(true)
	var cursor:Variant=copied
	for index in range(keys.size()-1):cursor=cursor[keys[index]]
	cursor[keys.back()]=value
	patch(owner,{field:copied})

extends RefCounted
## Device-file owner. No gameplay state, Session or save-slot dependency.
const Content=preload("res://content/preferences.gd")
func encode(values:Dictionary)->String:return JSON.stringify(values)
func restore(raw:Variant)->Dictionary:
	var out:Dictionary=Content.DEFAULTS.duplicate()
	if not raw is String:return out
	var json:=JSON.new()
	if json.parse(raw)!=OK or not json.data is Dictionary:return out
	for key in out:
		if typeof(json.data.get(key))==typeof(out[key]):out[key]=json.data[key]
	return out
func read(path:String=Content.PATH)->Dictionary:
	var file:=FileAccess.open(path,FileAccess.READ)
	if file==null or file.get_length()>Content.MAX_BYTES:return restore(null)
	return restore(file.get_as_text())
func write(values:Dictionary,path:String=Content.PATH)->bool:
	var file:=FileAccess.open(path,FileAccess.WRITE)
	if file==null:return false
	file.store_string(encode(values))
	file.flush()
	return file.get_error()==OK
func unlocked()->bool:return true
func reforge_policy()->String:return "device-kept"

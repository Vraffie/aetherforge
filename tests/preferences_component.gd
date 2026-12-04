extends SceneTree
const World=preload("res://simulation/world.gd")
const Content=preload("res://content/preferences.gd")
var failures:Array[String]=[]
func check(ok:bool,label:String)->void:
	if not ok:failures.append(label)
func _initialize()->void:
	var device=World.create_preferences()
	check(device.unlocked() and device.reforge_policy()=="device-kept","independent device policy")
	for raw in [null,1,"broken","[]",'{"reduced_motion":1,"notation":false}']:
		check(device.restore(raw)==Content.DEFAULTS,"tolerant default restoration")
	var values:Dictionary={"reduced_motion":true,"notation":"future notation","extra":{"kept":true}}
	check(JSON.parse_string(device.encode(values))==values,"writing preserves unknown keys")
	var view:Dictionary=device.restore(device.encode(values))
	check(view=={"reduced_motion":true,"notation":"future notation","effects":"low"},"reading accepts same types and filters unknown fields")
	view.reduced_motion=false
	check(device.restore(device.encode(values)).reduced_motion and not Content.DEFAULTS.reduced_motion,"detached views and defaults")
	var path:String="user://preferences_component.json"
	check(device.read(path)==Content.DEFAULTS,"standalone absent file")
	check(device.write(values,path) and device.read(path).notation=="future notation","standalone file round trip")
	check(not device.write(values,path+"/missing/blocked.json"),"unavailable directory refuses write")
	DirAccess.remove_absolute(path)
	var blocked=FileAccess.open(path,FileAccess.WRITE)
	blocked.store_string('{"reduced_motion":true,"pad":"%s"}'%"x".repeat(Content.MAX_BYTES))
	blocked.close()
	check(device.read(path)==Content.DEFAULTS,"existing oversized-file budget")
	DirAccess.remove_absolute(path)
	for message in failures:printerr(message)
	print(JSON.stringify({"suite":"preferences_component","passed":failures.is_empty(),"failures":failures}))
	quit(0 if failures.is_empty() else 1)

extends RefCounted
const Preferences=preload("res://persistence/preferences.gd")
static func trace(initial:Variant,values:Dictionary)->Dictionary:
	var path:String="user://component_preferences_probe.json"
	if FileAccess.file_exists(path):DirAccess.remove_absolute(path)
	if initial is String:
		var file=FileAccess.open(path,FileAccess.WRITE)
		file.store_string(initial)
		file.close()
	var before:Dictionary=Preferences.read(path)
	var written:bool=Preferences.write(values,path)
	var raw:String=FileAccess.get_file_as_string(path)
	var after:Dictionary=Preferences.read(path)
	DirAccess.remove_absolute(path)
	return {"before":before,"written":written,"raw":raw,"after":after,"defaults":Preferences.DEFAULTS}

extends RefCounted
# Choices about the app on this device, kept apart from the game save, so they
# hold even when a save cannot be opened. A missing or unreadable file, or a
# value of the wrong type, gives the default.
const PATH: String = "user://preferences.json"
const MAX_BYTES: int = 4096
const DEFAULTS: Dictionary = {"reduced_motion": false, "notation": "standard"}

static func read(path: String = PATH) -> Dictionary:
	var out := DEFAULTS.duplicate()
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null or file.get_length() > MAX_BYTES:
		return out
	var json := JSON.new() # parse() reports a bad file without printing an error.
	if json.parse(file.get_as_text()) != OK or not json.data is Dictionary:
		return out
	for key in out:
		if typeof(json.data.get(key)) == typeof(out[key]):
			out[key] = json.data[key]
	return out

static func write(values: Dictionary, path: String = PATH) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(values))
	file.flush()
	return file.get_error() == OK

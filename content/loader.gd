extends RefCounted
const Registry = preload("res://content/registry.gd")
func load_registry(path: String) -> RefCounted:
	var file := FileAccess.open(path,FileAccess.READ)
	if file == null:
		return null
	var parser := JSON.new()
	if parser.parse(file.get_as_text()) != OK:
		return null
	var data = parser.data
	if not data is Dictionary or data.get("version") != 1 or not data.get("entries") is Array:
		return null
	var registry = Registry.new()
	if not registry.load_entries(data.entries):
		return null
	return registry

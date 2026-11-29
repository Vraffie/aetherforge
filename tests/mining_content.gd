extends SceneTree
const Mining = preload("res://domains/mining/state.gd")
const Loader = preload("res://content/loader.gd")
func _initialize() -> void:
	var m = Mining.new()
	var ok: bool = not m.strike(0) and not m.respawn()
	ok = ok and m.strike(3) and m.durability == 5 and m.ore == 0
	ok = ok and m.strike(9) and m.ore == 1 and not m.strike(1)
	ok = ok and m.respawn() and m.durability == 8
	var registry = Loader.new().load_registry("res://content/initial.json")
	ok = ok and registry != null
	if registry != null:
		ok = ok and registry.entries.size() == 3
	print(JSON.stringify({"suite":"mining_content","passed":ok}))
	quit(0 if ok else 1)

extends SceneTree
const Commands = preload("res://simulation/commands.gd")

func _initialize() -> void:
	var a = Commands.new()
	var b = Commands.new()
	var ok: bool = a.advance(20) and a.advance(7) and not a.advance(-1)
	ok = ok and b.replay(a.events) and b.state.tick == 27 and b.events.size() == 2
	var corrupt: Array[Dictionary] = []
	corrupt.assign(a.events.duplicate(true))
	corrupt[1]["tick"] = 999
	ok = ok and not b.replay(corrupt) and b.state.tick == 27
	print(JSON.stringify({"suite":"replay","passed":ok}))
	quit(0 if ok else 1)

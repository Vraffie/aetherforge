extends SceneTree

const State = preload("res://simulation/state.gd")

func _initialize() -> void:
	var a := State.new()
	var b := State.new()
	var ok: bool = a.advance_ticks(20) and b.advance_ticks(7) and b.advance_ticks(13)
	ok = ok and a.tick == b.tick and not a.advance_ticks(-1) and a.tick == 20
	ok = ok and not a.advance_ticks(9223372036854775807)
	print(JSON.stringify({"suite":"smoke","passed":ok}))
	quit(0 if ok else 1)

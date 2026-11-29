extends SceneTree
const Session = preload("res://domains/excavation_session.gd")
func _initialize() -> void:
	var s = Session.new()
	var ok: bool = s.mining.nodes.size() == 20 and not s.mining.next_floor()
	for i in range(20):
		ok = ok and s.mining.strike(i,8)
	ok = ok and s.mining.ore == 20 and not s.mining.strike(0,8)
	ok = ok and s.mining.next_floor() and s.mining.floor_number == 2 and s.mining.nodes[0] == 10
	ok = ok and s.refine() and s.mining.ore == 15 and not s.refine()
	ok = ok and s.advance(59) and s.refinery.bars == 0
	ok = ok and s.advance(1) and s.refinery.bars == 1
	ok = ok and s.advance(60) and s.refinery.bars == 1
	print(JSON.stringify({"suite":"excavation_slice","passed":ok}))
	quit(0 if ok else 1)

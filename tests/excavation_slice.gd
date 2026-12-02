extends SceneTree
const Session = preload("res://domains/excavation_session.gd")
func _initialize() -> void:
	var s = Session.new()
	var ok: bool = s.mining.nodes().size() == 20 and not s.mining.next_floor()
	for i in range(20):
		ok = ok and s.mining.strike(i,s.mining.node_health())
	ok = ok and s.mining.ores()[0] == 20 and not s.mining.strike(0,1)
	ok = ok and s.mining.next_floor() and s.mining.floor_number() == 2 and s.mining.nodes()[0] == s.mining.health_for(2)
	ok = ok and s.refine_all() == 4 and s.mining.ores()[0] == 0 and s.refine_all() == 0
	ok = ok and s.advance(59) and s.refinery.stock()[0] == 0
	ok = ok and s.advance(1) and s.refinery.stock()[0] == 4
	ok = ok and s.advance(60) and s.refinery.stock()[0] == 4
	print(JSON.stringify({"suite":"excavation_slice","passed":ok}))
	quit(0 if ok else 1)

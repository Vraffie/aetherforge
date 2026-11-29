extends SceneTree
const Save = preload("res://persistence/excavation_save.gd")
const Session = preload("res://domains/excavation_session.gd")
func _initialize() -> void:
	var codec = Save.new()
	var s = Session.new()
	s.mining.ores[0] = 10
	s.automation_unlocked = true
	s.auto_enabled = true
	s.bastion.marks = 17
	s.bastion.power = 3
	s.refine_all()
	var raw: String = codec.encode(s,100)
	var decoded: Dictionary = codec.decode(raw)
	var ok: bool = not decoded.is_empty() and codec.decode("{}").is_empty()
	if not decoded.is_empty():
		var restored = decoded.session
		ok = ok and codec.encode(restored,100) == raw
		ok = ok and codec.catch_up(restored,100,106) == 6 and restored.refinery.stock[0] == 2
		ok = ok and codec.catch_up(restored,106,102) == 0
	print(JSON.stringify({"suite":"persistence","passed":ok}))
	quit(0 if ok else 1)

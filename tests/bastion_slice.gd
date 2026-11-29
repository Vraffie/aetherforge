extends SceneTree
const Bastion = preload("res://domains/bastion/prototype.gd")
func _initialize() -> void:
	var b = Bastion.new()
	var ok: bool = b.start() and not b.start()
	b.advance(Bastion.SPAWN_TICKS + Bastion.CLEANUP_TICKS)
	ok = ok and b.wave >= 2 and b.marks >= 1 and b.kills > 0
	# An un-upgraded core falls well within an hour of simulated time.
	b.advance(72000)
	ok = ok and not b.running and b.health == 0 and b.marks > 1
	var earned: int = b.marks
	b.advance(100)
	ok = ok and b.marks == earned and b.start() and b.marks == earned
	print(JSON.stringify({"suite":"bastion_slice","passed":ok}))
	quit(0 if ok else 1)

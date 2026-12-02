extends SceneTree
const Bastion = preload("res://domains/bastion/prototype.gd")
# Count shots at a continuously available target over 80 seconds.
func sustained_shots(tempo: int) -> int:
	var b = preload("res://simulation/world.gd").create_bastion()
	preload("res://tests/component_fixture.gd").bastion_path(b,"workshop",["tempo"],tempo)
	b.start()
	var target := {"kind": "normal", "distance": 0, "angle": 0.0, "hp": 100000}
	preload("res://tests/component_fixture.gd").bastion_edit(b,"enemies","append",[target])
	for tick in range(1600):
		preload("res://tests/component_fixture.gd").bastion_phase(b,"_fire",[])
	return (100000 - int(b.enemies()[0].hp)) / b.weapon_damage()

func _initialize() -> void:
	var b = preload("res://simulation/world.gd").create_bastion()
	var ok: bool = b.start() and not b.start()
	b.advance(Bastion.SPAWN_TICKS + Bastion.CLEANUP_TICKS)
	ok = ok and b.wave() >= 2 and b.marks() >= 1 and b.kills() > 0
	# An un-upgraded core falls well within an hour of simulated time.
	b.advance(72000)
	ok = ok and not b.running() and b.health() == 0 and b.marks() > 1
	var earned: int = b.marks()
	b.advance(100)
	ok = ok and b.marks() == earned and b.start() and b.marks() == earned
	for tempo in range(3):
		ok = ok and sustained_shots(tempo) == 100 + 5 * tempo
	print(JSON.stringify({"suite":"bastion_slice","passed":ok}))
	quit(0 if ok else 1)

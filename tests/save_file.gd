extends SceneTree
# The save file around the game state, and the simulation clock it carries.
const Save = preload("res://persistence/excavation_save.gd")
const Session = preload("res://domains/excavation_session.gd")
const Reforge = preload("res://domains/prestige/reforge.gd")

var failures: Array[String] = []

func check(ok: bool, what: String) -> void:
	if not ok:
		failures.append(what)

func _initialize() -> void:
	_clock()
	for failure in failures:
		push_error(failure)
	print(JSON.stringify({"suite": "save_file", "passed": failures.is_empty()}))
	quit(0 if failures.is_empty() else 1)

func _clock() -> void:
	var codec = Save.new()
	var s = Session.new()
	check(s.sim_ticks == 0 and s.offline_ticks == 0, "a new game starts at zero")
	check(s.advance(300) and s.sim_ticks == 300 and s.offline_ticks == 0, "ticks are counted")
	check(not s.advance(-1) and not s.advance(1201) and s.sim_ticks == 300, "refused ticks are not counted")
	# Time away runs at ten ticks a second, half the rate while playing.
	check(codec.catch_up(s, 1000, 1600) == 600 and s.sim_ticks == 6300 and s.offline_ticks == 6000, "time away is counted apart")
	check(codec.catch_up(s, 1600, 1000) == 0 and s.sim_ticks == 6300, "a clock set back adds nothing")
	check(codec.catch_up(s, 0, 100000) == Save.MAX_OFFLINE_SECONDS and s.offline_ticks == 6000 + Save.MAX_OFFLINE_SECONDS * 10, "time away is capped")
	var before: int = s.sim_ticks
	s.mining.deepest = Reforge.GATE_FLOOR
	check(Reforge.apply(s, Reforge.preview(s).revision) and s.sim_ticks == before, "Reforge keeps the clock")

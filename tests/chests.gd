extends SceneTree
const Session = preload("res://domains/excavation_session.gd")
const Save = preload("res://persistence/excavation_save.gd")
var failures: Array[String] = []

func check(ok: bool, what: String) -> void:
	if not ok:
		failures.append(what)

func mine(s, rocks: int) -> void:
	var target: int = s.chests.rocks_broken + rocks
	while s.chests.rocks_broken < target:
		if s.mining.cleared():
			s.mining.repeat_floor()
		for i in range(20):
			while s.chests.rocks_broken < target and s.mining.nodes[i] > 0:
				s.strike(i)

func _initialize() -> void:
	var s = Session.new()
	check(s.open_cache().is_empty() and s.open_coffer() == "", "empty chests open")
	mine(s, 19)
	check(s.chests.caches_ready() == 0, "cache early")
	mine(s, 1)
	check(s.chests.caches_ready() == 1 and s.chests.coffers_ready() == 0, "first cache")
	var ore: int = s.mining.ores[0]
	check(s.open_cache() == ["ore", 5] and s.mining.ores[0] == ore + 5, "ore supply")
	check(s.open_cache().is_empty(), "cache opened twice")
	mine(s, 40)
	check(s.open_cache() == ["bars", 1] and s.refinery.stock[0] == 1, "bar supply")
	check(s.open_cache() == ["marks", 5] and s.bastion.marks == 5, "marks supply")
	check(s.open_coffer() == "keen" and s.strike_damage() == 2 and s.damage == 1, "keen sigil")
	mine(s, 480)
	check(s.chests.coffers_ready() == 8 and s.chests.coffer_progress() == 0.0, "nine sigil coffers")
	while s.open_coffer() != "":
		pass
	check(s.chests.rank("keen") == 3 and s.chests.rank("ember") == 3 and s.chests.rank("ward") == 3, "final ranks")
	check(s.refinery.duration == 30 and s.bastion.ward == 3, "sigil effects")
	# Past the last sigil a Coffer gives only a point and costs more rocks each time.
	check(s.chests.coffer_total(9) == 540 and s.chests.coffer_total(10) == 660 and s.chests.coffer_total(11) == 840, "later coffers cost more")
	mine(s, 119)
	check(s.chests.coffers_ready() == 0, "tenth coffer early")
	mine(s, 1)
	check(s.chests.coffers_ready() == 1 and s.open_coffer() == "point" and s.chests.rank("keen") == 3 and s.chests.rank("ward") == 3 and s.refinery.duration == 30, "point coffer raises no sigil")
	s.chests.rocks_broken = s.chests.coffer_total(33) + 100000
	check(s.chests.coffers_earned() == 33 and s.chests.coffers_ready() == 23 and s.chests.coffer_progress() == 1.0, "coffers stop at the last point")
	s.chests.rocks_broken = 660
	s.mining.ores.fill(0)
	s.mining.ores[0] = 5
	check(s.refine_all() == 1 and s.refinery.remaining == 30, "faster refining")
	var codec = Save.new()
	var raw: String = codec.encode(s, 100)
	var loaded: Dictionary = codec.decode(raw)
	check(not loaded.is_empty() and codec.encode(loaded.session, 100) == raw, "round trip")
	check(not loaded.is_empty() and loaded.session.refinery.duration == 30 and loaded.session.bastion.ward == 3, "sigils reload")
	var data: Dictionary = JSON.parse_string(raw)
	data.erase("chests")
	var old: Dictionary = codec.decode(JSON.stringify(data))
	check(not old.is_empty() and old.session.chests.rocks_broken == 0, "save without chests")
	for bad in [{"rocks": "19", "caches": "1", "coffers": 0}, {"rocks": "59", "caches": "0", "coffers": 1}, {"rocks": "659", "caches": "0", "coffers": 10}, {"rocks": "999999", "caches": "0", "coffers": 34}, {"rocks": "-1", "caches": "0", "coffers": 0}, "x"]:
		data.chests = bad
		check(codec.decode(JSON.stringify(data)).is_empty(), "accepted %s" % str(bad))
	for failure in failures:
		push_error(failure)
	print(JSON.stringify({"suite": "chests", "passed": failures.is_empty()}))
	quit(0 if failures.is_empty() else 1)

extends SceneTree
const Session=preload("res://domains/excavation_session.gd")
const Save=preload("res://persistence/excavation_save.gd")
const Guardians=preload("res://domains/mining/guardians.gd")
const PlayerLevel=preload("res://domains/player_level.gd")
const Fixture=preload("res://tests/component_fixture.gd")

var failures := 0

func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		push_error(what)

# Ticks fights until the target falls, topping the dig up each tick.
func fell(s) -> int:
	var before: int = s.guardians.wins()
	Fixture.guardians(s.guardians, {"cooldown": 0, "dealt": Guardians.health_at(s.guardians.target(), s.guardians.target_rank()) - 1.0})
	if not s.guardians.start(s):
		return -1
	for i in range(700):
		var index: int = s.guardians.advance_tick(s)
		if index >= 0:
			check(s.guardians.wins() == before + 1, "one win")
			return index
	return -1

func _init() -> void:
	var s = Session.new()
	Fixture.mining(s.mining, {"deepest": 30, "damage": 500})
	Fixture.guardians(s.guardians, {"beaten": 9})
	s.apply_bonuses()
	check(s.guardians.rank() == 0 and s.guardians.target() == 9 and s.guardians.target_rank() == 1, "before the last")
	check(s.level_limit() == 50, "limit with nine: %d" % s.level_limit())
	check(fell(s) == 9 and s.guardians.rank() == 1 and s.level_limit() == 55, "the first clear is rank 1")
	check(s.guardians.target() == 0 and s.guardians.target_rank() == 2 and not s.guardians.done(), "ranks open")
	check(s.guardians.target_health() == Guardians.health(0) * preload("res://content/balance/guardians.gd").rank_health_growth and s.guardians.remaining() == s.guardians.target_health(), "rank health grows")
	check(s.guardians.rank_of(0) == 1 and s.guardians.rank_of(9) == 1, "all at rank 1")
	check(fell(s) == 0 and s.guardians.rank_of(0) == 2 and s.guardians.rank_of(1) == 1 and s.guardians.target() == 1, "rank fights go in order")
	check(s.guardians.beaten() == 10, "beaten stays ten")
	for i in range(1, 10):
		check(fell(s) == i, "rank 2 guardian %d" % i)
	check(s.guardians.rank() == 2 and s.level_limit() == 65 and s.guardians.target_rank() == 3, "rank 2 raises the limit")

	var codec = Save.new()
	var raw: String = codec.encode(s, 100)
	var loaded: Dictionary = codec.decode(raw)
	check(not loaded.is_empty() and codec.encode(loaded.session, 100) == raw and loaded.session.guardians.wins() == 20, "ranks reload")
	var data: Dictionary = JSON.parse_string(raw)
	for bad in [-1, 1.5, "3", 51]:
		var copy := data.duplicate(true)
		copy.guardians.ranked = bad
		var kept: Dictionary = codec.decode(JSON.stringify(copy))
		check(not kept.is_empty() and kept.session.guardians.ranked() == 0, "a bad count is left out: %s" % [bad])

	Fixture.guardians(s.guardians, {"ranked": 49})
	check(s.guardians.target() == 9 and s.guardians.target_rank() == 6, "the last rank fight")
	check(fell(s) == 9 and s.guardians.done() and s.guardians.rank() == 6, "done")
	check(s.guardians.refusal(s) == "done" and s.guardians.remaining() == 0 and s.guardians.rank_of(3) == 6, "nothing left")
	check(s.level_limit() == PlayerLevel.MAX_LEVEL, "limit stops at the top: %d" % s.level_limit())

	print(JSON.stringify({"suite": "guardian_ranks", "passed": failures == 0}))
	quit(1 if failures > 0 else 0)

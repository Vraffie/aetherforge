extends SceneTree
# The coarse catch-up for time away: it is fast enough for the longest absence,
# and it gives nearly what playing every tick gives.
const Save = preload("res://persistence/excavation_save.gd")
const Game = preload("res://simulation/game.gd")
const Reforge = preload("res://domains/prestige/reforge.gd")
const CatchUp = preload("res://simulation/catch_up.gd")
const World = preload("res://simulation/world.gd")
const Gates = preload("res://content/region_gates.gd")
const MineBalance = preload("res://content/balance/mine.gd")
const FIXTURE := "res://tests/fixtures/catch-up-midgame.json"
# The longest credited absence: 16 hours at 75%, at 20 ticks a second.
const LONGEST_TICKS := 16 * 3600 * 20 * 75 / 100
# Headless time allowed for it, in milliseconds.
const BUDGET_MS := 6000
# The window played both ways, and how far apart the two may be, in percent.
const WINDOW_TICKS := 36000
const TOLERANCE := 10
var failures: Array[String] = []

func check(ok: bool, what: String) -> void:
	if not ok:
		failures.append(what)

func _load():
	return Save.new().decode(FileAccess.get_file_as_string(FIXTURE)).session

func _facts(s) -> Dictionary:
	var ore := 0
	for amount in s.mining.ores():
		ore += amount
	return {"ore": ore, "mined": int(s.stats.total("ore")), "cogs": int(s.stats.total("cogs")), "rocks": s.chests.count("rocks"), "deepest": s.mining.deepest(), "ticks": s.clock.total()}

func _gain(s, before: Dictionary) -> Dictionary:
	var after := _facts(s)
	var gain := {}
	for key in after:
		gain[key] = int(after[key]) - int(before[key])
	return gain

# Queues three Lab studies, which run on through time away.
func _queue_lab(s) -> void:
	preload("res://tests/component_fixture.gd").bastion(s.bastion, {"marks": 5000, "best": [25, 25, 25, 25, 25, 25, 25, 25, 25, 25]})
	var game = Game.new(s)
	for id in ["lab_hull", "lab_plating", "lab_optics"]:
		check(game.act("tactics", {"op": "research", "id": id}).ok, "%s is queued" % id)

func _lab(s) -> Dictionary:
	return {"done": s.tactics.research(), "lab": s.tactics.encode().get("lab", {})}

func _carved(s) -> int:
	var out := 0
	for count in s.veins.encode().carved:
		out += int(count)
	return out

# The throwing Heirloom at level 1, switched on.
func _throwing(s):
	preload("res://tests/component_fixture.gd").prestige(s.prestige, {"tier_heirlooms": {"fuse": 1}})
	check(s.prestige.set_auto_throw(true), "the throwing Heirloom switches on")
	s.ventures.farm.set_away(s, true)
	return s

# The carving Heirloom at full level, switched on.
func _carving(s):
	preload("res://tests/component_fixture.gd").prestige(s.prestige, {"tier_heirlooms": {"chisel": 15}})
	check(s.prestige.set_auto_carve(true), "the carving Heirloom switches on")
	# Every vein surveyed, with none held: carvings wait on finds.
	var veins: Dictionary = s.veins.encode()
	for kind in veins.surveyed.size():
		veins.surveyed[kind] = true
	s.veins.restore(veins)
	s.ventures.farm.set_away(s, true)
	return s

# A real Reforge from floor 15. True when it went through.
func _reforge(s) -> bool:
	var fixture = preload("res://tests/component_fixture.gd")
	fixture.mining(s.mining, {"deepest": 15})
	s.xp.restore(preload("res://domains/player_level.gd").total_for(15))
	fixture.guardians(s.guardians, {"beaten": s.guardians.passed_by(15)})
	fixture.bastion_path(s.bastion, "best", [0], 1)
	var offer: Dictionary = Reforge.preview(s)
	return offer.available and Reforge.apply(s, offer.revision)

# On deep Emberdeep floors before the ward, every fifth rock vents and holds
# automatic mining (Scald). Time away gives about what play gives there: the
# measured rate takes the held ticks in. Rocks are made easier for the window
# so enough of them break to vent many times; the change is undone after.
func _scald_on():
	var s = _load()
	s.guardians.restore({"beaten": Gates.ward_guardian(1)}, 1)
	s.regions.restore({"open": 1})
	preload("res://tests/component_fixture.gd").mining(s.mining, {"floor_number": 46, "deepest": 46})
	World.configure_mine_ceiling(s)
	s.ventures.farm.set_away(s, true)
	s.apply_bonuses()
	return s

func _scald_away() -> void:
	var saved: Dictionary = MineBalance.rock_overrides.duplicate()
	for floor_number in range(46, 61):
		MineBalance.rock_overrides[floor_number] = 2000.0
	var window: int = WINDOW_TICKS / 3
	var fine = _scald_on()
	var start := _facts(fine)
	check(Gates.scalds(fine.mining.floor_number(), fine.guardians.beaten()), "the Scald window starts on a floor that scalds")
	for batch in window / 1200:
		fine.advance(1200)
	var fine_gain := _gain(fine, start)
	var coarse = _scald_on()
	var job := _job(window)
	while not Save.new().step_catch_up(coarse, job, 7000):
		pass
	var coarse_gain := _gain(coarse, start)
	MineBalance.rock_overrides = saved
	check(fine_gain.rocks >= Gates.SCALD_EVERY * 10, "many vents in the Scald window: %d rocks" % fine_gain.rocks)
	for key in ["mined", "rocks"]:
		var apart: int = absi(coarse_gain[key] - fine_gain[key]) * 100
		check(apart <= TOLERANCE * maxi(1, fine_gain[key]), "Scald %s within %d%%: fine %d, coarse %d" % [key, TOLERANCE, fine_gain[key], coarse_gain[key]])
	print("catch_up scald rocks fine %d coarse %d" % [fine_gain.rocks, coarse_gain.rocks])

func _job(ticks: int) -> Dictionary:
	return {"seconds": ticks / 20, "ticks": ticks, "away": ticks / 20, "counted": ticks / 20, "percent": 100, "left": ticks, "done": false, "engine": {}}

func _initialize() -> void:
	var codec := Save.new()
	# Every tick played, as before.
	var fine = _load()
	check(fine != null, "the fixture loads")
	fine.ventures.farm.set_away(fine, true)
	_queue_lab(fine)
	var start := _facts(fine)
	var left := WINDOW_TICKS
	while left > 0:
		var batch := mini(left, 1200)
		fine.advance(batch)
		left -= batch
	var fine_gain := _gain(fine, start)
	# The same window through the coarse engine.
	var coarse = _load()
	coarse.ventures.farm.set_away(coarse, true)
	_queue_lab(coarse)
	var job := _job(WINDOW_TICKS)
	while not codec.step_catch_up(coarse, job, 7000):
		pass
	var coarse_gain := _gain(coarse, start)
	check(coarse_gain.ticks == WINDOW_TICKS, "the coarse window is exact: %s" % coarse_gain.ticks)
	for key in ["mined", "cogs", "rocks"]:
		check(fine_gain[key] > 0, "%s grows while away" % key)
		var apart: int = absi(coarse_gain[key] - fine_gain[key]) * 100
		check(apart <= TOLERANCE * maxi(1, fine_gain[key]), "%s within %d%%: fine %d, coarse %d" % [key, TOLERANCE, fine_gain[key], coarse_gain[key]])
	check(not _lab(fine).done.is_empty(), "Lab studies finish while away")
	check(_lab(coarse) == _lab(fine), "Lab studies run as in play: fine %s, coarse %s" % [_lab(fine), _lab(coarse)])
	check(absi(coarse_gain.deepest - fine_gain.deepest) <= 1, "deepest floor within one: fine %d, coarse %d" % [fine_gain.deepest, coarse_gain.deepest])
	# Automatic carving: the coarse engine carves about as often as every tick does.
	var carve_fine = _carving(_load())
	var carve_start := _carved(carve_fine)
	left = WINDOW_TICKS
	while left > 0:
		var batch := mini(left, 1200)
		carve_fine.advance(batch)
		left -= batch
	var carve_coarse = _carving(_load())
	var carve_job := _job(WINDOW_TICKS)
	while not codec.step_catch_up(carve_coarse, carve_job, 7000):
		pass
	var fine_carved := _carved(carve_fine) - carve_start
	var coarse_carved := _carved(carve_coarse) - carve_start
	check(fine_carved > 0, "veins are carved on their own: %d" % fine_carved)
	var reloaded = codec.decode(codec.encode(carve_fine, 0)).session
	check(reloaded != null and reloaded.prestige.auto_carve_on(), "a whole save keeps automatic carving on")
	check(codec.decode(codec.encode(_load(), 0)).session.prestige.auto_carve_on() == false, "a save without it loads with it off")
	check(absi(coarse_carved - fine_carved) * 100 <= TOLERANCE * maxi(1, fine_carved) + 100, "carvings within %d%% or one: fine %d, coarse %d" % [TOLERANCE, fine_carved, coarse_carved])
	var plain = _load()
	plain.ventures.farm.set_away(plain, true)
	for batch in WINDOW_TICKS / 1200:
		plain.advance(1200)
	check(_carved(plain) == carve_start, "nothing is carved with the switch off")
	# A Reforge keeps the switch, like the Heirloom it belongs to.
	var reforged = _carving(_load())
	check(_reforge(reforged), "a real Reforge")
	check(reforged.prestige.auto_carve_on() and reforged.prestige.auto_carve_interval() == 240, "a Reforge keeps automatic carving on")
	# The same for the throwing Heirloom's switch.
	var thrown_through = _throwing(_load())
	check(_reforge(thrown_through), "a real Reforge with auto-throw on")
	check(thrown_through.prestige.auto_throw_on(), "a Reforge keeps auto-throw on")
	var throw_kept = codec.decode(codec.encode(thrown_through, 0)).session
	check(throw_kept != null and throw_kept.prestige.auto_throw_on(), "auto-throw is still on after a Reforge and a reload")
	# Automatic keg throws: the coarse engine throws as often as every tick does.
	var throw_fine = _throwing(_load())
	var throw_start: int = throw_fine.kegs.count("thrown")
	var plain_damage: float = _load().keg_damage()
	check(is_equal_approx(throw_fine.keg_damage(), plain_damage * 1.1) or absf(throw_fine.keg_damage() - plain_damage * 1.1) <= plain_damage * 0.001, "level 1 adds 10%% keg damage: %s against %s" % [throw_fine.keg_damage(), plain_damage])
	left = WINDOW_TICKS
	while left > 0:
		var batch := mini(left, 1200)
		throw_fine.advance(batch)
		left -= batch
	var throw_coarse = _throwing(_load())
	var throw_job := _job(WINDOW_TICKS)
	while not codec.step_catch_up(throw_coarse, throw_job, 7000):
		pass
	var fine_thrown: int = throw_fine.kegs.count("thrown") - throw_start
	var coarse_thrown: int = throw_coarse.kegs.count("thrown") - throw_start
	check(fine_thrown > 0, "full keg stores are thrown on their own: %d" % fine_thrown)
	check(absi(coarse_thrown - fine_thrown) <= 1, "throws within one: fine %d, coarse %d" % [fine_thrown, coarse_thrown])
	var throw_back = codec.decode(codec.encode(throw_fine, 0)).session
	check(throw_back != null and throw_back.prestige.auto_throw_on(), "a whole save keeps auto-throw on")
	check(plain.kegs.count("thrown") == _load().kegs.count("thrown"), "no keg is thrown with the switch off")
	print("catch_up thrown fine %d coarse %d" % [fine_thrown, coarse_thrown])
	# A keg thrown inside a rate measurement is not mining: the coarse engine
	# throws it again on its own schedule, so counting it would pay it twice.
	# The throw lands on a fresh floor, where it does the most.
	var still = _load()
	preload("res://tests/component_fixture.gd").prestige(still.prestige, {"tier_heirlooms": {"fuse": 1}})
	still.ventures.farm.set_away(still, true)
	var fresh := 0
	while fresh < 2000 and still.mining.nodes().min() < still.mining.node_health():
		still.advance(1)
		fresh += 1
	check(still.mining.nodes().min() == still.mining.node_health(), "a fresh floor within %d ticks" % fresh)
	var thrower = _throwing(codec.decode(codec.encode(still, 0)).session)
	thrower.kegs.fill(thrower.keg_effects())
	var thrower_start: int = thrower.kegs.count("thrown")
	var still_engine := {}
	CatchUp._measure(World, still, still_engine, CatchUp.MEASURE_MAX)
	var thrower_engine := {}
	CatchUp._measure(World, thrower, thrower_engine, CatchUp.MEASURE_MAX)
	check(thrower.kegs.count("thrown") > thrower_start, "a keg is thrown inside the measurement")
	check(thrower_engine.rate <= still_engine.rate * 1.2, "a thrown keg is not measured as mining: %s against %s" % [thrower_engine.rate, still_engine.rate])
	print("catch_up measured rate with a throw %s, without %s" % [thrower_engine.rate, still_engine.rate])
	_scald_away()
	# The longest absence in the time allowed.
	var long = _load()
	var long_start := _facts(long)
	long.ventures.farm.set_away(long, true)
	var long_job := _job(LONGEST_TICKS)
	var began := Time.get_ticks_msec()
	while not codec.step_catch_up(long, long_job, 20000):
		pass
	var spent := Time.get_ticks_msec() - began
	var long_gain := _gain(long, long_start)
	check(long_gain.ticks == LONGEST_TICKS, "all of the longest absence is played: %d" % long_gain.ticks)
	check(long_gain.rocks > coarse_gain.rocks, "the longest absence breaks more rocks")
	check(spent < BUDGET_MS, "the longest absence takes %d ms, at most %d" % [spent, BUDGET_MS])
	print("catch_up window fine %s coarse %s; carved fine %d coarse %d; %d ticks in %d ms" % [fine_gain, coarse_gain, fine_carved, coarse_carved, LONGEST_TICKS, spent])
	for failure in failures:
		push_error(failure)
	print(JSON.stringify({"suite": "catch_up", "passed": failures.is_empty()}))
	quit(0 if failures.is_empty() else 1)

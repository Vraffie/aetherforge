extends SceneTree
# The running totals: what counts towards them, what keeps them, and the screen.
const Session = preload("res://domains/excavation_session.gd")
const Save = preload("res://persistence/excavation_save.gd")
const Reforge = preload("res://domains/prestige/reforge.gd")
const Heirlooms = preload("res://domains/prestige/heirlooms.gd")
const Materials = preload("res://content/materials.gd")
const StatisticsPage = preload("res://ui/statistics_page.gd")
const PrestigeBalance = preload("res://content/balance/prestige.gd")
const LIMIT: int = 9223372036854775807

var failures: Array[String] = []
var codec = Save.new()

func check(ok: bool, what: String) -> void:
	if not ok:
		failures.append(what)

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	_mining()
	_forge()
	_automata()
	_bastion()
	_saving()
	_reforging()
	await _screen()
	for failure in failures:
		push_error(failure)
	print(JSON.stringify({"suite": "statistics", "passed": failures.is_empty()}))
	quit(0 if failures.is_empty() else 1)

func _mining() -> void:
	var s = Session.new()
	check(s.stats.ore == 0 and s.stats.bars == 0 and s.stats.cogs == 0 and s.stats.marks == 0, "a new game starts at zero")
	s.strike(0)
	check(s.stats.ore == 0, "damaging a rock gives nothing yet")
	for n in range(100):
		s.strike(0)
	check(s.stats.ore == s.mining.ores[0] and s.stats.ore > 0, "ore from a broken rock is counted")
	var mined: int = s.stats.ore
	s.chests.caches_opened = 0
	s.chests.rocks_broken = 1000
	while s.chests.caches_ready() > 0:
		s.open_cache()
	check(s.stats.ore == mined and s.stats.bars == 0 and s.stats.marks == 0, "Salvage Cache supplies are not counted")

func _forge() -> void:
	var s = Session.new()
	s.mining.ores[0] = 12
	s.mining.ores[1] = 5
	check(s.refine_all() == 3, "a batch starts")
	s.advance(s.refinery.duration - 1)
	check(s.stats.bars == 0, "an unfinished batch is not counted")
	s.advance(1)
	check(s.stats.bars == 3 and s.refinery.stock[0] == 2, "a finished batch is counted")
	s.advance(200)
	check(s.stats.bars == 3, "and only once")
	var parts: Array = Materials.ALLOYS[0].parts
	for part in parts:
		s.refinery.stock[part] = 4
	check(s.make_alloy(0, 3) == 3 and s.stats.bars == 6, "alloys count as bars made")

func _automata() -> void:
	var s = Session.new()
	s.automata.count = 1
	s.automata.worn.append("")
	s.advance(1200)
	check(s.stats.cogs == s.automata.cogs and s.stats.cogs > 0, "Cogs are counted")
	var earned: int = s.stats.cogs
	s.automata.cogs = 0
	check(s.stats.cogs == earned, "spending does not lower the total")

func _bastion() -> void:
	var s = Session.new()
	s.bastion.marks = 50
	check(s.bastion.start(), "a run starts")
	for n in range(200):
		s.advance_bastion(100)
	check(s.stats.marks > 0 and s.stats.marks == s.bastion.marks - 50, "Marks paid by a run are counted: %d" % s.stats.marks)

func _saving() -> void:
	var s = Session.new()
	s.stats.ore = LIMIT
	s.stats.bars = 7
	s.stats.cogs = 8
	s.stats.marks = 9
	s.stats.best_floor = 12
	var kept = codec.decode(codec.encode(s, 1)).session.stats
	check(kept.ore == LIMIT and kept.bars == 7 and kept.cogs == 8 and kept.marks == 9 and kept.best_floor == 12, "totals survive a reload")
	kept.add("ore", 5)
	check(kept.ore == LIMIT, "a total stops at the limit")
	var state: Dictionary = JSON.parse_string(codec.encode(s, 1))
	state.erase("stats")
	var loaded = codec.decode(JSON.stringify(state)).session
	check(loaded.stats.ore == 0 and loaded.stats.best_floor == 1 and loaded.best_floor() == loaded.mining.deepest, "an earlier save starts at zero")
	# Damaged totals never cost the player the save.
	for odd in [null, "none", [], 4]:
		state.stats = odd
		check(not codec.decode(JSON.stringify(state)).is_empty(), "loads with stats %s" % str(odd))
	state.stats = {"ore": "-1", "bars": 5, "cogs": "3", "marks": "many", "best_floor": 0}
	var mixed = codec.decode(JSON.stringify(state)).session.stats
	check(mixed.ore == 0 and mixed.bars == 0 and mixed.cogs == 3 and mixed.marks == 0 and mixed.best_floor == 1, "only readable totals are kept")

func _reforging() -> void:
	var s = Session.new()
	s.mining.deepest = PrestigeBalance.gate_level + 3
	s.xp = preload("res://domains/player_level.gd").total_for(PrestigeBalance.gate_level + 3)
	s.bastion.best[0] = 1
	s.stats.ore = 44
	check(Reforge.apply(s, Reforge.preview(s).revision), "reforges")
	check(s.mining.deepest == 1 and s.best_floor() == PrestigeBalance.gate_level + 3 and s.stats.ore == 44, "Reforge keeps the totals and the deepest floor ever")
	check(codec.decode(codec.encode(s, 1)).session.best_floor() == PrestigeBalance.gate_level + 3, "also after a reload")

func _screen() -> void:
	check(StatisticsPage.span(59) == "0 min 59 s" and StatisticsPage.span(3600) == "1 h 0 min" and StatisticsPage.span(7384) == "2 h 3 min", "time reads well")
	var s = Session.new()
	var page = StatisticsPage.new()
	root.add_child(page)
	page.show_state(s)
	check(page.values.wave.text == "None yet" and page.values.floor.text == "1 of 30 · 3.3%", "a new game")
	for id in page.values:
		check(page.values[id].text != "", id + " is filled in")
	s.advance(1200)
	codec.catch_up(s, 100, 700)
	s.bastion.best[0] = 30
	s.bastion.best[1] = 4
	s.stats.ore = 123
	page.show_state(s)
	check(page.values.played.text == "1 min 0 s" and page.values.away.text == "10 min 0 s", "played and away are apart: %s, %s" % [page.values.played.text, page.values.away.text])
	check(page.values.wave.text == "Tier 2, wave 4" and page.values.ore.text == "123", "shows the highest tier reached")
	var before: String = codec.encode(s, 1)
	page.show_state(s)
	check(codec.encode(s, 1) == before, "showing changes nothing")
	await process_frame
	page.free()

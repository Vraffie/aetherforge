extends SceneTree
# World 1 completion and the statistics added with it: the percentage, what it
# counts, that a Reforge never lowers it, the cycle totals, saving and the screens.
const Fixture=preload("res://tests/component_fixture.gd")
const Session = preload("res://domains/excavation_session.gd")
const Save = preload("res://persistence/excavation_save.gd")
const Completion = preload("res://domains/completion.gd")
const Reforge = preload("res://domains/prestige/reforge.gd")
const Heirlooms = preload("res://domains/prestige/heirlooms.gd")
const Bench = preload("res://domains/prestige/bench.gd")
const Upgrades = preload("res://domains/mining/upgrades.gd")
const Research = preload("res://domains/research/research.gd")
const SkillTree = preload("res://domains/skills/skill_tree.gd")
const Swarm = preload("res://domains/automata/swarm.gd")
const AutomataBalance = preload("res://content/balance/automata.gd")
const Goals = preload("res://content/goals.gd")
const Venture = preload("res://content/ventures.gd")
const StatisticsPage = preload("res://ui/statistics_page.gd")
const DropBalance = preload("res://content/balance/drops.gd")
const UpgradeBalance = preload("res://content/balance/upgrades.gd")
const PrestigeBalance = preload("res://content/balance/prestige.gd")

var failures: Array[String] = []
var codec = Save.new()

func check(ok: bool, what: String) -> void:
	if not ok:
		failures.append(what)

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	_fresh()
	_rounding()
	_everything()
	_reforge_keeps()
	_cycle()
	_saving()
	_records_agree()
	_points()
	await _screen()
	for failure in failures:
		push_error(failure)
	print(JSON.stringify({"suite": "completion", "passed": failures.is_empty()}))
	quit(0 if failures.is_empty() else 1)

func _fresh() -> void:
	var s = Session.new()
	var areas := Completion.areas(s)
	check(areas.size() >= 15, "all the areas are counted")
	check(areas.all(func(a): return a.of > 0 and a.done >= 0 and a.done <= a.of), "every area is finite")
	var ids := {}
	for area in areas:
		ids[area.id] = true
	check(ids.size() == areas.size(), "area ids are unique")
	check(not ids.has("waves") and not ids.has("rocks"), "endless things are left out")
	var value := Completion.percent(s)
	check(value > 0 and value < 1000, "a new game is started but far from done: %d" % value)
	check(Completion.text(0) == "0.0%" and Completion.text(425) == "42.5%" and Completion.text(1000) == "100%", "reads as a percentage")

func _rounding() -> void:
	check(Completion.tenths_of(29, 30) == 966 and Completion.tenths_of(30, 30) == 1000 and Completion.tenths_of(99999, 100000) == 999, "an unfinished area is below 100%")
	check(Completion.tenths_of(40, 30) == 1000 and Completion.tenths_of(-3, 30) == 0 and Completion.tenths_of(1, 0) == 0, "out-of-range values are held in")
	var nearly: Array = [{"done": 1, "of": 1}, {"done": 999, "of": 1000}]
	check(Completion.tenths(nearly) == 999, "one unfinished area keeps the total below 100%")
	check(Completion.tenths([]) == 0, "nothing counted is 0")

# Sets every counted thing to its top.
func _finish(s) -> void:
	var g = s.ventures.goals
	preload("res://tests/component_fixture.gd").statistics(s, "best_floor", 30)
	# Rank 6, which opens every built Bastion tier.
	preload("res://tests/component_fixture.gd").guardians(s.guardians,{"beaten":10,"ranked":50})
	for project in Research.PROJECTS:
		preload("res://tests/component_fixture.gd").research_done(s.research,[project.id])
	s.skills.restore(SkillTree.SKILLS.keys(), SkillTree.total_cost())
	for id in Completion.WORKSHOP:
		preload("res://tests/component_fixture.gd").mining_path(s.mining,"levels",[id],UpgradeBalance.tracks[id].max)
	preload("res://tests/component_fixture.gd").automata(s.automata,{"count":Swarm.MAX_COUNT})
	preload("res://tests/component_fixture.gd").automata(s.automata,{"power":AutomataBalance.tracks.power.max})
	preload("res://tests/component_fixture.gd").automata(s.automata,{"speed":AutomataBalance.tracks.speed.max})
	preload("res://tests/component_fixture.gd").automata(s.automata,{"reach":AutomataBalance.tracks.reach.max})
	preload("res://tests/component_fixture.gd").automata(s.automata,{"shells":Swarm.SHELLS.keys()})
	for id in DropBalance.lode_upgrades:
		preload("res://tests/component_fixture.gd").lode_level(s.lodes, id, DropBalance.lode_upgrades[id].max)
	for i in range(s.bastion.best().size()):
		preload("res://tests/component_fixture.gd").bastion_path(s.bastion,"best",[i],s.bastion.TIER_UNLOCK_WAVE)
	s.bastion.configure_rank(s.guardians.rank())
	for id in PrestigeBalance.heirlooms:
		preload("res://tests/component_fixture.gd").prestige_path(s.prestige,"heirlooms",id,PrestigeBalance.heirlooms[id].max)
	for id in PrestigeBalance.great_heirlooms:
		preload("res://tests/component_fixture.gd").prestige_path(s.prestige,"great_heirlooms",id,PrestigeBalance.great_heirlooms[id].max)
	for id in PrestigeBalance.bench:
		preload("res://tests/component_fixture.gd").bench_level(s.bench,id,PrestigeBalance.bench[id].max)
	for group in Venture.GROUPS:
		for entry in group.items:
			preload("res://tests/component_fixture.gd").finds_value(s.ventures,"owned",entry.id,maxi(1, entry.max))
	for trial in Goals.TRIALS:
		Fixture.goal_append(s,"passed",trial.id)
	for track in Goals.MASTERY:
		Fixture.goal_value(s,"steps",track.id,track.steps.size())
	for feat in Goals.ACHIEVEMENTS:
		Fixture.goal_append(s,"feats",feat.id)
	for season in Goals.SEASONS:
		Fixture.goal_append(s,"honours",season.id)

func _everything() -> void:
	var s = Session.new()
	_finish(s)
	check(Completion.percent(s) == 1000, "everything done is 100%")
	check(Completion.areas(s).all(func(a): return a.done == a.of), "and every area is full")
	# Taking away any single thing drops it below 100%.
	preload("res://tests/component_fixture.gd").research_remove_leaf(s.research,Research.PROJECTS[-1].id)
	check(Completion.percent(s) < 1000, "one research short is below 100%")
	preload("res://tests/component_fixture.gd").research_done(s.research,[Research.PROJECTS[-1].id])
	var feats: Array=s.ventures.goals.state_view().feats
	feats.remove_at(0)
	Fixture.goals(s,{"feats":feats})
	check(Completion.percent(s) < 1000, "one achievement short is below 100%")
	Fixture.goal_append(s,"feats",Goals.ACHIEVEMENTS[0].id)
	preload("res://tests/component_fixture.gd").mining_path(s.mining,"levels",["edge"],0)
	check(Completion.percent(s) < 1000, "workshop levels count")
	# The workshop counts to the limit the deepest floor of World 1 allows.
	var top := Upgrades.cap("edge", 30, SkillTree.PATTERNS_LEVELS)
	preload("res://tests/component_fixture.gd").mining_path(s.mining,"levels",["edge"],top)
	check(Completion.percent(s) == 1000 and top <= UpgradeBalance.tracks.edge.max, "the reachable workshop top is enough")

# Unlock points against the 10,000 target: read from kept state, never saved,
# never lowered by a Reforge, the same after a reload.
func _points() -> void:
	var s = Session.new()
	var saved_before := JSON.stringify(codec.encode(s, 1))
	var fresh: Dictionary = s.unlock_points()
	check(JSON.stringify(codec.encode(s, 1)) == saved_before, "counting points changes nothing in the save")
	check(fresh.target == 10000 and fresh.live <= fresh.total and fresh.total <= fresh.target, "points read against the target: %s" % fresh)
	check(fresh.owned >= 0 and fresh.owned * 20 < fresh.live, "a new game holds few points: %d" % fresh.owned)
	var levels: Dictionary = preload("res://simulation/world.gd").unlock_levels(s)
	var rows: Array[Dictionary] = preload("res://content/unlocks/registry.gd").rows()
	check(levels.size() == rows.size() and rows.all(func(r): return levels.has(r.id)), "every registry row has an owned level")
	_finish(s)
	var full: Dictionary = s.unlock_points()
	check(full.owned > fresh.owned * 10 and full.owned <= full.live, "a finished world holds far more, never past what is live: %d of %d" % [full.owned, full.live])
	levels = preload("res://simulation/world.gd").unlock_levels(s)
	check(levels["hollow.guardians.10"] == 1 and levels["hollow.research.%s" % Research.PROJECTS[-1].id] == 1, "guardians and research count once each")
	check(levels["hollow.bastion_tiers.%d" % preload("res://content/bastion.gd").MAX_TIER] == 1, "rank 6 holds the last Bastion tier")
	check(levels["hollow.workshop.edge"] >= Upgrades.cap("edge", 30, SkillTree.PATTERNS_LEVELS), "the workshop reaches its top")
	check(levels.values().all(func(v): return v is int and v >= 0), "levels are whole and not negative")
	# A Reforge keeps every unlock, so points never fall, and a reload keeps them.
	var r = Session.new()
	preload("res://tests/component_fixture.gd").mining(r.mining,{"deepest":PrestigeBalance.gate_level + 5})
	r.xp.restore(preload("res://domains/player_level.gd").total_for(PrestigeBalance.gate_level + 5))
	preload("res://tests/component_fixture.gd").bastion_path(r.bastion,"best",[0],1)
	preload("res://tests/component_fixture.gd").guardians(r.guardians,{"beaten":preload("res://domains/mining/guardians.gd").passed_by(r.mining.deepest())})
	preload("res://tests/component_fixture.gd").mining_path(r.mining,"levels",["edge"],3)
	preload("res://tests/component_fixture.gd").mining_path(r.mining,"levels",["drill"],2)
	var before: int = r.unlock_points().owned
	check(Reforge.apply(r, Reforge.preview(r).revision), "reforges for points")
	check(r.unlock_points().owned >= before and before > 0, "a Reforge never lowers points: %d to %d" % [before, r.unlock_points().owned])
	var reloaded = codec.decode(codec.encode(r, 1)).session
	check(reloaded.unlock_points().owned == r.unlock_points().owned, "a reload keeps the points")

func _reforge_keeps() -> void:
	var s = Session.new()
	preload("res://tests/component_fixture.gd").mining(s.mining,{"deepest":PrestigeBalance.gate_level + 5})
	s.xp.restore(preload("res://domains/player_level.gd").total_for(PrestigeBalance.gate_level + 5))
	preload("res://tests/component_fixture.gd").bastion_path(s.bastion,"best",[0],1)
	preload("res://tests/component_fixture.gd").guardians(s.guardians,{"beaten":preload("res://domains/mining/guardians.gd").passed_by(s.mining.deepest())})
	preload("res://tests/component_fixture.gd").mining_path(s.mining,"levels",["edge"],3)
	preload("res://tests/component_fixture.gd").mining_path(s.mining,"levels",["drill"],2)
	var before := Completion.percent(s)
	check(Reforge.apply(s, Reforge.preview(s).revision), "reforges")
	check(Completion.percent(s) >= before, "a Reforge never lowers completion: %d to %d" % [before, Completion.percent(s)])
	var reloaded = codec.decode(codec.encode(s, 1)).session
	check(Completion.percent(reloaded) == Completion.percent(s), "and a reload keeps it")

func _play(s, ticks: int) -> void:
	while ticks > 0:
		s.advance(mini(ticks, 1200))
		ticks -= 1200

func _cycle() -> void:
	var s = Session.new()
	check(s.stats.view({}).cycle_known and s.stats.this_cycle(s.statistics_frame()).rocks == 0, "a new game is its first cycle")
	_play(s, 2400)
	preload("res://tests/component_fixture.gd").chests(s, "rocks", 50)
	preload("res://tests/component_fixture.gd").statistics(s, "ore", 70)
	check(s.stats.this_cycle(s.statistics_frame()).rocks == 50 and s.stats.this_cycle(s.statistics_frame()).ore == 70 and s.stats.cycle_played(s.statistics_frame()) == 2400, "the cycle counts from the start")
	preload("res://tests/component_fixture.gd").mining(s.mining,{"deepest":PrestigeBalance.gate_level})
	s.xp.restore(preload("res://domains/player_level.gd").total_for(PrestigeBalance.gate_level))
	preload("res://tests/component_fixture.gd").bastion_path(s.bastion,"best",[0],1)
	var gain: int = Reforge.preview(s).temper_gain
	check(Reforge.apply(s, Reforge.preview(s).revision), "reforges")
	check(s.stats.total("temper") == gain and s.stats.view({}).best_temper == gain and s.stats.view({}).fastest == 2400, "a Reforge records its Temper and time")
	check(s.stats.this_cycle(s.statistics_frame()).rocks == 0 and s.stats.cycle_played(s.statistics_frame()) == 0, "and starts a new cycle")
	s.advance(1200)
	preload("res://tests/component_fixture.gd").mining(s.mining,{"deepest":30})
	s.xp.restore(preload("res://domains/player_level.gd").total_for(30))
	var second: int = Reforge.preview(s).temper_gain
	check(Reforge.apply(s, Reforge.preview(s).revision), "reforges again")
	check(s.stats.total("temper") == gain + second and s.stats.view({}).best_temper == maxi(gain, second) and s.stats.view({}).fastest == 1200, "totals add up, best and fastest are kept")
	_play(s, 4000)
	preload("res://tests/component_fixture.gd").mining(s.mining,{"deepest":PrestigeBalance.gate_level})
	s.xp.restore(preload("res://domains/player_level.gd").total_for(PrestigeBalance.gate_level))
	check(Reforge.apply(s, Reforge.preview(s).revision) and s.stats.view({}).fastest == 1200, "a slower cycle is not the fastest")
	# Eight hours away, then one second of play: the floors gained away belong
	# to the cycle, so its time does too.
	_play(s, 12000)
	s.clock.credit_away(12000)
	s.advance(20)
	preload("res://tests/component_fixture.gd").mining(s.mining,{"deepest":PrestigeBalance.gate_level})
	s.xp.restore(preload("res://domains/player_level.gd").total_for(PrestigeBalance.gate_level))
	check(Reforge.apply(s, Reforge.preview(s).revision) and s.stats.view({}).fastest == 1200, "time away counts toward a cycle's time: %d" % s.stats.view({}).fastest)

func _saving() -> void:
	var s = Session.new()
	s.advance(600)
	preload("res://tests/component_fixture.gd").chests(s, "rocks", 9)
	preload("res://tests/component_fixture.gd").mining(s.mining,{"deepest":PrestigeBalance.gate_level})
	s.xp.restore(preload("res://domains/player_level.gd").total_for(PrestigeBalance.gate_level))
	preload("res://tests/component_fixture.gd").bastion_path(s.bastion,"best",[0],1)
	Reforge.apply(s, Reforge.preview(s).revision)
	preload("res://tests/component_fixture.gd").chests(s, "rocks", 20)
	var loaded = codec.decode(codec.encode(s, 1)).session
	check(loaded.stats.total("temper") == s.stats.total("temper") and loaded.stats.view({}).best_temper == s.stats.view({}).best_temper and loaded.stats.view({}).fastest == s.stats.view({}).fastest, "the new totals are saved")
	check(loaded.stats.view({}).cycle_known and loaded.stats.this_cycle(loaded.statistics_frame()).rocks == 11, "the cycle start is saved")
	# An earlier save, with Reforges and no cycle start: counted from the load on.
	var state: Dictionary = JSON.parse_string(codec.encode(s, 1))
	state.stats.erase("cycle")
	state.stats.erase("cycle_known")
	state.stats.erase("temper")
	state.stats.erase("best_temper")
	state.stats.erase("fastest")
	var old = codec.decode(JSON.stringify(state))
	check(not old.is_empty(), "an earlier save loads")
	var o = old.session
	check(not o.stats.view({}).cycle_known and o.stats.this_cycle(o.statistics_frame()).rocks == 0 and o.stats.total("temper") == 0 and o.stats.view({}).fastest == 0, "and its cycle starts at the load")
	preload("res://tests/component_fixture.gd").chests(o, "rocks", o.chests.count("rocks") + 4)
	var again = codec.decode(codec.encode(o, 1)).session
	check(not again.stats.view({}).cycle_known and again.stats.this_cycle(again.statistics_frame()).rocks == 4, "the partial cycle survives a reload")
	preload("res://tests/component_fixture.gd").mining(o.mining,{"deepest":PrestigeBalance.gate_level})
	o.xp.restore(preload("res://domains/player_level.gd").total_for(PrestigeBalance.gate_level))
	o.advance(100)
	Reforge.apply(o, Reforge.preview(o).revision)
	check(o.stats.view({}).cycle_known and o.stats.view({}).fastest == 0, "a partial cycle is never the fastest, and the next is full")
	# Bad values never refuse a save.
	for odd in [{"cycle": "x"}, {"cycle": {"ticks": "-4"}}, {"cycle": [1]}, {"temper": -5, "best_temper": "1.5", "fastest": {}}, {"cycle_known": "yes"}, {"cycle": {"ticks": "1", "away": "0", "rocks": "99999999999999999999", "ore": "0", "bars": "0"}}]:
		var bad: Dictionary = JSON.parse_string(codec.encode(s, 1))
		bad.stats.merge(odd, true)
		var result = codec.decode(JSON.stringify(bad))
		check(not result.is_empty(), "loads with stats %s" % str(odd))
		if not result.is_empty():
			var r = result.session
			check(r.stats.total("temper") >= 0 and r.stats.view({}).fastest >= 0 and r.stats.this_cycle(r.statistics_frame()).rocks >= 0, "and reads sensibly with %s" % str(odd))

func _records_agree() -> void:
	var s = Session.new()
	preload("res://tests/component_fixture.gd").guardians(s.guardians,{"beaten":3})
	preload("res://tests/component_fixture.gd").statistics(s, "best_floor", 12)
	var g = s.ventures.goals
	var records: Dictionary = g.view(s, "records")
	var heading: String = records.sections[0].title
	check(heading == "World 1 completion · " + Completion.text(Completion.percent(s)), "Records shows the same percentage: " + heading)
	check(records.sections[0].rows.size() == Completion.areas(s).size(), "and the same areas")
	check(g.checklist(s).size() == Completion.areas(s).size(), "the checklist is the completion list")

func _screen() -> void:
	var s = Session.new()
	preload("res://tests/component_fixture.gd").guardians(s.guardians,{"beaten":2})
	preload("res://tests/component_fixture.gd").statistics(s, "best_floor", 9)
	var page = StatisticsPage.new()
	root.add_child(page)
	page.show_state(s)
	check(page.total_label.text == Completion.text(Completion.percent(s)), "the screen shows the completion percentage")
	check(page.area_rows.size() == Completion.areas(s).size() and not page.areas_box.visible, "the areas are listed, folded away")
	check(page.areas_button.custom_minimum_size.y >= 48, "the fold button is a full touch target")
	var points: Dictionary = s.unlock_points()
	check(page.points_label.text.begins_with("Unlock points: %s of 10,000." % Completion.grouped(points.owned)), "the screen shows the unlock points: " + page.points_label.text)
	check(Completion.grouped(10000) == "10,000" and Completion.grouped(999) == "999" and Completion.grouped(1234567) == "1,234,567" and Completion.grouped(-1200) == "-1,200", "numbers are grouped by thousands")
	page.areas_button.pressed.emit()
	check(page.areas_box.visible and page.areas_button.text == "Hide what is counted", "and opens")
	check(page.area_rows.guardians.text == "2 of 10 · 20.0%", "an area reads done, of and percent: " + page.area_rows.guardians.text)
	check(page.values.guardians.text == "2 of 83 · 2.4%" and page.values.floor.text == "9 of 250 · 3.6%", "bounded totals show a percentage: %s / %s" % [page.values.guardians.text, page.values.floor.text])
	for id in page.values:
		check(page.values[id].text != "", id + " is filled in")
	var before: String = codec.encode(s, 1)
	page.show_state(s)
	check(codec.encode(s, 1) == before, "showing changes nothing")
	await process_frame
	page.free()

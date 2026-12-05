extends SceneTree
# Goals: trials and their rules, tasks, events, seasons, mastery, achievements,
# records, saving and the screens.
const Fixture=preload("res://tests/component_fixture.gd")
const Session = preload("res://domains/excavation_session.gd")
const Codec = preload("res://persistence/excavation_save.gd")
const Game = preload("res://simulation/game.gd")
const Content = preload("res://content/goals.gd")
const Venture = preload("res://content/ventures.gd")
const Goals = preload("res://domains/ventures/goals.gd")
const Reforge = preload("res://domains/prestige/reforge.gd")
const Screens = preload("res://domains/screens.gd")
const VenturePage = preload("res://ui/venture_page.gd")
var passed: int = 0
var failed: int = 0

func check(ok: bool, name: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		printerr("FAIL: " + name)

func _initialize() -> void:
	_tables()
	_trials()
	_rules()
	_tasks()
	_events()
	_mastery_and_feats()
	_records()
	_saving()
	_pages()
	print(JSON.stringify({"suite": "goals", "passed": failed == 0, "checks": passed + failed, "failed": failed}))
	quit(0 if failed == 0 else 1)

func _tables() -> void:
	var seen: Dictionary = {}
	for table in [Content.TRIALS, Content.TASKS, Content.EVENTS, Content.SEASONS, Content.MASTERY, Content.ACHIEVEMENTS]:
		for entry in table:
			check(not seen.has(entry.id) and entry.title != "", "%s is named once" % entry.id)
			seen[entry.id] = true
			if entry.has("effect"):
				check(Venture.EFFECTS.has(entry.effect) and entry.amount > 0, "%s reward" % entry.id)
			if entry.has("metric"):
				check(Content.METRICS.has(entry.metric), "%s metric" % entry.id)
			if entry.has("source"):
				check(Venture.SOURCES.has(entry.source), "%s source" % entry.id)
	for trial in Content.TRIALS:
		check(trial.rules.keys().all(func(rule): return Content.RULES.has(rule)) and trial.floor <= 30 and trial.rocks > 0, "%s rules" % trial.id)
	check(Content.TRIALS.any(func(trial): return trial.effect == "armour"), "a trial cuts guardian armour")
	for screen in Content.SCREENS:
		check(Venture.SCREENS.has(screen) and Screens.IDS.has(screen), "%s is a screen" % screen)

# Breaks one rock on the current floor, whatever it takes.
func _break(s) -> void:
	if s.mining.cleared():
		s.mining.repeat_floor()
	for index in range(s.mining.nodes().size()):
		if s.mining.nodes()[index] > 0:
			preload("res://tests/component_fixture.gd").mining_path(s.mining,"nodes",[index],1)
			s.strike(index)
			return

func _trials() -> void:
	var s = Session.new()
	var game = Game.new(s)
	check(not game.act("trial_start", {"id": "trial_blunt"}).ok, "a trial waits for its floor")
	preload("res://tests/component_fixture.gd").mining(s.mining,{"deepest":20})
	preload("res://tests/component_fixture.gd").mining(s.mining,{"floor_number":3})
	preload("res://tests/component_fixture.gd").mining_path(s.mining,"nodes",[0],1)
	check(game.act("trial_start", {"id": "trial_blunt"}).ok and s.mining.nodes()[0] == s.mining.node_health(), "it starts on whole rocks")
	check(not game.act("trial_start", {"id": "trial_hands"}).ok, "one trial at a time")
	_break(s)
	check(s.ventures.goals.state_view().run.rocks == 0, "a rock above the floor does not count")
	preload("res://tests/component_fixture.gd").mining(s.mining,{"floor_number":4})
	for i in range(59):
		_break(s)
	check(s.ventures.goals.state_view().run.rocks == 59 and s.ventures.bonus("sharp") == 0, "no reward before the target")
	_break(s)
	check(s.ventures.goals.state_view().run.is_empty() and s.ventures.goals.state_view().passed == ["trial_blunt"] and s.ventures.bonus("sharp") == 2, "the last rock passes it")
	check(not game.act("trial_start", {"id": "trial_blunt"}).ok, "passed once")
	check(game.act("trial_start", {"id": "trial_hands"}).ok, "the next can start")
	check(s.ventures.goals.state_view().run.left == 5 * 60 * 20 and Content.EVENT_TICKS == 30 * 60 * 20, "trials and events last their shown minutes at twenty ticks a second")
	for i in range(4):
		s.advance(1200)
	s.advance(1199)
	check(s.ventures.goals.state_view().run.left == 1, "time counts down")
	s.advance(1)
	check(s.ventures.goals.state_view().run.is_empty() and s.ventures.goals.state_view().passed.size() == 1 and "out of time" in s.ventures.goals.state_view().runs[-1], "time runs out")
	check(game.act("trial_start", {"id": "trial_hands"}).ok and game.act("trial_stop").ok and not game.act("trial_stop").ok, "free to give up and retry")
	preload("res://tests/component_fixture.gd").guardians(s.guardians,{"beaten":6})
	var armour: int = s.guardians.armour()
	check(game.act("trial_start", {"id": "trial_dull"}).ok, "the armour trial starts")
	preload("res://tests/component_fixture.gd").mining(s.mining,{"floor_number":9})
	Fixture.goal_value(s,"run","rocks",99)
	_break(s)
	check(s.guardians.armour() == maxi(0, armour - 2), "its reward cuts guardian armour")
	game.act("trial_start", {"id": "trial_hands"})
	preload("res://tests/component_fixture.gd").bastion_path(s.bastion,"best",[0],1)
	s.xp.restore(preload("res://domains/player_level.gd").total_for(20))
	check(Reforge.apply(s, Reforge.preview(s).revision), "a Reforge runs")
	check(s.ventures.goals.state_view().run.is_empty() and s.ventures.goals.state_view().passed.size() == 2 and s.ventures.bonus("armour") == 2, "it ends the running trial and keeps rewards")
	check(s.ventures.goals.state_view().runs[-1].begins_with("Reforge 1: floor 20") and "ended by Reforge" in s.ventures.goals.state_view().runs[-2], "both are in the history")

func _rules() -> void:
	var s = Session.new()
	preload("res://tests/component_fixture.gd").mining(s.mining,{"deepest":20})
	preload("res://tests/component_fixture.gd").mining(s.mining,{"damage":100})
	preload("res://tests/component_fixture.gd").mining(s.mining,{"automation_unlocked":true})
	preload("res://tests/component_fixture.gd").mining(s.mining,{"auto_enabled":true})
	preload("res://tests/component_fixture.gd").automata(s.automata,{"count":2})
	preload("res://tests/component_fixture.gd").kegs(s, {"stored":1})
	var full: int = s.strike_damage()
	s.ventures.goals.start_trial(s, "trial_warden")
	check(s.strike_damage() == (full * 25 + 99) / 100, "damage is cut")
	check(s.ventures.goals.forbids("crew") and not s.can_throw_keg(), "no crew, no kegs")
	var before: Array = s.mining.nodes().duplicate()
	preload("res://tests/component_fixture.gd").mining(s.mining,{"auto_enabled":false})
	s.advance(200)
	check(s.mining.nodes() == before, "automatons rest")
	s.ventures.goals.stop_trial(s)
	check(s.strike_damage() == full and s.can_throw_keg(), "the rules end with the trial")
	preload("res://tests/component_fixture.gd").automata(s.automata,{"count":0})
	preload("res://tests/component_fixture.gd").mining(s.mining,{"auto_enabled":true})
	s.ventures.goals.start_trial(s, "trial_hands")
	s.advance(100)
	check(s.mining.nodes() == before, "no automatic mining")
	s.ventures.goals.stop_trial(s)
	s.advance(100)
	check(s.mining.nodes() != before, "it returns")
	check(Goals.new().restrict(7) == 7, "no trial, no change")

func _tasks() -> void:
	var s = Session.new()
	var g = s.ventures.goals
	check(not g.claim(s, "task:task_quarry"), "nothing to claim yet")
	preload("res://tests/component_fixture.gd").chests(s, "rocks", 600)
	check(g.claim(s, "task:task_quarry") and s.ventures.held("shards") == 1, "a finished task pays")
	check(not g.claim(s, "task:task_quarry"), "then counts from the claim")
	preload("res://tests/component_fixture.gd").chests(s, "rocks", 850)
	check(g.claim(s, "task:task_quarry") and g.measure(s, "tasks") == 2, "and returns")
	for key in ["task:nothing", "nothing", "nothing:task_quarry", "feat:", ""]:
		check(not g.claim(s, key), "refuses '%s'" % key)

func _events() -> void:
	var s = Session.new()
	var g = s.ventures.goals
	var rush: Dictionary = Content.EVENTS[0]
	for i in range(rush.target - 1):
		s.ventures.event(s, "rock")
	preload("res://tests/component_fixture.gd").clock(s.clock,{"sim_ticks":Content.EVENT_TICKS})
	s.ventures.event(s, "rock")
	check(g.state_view().progress[rush.id] == rush.target - 1, "an event only counts while on")
	preload("res://tests/component_fixture.gd").clock(s.clock,{"sim_ticks":Content.EVENT_TICKS * Content.EVENTS.size()})
	check(g.state_view().progress[rush.id] == rush.target - 1, "progress waits for its return")
	s.ventures.event(s, "rock")
	s.ventures.event(s, "rock")
	check(g.state_view().progress[rush.id] == rush.target, "and fills")
	preload("res://tests/component_fixture.gd").clock(s.clock,{"sim_ticks":s.clock.total() + (Content.EVENT_TICKS * 13)}) # Long after, in another season.
	var season: Dictionary = Goals.season_at(Content.EVENTS.size())
	check(g.claim(s, "event:" + rush.id) and s.ventures.held("shards") == rush.shards, "a full event is claimable later")
	check(g.state_view().seasons == {season.id: 1}, "it counts for the season it filled in")
	check(not g.claim(s, "event:" + rush.id) and not g.claim(s, "season:" + season.id), "once each")
	preload("res://tests/component_fixture.gd").clock(s.clock,{"sim_ticks":0})
	for i in range(rush.target):
		s.ventures.event(s, "rock")
	check(g.claim(s, "event:" + rush.id), "a later turn fills again")
	s.ventures.event(s, "rock")
	check(not g.state_view().progress.has(rush.id), "but only once in a turn")
	Fixture.goal_value(s,"seasons",season.id,season.claims)
	var before: int = s.ventures.bonus(season.effect)
	check(g.claim(s, "season:" + season.id) and s.ventures.bonus(season.effect) == before + season.amount, "a season reward lasts")

func _mastery_and_feats() -> void:
	var s = Session.new()
	var g = s.ventures.goals
	check(not g.claim(s, "mastery:mastery_gates") and not g.claim(s, "feat:feat_gate"), "unearned")
	preload("res://tests/component_fixture.gd").guardians(s.guardians,{"beaten":6})
	var armour: int = s.guardians.armour()
	check(g.claim(s, "mastery:mastery_gates") and g.claim(s, "mastery:mastery_gates") and not g.claim(s, "mastery:mastery_gates"), "steps in order, as far as earned")
	check(s.ventures.bonus("damage") == 8, "each step adds")
	preload("res://tests/component_fixture.gd").statistics(s, "best_floor", 10)
	check(g.claim(s, "mastery:mastery_depth") and s.guardians.armour() == armour - 1, "mastery cuts armour")
	check(g.claim(s, "feat:feat_gate") and not g.claim(s, "feat:feat_gate") and s.ventures.held("shards") == 1, "an achievement pays once")
	check("First gate: shards +1" in s.ventures.finds_view().history, "claims are logged")
	s.ventures.event(s, "contract")
	check(g.claim(s, "feat:feat_deal"), "contracts are counted")

func _records() -> void:
	var s = Session.new()
	var g = s.ventures.goals
	var lines: Array = g.checklist(s)
	check(lines.all(func(line): return line[2] > 0 and line[1] <= line[2]), "every line is finite")
	s.bastion.start(3, 0)
	s.bastion.retire()
	s.advance(1)
	s.advance(1)
	check(g.state_view().runs.size() == 1 and g.state_view().runs[0].begins_with("Bastion run 1") and g.state_view().runs[0].ends_with("retired"), "a run is listed once")
	for i in range(40):
		g.record_run("line %d" % i)
	check(g.state_view().runs.size() == Goals.LOG_SIZE, "the history is bounded")
	# Everything done reads as complete.
	preload("res://tests/component_fixture.gd").guardians(s.guardians,{"beaten":10})
	preload("res://tests/component_fixture.gd").statistics(s, "best_floor", 30)
	for trial in Content.TRIALS:
		Fixture.goal_append(s,"passed",trial.id)
	for track in Content.MASTERY:
		Fixture.goal_value(s,"steps",track.id,track.steps.size())
	for feat in Content.ACHIEVEMENTS:
		Fixture.goal_append(s,"feats",feat.id)
	for season in Content.SEASONS:
		Fixture.goal_append(s,"honours",season.id)
	for group in Venture.GROUPS:
		for entry in group.items:
			preload("res://tests/component_fixture.gd").finds_value(s.ventures,"owned",entry.id,maxi(1, entry.max))
	# The rest of the list is checked to 100% in tests/completion.gd.
	var goal_lines := ["Guardians beaten", "Deepest floor", "Trials passed", "Mastery steps", "Achievements", "Season rewards", "Collectibles found", "Collectibles at top level"]
	check(g.checklist(s).filter(func(line): return goal_lines.has(line[0])).size() == goal_lines.size(), "the goal lines are listed")
	check(g.checklist(s).all(func(line): return line[1] >= line[2] or not goal_lines.has(line[0])), "the list can be finished")

func _saving() -> void:
	var s = Session.new()
	var g = s.ventures.goals
	preload("res://tests/component_fixture.gd").mining(s.mining,{"deepest":20})
	preload("res://tests/component_fixture.gd").guardians(s.guardians,{"beaten":6})
	Fixture.goal_append(s,"passed","trial_blunt")
	g.start_trial(s, "trial_dull")
	Fixture.goal_value(s,"run","rocks",7)
	preload("res://tests/component_fixture.gd").chests(s, "rocks", 1200)
	g.claim(s, "task:task_quarry")
	g.claim(s, "mastery:mastery_quarry")
	g.claim(s, "feat:feat_gate")
	s.ventures.event(s, "rock")
	s.ventures.event(s, "contract")
	Fixture.goal_value(s,"filled","event_night",0)
	Fixture.goal_value(s,"seasons","season_ember",3)
	g.claim(s, "season:season_ember")
	Fixture.goals(s,{"logged_run":"2"})
	s.apply_bonuses()
	var raw: String = Codec.new().encode(s, 0)
	var back: Dictionary = Codec.new().decode(raw)
	check(not back.is_empty(), "the save reads")
	var v = back.session.ventures.goals
	for field in ["passed", "run", "bases", "turns", "steps", "feats", "progress", "filled", "seasons", "honours", "contracts", "logged_run", "runs"]:
		check(v.state_view().get(field) == g.state_view().get(field), "%s comes back" % field)
	check(back.session.strike_damage() == s.strike_damage() and back.session.mining.ore_percent() == s.mining.ore_percent() and back.session.refinery.duration() == s.refinery.duration(), "bonuses come back")
	var data: Dictionary = JSON.parse_string(raw)
	data.ventures.erase("goals")
	var old: Dictionary = Codec.new().decode(JSON.stringify(data))
	check(not old.is_empty() and old.session.ventures.goals.state_view().passed.is_empty(), "an earlier save starts empty")
	data.ventures["goals"] = {"passed": ["trial_dull", 3, "nothing", "trial_dull"], "run": {"id": "trial_dull", "rocks": 5, "left": 5}, "bases": {"task_quarry": "-1"}, "turns": 4, "steps": {"mastery_depth": -1, "mastery_gates": 1.5}, "feats": "x", "progress": {"event_rush": -1}, "filled": {"event_rush": -2}, "seasons": {"season_ember": 3}, "honours": [null], "contracts": [], "logged_run": "x", "runs": [3, "kept"]}
	var odd: Dictionary = Codec.new().decode(JSON.stringify(data))
	check(not odd.is_empty(), "bad values never refuse a save")
	v = odd.session.ventures.goals
	check(v.state_view().passed == ["trial_dull"] and v.state_view().run.is_empty() and v.state_view().bases.is_empty() and v.state_view().turns.is_empty() and v.state_view().steps.is_empty() and v.state_view().feats.is_empty() and v.state_view().progress.is_empty() and v.state_view().filled.is_empty() and v.state_view().honours.is_empty() and v.state_view().contracts == 0 and v.state_view().runs == ["kept"] and v.bonus("armour") == 2, "bad values are dropped")
	data.ventures["goals"] = [1]
	check(not Codec.new().decode(JSON.stringify(data)).is_empty(), "nor does a wrong kind of value")

# The shared page draws the three screens and its buttons act.
func _pages() -> void:
	var s = Session.new()
	preload("res://tests/component_fixture.gd").guardians(s.guardians,{"beaten":3})
	preload("res://tests/component_fixture.gd").mining(s.mining,{"deepest":9})
	var game = Game.new(s)
	for screen in Content.SCREENS:
		var data: Dictionary = s.ventures.view(s, screen)
		check(data.intro != "" and not data.sections.is_empty(), "%s has content" % screen)
		check(not data.intro.begins_with(Venture.SCREENS.get(screen, "\n")), "%s does not repeat its subtitle" % screen)
		for section in data.sections:
			check(not section.rows.is_empty(), "%s %s has rows" % [screen, section.title])
			for row in section.rows:
				check(row.title != "" and row.text != "" and row.buttons.size() <= 1, "%s row" % screen)
				for button in row.buttons:
					check(Game.ACTIONS.has(button.action), "%s action" % screen)
		var page = VenturePage.new(screen)
		root.add_child(page)
		page.action_requested.connect(func(action: String, args: Dictionary): game.act(action, args))
		page.show_state(s)
		for button in page.buttons:
			if button.visible and not button.disabled:
				check(button.custom_minimum_size.y >= 48, "%s target" % screen)
				button.pressed.emit()
				break
		page.free()
	check(not s.ventures.goals.state_view().run.is_empty() and s.ventures.goals.state_view().steps.size() == 1 and s.ventures.goals.state_view().feats.size() == 1, "a button starts a trial and claims rewards")

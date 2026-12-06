extends SceneTree
# The action entry point: bad requests, refusals, events, what saves at once, and
# that every listed action works. Adding an action means making it succeed here.
const Game = preload("res://simulation/game.gd")
const Session = preload("res://domains/excavation_session.gd")
const Save = preload("res://persistence/excavation_save.gd")
const Reforge = preload("res://domains/prestige/reforge.gd")
const Heirlooms = preload("res://domains/prestige/heirlooms.gd")
# Written out again on purpose: changing what saves at once should need both.
const SAVES: Array[String] = ["venture_raise", "venture_equip", "venture_upgrade", "tactics", "goal_claim", "trial_start", "trial_stop", "venture_start", "venture_collect", "venture_trade", "venture_repeat", "open_coffer", "open_geode", "open_all", "sell_ore", "buy_gear", "fill_contract", "challenge_guardian", "prefer_rank_fight", "throw_keg", "buy_lode_upgrade", "survey_vein", "carve_vein", "buy_bench", "set_auto_reforge", "set_auto_carve", "set_auto_throw", "start_run", "pause_run", "resume_run", "retire_run", "set_bastion_speed", "upgrade_defense", "buy_cinder_upgrade", "skip_wave", "start_research", "cancel_research", "buy_automaton", "upgrade_automata", "buy_shell", "wear_shell", "buy_skill", "reforge", "unlock_heirloom", "upgrade_heirloom", "buy_great_heirloom", "buy_tier_heirloom", "set_guide_paused", "finish_guide", "set_pins", "see_screen", "farm_plant", "farm_harvest", "farm_replant", "farm_uproot", "provision_craft", "provision_cancel", "provision_use", "provision_away"]

var failures: Array[String] = []
var codec = Save.new()

func check(ok: bool, what: String) -> void:
	if not ok:
		failures.append(what)

func _initialize() -> void:
	_bad_requests()
	_refusals()
	_events()
	var first := _play_everything()
	var second := _play_everything()
	check(first == second, "the same actions give the same game")
	_time()
	for failure in failures:
		push_error(failure)
	print(JSON.stringify({"suite": "actions", "passed": failures.is_empty()}))
	quit(0 if failures.is_empty() else 1)

func _bad_requests() -> void:
	var game = Game.new(Session.new())
	var before: String = codec.encode(game.session, 0)
	check(game.act("print_money").error == "unknown_action", "unknown action")
	for args in [{}, {"index": "0"}, {"index": 0.0}, {"index": 0, "extra": 1}, {"other": 0}]:
		check(game.act("strike", args).error == "bad_argument", "bad arguments: %s" % args)
	check(codec.encode(game.session, 0) == before and game.sequence == 0, "bad requests change nothing")

func _refusals() -> void:
	var game = Game.new(Session.new())
	var heard: Array = []
	game.acted.connect(func(event: Dictionary): heard.append(event))
	var before: String = codec.encode(game.session, 0)
	var requests := {
		"strike": {"index": -1}, "previous_floor": {}, "next_floor": {}, "research_auto_mine": {}, "refine_all": {},
		"make_alloy": {"alloy": 99, "limit": 1}, "buy_upgrade": {"id": "nothing", "limit": 1}, "raise_power": {},
		"open_cache": {}, "open_coffer": {}, "open_geode": {}, "open_all": {}, "start_research": {"id": "nothing"}, "sell_ore": {"tier": 0, "percent": 100}, "buy_gear": {"id": "nothing"}, "fill_contract": {}, "throw_keg": {}, "buy_lode_upgrade": {"id": "nothing"}, "survey_vein": {"kind": 99}, "carve_vein": {"kind": 0}, "buy_bench": {"id": "nothing"}, "set_auto_reforge": {"on": true, "level": 20, "minutes": 15}, "challenge_guardian": {}, "prefer_rank_fight": {"on": true}, "cancel_research": {"id": "survey"}, "select_tier": {"tier": 9}, "pause_run": {}, "resume_run": {}, "retire_run": {}, "set_bastion_speed": {"speed": 3}, "upgrade_defense": {"stat": "nothing"}, "buy_cinder_upgrade": {"id": "nothing"}, "skip_wave": {},
		"upgrade_automata": {"id": "nothing"}, "buy_shell": {"id": "nothing"}, "wear_shell": {"unit": 5, "id": ""},
		"buy_skill": {"id": "nothing"}, "reforge": {"revision": "stale"}, "seed_heirlooms": {"seed": 0},
		"unlock_heirloom": {}, "upgrade_heirloom": {"id": "nothing"}, "buy_great_heirloom": {"id": "anvil"}, "buy_tier_heirloom": {"id": "sledge"}, "set_auto_carve": {"on": true}, "set_auto_throw": {"on": true}, "finish_guide": {},
		"set_pins": {"ids": ["excavation", "bastion", "forge"]}, "see_screen": {"id": "research"},
		"venture_raise": {"id": "statue_miner"}, "venture_equip": {"id": "card_pickman"}, "venture_upgrade": {"id": "card_pickman"},
		"venture_start": {"id": "cast"}, "venture_collect": {"id": "cast"}, "venture_trade": {"id": "visitor"}, "venture_repeat": {"id": "cast"},
		"goal_claim": {"id": "feat:feat_gate"}, "trial_start": {"id": "trial_blunt"}, "trial_stop": {},
		"tactics": {"op": "card", "id": "pierce"},
		"farm_plant": {"plot": 0, "crop": "embercap"}, "farm_harvest": {"plot": 0}, "farm_replant": {"plot": 0}, "farm_uproot": {"plot": 0},
		"provision_craft": {"id": "embercap_ration"}, "provision_cancel": {"index": 0}, "provision_use": {"id": "embercap_ration", "replace": false}, "provision_away": {"on": true},
	}
	for action in requests:
		var result: Dictionary = game.act(action, requests[action])
		check(result.error == "refused" and not result.ok and not result.save and result.event.is_empty(), "%s is refused" % action)
	check(codec.encode(game.session, 0) == before and not game.session.bastion.running(), "refusals change nothing")
	check(heard.is_empty() and game.sequence == 0, "refusals send no events")
	check(not game.act("seed_heirlooms", {"seed": Heirlooms.SEED_MAX + 1}).ok, "seed too large")
	check(game.act("seed_heirlooms", {"seed": 7}).ok and not game.act("seed_heirlooms", {"seed": 8}).ok and game.session.prestige.heirloom_seed() == 7, "the seed is set once")

func _events() -> void:
	var game = Game.new(Session.new())
	var heard: Array = []
	game.acted.connect(func(event: Dictionary): heard.append(event))
	preload("res://tests/component_fixture.gd").bastion(game.session.bastion,{"marks":12})
	var result: Dictionary = game.act("research_auto_mine")
	check(result.ok and result.event.lost == {"marks": 10} and result.event.gained == {}, "research reports its price")
	preload("res://tests/component_fixture.gd").mining_path(game.session.mining,"ores",[0],100)
	var batch: int = game.act("refine_all").value
	check(batch > 0 and heard[1].lost == {"ore:0": batch * game.session.refinery.cost()}, "refining reports the ore taken")
	preload("res://tests/component_fixture.gd").forge_stock(game.session.refinery,0,3)
	check(game.act("raise_power").event.lost == {"bar:0": 2}, "power reports the bars used")
	preload("res://tests/component_fixture.gd").chests(game.session, "rocks", 100000)
	var cache: Dictionary = game.act("open_cache")
	check(cache.ok and cache.value.size() == 2 and not cache.event.gained.is_empty() and cache.event.lost.is_empty(), "a cache reports what it gave")
	check(heard.size() == 4 and heard[3].sequence == 4 and heard[0].sequence == 1 and heard[0].action == "research_auto_mine", "events are numbered in order")
	var args := {"on": true}
	var event: Dictionary = game.act("set_repeat", args).event
	args.on = false
	check(event.args.on, "an event keeps its own copy of the arguments")

# Makes every action succeed once and returns the resulting save.
func _play_everything() -> String:
	var game = Game.new(Session.new())
	var s = game.session
	var done: Dictionary = {}
	var run := func(action: String, args: Dictionary = {}):
		var result: Dictionary = game.act(action, args)
		check(result.ok, "%s works (%s)" % [action, result.error])
		check(result.save == SAVES.has(action), "%s save timing" % action)
		done[action] = true
	run.call("seed_heirlooms", {"seed": 1234})
	run.call("strike", {"index": 0})
	run.call("wide_strike", {"index": 1, "near": [2]})
	preload("res://tests/component_fixture.gd").mining(s.mining,{"deepest":20})
	preload("res://tests/component_fixture.gd").mining(s.mining,{"floor_number":5})
	run.call("previous_floor")
	run.call("next_floor")
	run.call("set_repeat", {"on": true})
	preload("res://tests/component_fixture.gd").bastion(s.bastion,{"marks":10})
	run.call("research_auto_mine")
	run.call("set_auto_mine", {"on": true})
	preload("res://tests/component_fixture.gd").mining_path(s.mining,"ores",[0],100)
	run.call("refine_all")
	preload("res://tests/component_fixture.gd").forge_fill(s.refinery,100000)
	run.call("make_alloy", {"alloy": 0, "limit": 2})
	run.call("buy_upgrade", {"id": "pickaxe", "limit": 100})
	run.call("raise_power")
	preload("res://tests/component_fixture.gd").chests(s, "rocks", 100000)
	run.call("open_cache")
	run.call("open_coffer")
	preload("res://tests/component_fixture.gd").geodes(s.geodes, {"rolls":1, "found":1})
	run.call("open_geode")
	preload("res://tests/component_fixture.gd").chests(s, "rocks", s.chests.count("rocks") + 100)
	run.call("open_all")
	preload("res://tests/component_fixture.gd").mining_path(s.mining,"ores",[0],1000)
	run.call("sell_ore", {"tier": 0, "percent": 50})
	preload("res://tests/component_fixture.gd").market(s.market,{"gold":1000})
	run.call("buy_gear", {"id": "whetstone"})
	run.call("fill_contract")
	run.call("challenge_guardian") # The first one, with floor 20 reached.
	run.call("throw_keg") # Open, with floor 20 reached.
	s.navigation.restore_fresh(["research"])
	run.call("see_screen", {"id": "research"})
	preload("res://tests/component_fixture.gd").lodes(s.lodes, {"held":100})
	run.call("buy_lode_upgrade", {"id": "edge"})
	s.refinery.add(0,5)
	run.call("survey_vein", {"kind": 0})
	preload("res://tests/component_fixture.gd").vein_value(s.veins,"held",0,10)
	run.call("carve_vein", {"kind": 0})
	run.call("start_research", {"id": "survey"})
	run.call("cancel_research", {"id": "survey"})
	preload("res://tests/component_fixture.gd").bastion_path(s.bastion,"best",[0],100)
	run.call("select_tier", {"tier": 2})
	preload("res://tests/component_fixture.gd").bastion(s.bastion,{"marks":10000})
	var stat: String = s.bastion.STATS[0]
	run.call("upgrade_defense", {"stat": stat})
	preload("res://tests/component_fixture.gd").bastion(s.bastion,{"cinders":50})
	preload("res://tests/component_fixture.gd").bastion_path(s.bastion,"best",[1],100)
	run.call("buy_cinder_upgrade", {"id": "skips"})
	run.call("start_run")
	run.call("skip_wave")
	run.call("pause_run")
	run.call("resume_run")
	run.call("set_bastion_speed", {"speed": 4})
	run.call("retire_run")
	preload("res://tests/component_fixture.gd").automata(s.automata,{"cogs":1000000})
	run.call("buy_automaton")
	run.call("upgrade_automata", {"id": "power"})
	run.call("buy_shell", {"id": "breaker"})
	run.call("wear_shell", {"unit": 0, "id": "breaker"})
	run.call("buy_skill", {"id": "spark"})
	s.xp.restore(preload("res://domains/player_level.gd").total_for(20))
	run.call("reforge", {"revision": Reforge.preview(s).revision})
	preload("res://tests/component_fixture.gd").prestige(s.prestige,{"temper":100})
	run.call("unlock_heirloom")
	run.call("upgrade_heirloom", {"id": Heirlooms.FIRST})
	preload("res://tests/component_fixture.gd").guardians(s.guardians,{"beaten":7})
	run.call("buy_bench", {"id": "clockwork"})
	run.call("set_auto_reforge", {"on": true, "level": 20, "minutes": 15})
	preload("res://tests/component_fixture.gd").guardians(s.guardians,{"beaten":8})
	run.call("buy_great_heirloom", {"id": "wedge"})
	preload("res://tests/component_fixture.gd").guardians(s.guardians,{"beaten":10,"ranked":10})
	preload("res://tests/component_fixture.gd").prestige(s.prestige,{"temper":600})
	run.call("buy_tier_heirloom", {"id": "sledge"})
	s.guardians.configure_open_floor(60) # The first deep guardian stands, so there is a choice.
	run.call("prefer_rank_fight", {"on": false}) # Rank fights are the default below rank 3.
	preload("res://tests/component_fixture.gd").prestige(s.prestige,{"temper":100000})
	run.call("buy_tier_heirloom", {"id": "chisel"})
	run.call("set_auto_carve", {"on": true})
	preload("res://tests/component_fixture.gd").guardians(s.guardians,{"beaten":10,"ranked":50})
	preload("res://tests/component_fixture.gd").prestige(s.prestige,{"temper":100000000})
	run.call("buy_tier_heirloom", {"id": "fuse"})
	run.call("set_auto_throw", {"on": true})
	run.call("set_guide_paused", {"on": true})
	s.guide.restore(s.guide.encode().merged({"step":s.guide.PREVIEW},true))
	run.call("finish_guide")
	run.call("set_pins", {"ids": ["skills", "forge"]})
	preload("res://tests/component_fixture.gd").finds_value(s.ventures,"owned","card_pickman",1)
	run.call("venture_equip", {"id": "card_pickman"})
	s.ventures.give("shards",10-s.ventures.held("shards"))
	run.call("venture_upgrade", {"id": "card_pickman"})
	preload("res://tests/component_fixture.gd").statistics(s, "best_floor", 20)
	run.call("venture_start", {"id": "cast"})
	preload("res://tests/component_fixture.gd").job_value(s,"ready","cast",1)
	run.call("venture_collect", {"id": "cast"})
	preload("res://tests/component_fixture.gd").job_value(s,"ready","visitor",1)
	preload("res://tests/component_fixture.gd").mining_edit(s.mining,"ores","fill",[1000])
	run.call("venture_trade", {"id": "visitor"})
	preload("res://tests/component_fixture.gd").job_value(s,"runs","cast",3)
	run.call("venture_repeat", {"id": "cast"})
	run.call("venture_raise", {"id": "statue_miner"})
	run.call("goal_claim", {"id": "feat:feat_gate"}) # Guardians are beaten above.
	run.call("trial_start", {"id": "trial_blunt"})
	run.call("trial_stop")
	preload("res://tests/component_fixture.gd").tactics_path(s.tactics,"cards",["pierce"],1)
	run.call("tactics", {"op": "card", "id": "pierce"})
	var farm = s.ventures.farm # Cultivation opens at floor 7, reached above.
	preload("res://tests/component_fixture.gd").mining_edit(s.mining,"ores","fill",[1000])
	run.call("farm_plant", {"plot": 0, "crop": "embercap"})
	run.call("farm_uproot", {"plot": 0})
	run.call("farm_plant", {"plot": 0, "crop": "embercap"})
	preload("res://tests/component_fixture.gd").farm_nested(farm,"plots",0,"left",0)
	run.call("farm_harvest", {"plot": 0})
	run.call("farm_plant", {"plot": 0, "crop": "embercap"})
	preload("res://tests/component_fixture.gd").farm_nested(farm,"plots",0,"left",0)
	run.call("farm_replant", {"plot": 0})
	preload("res://tests/component_fixture.gd").farm_value(farm,"crops","embercap",20)
	run.call("provision_craft", {"id": "embercap_ration"})
	run.call("provision_cancel", {"index": 0})
	preload("res://tests/component_fixture.gd").farm_value(farm,"held","embercap_ration",1)
	run.call("provision_use", {"id": "embercap_ration", "replace": false})
	run.call("provision_away", {"on": true})
	for action in Game.ACTIONS:
		check(done.has(action), "%s is exercised" % action)
	for action in SAVES:
		check(done.has(action), "%s saves at once but is not an action" % action)
	return codec.encode(s, 0)

# step() is the session's own clock plus the Bastion at its run speed.
func _time() -> void:
	var game = Game.new(Session.new())
	var plain = Session.new()
	game.session.bastion.start()
	plain.bastion.start()
	preload("res://tests/component_fixture.gd").mining_path(game.session.mining,"ores",[0],100)
	preload("res://tests/component_fixture.gd").mining_path(plain.mining,"ores",[0],100)
	game.session.refine_all()
	plain.refine_all()
	game.step(400, 4)
	for i in range(400):
		plain.advance(1)
		plain.advance_bastion_tick(4)
	check(codec.encode(game.session, 0) == codec.encode(plain, 0) and game.session.bastion.kills() == plain.bastion.kills() and game.session.bastion.wave() == plain.bastion.wave(), "step matches the session clock")
	check(game.sequence == 0, "time sends no events")

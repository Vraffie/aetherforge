extends SceneTree
# Which screens can be pinned, and what a save keeps of the choice.
const Screens = preload("res://domains/screens.gd")
const Upcoming = preload("res://domains/upcoming.gd")
const MenuPage = preload("res://ui/menu_page.gd")
const Session = preload("res://domains/excavation_session.gd")
const Save = preload("res://persistence/excavation_save.gd")
const Game = preload("res://simulation/game.gd")
const Reforge = preload("res://domains/prestige/reforge.gd")
const Unlocks = preload("res://domains/unlocks.gd")
const Ladder = preload("res://domains/mining/ladder.gd")
const Guardians = preload("res://domains/mining/guardians.gd")
const PrestigeBalance = preload("res://content/balance/prestige.gd")

var failures: Array[String] = []
var codec = Save.new()

func check(ok: bool, what: String) -> void:
	if not ok:
		failures.append(what)

func _initialize() -> void:
	_pinning()
	_saving()
	_unlocking()
	_ladder()
	_upcoming()
	for failure in failures:
		push_error(failure)
	print(JSON.stringify({"suite": "screens", "passed": failures.is_empty()}))
	quit(0 if failures.is_empty() else 1)

func _pinning() -> void:
	var game = Game.new(Session.new())
	var s = game.session
	check(s.navigation.pins() == Screens.DEFAULT_PINS and Screens.valid(Screens.DEFAULT_PINS), "a new game starts with the default pins")
	for ids in [["excavation", "bastion", "forge", "skills"], ["skills", "skills"], ["nothing"], [1], [null], Screens.DEFAULT_PINS.duplicate()]:
		check(game.act("set_pins", {"ids": ids}).error == "refused", "refuses %s" % str(ids))
	check(s.navigation.pins() == Screens.DEFAULT_PINS, "refusals leave the pins")
	var wanted := ["reforge", "skills", "automatons"]
	check(game.act("set_pins", {"ids": wanted}).ok and Array(s.navigation.pins()) == wanted, "pins are kept in the order given")
	wanted.append("forge")
	check(s.navigation.pins().size() == 3, "the game keeps its own copy")
	check(game.act("set_pins", {"ids": []}).ok and s.navigation.pins().is_empty(), "the bar can be left empty")
	var detached_pins:Array=s.navigation.pins()
	detached_pins.append("forge")
	check(Screens.DEFAULT_PINS == ["excavation", "bastion", "forge"] and Session.new().navigation.pins() == Screens.DEFAULT_PINS, "the defaults are not shared")

func _saving() -> void:
	var s = Session.new()
	for pins in [["skills", "reforge"], []]:
		s.set_pins(pins)
		check(Array(codec.decode(codec.encode(s, 1)).session.navigation.pins()) == pins, "%s survives a reload" % str(pins))
	var state: Dictionary = JSON.parse_string(codec.encode(s, 1))
	state.erase("pins")
	check(codec.decode(JSON.stringify(state)).session.navigation.pins() == Screens.DEFAULT_PINS, "an earlier save gets the default pins")
	# Odd lists never cost the player the save.
	var cases := [
		["forge", Screens.DEFAULT_PINS], [null, Screens.DEFAULT_PINS], [7, Screens.DEFAULT_PINS],
		[["later_screen", "skills", 4, "skills"], ["skills"]],
		[["reforge", "skills", "forge", "bastion"], ["reforge", "skills", "forge"]],
	]
	for case in cases:
		state.pins = case[0]
		var loaded: Dictionary = codec.decode(JSON.stringify(state))
		check(not loaded.is_empty() and Array(loaded.session.navigation.pins()) == Array(case[1]), "restores %s" % str(case[0]))
	s.set_pins(["reforge"])
	preload("res://tests/component_fixture.gd").mining(s.mining,{"deepest":PrestigeBalance.gate_level})
	s.xp.restore(preload("res://domains/player_level.gd").total_for(PrestigeBalance.gate_level))
	preload("res://tests/component_fixture.gd").bastion_path(s.bastion,"best",[0],1)
	check(Reforge.apply(s, Reforge.preview(s).revision) and s.navigation.pins() == ["reforge"], "Reforge keeps the pins")

func _locked(s) -> Array:
	return Screens.IDS.filter(func(id): return not Unlocks.open(s, id))

func _ladder() -> void:
	var opened := {}
	for rung in Ladder.RUNGS:
		check(rung.name != "" and rung.gives != "" and not rung.opens.is_empty(), "%s opens something named" % rung.name)
		for id in rung.opens:
			check(not opened.has(id), "%s is opened once" % id)
			opened[id] = true
	check(Ladder.RUNGS.size() == Guardians.COUNT, "a rung for every guardian")
	var s = Session.new()
	check(not Ladder.has(s, "bench.clockwork") and Ladder.goal(s, "research.atlas") == "Beat the Heart of the Hollow on floor 30", "closed ids say who holds them")
	check(Ladder.has(s, "research.survey"), "what no guardian holds is open")
	preload("res://tests/component_fixture.gd").prestige(s.prestige,{"temper":1000})
	preload("res://tests/component_fixture.gd").research_done(s.research,["survey"],true)
	preload("res://tests/component_fixture.gd").bastion(s.bastion,{"marks":100000})
	preload("res://tests/component_fixture.gd").forge_fill(s.refinery,100000)
	check(not s.buy_bench("clockwork") and not s.research.can_start(s, "lodes"), "the bench and research wait for their guardian")
	preload("res://tests/component_fixture.gd").guardians(s.guardians,{"beaten":6})
	s._reward_guardian(5)
	check(s.navigation.fresh() == ["research"], "two projects on one screen mark it once")
	preload("res://tests/component_fixture.gd").guardians(s.guardians,{"beaten":7})
	s._reward_guardian(6)
	check(s.navigation.fresh() == ["research", "reforge"] and s.buy_bench("clockwork"), "the bench item opens and marks Reforge")
	preload("res://tests/component_fixture.gd").prestige(s.prestige,{"temper":0})
	preload("res://tests/component_fixture.gd").forge_fill(s.refinery,0)
	preload("res://tests/component_fixture.gd").bastion(s.bastion,{"marks":0})
	preload("res://tests/component_fixture.gd").prestige(s.prestige,{"reforges":1})
	var loaded = codec.decode(codec.encode(s, 1)).session
	check(loaded.navigation.fresh() == s.navigation.fresh() and loaded.navigation.access().is_empty(), "the marks survive a reload")
	check(s.see_screen("research") and not s.see_screen("research") and s.navigation.fresh() == ["reforge"], "a mark goes once")
	# A rank win re-fights a beaten guardian; what it opened was marked on the first win.
	var ranked = Session.new()
	preload("res://tests/component_fixture.gd").guardians(ranked.guardians,{"beaten":10,"ranked":2})
	ranked._reward_guardian(1)
	check(ranked.guardians.rank_of(1) == 2 and ranked.navigation.fresh().is_empty(), "a rank win marks nothing")
	# A save from before the ladder keeps what it could already use.
	var old = Session.new()
	preload("res://tests/component_fixture.gd").mining(old.mining,{"deepest":4})
	var state: Dictionary = JSON.parse_string(codec.encode(old, 1))
	state.erase("access")
	state.erase("fresh")
	var kept = codec.decode(JSON.stringify(state)).session
	check(Unlocks.open(kept, "research") and Unlocks.open(kept, "veins") and not Unlocks.open(kept, "market"), "floor 4 had Research and Veins")
	check(Ladder.has(kept, "research.atlas") and not Ladder.has(kept, "bench.clockwork"), "every project, no bench yet")
	preload("res://tests/component_fixture.gd").guardians(kept.guardians,{"beaten":2})
	kept._reward_guardian(1)
	check(kept.navigation.fresh() == ["market"], "a new opening is marked")
	kept._reward_guardian(2)
	check(kept.navigation.fresh() == ["market"], "what the save already had is not")
	check(Array(codec.decode(codec.encode(kept, 1)).session.navigation.access()) == Array(kept.navigation.access()), "kept access survives a reload")
	state.access = ["market", "nothing", 4, "market"]
	state.fresh = ["skills", "nothing", 4, "skills"]
	var odd = codec.decode(JSON.stringify(state)).session
	check(Array(odd.navigation.access()) == ["market"] and Array(odd.navigation.fresh()) == ["skills"], "odd lists never cost the save")

# Planned features are listed greyed, and nothing about them can be pressed.
func _upcoming() -> void:
	var names: Array = []
	for entry in Upcoming.NEXT + Upcoming.LATER:
		check(entry.size() == 2 and entry[0] != "" and entry[1] != "", "a planned entry says what it is: %s" % str(entry))
		check(not names.has(entry[0]) and not Screens.TITLES.values().has(entry[0]), "%s is listed once and is not a screen" % entry[0])
		names.append(entry[0])
	var menu = MenuPage.new()
	root.add_child(menu)
	menu.show_state(Session.new())
	check(menu.planned.size() == names.size(), "every planned feature is on the menu")
	check(menu.planned.all(func(tile): return tile.disabled and tile.custom_minimum_size.y >= 48 and tile.text.contains("Not built yet")), "greyed and marked as not built")
	check(menu.upcoming.visible == not names.is_empty(), "shown on the menu while something is planned")
	menu.set_editing(true)
	check(not menu.upcoming.visible, "put away while choosing pins")
	menu.free()

func _unlocking() -> void:
	var s = Session.new()
	check(_locked(s) == ["market", "research", "automatons", "skills", "lodes", "veins", "reforge", "collections", "supplies", "companions", "exploration", "cultivation", "provisions", "arcanum", "challenges", "mastery", "records", "tactics", "effigies", "regions"], "a new game has locked screens: %s" % str(_locked(s)))
	for id in Screens.IDS:
		check((Unlocks.goal(s, id) == "") == Unlocks.open(s, id), "%s has a goal only while locked" % id)
	preload("res://tests/component_fixture.gd").chests(s, "rocks", 59)
	check(Unlocks.goal(s, "skills") == "Break 60 rocks (59/60)", "the goal shows progress: " + Unlocks.goal(s, "skills"))
	preload("res://tests/component_fixture.gd").chests(s, "rocks", 60)
	check(_locked(s) == ["market", "research", "automatons", "lodes", "veins", "reforge", "collections", "supplies", "companions", "exploration", "cultivation", "provisions", "arcanum", "challenges", "mastery", "records", "tactics", "effigies", "regions"], "the first Sigil Coffer opens Skills")
	preload("res://tests/component_fixture.gd").mining(s.mining,{"damage":2})
	check(_locked(s) == ["market", "research", "lodes", "veins", "reforge", "collections", "supplies", "companions", "exploration", "cultivation", "provisions", "arcanum", "challenges", "mastery", "records", "tactics", "effigies", "regions"], "the first pickaxe upgrade opens Automatons")
	check(Unlocks.goal(s, "records") == "Beat the Rubble Warden on floor 3" and Unlocks.goal(s, "mastery") == "Beat the Seam Stalker on floor 9", "the goal screens name their guardian")
	for id in ["cultivation", "provisions"]:
		check(Unlocks.goal(s, id) == "Beat the guardian on floor 6", "%s names its goal" % id)
		var deep = Session.new()
		preload("res://tests/component_fixture.gd").statistics(deep, "best_floor", 6)
		check(not Unlocks.open(deep, id), "%s waits at floor 6" % id)
		preload("res://tests/component_fixture.gd").statistics(deep, "best_floor", 7)
		check(Unlocks.open(deep, id), "floor 7 opens %s" % id)
	preload("res://tests/component_fixture.gd").guardians(s.guardians,{"beaten":1})
	check(Unlocks.open(s, "challenges") and Unlocks.open(s, "records") and Unlocks.open(s, "regions") and not Unlocks.open(s, "mastery"), "the first guardian opens Challenges, Records and Regions")
	preload("res://tests/component_fixture.gd").mining(s.mining,{"deepest":PrestigeBalance.gate_level - 1})
	s.xp.restore(preload("res://domains/player_level.gd").total_for(PrestigeBalance.gate_level - 1))
	check(Unlocks.goal(s, "lodes") == "Beat the Lodestone Brute on floor 12", Unlocks.goal(s, "lodes"))
	preload("res://tests/component_fixture.gd").guardians(s.guardians,{"beaten":4})
	check(_locked(s) == ["lodes", "reforge", "collections", "companions", "tactics", "effigies"], "four guardians, one floor short")
	preload("res://tests/component_fixture.gd").mining(s.mining,{"deepest":PrestigeBalance.gate_level})
	s.xp.restore(preload("res://domains/player_level.gd").total_for(PrestigeBalance.gate_level))
	check(_locked(s) == ["lodes", "collections", "companions", "tactics", "effigies"], "the Reforge floor opens Reforge")
	preload("res://tests/component_fixture.gd").statistics(s, "best_floor", PrestigeBalance.gate_level)
	preload("res://tests/component_fixture.gd").mining(s.mining,{"deepest":1})
	preload("res://tests/component_fixture.gd").mining(s.mining,{"automation_unlocked":true})
	check(_locked(s) == ["lodes", "collections", "companions", "tactics", "effigies"], "so does automatic mining, and guardians stay beaten")
	check(Unlocks.goal(s, "lodes") == "Research Lode reading", Unlocks.goal(s, "lodes"))
	preload("res://tests/component_fixture.gd").research_done(s.research,["survey", "lodes"],true)
	check(_locked(s) == ["collections", "companions", "tactics", "effigies"], "the research opens Lode")
	# What was open stays open after a Reforge resets the pickaxe and the floor.
	preload("res://tests/component_fixture.gd").mining(s.mining,{"deepest":PrestigeBalance.gate_level})
	s.xp.restore(preload("res://domains/player_level.gd").total_for(PrestigeBalance.gate_level))
	preload("res://tests/component_fixture.gd").bastion_path(s.bastion,"best",[0],1)
	check(Reforge.apply(s, Reforge.preview(s).revision) and _locked(s) == ["collections", "companions", "tactics", "effigies"], "Reforge locks nothing")
	check(_locked(codec.decode(codec.encode(s, 1)).session) == ["collections", "companions", "tactics", "effigies"], "nor does a reload")
	# Games from before the Reforge count.
	for field in ["temper", "heirlooms"]:
		var old = Session.new()
		if field == "temper":
			preload("res://tests/component_fixture.gd").prestige(old.prestige,{"temper":1})
		else:
			preload("res://tests/component_fixture.gd").prestige_path(old.prestige,"heirlooms","any",1)
		check(Unlocks.open(old, "reforge"), "%s alone opens Reforge" % field)

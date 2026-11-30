extends SceneTree
# Which screens can be pinned, and what a save keeps of the choice.
const Screens = preload("res://domains/screens.gd")
const Session = preload("res://domains/excavation_session.gd")
const Save = preload("res://persistence/excavation_save.gd")
const Game = preload("res://simulation/game.gd")
const Reforge = preload("res://domains/prestige/reforge.gd")
const Unlocks = preload("res://domains/unlocks.gd")

var failures: Array[String] = []
var codec = Save.new()

func check(ok: bool, what: String) -> void:
	if not ok:
		failures.append(what)

func _initialize() -> void:
	_pinning()
	_saving()
	_unlocking()
	for failure in failures:
		push_error(failure)
	print(JSON.stringify({"suite": "screens", "passed": failures.is_empty()}))
	quit(0 if failures.is_empty() else 1)

func _pinning() -> void:
	var game = Game.new(Session.new())
	var s = game.session
	check(s.pins == Screens.DEFAULT_PINS and Screens.valid(Screens.DEFAULT_PINS), "a new game starts with the default pins")
	for ids in [["excavation", "bastion", "forge", "skills"], ["skills", "skills"], ["nothing"], [1], [null], Screens.DEFAULT_PINS.duplicate()]:
		check(game.act("set_pins", {"ids": ids}).error == "refused", "refuses %s" % str(ids))
	check(s.pins == Screens.DEFAULT_PINS, "refusals leave the pins")
	var wanted := ["reforge", "skills", "automatons"]
	check(game.act("set_pins", {"ids": wanted}).ok and Array(s.pins) == wanted, "pins are kept in the order given")
	wanted.append("forge")
	check(s.pins.size() == 3, "the game keeps its own copy")
	check(game.act("set_pins", {"ids": []}).ok and s.pins.is_empty(), "the bar can be left empty")
	s.pins.append("forge")
	check(Screens.DEFAULT_PINS == ["excavation", "bastion", "forge"] and Session.new().pins == Screens.DEFAULT_PINS, "the defaults are not shared")

func _saving() -> void:
	var s = Session.new()
	for pins in [["skills", "reforge"], []]:
		s.set_pins(pins)
		check(Array(codec.decode(codec.encode(s, 1)).session.pins) == pins, "%s survives a reload" % str(pins))
	var state: Dictionary = JSON.parse_string(codec.encode(s, 1))
	state.erase("pins")
	check(codec.decode(JSON.stringify(state)).session.pins == Screens.DEFAULT_PINS, "an earlier save gets the default pins")
	# Odd lists never cost the player the save.
	var cases := [
		["forge", Screens.DEFAULT_PINS], [null, Screens.DEFAULT_PINS], [7, Screens.DEFAULT_PINS],
		[["later_screen", "skills", 4, "skills"], ["skills"]],
		[["reforge", "skills", "forge", "bastion"], ["reforge", "skills", "forge"]],
	]
	for case in cases:
		state.pins = case[0]
		var loaded: Dictionary = codec.decode(JSON.stringify(state))
		check(not loaded.is_empty() and Array(loaded.session.pins) == Array(case[1]), "restores %s" % str(case[0]))
	s.set_pins(["reforge"])
	s.mining.deepest = Reforge.GATE_FLOOR
	s.bastion.best[0] = 1
	check(Reforge.apply(s, Reforge.preview(s).revision) and s.pins == ["reforge"], "Reforge keeps the pins")

func _locked(s) -> Array:
	return Screens.IDS.filter(func(id): return not Unlocks.open(s, id))

func _unlocking() -> void:
	var s = Session.new()
	check(_locked(s) == ["market", "research", "automatons", "skills", "lodes", "reforge"], "a new game has locked screens: %s" % str(_locked(s)))
	for id in Screens.IDS:
		check((Unlocks.goal(s, id) == "") == Unlocks.open(s, id), "%s has a goal only while locked" % id)
	s.chests.rocks_broken = 59
	check(Unlocks.goal(s, "skills") == "Break 60 rocks (59/60)", "the goal shows progress: " + Unlocks.goal(s, "skills"))
	s.chests.rocks_broken = 60
	check(_locked(s) == ["market", "research", "automatons", "lodes", "reforge"], "the first Sigil Coffer opens Skills")
	s.damage = 2
	check(_locked(s) == ["market", "research", "lodes", "reforge"], "the first pickaxe upgrade opens Automatons")
	s.mining.deepest = Reforge.GATE_FLOOR - 1
	check(_locked(s) == ["lodes", "reforge"], "one floor short")
	s.mining.deepest = Reforge.GATE_FLOOR
	check(_locked(s) == ["lodes"], "the Reforge floor opens Reforge")
	s.mining.deepest = 1
	s.automation_unlocked = true
	check(_locked(s) == ["market", "research", "lodes"], "so does automatic mining")
	check(Unlocks.goal(s, "lodes") == "Research Lode reading", Unlocks.goal(s, "lodes"))
	s.research.done.assign(["survey", "lodes"])
	check(_locked(s) == ["market", "research"], "the research opens Lode")
	# What was open stays open after a Reforge resets the pickaxe and the floor.
	s.mining.deepest = Reforge.GATE_FLOOR
	s.bastion.best[0] = 1
	check(Reforge.apply(s, Reforge.preview(s).revision) and _locked(s) == [], "Reforge locks nothing")
	check(_locked(codec.decode(codec.encode(s, 1)).session) == [], "nor does a reload")
	# Games from before the Reforge count.
	for field in ["temper", "heirlooms"]:
		var old = Session.new()
		if field == "temper":
			old.temper = 1
		else:
			old.heirlooms["any"] = 1
		check(Unlocks.open(old, "reforge"), "%s alone opens Reforge" % field)

extends SceneTree
const Session = preload("res://domains/excavation_session.gd")
const Save = preload("res://persistence/excavation_save.gd")
const Reforge = preload("res://domains/prestige/reforge.gd")
const Guardians = preload("res://domains/mining/guardians.gd")
const Grid = preload("res://domains/mining/grid.gd")
const GuardianBalance = preload("res://content/balance/guardians.gd")
const PrestigeBalance = preload("res://content/balance/prestige.gd")

var failures: int = 0

func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print(what)

# A session that has dug to `floor_number`, having beaten the guardians above it.
func at_floor(floor_number: int) -> Session:
	var s := Session.new()
	preload("res://tests/component_fixture.gd").guardians(s.guardians,{"beaten":Guardians.passed_by(floor_number)})
	s.apply_bonuses()
	preload("res://tests/component_fixture.gd").mining(s.mining,{"floor_number":floor_number})
	preload("res://tests/component_fixture.gd").mining(s.mining,{"deepest":floor_number})
	s.mining.reset_trial_nodes()
	return s

func clear_floor(s: Session) -> void:
	for i in range(Grid.NODE_COUNT):
		preload("res://tests/component_fixture.gd").mining_path(s.mining,"nodes",[i],0)

func run_ticks(s: Session, ticks: int) -> void:
	while ticks > 0:
		var step: int = mini(ticks, 1200)
		s.advance(step)
		ticks -= step

func _initialize() -> void:
	check(Guardians.floor_of(0) == 3 and Guardians.floor_of(Guardians.COUNT - 1) == Grid.MAX_FLOOR, "ten guardians, the last on the last floor")
	var armour := range(Guardians.COUNT).map(func(k): return int(Guardians.armour_of(k)))
	check(armour == [0, 1, 1, 2, 3, 4, 7, 11, 17, 26], "armour follows health: %s" % str(armour))
	var beatable := true
	for k in range(Guardians.COUNT):
		beatable = beatable and Guardians.armour_of(k) < 41 and (k == 0 or Guardians.health(k) > Guardians.health(k - 1))
	check(beatable, "the best pickaxe gets through every armour, and health rises")
	var passed := [Guardians.passed_by(1), Guardians.passed_by(3), Guardians.passed_by(4), Guardians.passed_by(30)]
	check(passed == [0, 0, 1, 9], "a guardian is passed only below its floor")

	# The gate.
	var s := at_floor(3)
	clear_floor(s)
	check(not s.mining.can_descend(), "a cleared floor with its guardian unbeaten does not lead down")
	s.mining.respawn()
	check(s.mining.floor_number() == 3 and not s.mining.cleared(), "the floor refills instead")
	var above := at_floor(2)
	clear_floor(above)
	check(above.mining.can_descend(), "floors above the guardian lead down as before")

	# When a fight can start.
	var shallow := at_floor(2)
	check(shallow.guardians.refusal(shallow) == "depth" and not shallow.challenge_guardian(), "no fight before its floor")
	check(s.guardians.refusal(s) == "" and s.challenge_guardian(), "a fight starts at its floor")
	check(not s.challenge_guardian() and s.guardians.refusal(s) == "fighting", "only one fight at a time")
	var hard := at_floor(30)
	preload("res://tests/component_fixture.gd").mining(hard.mining,{"damage":Guardians.armour_of(9)})
	check(hard.guardians.refusal(hard) == "armour" and not hard.challenge_guardian(), "no fight that cannot get through the armour")

	# A lost fight keeps its damage and starts a cooldown.
	var weak := at_floor(30)
	preload("res://tests/component_fixture.gd").mining(weak.mining,{"damage":Guardians.armour_of(9) + 1})
	preload("res://tests/component_fixture.gd").mining(weak.mining,{"automation_unlocked":false})
	weak.challenge_guardian()
	run_ticks(weak, GuardianBalance.fight_ticks)
	var hits: int = GuardianBalance.fight_ticks / weak.strike_interval()
	var each: float = weak.guardians.pierce(weak.strike_damage())
	check(weak.guardians.fight() == 0 and weak.guardians.beaten() == 9, "the fight ends on time")
	check(weak.guardians.dealt() == hits * each and weak.guardians.dealt() > 0, "every swing counts, less the armour")
	check(weak.guardians.cooldown() == GuardianBalance.cooldown_ticks and weak.guardians.refusal(weak) == "cooldown", "a lost fight starts the cooldown")
	var dealt: float = weak.guardians.dealt()
	run_ticks(weak, GuardianBalance.cooldown_ticks)
	check(weak.guardians.cooldown() == 0 and weak.guardians.dealt() == dealt and weak.challenge_guardian(), "after the cooldown the damage is still there")

	# A won fight.
	var win := at_floor(3)
	preload("res://tests/component_fixture.gd").mining(win.mining,{"damage":20})
	var item: int = Guardians.reward(0).item
	var bars: int = win.refinery.stock()[item]
	var cogs: int = win.automata.cogs()
	preload("res://tests/component_fixture.gd").mining(win.mining,{"auto_enabled":false})
	win.challenge_guardian()
	preload("res://tests/component_fixture.gd").guardians(win.guardians,{"dealt":Guardians.health(0) - 1})
	var earned: int = 20 * preload("res://domains/automata/swarm.gd").rock_cogs(3)
	run_ticks(win, win.strike_interval())
	check(win.guardians.beaten() == 1 and win.guardians.fight() == 0 and win.guardians.dealt() == 0 and win.guardians.cooldown() == 0, "the last hit beats it, with no cooldown")
	check(win.refinery.stock()[item] == bars + 4, "the first defeat gives bars")
	check(win.automata.cogs() >= cogs + earned, "and Cogs")
	check(win.mining.ceiling() == 6, "the way is open to the next guardian")
	clear_floor(win)
	check(win.mining.can_descend(), "and the cleared floor leads down")
	var last := at_floor(30)
	preload("res://tests/component_fixture.gd").mining(last.mining,{"damage":40})
	last.challenge_guardian()
	preload("res://tests/component_fixture.gd").guardians(last.guardians,{"dealt":Guardians.health(9) - 1})
	run_ticks(last, last.strike_interval())
	check(last.guardians.all_beaten() and last.guardians.target() == 0 and last.guardians.target_rank() == 2 and last.mining.ceiling() == Grid.MAX_FLOOR, "after the tenth the rank fights open")

	# Saves.
	var codec := Save.new()
	var held: Dictionary = codec.decode(codec.encode(weak, 100))
	check(not held.is_empty() and held.session.guardians.encode() == weak.guardians.encode() and held.session.mining.ceiling() == 30, "guardians survive a save, fight and all")
	var raw: Dictionary = JSON.parse_string(codec.encode(at_floor(8), 100))
	raw.erase("guardians")
	var old: Dictionary = codec.decode(JSON.stringify(raw))
	check(old.session.guardians.beaten() == 2 and old.session.mining.ceiling() == 9, "a game already past a guardian has beaten it")
	# A save from before version 7 never refuses over its guardian fields.
	var sixth: Dictionary = raw.duplicate(true)
	sixth.version = 6
	sixth.nodes = sixth.nodes.map(func(text): return int(text))
	var junk := true
	var strict := true
	for bad in [null, 7, "x", {}, {"beaten": 99, "fight": -1, "cooldown": 1.5, "swing": "a"}, {"beaten": 99, "dealt": "99999999999999999999", "fight": -1, "cooldown": 1.5, "swing": "a"}, {"beaten": 2.5, "dealt": 3}]:
		sixth["guardians"] = bad
		var loaded: Dictionary = codec.decode(JSON.stringify(sixth))
		junk = junk and not loaded.is_empty() and loaded.session.guardians.beaten() == 2 and loaded.session.guardians.dealt() == 0 and loaded.session.guardians.fight() == 0
		# From version 7, damage that cannot be read refuses the save.
		raw["guardians"] = bad
		var unreadable: bool = bad is Dictionary and bad.has("dealt")
		strict = strict and codec.decode(JSON.stringify(raw)).is_empty() == unreadable
	check(junk, "bad guardian fields never refuse a version 6 save")
	check(strict, "version 7 refuses only unreadable guardian damage")

	# Reforge.
	var r := at_floor(PrestigeBalance.gate_level)
	r.xp.restore(preload("res://domains/player_level.gd").total_for(PrestigeBalance.gate_level))
	preload("res://tests/component_fixture.gd").bastion_path(r.bastion,"best",[0],1)
	preload("res://tests/component_fixture.gd").mining(r.mining,{"damage":40})
	r.challenge_guardian()
	preload("res://tests/component_fixture.gd").guardians(r.guardians,{"dealt":5})
	var was: int = r.guardians.beaten()
	check(Reforge.apply(r, Reforge.preview(r).revision), "reforged")
	check(r.guardians.beaten() == was and r.guardians.dealt() == 5 and r.guardians.fight() == 0, "a Reforge keeps guardians beaten and stops the fight")
	check(r.mining.ceiling() == Guardians.floor_of(was), "and the dig stops at the same gate")

	print(JSON.stringify({"suite": "guardians", "passed": failures == 0}))
	quit(1 if failures > 0 else 0)

extends SceneTree
const ProgressionBalance = preload("res://content/balance/progression.gd")
# Bastion runs: their states, saving and resuming them exactly, saves whose run
# cannot be used, payouts, the enemy limit and the order of time.
const Game = preload("res://simulation/game.gd")
const Session = preload("res://domains/excavation_session.gd")
const Save = preload("res://persistence/excavation_save.gd")
const Envelope = preload("res://persistence/save_envelope.gd")
const Bastion = preload("res://domains/bastion/prototype.gd")
const RunCodec = preload("res://domains/bastion/run_codec.gd")
const MineBalance = preload("res://content/balance/mine.gd")
const FOLDER = "user://bastion_runs_test"
const SLOT = FOLDER + "/save.json"

var failures: Array[String] = []

func check(ok: bool, what: String) -> void:
	if not ok:
		failures.append(what)

func _initialize() -> void:
	_states()
	_resuming()
	_unusable_runs()
	_report_checks()
	_recovery()
	_payouts()
	_late_pay()
	_enemy_limit()
	_stable_targets()
	_new_effects()
	_shot_saves()
	_overdrive_saves()
	_cinders()
	_largest_save()
	_order_of_time()
	_reforge_leaves_bastion()
	_tier_rules()
	_every_tier_in_reach()
	_closed_tiers()
	_rank_opens_tiers()
	_upper_milestones()
	_high_tier_loads()
	_idle_gain()
	_idle_through_catch_up()
	_milestones_to_2000()
	_notices()
	_wipe()
	for failure in failures:
		push_error(failure)
	print(JSON.stringify({"suite": "bastion_runs", "passed": failures.is_empty()}))
	quit(0 if failures.is_empty() else 1)

# A session whose defense lasts several waves.
func sturdy() -> Session:
	var s := Session.new()
	preload("res://tests/component_fixture.gd").prestige(s.prestige,{"heirloom_seed":77})
	preload("res://tests/component_fixture.gd").bastion_path(s.bastion,"workshop",["force"],8)
	preload("res://tests/component_fixture.gd").bastion_path(s.bastion,"workshop",["bulwark"],8)
	preload("res://tests/component_fixture.gd").bastion_path(s.bastion,"workshop",["plating"],5)
	preload("res://tests/component_fixture.gd").bastion(s.bastion,{"marks":500})
	return s

func text(s: Session) -> String:
	return Save.new().encode(s, 0)

# The envelope keeps the clock, so a bare round trip carries it over.
func reload(s: Session) -> Session:
	var out: Session = Save.new().decode(text(s)).session
	preload("res://tests/component_fixture.gd").clock(out.clock,{"sim_ticks":s.clock.total()})
	preload("res://tests/component_fixture.gd").clock(out.clock,{"offline_ticks":s.clock.away()})
	return out

func play(s: Session, ticks: int) -> void:
	var game = Game.new(s)
	while ticks > 0:
		var batch := mini(ticks, 1200)
		game.step(batch)
		ticks -= batch

func _states() -> void:
	var s := sturdy()
	var b = s.bastion
	var game = Game.new(s)
	check(b.status() == Bastion.IDLE and not b.has_active_run(), "a new Bastion is idle")
	check(not b.pause() and not b.resume() and not b.retire(), "nothing to pause, resume or retire")
	check(game.act("start_run").ok and b.running() and b.run_serial() == 1, "start")
	check(not game.act("start_run").ok and not game.act("resume_run").ok, "no second start, nothing to resume")
	preload("res://tests/component_fixture.gd").bastion_path(b,"best",[0],100)
	check(not b.select_tier(2), "the tier is fixed during a run")
	game.step(300)
	check(game.act("pause_run").ok and b.status() == Bastion.PAUSED and b.has_active_run() and not b.running(), "pause")
	var before: String = JSON.stringify(RunCodec.encode(b))
	var world: int = s.clock.total()
	game.step(500)
	check(JSON.stringify(RunCodec.encode(b)) == before and s.clock.total() == world + 500, "a paused run waits while the world goes on")
	check(not b.pause() and not b.select_tier(2) and not b.start(), "still locked while paused")
	preload("res://tests/component_fixture.gd").bastion(b,{"charge":100000})
	var marks: int = b.marks()
	check(game.act("upgrade_defense", {"stat": "force"}).ok and b.run_levels().force == 1 and b.workshop().force == 8 and b.marks() == marks, "paused purchases cost Charge")
	check(b.level("force") == 9, "run levels still count while paused")
	_preview_checks(b, game)
	_later_stat_checks(b)
	_economy_stat_checks(b)
	check(not game.act("set_bastion_speed", {"speed": 3}).ok and not game.act("set_bastion_speed", {"speed": 1}).ok, "unknown or unchanged speed")
	check(game.act("set_bastion_speed", {"speed": 4}).ok and b.speed() == 4, "speed is chosen")
	check(game.act("resume_run").ok and b.running(), "resume")
	check(game.act("upgrade_defense", {"stat": "bulwark"}).ok, "a run bulwark level")
	var full: int = b.max_health()
	var unspent: int = b.charge()
	check(game.act("retire_run").ok and b.status() == Bastion.FINISHED, "retire")
	var summary: Dictionary = b.summary().duplicate(true)
	check(summary.reason == Bastion.RETIRED and summary.run == 1 and summary.max_health == full and summary.stats.bulwark == 9, "the summary keeps the final core")
	check(summary.unspent == unspent and b.charge() == 0 and b.max_health() < full, "unspent Charge is recorded, then gone")
	var ended := text(s)
	check(not game.act("retire_run").ok and not game.act("pause_run").ok and text(s) == ended, "a finished run takes no more actions")
	check(b.select_tier(2) and b.select_tier(1), "the tier opens again")
	check(b.start() and b.run_serial() == 2 and b.summary() == summary and b.run_bars() == 0, "the record stays until another run ends")
	# Falling.
	var weak := Session.new()
	weak.bastion.start()
	for i in range(100):
		if weak.bastion.status() != Bastion.RUNNING:
			break
		weak.advance_bastion(1200)
	var fell: Dictionary = weak.bastion.summary().duplicate(true)
	check(fell.get("reason") == Bastion.DEFEATED and Bastion.KINDS.has(fell.get("source")) and fell.health == 0, "an unupgraded run falls")
	var after := text(weak)
	weak.advance_bastion(1200)
	check(not weak.bastion.retire() and text(weak) == after, "nothing is paid twice after a fall")
	check(reload(weak).bastion.summary() == fell and reload(weak).bastion.status() == Bastion.FINISHED, "a fallen run is saved")

func _resuming() -> void:
	for cut in [0, 1, 7, 299, 300, 599, 600, 601, 899, 900, 901, 2500]:
		var a := sturdy()
		a.start_run()
		play(a, cut)
		preload("res://tests/component_fixture.gd").bastion(a.bastion,{"charge":a.bastion.charge() + (100000)})
		a.bastion.upgrade("tempo")
		a.bastion.upgrade("mend")
		play(a, 37)
		var b := reload(a)
		check(b.bastion.status() == Bastion.PAUSED, "a saved run returns paused (%d)" % cut)
		check(text(reload(b)) == text(b), "saving a paused run twice changes nothing (%d)" % cut)
		b.bastion.resume()
		check(text(b) == text(a), "the run is saved exactly (%d)" % cut)
		play(a, 3000)
		play(b, 3000)
		check(text(b) == text(a), "resuming matches uninterrupted play (%d)" % cut)
	# Through real files, as after closing the game.
	var kept := sturdy()
	kept.start_run()
	play(kept, 1000)
	_wipe()
	check(Save.new().save_slot(SLOT, kept, 100), "a running run saves")
	var opened: Dictionary = Save.new().open_slots(SLOT, [], 100)
	check(opened.can_save and not opened.has("recovery"), "and opens")
	var back: Session = opened.loaded.session
	back.bastion.resume()
	play(kept, 5000)
	play(back, 5000)
	check(text(back) == text(kept), "a reopened game reaches the same result")
	# Saves from before runs were kept.
	var old := state_of(kept)
	old.erase("bastion_runtime")
	old.defense.best[0] = 30
	old.defense.best[1] = 4
	var legacy: Dictionary = Save.new().decode(JSON.stringify(old))
	check(not legacy.has("run_problem") and legacy.session.bastion.status() == Bastion.IDLE and legacy.session.bastion.summary().is_empty(), "an earlier save has no run")
	check(legacy.session.bastion.cleared_waves() == 34, "cleared waves start from the records")

func state_of(s: Session) -> Dictionary:
	return JSON.parse_string(text(s))

# A run partway through, with enemies on the field.
func midway() -> Session:
	var s := sturdy()
	preload("res://tests/component_fixture.gd").bastion_path(s.bastion,"workshop",["force"],0) # Weak enough for enemies to gather.
	s.start_run()
	play(s, 1500)
	for i in range(20000):
		if s.bastion.enemies().size() >= 2 or not s.bastion.running():
			break
		play(s, 1)
	check(s.bastion.running() and s.bastion.enemies().size() >= 2, "the fixture has enemies on the field")
	return s

func _unusable_runs() -> void:
	var s := midway()
	var damaged := {
		"no run": func(r): r.erase("run"),
		"unknown status": func(r): r.status = "flying",
		"status as a number": func(r): r.status = 3,
		"status as a list": func(r): r.status = ["running"],
		"status as a block": func(r): r.status = {"running": true},
		"mode as a number": func(r): r.run.mode = 1,
		"mode as a switch": func(r): r.run.mode = true,
		"mode as a list": func(r): r.run.mode = ["run"],
		"zero health enemy": func(r): r.run.enemies[0][2] = "0",
		"more than full health": func(r): r.run.enemies[0][2] = str(r.run.enemies[0][3].to_int() + 1),
		"repeated enemy": func(r): r.run.enemies[1][0] = r.run.enemies[0][0],
		"unknown kind": func(r): r.run.enemies[0][1] = "giant",
		"short enemy": func(r): r.run.enemies[0].pop_back(),
		"lost enemy": func(r): r.run.enemies.pop_back(),
		"skipped with no skip": func(r): r.run["skipped"] = "1",
		"skipped not a count": func(r): r.run["skipped"] = 1,
		"number too long": func(r): r.run.charge = "99999999999999999999",
		"number not text": func(r): r.run.charge = 5,
		"negative reload": func(r): r.run.reload = -1,
		"reload past what the run could hold": func(r): r.run.reload = Bastion.reload_cap(r.run.ticks.to_int()) + 1,
		"reload not whole": func(r): r.run.reload = 1600.5,
		"level out of range": func(r): r.run.levels.force = 41,
		"core above full": func(r): r.run.health = "100000",
		"unreached wave": func(r):
			r.run.wave = 9
			r.run.paid = 8,
		"another tier": func(r): r.run.tier = 2,
		"another run": func(r): r.run.id = "7",
		"spawns ahead of time": func(r): r.run.spawned = 120,
		"unreadable summary": func(r): r["summary"] = {},
	}
	var unsupported := {
		"later rules": func(r): r.run.rules = "f9",
		"later layout": func(r): r.schema = 2,
	}
	for cases in [[damaged, RunCodec.DAMAGED], [unsupported, RunCodec.UNSUPPORTED]]:
		for name in cases[0]:
			var state := state_of(s)
			cases[0][name].call(state.bastion_runtime)
			var out: Dictionary = Save.new().decode(JSON.stringify(state))
			if out.is_empty():
				check(false, "%s keeps the rest of the save" % name)
				continue
			var b = out.session.bastion
			check(out.get("run_problem") == cases[1], "%s is %s" % [name, cases[1]])
			check(b.status() == Bastion.IDLE and b.enemies().is_empty() and b.charge() == 0 and b.marks() == s.bastion.marks() and b.best() == s.bastion.best(), "%s pays and restores nothing of the run" % name)
	var broken := state_of(s)
	broken.bastion_runtime = "x"
	check(Save.new().decode(JSON.stringify(broken)).get("run_problem") == RunCodec.DAMAGED, "a block of the wrong type")

# Rewrites the slot as a sound file around a run that cannot be used.
func spoil(path: String, s: Session, revision: int) -> String:
	var state := state_of(s)
	state.bastion_runtime.run.rules = "f9"
	var sealed := Envelope.pack(JSON.stringify(state), revision, s.clock.total(), s.clock.away())
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(sealed)
	f.close()
	return sealed

# New runs use the current curves, a run saved under the first ones keeps them,
# and each opened tier raises the workshop cap.
func _tier_rules() -> void:
	var s := sturdy()
	check(s.start_run() and s.bastion.rules() == Bastion.RULES and Bastion.RULES == "f7", "a new run uses the current rules")
	play(s, 100)
	var state := state_of(s)
	state.bastion_runtime.run.rules = "f1"
	var old: Session = Save.new().decode(JSON.stringify(state)).session
	check(old.bastion.rules() == "f1" and old.bastion.status() == Bastion.PAUSED, "a run saved under the first rules resumes under them")
	check(reload(old).bastion.rules() == "f1", "and stays so through another save")
	check(old.bastion.retire() and old.start_run() and old.bastion.rules() == "f7", "the next run uses the current rules")
	# A run saved under "f6" keeps its late waves growing by a factor each.
	var f6_state := state_of(s)
	f6_state.bastion_runtime.run.rules = "f6"
	var f6: Session = Save.new().decode(JSON.stringify(f6_state)).session
	check(f6.bastion.rules() == "f6" and reload(f6).bastion.rules() == "f6", "a run saved under f6 resumes under f6")
	var steep := late_enemy(f6)
	check(steep.max_hp == Bastion.enemy_health(100, f6.bastion.tier(), steep.kind, "f6") and steep.max_hp > 3 * Bastion.enemy_health(100, f6.bastion.tier(), steep.kind, "f7"), "and its wave 100 spawns with the old, steeper curve")
	var gentle := late_enemy(old)
	check(old.bastion.rules() == "f7" and gentle.max_hp == Bastion.enemy_health(100, old.bastion.tier(), gentle.kind, "f7"), "a new run spawns wave 100 with the f7 curve")
	var same_roster: bool = preload("res://content/bastion.gd").overlaps("f7")
	for wave in [60, 80, 90, 120]:
		for index in range(Bastion.enemy_count(wave)):
			same_roster = same_roster and Bastion.enemy_kind(wave, index, 3, "f7") == Bastion.enemy_kind(wave, index, 3, "f6")
	check(same_roster, "f7 keeps the f6 overlaps, threats and bosses")
	for wave in [1, 10, 25]:
		for tier_number in [1, 2, 10, 11, Bastion.MAX_TIER]:
			check(Bastion.enemy_health(wave, tier_number) == Bastion.enemy_health(wave, tier_number, "normal", "f6") and Bastion.enemy_damage(wave, tier_number) == Bastion.enemy_damage(wave, tier_number, "normal", "f6"), "tier %d wave %d is as under f6" % [tier_number, wave])
	for wave in [50, 100, 200, 400, 800]:
		var ratio := float(Bastion.enemy_health(wave * 2, 1)) / Bastion.enemy_health(wave, 1)
		check(ratio < 2.0 ** 2.3 and (wave < 200 or ratio > 2.0 ** 1.8) and Bastion.enemy_health(wave, 1) < Bastion.enemy_health(wave, 1, "normal", "f6"), "late waves grow as a power of the wave (x%.2f from %d to %d)" % [ratio, wave, wave * 2])
	check(Bastion.enemy_health(1, 10, "normal", "f1") > 20 * Bastion.enemy_health(1, 10), "upper tiers are far weaker than before")
	check(Bastion.enemy_health(20, 1) > Bastion.enemy_health(20, 1, "normal", "f3") and Bastion.enemy_damage(20, 1) > Bastion.enemy_damage(20, 1, "normal", "f3"), "the current rules start harder than f3")
	check(Bastion.enemy_health(100, 1) < Bastion.enemy_health(100, 1, "normal", "f3"), "and ease past the late waves so the last milestone stays in reach")
	check(Bastion.enemy_health(50, 1) < Bastion.enemy_health(50, 1, "normal", "f1"), "late waves climb more gently")

	var b = Session.new().bastion
	check(b.workshop_max() == Bastion.WORKSHOP_BASE_MAX, "the first cap")
	preload("res://tests/component_fixture.gd").bastion_path(b,"best",[0],Bastion.TIER_UNLOCK_WAVE)
	check(b.workshop_max() == Bastion.WORKSHOP_BASE_MAX + Bastion.WORKSHOP_PER_TIER, "an opened tier raises it")
	preload("res://tests/component_fixture.gd").bastion_edit(b,"best","fill",[Bastion.TIER_UNLOCK_WAVE])
	check(b.workshop_max() == Bastion.workshop_max_for(Bastion.OPEN_TIERS), "the top cap at rank 0")
	preload("res://tests/component_fixture.gd").bastion_path(b,"workshop",["force"],Bastion.WORKSHOP_BASE_MAX)
	var at_base: int = b.workshop_cost("force")
	preload("res://tests/component_fixture.gd").bastion_path(b,"workshop",["force"],b.workshop().force + (1))
	check(b.workshop_cost("force") > at_base and b.workshop_cost("force") < at_base * 1.25, "raised levels cost more, climbing gently")
	preload("res://tests/component_fixture.gd").bastion(b,{"marks":Bastion.LIMIT})
	while b.upgrade("force"):
		pass
	check(b.workshop().force == Bastion.workshop_max_for(Bastion.OPEN_TIERS), "buying stops at the cap")

	var raised := sturdy()
	preload("res://tests/component_fixture.gd").bastion_path(raised.bastion,"best",[0],Bastion.TIER_UNLOCK_WAVE)
	preload("res://tests/component_fixture.gd").bastion_path(raised.bastion,"workshop",["force"],Bastion.WORKSHOP_BASE_MAX + Bastion.WORKSHOP_PER_TIER)
	check(reload(raised).bastion.workshop().force == raised.bastion.workshop().force, "a raised level is saved")
	var beyond := state_of(raised)
	beyond.defense.workshop.force = -1
	check(Save.new().decode(JSON.stringify(beyond)).is_empty(), "a negative level is refused")

# The first enemy that wave 100 spawns in this session's run.
func late_enemy(s: Session) -> Dictionary:
	preload("res://tests/component_fixture.gd").bastion(s.bastion, {"wave": 100, "spawned": 0, "elapsed": 1, "enemies": []})
	preload("res://tests/component_fixture.gd").bastion_phase(s.bastion, "_spawn")
	return s.bastion.enemies()[0]

# With every permanent level and cheapest-first run upgrades, the last tier still
# reaches its last milestone, so no advertised reward is out of reach.
func _every_tier_in_reach() -> void:
	var b = preload("res://simulation/world.gd").create_bastion()
	preload("res://tests/component_fixture.gd").bastion_edit(b,"best","fill",[Bastion.TIER_UNLOCK_WAVE])
	preload("res://tests/component_fixture.gd").bastion_path(b,"best",[Bastion.OPEN_TIERS - 1],0)
	preload("res://tests/component_fixture.gd").bastion(b,{"tier":Bastion.OPEN_TIERS})
	preload("res://tests/component_fixture.gd").bastion(b,{"power":MineBalance.power_max})
	preload("res://tests/component_fixture.gd").bastion(b,{"ward":3})
	for stat in Bastion.STATS:
		preload("res://tests/component_fixture.gd").bastion_path(b,"workshop",[stat],b.workshop_max())
	var goal: int = Bastion.MILESTONES[-1][0]
	b.start(77, 0)
	var seconds := 0
	while b.running() and seconds < 3600 and b.best()[Bastion.OPEN_TIERS - 1] < goal:
		for round_number in range(100):
			var best := ""
			for stat in Bastion.STATS:
				if b.can_upgrade(stat) and (best == "" or b.run_cost(stat) < b.run_cost(best)):
					best = stat
			if best == "":
				break
			b.upgrade(best)
		b.advance(20)
		seconds += 1
	check(b.best()[Bastion.OPEN_TIERS - 1] >= goal, "the last milestone of the last tier is reachable (wave %d)" % b.best()[Bastion.OPEN_TIERS - 1])

func _wipe() -> void:
	DirAccess.make_dir_recursive_absolute(FOLDER)
	for file in DirAccess.get_files_at(FOLDER):
		DirAccess.remove_absolute(FOLDER + "/" + file)

func rejected() -> Array:
	return Array(DirAccess.get_files_at(FOLDER)).filter(func(name: String) -> bool: return name.contains(".rejected."))

# A good backup behind a newest file whose run cannot be used.
func two_saves() -> Dictionary:
	_wipe()
	var codec := Save.new()
	var s := midway()
	codec.save_slot(SLOT, s, 100)
	var older := text(s)
	play(s, 200)
	codec.save_slot(SLOT, s, 200)
	preload("res://tests/component_fixture.gd").bastion(s.bastion,{"marks":s.bastion.marks() + (25)})
	var spoilt := spoil(SLOT, s, 3)
	return {"older": older, "spoilt": spoilt, "marks": s.bastion.marks()}

func _recovery() -> void:
	for use_backup in [true, false]:
		var made := two_saves()
		var codec := Save.new()
		var opened: Dictionary = codec.open_slots(SLOT, [], 300)
		check(not opened.can_save and opened.has("recovery") and opened.recovery.problem == RunCodec.UNSUPPORTED and opened.recovery.backup == 1, "the player is asked")
		check(FileAccess.get_file_as_string(SLOT) == made.spoilt and rejected().is_empty(), "nothing moves before the choice")
		var done: Dictionary = codec.recover(SLOT, opened.recovery, use_backup, 300)
		check(done.get("can_save", false) and not done.loaded.has("run_problem"), "the choice opens the game")
		var b = done.loaded.session.bastion
		if use_backup:
			check(b.status() == Bastion.PAUSED and b.marks() < made.marks, "the whole backup is loaded")
			b.resume()
			var whole: Session = Save.new().decode(made.older).session
			check(JSON.stringify(RunCodec.encode(b)) == JSON.stringify(RunCodec.encode(whole.bastion)) or b.running(), "with its run")
		else:
			check(b.status() == Bastion.IDLE and b.marks() == made.marks and b.charge() == 0, "the rest goes on without the run")
		var names := rejected()
		check(names.size() == 1 and FileAccess.get_file_as_string(FOLDER + "/" + names[0]) == made.spoilt, "the unusable file is kept unchanged")
		check(codec.save_slot(SLOT, done.loaded.session, 301), "saving works again")
		check(not Save.new().open_slots(SLOT, [], 302).has("recovery"), "and the question does not return")
	# No backup to offer, and a backup that is unusable too.
	_wipe()
	var s := midway()
	spoil(SLOT, s, 1)
	spoil(SLOT + ".bak", s, 1)
	var codec := Save.new()
	var opened: Dictionary = codec.open_slots(SLOT, [], 300)
	check(opened.recovery.backup == -1 and codec.recover(SLOT, opened.recovery, true, 300).is_empty() and rejected().is_empty(), "no backup, nothing changes")
	check(codec.recover(SLOT, opened.recovery, false, 300).can_save and rejected().size() == 2, "both files are kept")
	# A run that is not valid is never written.
	_wipe()
	var bad := midway()
	preload("res://tests/component_fixture.gd").bastion(bad.bastion,{"health":0})
	check(not Save.new().save_slot(SLOT, bad, 100) and not FileAccess.file_exists(SLOT), "an impossible run is not saved")

# Past wave 25 the f7 pay climbs a quarter as fast. Older rules pay as they did.
func _late_pay() -> void:
	for tier_number in [1, 2, 20]:
		for wave_number in range(1, 26):
			check(Bastion.wave_reward(wave_number, tier_number, "f7") == Bastion.wave_reward(wave_number, tier_number, "f6"), "wave %d pays the same under f6 and f7" % wave_number)
	check(Bastion.wave_reward(75, 2, "f6") == 32 and Bastion.wave_reward(75, 2, "f7") == 17, "wave 75 pays less under f7")
	check(Bastion.wave_reward(75, 2) == Bastion.wave_reward(75, 2, "f7"), "new runs use the f7 pay")
	var falls := 0
	for wave_number in range(2, 500):
		if Bastion.wave_reward(wave_number, 1, "f7") < Bastion.wave_reward(wave_number - 1, 1, "f7"):
			falls += 1
	check(falls == 0, "f7 pay never falls from one wave to the next")
	for ruleset in ["f6", "f7"]:
		var s := Session.new()
		var b = s.bastion
		preload("res://tests/component_fixture.gd").bastion_path(b,"best",[0],200)
		b.start()
		preload("res://tests/component_fixture.gd").bastion(b,{"wave":74,"rules":ruleset})
		preload("res://tests/component_fixture.gd").bastion_phase(b,"_clear_wave",[])
		check(b.marks() == Bastion.wave_reward(74, 1, ruleset), "a run under %s is paid by its own rules" % ruleset)

func _payouts() -> void:
	var s := Session.new()
	var b = s.bastion
	preload("res://tests/component_fixture.gd").bastion_path(b,"best",[0],9)
	b.start()
	preload("res://tests/component_fixture.gd").bastion(b,{"wave":10})
	preload("res://tests/component_fixture.gd").bastion_phase(b,"_clear_wave",[])
	check(b.marks() == Bastion.wave_reward(10, 1) + 20 and b.run_marks() == b.marks() and b.paid_wave() == 10, "a milestone pays")
	b.retire()
	var marks: int = b.marks()
	b.start()
	preload("res://tests/component_fixture.gd").bastion(b,{"wave":10})
	preload("res://tests/component_fixture.gd").bastion_phase(b,"_clear_wave",[])
	check(b.marks() == marks + Bastion.wave_reward(10, 1) and b.cleared_waves() == 2, "and pays only once")
	preload("res://tests/component_fixture.gd").bastion(b,{"marks":Bastion.LIMIT - 1})
	preload("res://tests/component_fixture.gd").bastion(b,{"run_marks":0})
	preload("res://tests/component_fixture.gd").bastion_phase(b,"_clear_wave",[])
	check(b.marks() == Bastion.LIMIT and b.run_marks() == 1, "a full purse records what was paid")
	preload("res://tests/component_fixture.gd").bastion_path(b,"best",[0],24)
	preload("res://tests/component_fixture.gd").bastion(b,{"wave":25})
	preload("res://tests/component_fixture.gd").forge_stock(s.refinery,0,Bastion.LIMIT - 2)
	preload("res://tests/component_fixture.gd").bastion_phase(b,"_clear_wave",[])
	s.advance_bastion(0)
	check(s.refinery.stock()[0] == Bastion.LIMIT and b.run_bars() == 2 and b.pending_bars() == 0, "a full store records the bars it took")
	b.retire()
	check(b.summary().bars == 2, "in the summary too")
	_endless()

# Waves have no end: milestones keep coming and a deep run goes on.
func _endless() -> void:
	var waves := func(list: Array) -> Array: return list.map(func(m: Array) -> int: return m[0])
	check(waves.call(Bastion.milestones_between(0, 100)) == [10, 25, 50, 75, 100], "one milestone follows another")
	check(Bastion.milestones_between(75, 99).is_empty() and waves.call(Bastion.milestones_between(74, 75)) == [75], "each only when reached")
	var far := Session.new()
	var c = far.bastion
	preload("res://tests/component_fixture.gd").bastion_path(c,"best",[0],25) # Opens tier 2.
	preload("res://tests/component_fixture.gd").bastion_path(c,"best",[1],74)
	preload("res://tests/component_fixture.gd").bastion(c,{"tier":2})
	c.start()
	preload("res://tests/component_fixture.gd").bastion(c,{"wave":75})
	preload("res://tests/component_fixture.gd").bastion(c,{"cleared_waves":74})
	var marks: int = c.marks()
	preload("res://tests/component_fixture.gd").bastion_phase(c,"_clear_wave",[])
	check(c.marks() == marks + Bastion.wave_reward(75, 2) + 200 and c.next_milestone() == [100, "marks", 100], "a later milestone pays by tier")
	preload("res://tests/component_fixture.gd").bastion(c,{"wave":75})
	marks = c.marks()
	preload("res://tests/component_fixture.gd").bastion_phase(c,"_clear_wave",[])
	check(c.marks() == marks + Bastion.wave_reward(75, 2), "and only once")
	preload("res://tests/component_fixture.gd").bastion_path(c,"best",[1],99999)
	preload("res://tests/component_fixture.gd").bastion(c,{"wave":100000})
	preload("res://tests/component_fixture.gd").bastion(c,{"cleared_waves":99999})
	preload("res://tests/component_fixture.gd").bastion_phase(c,"_clear_wave",[])
	check(c.status() == Bastion.RUNNING and c.wave() == 100001 and c.best()[1] == 100000, "no wave is the last")
	var back = reload(far).bastion
	check(back.has_active_run() and back.wave() == 100001 and back.best()[1] == 100000, "and a deep run is saved")

func crowd(b, count: int, distance: int) -> void:
	preload("res://tests/component_fixture.gd").bastion_edit(b,"enemies","clear",[])
	for i in range(count):
		preload("res://tests/component_fixture.gd").bastion_edit(b,"enemies","append",[{"id": i, "kind": "normal", "hp": 1000000, "max_hp": 1000000, "damage": 1, "distance": distance, "step": 0, "angle": 0.0, "cooldown": 0, "wave": 1, "index": 0}])
	preload("res://tests/component_fixture.gd").bastion(b,{"next_id":count})

func _enemy_limit() -> void:
	var b = Session.new().bastion
	b.start()
	crowd(b, Bastion.MAX_ENEMIES, Bastion.SPAWN_DISTANCE)
	preload("res://tests/component_fixture.gd").bastion(b,{"elapsed":5000})
	preload("res://tests/component_fixture.gd").bastion_phase(b,"_spawn",[])
	check(b.spawned() == 0 and b.next_id() == Bastion.MAX_ENEMIES and b.spawns_waiting(), "a full field holds spawns back")
	preload("res://tests/component_fixture.gd").bastion_phase(b,"_tick",[])
	check(b.wave() == 1 and b.paid_wave() == 0 and b.marks() == 0, "a held wave is neither cleared nor paid")
	preload("res://tests/component_fixture.gd").bastion_edit(b,"enemies","pop_back",[])
	preload("res://tests/component_fixture.gd").bastion_phase(b,"_spawn",[])
	check(b.spawned() == 1 and b.enemies().size() == Bastion.MAX_ENEMIES, "a held spawn arrives when there is room")

# Equal enemies are shot in id order whatever order the list holds, in every mode.
func _stable_targets() -> void:
	var fixture = preload("res://tests/component_fixture.gd")
	for mode in ["closest", "farthest", "weakest", "toughest"]:
		var b = Session.new().bastion
		b.start()
		b.set_targeting(mode)
		fixture.bastion_edit(b, "enemies", "clear", [])
		for id in [7, 3, 5]:
			fixture.bastion_edit(b, "enemies", "append", [{"id": id, "kind": "normal", "hp": 1000000, "max_hp": 1000000, "damage": 1, "distance": 300, "step": 0, "angle": 0.0, "cooldown": 0, "wave": 1, "index": 0}])
		fixture.bastion(b, {"next_id": 8, "reload": Bastion.CHARGE_UNIT})
		fixture.bastion_phase(b, "_fire", [])
		var hit := []
		for enemy in b.enemies():
			if enemy.hp < enemy.max_hp:
				hit.append(enemy.id)
		check(hit == [3], "a tie in %s goes to the lowest id, hit %s" % [mode, hit])

# Crit, knockback and retaliation: bounded, seeded and without a side effect on the list.
func _cinders() -> void:
	var fixture = preload("res://tests/component_fixture.gd")
	var Content = preload("res://content/bastion.gd")
	check(Content.cinder_reward(9, 1) == 0 and Content.cinder_reward(10, 1) == 1 and Content.cinder_reward(30, 2) == 6, "cinders come at tenth waves, times the tier")
	# Earned once, the first time a tenth wave is cleared past the record.
	var b = Session.new().bastion
	b.start()
	fixture.bastion(b, {"wave": 10})
	fixture.bastion_phase(b, "_clear_wave")
	check(b.cinders() == 1 and b.best()[0] == 10, "the first clear of wave 10 pays a Cinder")
	fixture.bastion(b, {"wave": 10, "status": Bastion.RUNNING})
	fixture.bastion_phase(b, "_clear_wave")
	check(b.cinders() == 1, "clearing wave 10 again pays none")
	# Buying: costs rise by level, the top stops, a short purse refuses.
	check(not b.buy_cinder("tempo") and b.cinder_cost("tempo") == 5, "a Cinder short of the price buys nothing")
	fixture.bastion(b, {"cinders": 100})
	check(b.buy_cinder("tempo") and b.cinders() == 95 and not b.buy_cinder("tempo") and b.cinder_cost("tempo") == -1, "Tempo is bought once")
	check(b.buy_cinder("skips") and b.buy_cinder("skips") and b.cinders() == 95 - 6 - 12 and not b.buy_cinder("nothing"), "skips cost 6 a level; unknown ids refuse")
	check(b.speeds().has(8) and b.set_speed(8) and not Session.new().bastion.set_speed(8), "×8 needs Tempo")
	# Saving: absent until earned, exact round trip afterwards.
	var fresh := Session.new()
	check(not fresh.bastion.encode_defense().has("cinders"), "an unchanged save has no Cinder block")
	var s := Session.new()
	fixture.bastion(s.bastion, {"cinders": 7, "cinder_ups": {"headstart": 2}})
	var back := reload(s)
	check(back.bastion.cinders() == 7 and back.bastion.cinder_level("headstart") == 2, "Cinders and upgrades survive a save")
	check(JSON.stringify(back.bastion.encode_defense()) == JSON.stringify(s.bastion.encode_defense()), "the Cinder block round trips exactly")
	for bad in [{"owned": 3, "ups": {}}, {"owned": "-1", "ups": {}}, {"owned": "1", "ups": {"tempo": 2}}, {"owned": "1", "ups": {"made_up": 1}}, {"owned": "1"}]:
		var saved: Dictionary = fresh.bastion.encode_defense().duplicate(true)
		saved["cinders"] = bad
		check(not Session.new().bastion.restore_defense(saved), "a damaged Cinder block is refused: %s" % JSON.stringify(bad))
	# Head start and skips.
	var run = Session.new().bastion
	fixture.bastion_path(run, "best", [0], 30)
	fixture.bastion(run, {"cinder_ups": {"headstart": 2, "skips": 1}})
	run.start()
	check(run.wave() == 9 and run.skips() == 1, "a head start of two begins at wave 9 with one skip")
	check(run.skip_wave() and run.wave() == 10 and run.skips() == 0 and not run.skip_wave(), "a skip clears the wave and is used up")
	var past = Session.new().bastion
	fixture.bastion_path(past, "best", [0], 3)
	fixture.bastion(past, {"cinder_ups": {"headstart": 4, "skips": 4}})
	past.start()
	check(past.wave() == 4, "a head start never passes the record")
	check(not past.skip_wave(), "a skip works only up to the record")
	var kept := Session.new()
	fixture.bastion_path(kept.bastion, "best", [0], 30)
	fixture.bastion(kept.bastion, {"cinder_ups": {"headstart": 1, "skips": 2}, "cleared_waves": 30})
	check(Game.new(kept).act("start_run").ok and kept.bastion.skips() == 2 and kept.bastion.wave() == 5, "a run starts with its skips and head start")
	var resumed := reload(kept)
	check(resumed.bastion.has_active_run() and resumed.bastion.skips() == 2 and resumed.bastion.wave() == 5 and resumed.bastion.cinder_level("skips") == 2, "a saved run keeps its skips and wave")
	# A skip with enemies on the field must not make the run unsaveable.
	var game := Game.new(kept)
	for _i in 200:
		if not kept.bastion.enemies().is_empty():
			break
		game.step(5)
	check(not kept.bastion.enemies().is_empty(), "an enemy is on the field before the skip")
	check(kept.bastion.skip_wave() and kept.bastion.enemies().is_empty(), "a skip clears the enemies on the field")
	var after_skip := reload(kept)
	check(after_skip.bastion.has_active_run() and after_skip.bastion.wave() == kept.bastion.wave() and after_skip.bastion.skips() == 1 and after_skip.bastion.kills() == kept.bastion.kills(), "a run saved right after a skip loads with its wave, skips and kills")

func _lone(kind: String, hp: int, distance: int, cooldown: int = 0):
	var fixture = preload("res://tests/component_fixture.gd")
	var b = Session.new().bastion
	b.start()
	fixture.bastion_edit(b, "enemies", "clear", [])
	fixture.bastion_edit(b, "enemies", "append", [{"id": 1, "kind": kind, "hp": hp, "max_hp": hp, "damage": 1, "distance": distance, "step": 0, "angle": 0.0, "cooldown": cooldown, "wave": 1, "index": 0}])
	fixture.bastion(b, {"next_id": 2, "reload": Bastion.CHARGE_UNIT})
	return b

# Every kind saves right after it strikes, however long its own reload.
func _shot_saves() -> void:
	var fixture = preload("res://tests/component_fixture.gd")
	for kind in Bastion.KINDS:
		var s := Session.new()
		s.bastion.start()
		while s.bastion.enemies().is_empty():
			play(s, 1)
		var first: Dictionary = s.bastion.enemies()[0].duplicate()
		first.kind = kind
		first.distance = maxi(Bastion.CORE_DISTANCE, Bastion.KINDS[kind].get("stand", 0))
		first.cooldown = 0
		fixture.bastion_edit(s.bastion, "enemies", "clear", [])
		fixture.bastion_edit(s.bastion, "enemies", "append", [first])
		fixture.bastion_phase(s.bastion, "_move_and_strike", [])
		var cooldown: int = s.bastion.enemies()[0].cooldown
		var out: Dictionary = Save.new().decode(text(s))
		check(not out.is_empty() and not out.has("run_problem"), "a %s keeps the save right after it strikes (%s)" % [kind, out.get("run_problem")])
		if not out.is_empty() and not out.has("run_problem"):
			var back: Array = out.session.bastion.enemies()
			check(back.size() == 1 and back[0].cooldown == cooldown, "a %s keeps its reload through a save" % kind)

# A fire rate above one shot a tick (Overdrive on a fast build) piles reload
# up past one charge; every tick of such a run still saves and loads exactly.
func _overdrive_saves() -> void:
	var fixture = preload("res://tests/component_fixture.gd")
	var s := sturdy()
	s.bastion.start()
	fixture.bastion_path(s.bastion, "run_levels", ["tempo"], Bastion.RUN_MAX)
	fixture.bastion_path(s.bastion, "kit", ["effects", "tempo"], 300)
	fixture.bastion_path(s.bastion, "timers", ["burst"], Bastion.TIMERS.burst)
	check(s.bastion.reload_rate() > Bastion.CHARGE_UNIT, "the test build fires faster than one shot a tick: %d" % s.bastion.reload_rate())
	while s.bastion.enemies().is_empty():
		play(s, 1)
	# One enemy in range that never falls, so every tick fires one shot.
	var tank: Dictionary = s.bastion.enemies()[0].duplicate()
	tank.merge({"kind": "normal", "hp": 1000000000, "max_hp": 1000000000, "damage": 1, "distance": 300, "cooldown": 0}, true)
	fixture.bastion_edit(s.bastion, "enemies", "clear", [])
	fixture.bastion_edit(s.bastion, "enemies", "append", [tank])
	var piled := 0
	var failed := 0
	for i in 400:
		play(s, 1)
		var held: int = s.bastion.reload()
		if held <= Bastion.CHARGE_UNIT:
			continue
		piled += 1
		var out: Dictionary = Save.new().decode(text(s))
		if out.is_empty() or out.has("run_problem") or out.session.bastion.reload() != held:
			failed += 1
	check(piled > 0, "Overdrive piles reload past one charge")
	check(failed == 0, "every tick with piled reload saves and loads (%d of %d failed)" % [failed, piled])
	check(Bastion.reload_cap(0) == Bastion.CHARGE_UNIT and Bastion.reload_cap(1 << 62) <= 1 << 53, "the reload bound starts at one charge and stays exact in a save")

func _new_effects() -> void:
	var fixture = preload("res://tests/component_fixture.gd")
	var b = _lone("normal", 1000000, 300)
	var plain: int = b.weapon_damage()
	fixture.bastion_path(b, "kit", ["effects", "crit"], 100)
	fixture.bastion_phase(b, "_fire", [])
	check(1000000 - b.enemies()[0].hp == plain * 2, "a sure crit hits for double")
	var rolls := 0
	for clock in range(1000):
		var c = _lone("normal", 1000000, 300)
		fixture.bastion_path(c, "kit", ["effects", "crit"], 30)
		fixture.bastion(c, {"clock": clock})
		fixture.bastion_phase(c, "_fire", [])
		if 1000000 - c.enemies()[0].hp == c.weapon_damage() * 2:
			rolls += 1
	check(rolls > 230 and rolls < 370, "a 30%% crit lands about 30%% of the time, got %d in 1000" % rolls)
	var again = _lone("normal", 1000000, 300)
	fixture.bastion_path(again, "kit", ["effects", "crit"], 30)
	fixture.bastion(again, {"clock": 17})
	fixture.bastion_phase(again, "_fire", [])
	var twin = _lone("normal", 1000000, 300)
	fixture.bastion_path(twin, "kit", ["effects", "crit"], 30)
	fixture.bastion(twin, {"clock": 17})
	fixture.bastion_phase(twin, "_fire", [])
	check(again.enemies()[0].hp == twin.enemies()[0].hp, "the same tick rolls the same crit")
	var back = _lone("normal", 1000000, 300)
	fixture.bastion_path(back, "kit", ["effects", "knock"], 120)
	fixture.bastion_phase(back, "_fire", [])
	check(back.enemies()[0].distance == 420, "a hit pushes the enemy back")
	var edge = _lone("normal", 1000000, Bastion.SPAWN_DISTANCE - 10)
	fixture.bastion_path(edge, "kit", ["effects", "knock"], 300)
	fixture.bastion(edge, {"enemies": edge.enemies()})
	fixture.bastion_phase(edge, "_fire", [])
	check(edge.enemies().is_empty() or edge.enemies()[0].distance <= Bastion.SPAWN_DISTANCE, "a push never goes past the spawn ring")
	var boss = _lone("titan", 1000000, 300)
	fixture.bastion_path(boss, "kit", ["effects", "knock"], 120)
	fixture.bastion_phase(boss, "_fire", [])
	check(boss.enemies()[0].distance == 300, "a boss is not pushed")
	var thorny = _lone("normal", 1000000, Bastion.CORE_DISTANCE)
	fixture.bastion_path(thorny, "kit", ["effects", "thorns"], 200)
	var shot: int = thorny.weapon_damage()
	fixture.bastion_phase(thorny, "_move_and_strike", [])
	check(1000000 - thorny.enemies()[0].hp == shot * 2, "a striker takes thorns damage")
	var fragile = _lone("normal", 1, Bastion.CORE_DISTANCE)
	fixture.bastion_path(fragile, "kit", ["effects", "thorns"], 100)
	fixture.bastion_phase(fragile, "_move_and_strike", [])
	check(fragile.enemies().is_empty() and fragile.kills() == 1, "thorns can kill, and the kill counts")
	var quiet = _lone("normal", 1000000, Bastion.CORE_DISTANCE, 5)
	fixture.bastion_path(quiet, "kit", ["effects", "thorns"], 200)
	fixture.bastion_phase(quiet, "_move_and_strike", [])
	check(quiet.enemies()[0].hp == 1000000, "no strike, no thorns")

# The largest run the rules allow still fits the file limit.
func _largest_save() -> void:
	_wipe()
	var s := Session.new()
	preload("res://tests/component_fixture.gd").prestige(s.prestige,{"heirloom_seed":77})
	var b = s.bastion
	preload("res://tests/component_fixture.gd").bastion_edit(b,"best","fill",[Bastion.MAX_BEST])
	preload("res://tests/component_fixture.gd").bastion(b,{"marks":Bastion.LIMIT})
	for stat in Bastion.STATS:
		preload("res://tests/component_fixture.gd").bastion_path(b,"workshop",[stat],Bastion.WORKSHOP_TOP)
	preload("res://tests/component_fixture.gd").bastion(b,{"tier":Bastion.OPEN_TIERS})
	preload("res://tests/component_fixture.gd").bastion(b,{"run_serial":Bastion.LIMIT - 2})
	b.start(s.prestige.heirloom_seed(), Bastion.LIMIT)
	b.retire()
	b.start(s.prestige.heirloom_seed(), Bastion.LIMIT)
	var huge := 1000000000000000000
	preload("res://tests/component_fixture.gd").bastion(b,{"wave":Bastion.MAX_BEST})
	preload("res://tests/component_fixture.gd").bastion(b,{"paid_wave":Bastion.MAX_BEST - 1})
	preload("res://tests/component_fixture.gd").bastion(b,{"cleared_waves":huge})
	preload("res://tests/component_fixture.gd").bastion(b,{"elapsed":huge})
	preload("res://tests/component_fixture.gd").bastion(b,{"clock":huge})
	preload("res://tests/component_fixture.gd").bastion(b,{"base_ticks":huge})
	preload("res://tests/component_fixture.gd").bastion(b,{"spawned":Bastion.enemy_count(b.wave())})
	preload("res://tests/component_fixture.gd").bastion(b,{"charge":Bastion.LIMIT})
	preload("res://tests/component_fixture.gd").bastion(b,{"run_marks":Bastion.LIMIT})
	preload("res://tests/component_fixture.gd").bastion(b,{"run_bars":Bastion.LIMIT})
	for stat in Bastion.STATS:
		preload("res://tests/component_fixture.gd").bastion_path(b,"run_levels",[stat],Bastion.RUN_MAX)
	preload("res://tests/component_fixture.gd").bastion(b,{"health":b.max_health()})
	var most: int = RunCodec.VALUE_MAX
	for i in range(Bastion.MAX_ENEMIES):
		preload("res://tests/component_fixture.gd").bastion_edit(b,"enemies","append",[{"id": huge + i, "kind": "normal", "hp": most, "max_hp": most, "damage": most, "distance": Bastion.SPAWN_DISTANCE, "step": Bastion.ANGLE_STEPS - 1, "angle": Bastion.angle_of(Bastion.ANGLE_STEPS - 1), "cooldown": Bastion.STRIKE_INTERVAL - 1, "wave": Bastion.MAX_BEST, "index": Bastion.enemy_count(Bastion.MAX_BEST) - 1}])
	preload("res://tests/component_fixture.gd").bastion(b,{"next_id":huge + Bastion.MAX_ENEMIES})
	preload("res://tests/component_fixture.gd").bastion(b,{"kills":b.next_id() - Bastion.MAX_ENEMIES})
	var codec := Save.new()
	check(codec.save_slot(SLOT, s, 100), "the largest run saves")
	var size := FileAccess.get_file_as_bytes(SLOT).size()
	print("largest Bastion save: %d bytes" % size)
	check(size > 0 and size < Save.MAX_BYTES / 2 and Save.MAX_BYTES < Save.NEWER_BYTES, "with room to spare")
	var back: Dictionary = codec.read_valid(SLOT)
	check(not back.is_empty() and not back.has("run_problem") and back.session.bastion.enemies().size() == Bastion.MAX_ENEMIES, "and loads")
	# A file from a later build is still recognised and left alone.
	var later: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SLOT))
	later.content = Envelope.CONTENT + 1
	later.checksum = Envelope._checksum(Envelope.CONTENT + 1, later.revision, later.sim_ticks, later.offline_ticks, later.state)
	var f := FileAccess.open(SLOT, FileAccess.WRITE)
	f.store_string(JSON.stringify(later))
	f.close()
	var opened: Dictionary = codec.open_slots(SLOT, [], 200)
	check(not opened.can_save and opened.loaded.is_empty() and rejected().is_empty(), "a newer save is refused")

# A session whose automatic Reforge falls due 500 ticks from now, mid-run.
func due_soon() -> Session:
	var s := sturdy()
	preload("res://tests/component_fixture.gd").prestige(s.prestige,{"reforges":40})
	preload("res://tests/component_fixture.gd").prestige(s.prestige,{"temper":100})
	s.navigation.restore_access(["bench.clockwork"])
	s.buy_bench("clockwork")
	preload("res://tests/component_fixture.gd").clock(s.clock,{"sim_ticks":5000})
	s.set_auto_reforge(true, 15, 5)
	preload("res://tests/component_fixture.gd").guardians(s.guardians,{"beaten":s.guardians.passed_by(20)})
	s.apply_bonuses()
	preload("res://tests/component_fixture.gd").mining(s.mining,{"floor_number":20})
	preload("res://tests/component_fixture.gd").mining(s.mining,{"deepest":20})
	s.xp.restore(preload("res://domains/player_level.gd").total_for(20))
	s.mining.reset_trial_nodes()
	preload("res://tests/component_fixture.gd").clock(s.clock,{"sim_ticks":s.bench.since() + 5 * s.bench.MINUTE_TICKS - 500})
	s.start_run()
	return s

# A Reforge keeps what the Bastion has earned: workshop levels, open tiers, best
# waves, its loadout and the running run itself.
func _reforge_leaves_bastion() -> void:
	var s := due_soon()
	var b = s.bastion
	var kept := {}
	for stat in Bastion.STATS:
		kept[stat] = b.level(stat)
	var tiers: int = b.unlocked_tier()
	var game = Game.new(s)
	game.step(499, 2)
	var best_before: Array = RunCodec.encode(b).get("best", [])
	var loadout_before: Variant = RunCodec.encode(b).get("loadout", {})
	game.step(701, 2)
	check(s.prestige.reforges() == 41, "the Reforge happened")
	var levels_after := {}
	for stat in Bastion.STATS:
		levels_after[stat] = b.level(stat)
	check(levels_after == kept and b.unlocked_tier() >= tiers, "a Reforge keeps workshop levels and open tiers")
	check(RunCodec.encode(b).get("loadout", {}) == loadout_before, "a Reforge keeps the loadout")
	check(best_before.size() <= RunCodec.encode(b).get("best", []).size() and b.running(), "a Reforge keeps best waves and the run")

func _order_of_time() -> void:
	var results: Array[String] = []
	for parts in [[1200], [499, 1, 700], [500, 700], [7, 600, 593]]:
		var s := due_soon()
		var game = Game.new(s)
		for part in parts:
			game.step(part, 2)
		check(s.prestige.reforges() == 41, "one automatic Reforge in %s" % [parts])
		check(s.bastion.running() and s.bastion.base_ticks() == 1200, "the run goes on through it")
		results.append(text(s))
	var single := due_soon()
	var game = Game.new(single)
	for i in range(1200):
		game.step(1, 2)
	results.append(text(single))
	check(results.all(func(result: String) -> bool: return result == results[0]), "the same time in any parts gives the same game")
	var away := due_soon()
	var run: String = JSON.stringify(RunCodec.encode(away.bastion))
	Save.new().catch_up(away, 1000000, 1000000 + 3600)
	check(away.prestige.reforges() == 40 and JSON.stringify(RunCodec.encode(away.bastion)) == run, "time away neither fights nor reforges")
	var idle := midway()
	var before := text(idle)
	var other = Game.new(idle)
	check(other.step(-1).is_empty() and other.step(1201).is_empty() and other.step(100, 3).is_empty() and other.step(0).is_empty() and text(idle) == before, "bad or empty steps change nothing")

func _notices() -> void:
	var s := sturdy()
	var game = Game.new(s)
	var heard: Array = []
	game.progressed.connect(func(event: Dictionary): heard.append(event))
	game.act("start_run")
	for i in range(2):
		game.step(900)
	check(heard.size() >= 1 and heard[0].kind == "wave" and heard[0].wave == 1 and heard[0].run == 1, "a cleared wave is reported")
	check(not game.take_save_request(), "an ordinary wave waits for the timed save")
	preload("res://tests/component_fixture.gd").bastion_path(s.bastion,"best",[0],0)
	preload("res://tests/component_fixture.gd").bastion(s.bastion,{"wave":10})
	preload("res://tests/component_fixture.gd").bastion(s.bastion,{"paid_wave":9})
	heard.clear()
	for i in range(3):
		if heard.is_empty():
			game.step(900)
	check(heard.any(func(e): return e.kind == "milestone" and e.wave == 10), "a milestone is reported")
	check(game.take_save_request() and not game.take_save_request(), "and asks for one save")
	preload("res://tests/component_fixture.gd").bastion(s.bastion,{"health":1})
	preload("res://tests/component_fixture.gd").bastion(s.bastion,{"shield":0})
	preload("res://tests/component_fixture.gd").bastion_path(s.bastion,"workshop",["mend"],0)
	heard.clear()
	for i in range(20):
		if s.bastion.running():
			game.step(1200)
	check(s.bastion.status() == Bastion.FINISHED and heard.filter(func(e): return e.kind == "finished").size() == 1, "the end is reported once")
	check(game.take_save_request(), "and saved")


# The 1/10/max preview matches what repeated purchases really cost, and changes nothing.
func _preview_checks(b, game) -> void:
	var before: String = JSON.stringify(RunCodec.encode(b))
	var one: Dictionary = b.upgrade_preview("tempo", 1)
	var ten: Dictionary = b.upgrade_preview("tempo", 10)
	var most: Dictionary = b.upgrade_preview("tempo", 0)
	check(JSON.stringify(RunCodec.encode(b)) == before, "a preview changes nothing")
	check(one.count == 1 and one.cost == b.run_cost("tempo") and one.level == b.run_levels().tempo + 1, "preview of one level")
	check(ten.count == 10 and ten.cost > one.cost * 10 and ten.level == b.run_levels().tempo + 10, "preview of ten levels")
	check(most.count >= ten.count and most.cost <= b.charge() / 100 and most.level <= b.RUN_MAX, "max stays within Charge and the run cap")
	var paid: int = b.charge()
	var bought := 0
	for i in range(ten.count):
		if game.act("upgrade_defense", {"stat": "tempo"}).ok:
			bought += 1
	check(bought == ten.count and paid - b.charge() == ten.cost * 100, "buying a previewed amount costs exactly the preview")
	check(b.upgrade_preview("tempo", 0).count >= 0 and b.upgrade_preview("tempo", 1000).level <= b.RUN_MAX, "an oversized amount stops at the cap")



# Precision, split and barbs feed crit, scatter and thorns, within the effect bounds, and
# an older saved run or workshop without them loads with zero.
func _later_stat_checks(b) -> void:
	check(Bastion.STAT_EFFECTS.keys().all(func(stat): return Bastion.LATER_STATS.has(stat)), "only later stats feed effects")
	var crit: int = b.fx("crit")
	preload("res://tests/component_fixture.gd").bastion_path(b, "run_levels", ["precision"], 7)
	check(b.fx("crit") == crit + 7 and b.fx("crit") <= 100, "precision adds crit")
	preload("res://tests/component_fixture.gd").bastion_path(b, "run_levels", ["precision"], 5000)
	check(b.fx("crit") <= 100, "crit stays within its bound")
	preload("res://tests/component_fixture.gd").bastion_path(b, "run_levels", ["precision"], 0)
	preload("res://tests/component_fixture.gd").bastion_path(b, "run_levels", ["barbs"], 4)
	check(b.fx("thorns") >= 8 and b.stat_text("barbs").begins_with("8%"), "barbs add thorns")
	preload("res://tests/component_fixture.gd").bastion_path(b, "run_levels", ["barbs"], 0)
	var older: Dictionary = RunCodec.encode(b)
	for stat in Bastion.LATER_STATS:
		older.run.levels.erase(stat)
	check(RunCodec.restore(older, b) == "" and b.run_levels().precision == 0 and b.has_active_run(), "a saved run without the later stats still loads")


# Bounty and interest pay Charge when a wave is cleared; luck makes some purchases free.
func _economy_stat_checks(b) -> void:
	var fixture := preload("res://tests/component_fixture.gd")
	fixture.bastion_path(b, "run_levels", ["bounty"], 0)
	fixture.bastion_path(b, "run_levels", ["interest"], 0)
	fixture.bastion_path(b, "run_levels", ["luck"], 0)
	fixture.bastion(b, {"charge": 100000})
	var plain: int = b.charge()
	fixture.bastion_phase(b, "_clear_wave")
	check(b.charge() == plain, "no bounty or interest pays nothing")
	fixture.bastion(b, {"charge": 100000})
	fixture.bastion_path(b, "run_levels", ["bounty"], 3)
	fixture.bastion_path(b, "run_levels", ["interest"], 10)
	var wave_now: int = b.wave()
	fixture.bastion_phase(b, "_clear_wave")
	check(b.charge() >= 100000 + 3 * (100 + 10 * wave_now) + 100000 * 10 / 200, "bounty and interest pay on a cleared wave")
	fixture.bastion_path(b, "run_levels", ["interest"], 5000)
	fixture.bastion(b, {"charge": 100000})
	fixture.bastion_phase(b, "_clear_wave")
	check(b.charge() <= 100000 + 3 * (100 + 10 * (wave_now + 1)) + 100000 * 30 / 200, "interest stops at its cap")
	fixture.bastion_path(b, "run_levels", ["interest"], 0)
	fixture.bastion_path(b, "run_levels", ["bounty"], 0)
	fixture.bastion_path(b, "run_levels", ["luck"], 25)
	fixture.bastion(b, {"charge": 100000000})
	var free := 0
	for i in range(40):
		var before: int = b.charge()
		if b.upgrade("tempo") and b.charge() == before:
			free += 1
	check(free > 5 and free < 35, "luck makes about half of the purchases free: %d of 40" % free)
	fixture.bastion_path(b, "run_levels", ["luck"], 0)

# The battle report counts where damage, Charge and harm came from, and is saved with the run.
func _report_checks() -> void:
	var s := midway()
	var b = s.bastion
	var report: Dictionary = b.report()
	var slain := 0
	for kind in Bastion.KINDS:
		slain += report["slain." + kind]
	check(b.kills() > 0 and slain == b.kills(), "every kill is counted by kind: %d of %d" % [slain, b.kills()])
	check(report["dealt.shots"] + report["dealt.crits"] > 0 and report["charge.kills"] > 0, "shots and salvage are counted")
	check(b.report_lines().size() >= 3, "a running battle has a report")
	var copy := reload(s)
	check(copy.bastion.report() == report, "a saved run keeps its report")
	var state := state_of(s)
	state.bastion_runtime.run.erase("report")
	var old: Dictionary = Save.new().decode(JSON.stringify(state))
	check(not old.has("run_problem") and old.session.bastion.report().values().all(func(v: int) -> bool: return v == 0), "a run saved without one starts at nothing")
	for bad in [{"dealt.nothing": "5"}, {"dealt.shots": "-1"}, {"dealt.shots": 5}, "x"]:
		state = state_of(s)
		state.bastion_runtime.run.report = bad
		check(Save.new().decode(JSON.stringify(state)).get("run_problem") == RunCodec.DAMAGED, "a damaged report is damaged: %s" % [bad])
	check(b.retire(), "the run ends")
	var summary: Dictionary = b.summary()
	check(summary.report == report, "the summary keeps the report")
	copy = reload(s)
	check(copy.bastion.summary().report == report and copy.bastion.report_lines() == b.report_lines(), "a finished run keeps its report")
	state = state_of(s)
	state.bastion_runtime.summary.report = {"taken.ghost": "1"}
	check(Save.new().decode(JSON.stringify(state)).get("run_problem") == RunCodec.DAMAGED, "a damaged summary report is damaged")

# A save from a game with more tiers open keeps its tier, its run and its levels.
func _high_tier_loads() -> void:
	var fixture = preload("res://tests/component_fixture.gd")
	var s := sturdy()
	var b = s.bastion
	fixture.bastion_edit(b, "best", "resize", [14])
	fixture.bastion_edit(b, "best", "fill", [Bastion.TIER_UNLOCK_WAVE])
	fixture.bastion(b, {"tier": 14})
	fixture.bastion_path(b, "workshop", ["force"], Bastion.workshop_max_for(14))
	check(b.start(77, 0), "a run starts on tier 14")
	var copy := reload(s)
	# A loaded run comes back paused, so it is active but not running.
	check(copy.bastion.tier() == 14 and copy.bastion.has_active_run() and copy.bastion.status() == Bastion.PAUSED and copy.bastion.wave() == b.wave(), "a run on tier 14 loads")
	b.retire()
	copy = reload(s)
	check(copy.bastion.tier() == 14 and copy.bastion.summary().tier == 14, "a finished run on tier 14 loads")

# Tiers 11 to 20 are built but closed: no path may reach them.
func _closed_tiers() -> void:
	check(Bastion.MAX_TIER == 20 and Bastion.OPEN_TIERS == 10, "twenty tiers built, ten open")
	check(Bastion.open_tiers_for(0) == 10 and Bastion.open_tiers_for(1) == 11 and Bastion.open_tiers_for(5) == 19 and Bastion.open_tiers_for(6) == 20 and Bastion.open_tiers_for(40) == 20, "each guardian rank opens two more tiers, up to twenty")
	var s := Session.new()
	var b = s.bastion
	var fixture = preload("res://tests/component_fixture.gd")
	fixture.bastion_edit(b,"best","fill",[Bastion.RAID_LAST])
	check(b.best().size() == Bastion.MAX_TIER and b.unlocked_tier() == Bastion.OPEN_TIERS, "every record open opens only ten tiers at rank 0")
	check(not b.select_tier(Bastion.OPEN_TIERS + 1), "tier 11 cannot be selected at rank 0")
	check(not b.start_raid(1, 0, Bastion.OPEN_TIERS + 1) and not b.has_active_run(), "tier 11 cannot be raided at rank 0")
	check(b.workshop_max() == Bastion.workshop_max_for(Bastion.OPEN_TIERS), "the workshop cap follows the open tiers")
	check(Bastion.workshop_max_for(Bastion.MAX_TIER) == Bastion.WORKSHOP_TOP and Bastion.WORKSHOP_TOP == 77, "the top cap is 77 at tier 20")
	# Rank 1 comes from beating all ten guardians; the bonus rebuild pushes it in.
	fixture.guardians(s.guardians,{"beaten":s.guardians.COUNT})
	s.apply_bonuses()
	check(s.guardians.rank() == 1 and b.open_tiers() == 11 and b.unlocked_tier() == 11, "rank 1 opens tier 11")
	check(b.select_tier(11) and not b.select_tier(12), "tier 11 can be selected, tier 12 not yet")
	fixture.guardians(s.guardians,{"beaten":s.guardians.COUNT,"ranked":s.guardians.COUNT * 2})
	s.apply_bonuses()
	check(s.guardians.rank() == 3 and b.unlocked_tier() == 15, "rank 3 opens tier 15")
	# Each tier still needs wave 25 on the tier below.
	var gated := Session.new()
	fixture.guardians(gated.guardians,{"beaten":gated.guardians.COUNT,"ranked":gated.guardians.COUNT * (gated.guardians.RANK_MAX - 1)})
	gated.apply_bonuses()
	fixture.bastion_edit(gated.bastion,"best","fill",[Bastion.TIER_UNLOCK_WAVE])
	fixture.bastion_path(gated.bastion,"best",[12],Bastion.TIER_UNLOCK_WAVE - 1)
	check(gated.guardians.rank() == gated.guardians.RANK_MAX and gated.bastion.open_tiers() == 20, "the top guardian rank opens all twenty tiers")
	check(gated.bastion.unlocked_tier() == 13, "a rank does not skip the wave 25 rule (tier %d)" % gated.bastion.unlocked_tier())
	var saved: Dictionary = b.encode_defense()
	saved["best"] = range(Bastion.MAX_TIER).map(func(_i): return 5)
	saved["tier"] = Bastion.MAX_TIER + 1
	check(not Session.new().bastion.restore_defense(saved), "a save past the last built tier is refused")
	saved["tier"] = Bastion.OPEN_TIERS + 1
	check(Session.new().bastion.restore_defense(saved), "a save from a game with tier 11 open keeps it")
	saved["tier"] = Bastion.OPEN_TIERS
	check(Session.new().bastion.restore_defense(saved), "the same save on an open tier loads")

# A guardian win opens the next tiers at once, and a Reforge keeps them.
func _rank_opens_tiers() -> void:
	var s := Session.new()
	var fixture = preload("res://tests/component_fixture.gd")
	fixture.bastion_edit(s.bastion,"best","fill",[Bastion.TIER_UNLOCK_WAVE])
	fixture.guardians(s.guardians,{"beaten":s.guardians.COUNT})
	check(s.bastion.open_tiers() == Bastion.OPEN_TIERS, "the rank is not pushed before a win or a rebuild")
	s._reward_guardian(s.guardians.COUNT - 1)
	check(s.bastion.open_tiers() == 11 and s.bastion.unlocked_tier() == 11, "the guardian win opens tier 11 at once")
	preload("res://simulation/world.gd").prestige_reset(s, 0)
	check(s.guardians.rank() == 1 and s.bastion.open_tiers() == 11 and s.bastion.unlocked_tier() == 11, "a Reforge keeps the rank and tier 11")
	var back: Session = reload(s)
	check(back.bastion.open_tiers() == 11 and back.bastion.unlocked_tier() == 11, "a reload rebuilds the open tiers from the rank")

# Tiers 11-20 pay more for the wave 10 and 50 Marks; bars and repeating Marks keep amount x tier.
func _upper_milestones() -> void:
	var first: Array = Bastion.MILESTONES[0]
	var bars: Array = Bastion.MILESTONES[1]
	var fifty: Array = Bastion.MILESTONES[2]
	for tier in range(1, Bastion.OPEN_TIERS + 1):
		check(Bastion.milestone_pay(first, tier) == first[2] * tier and Bastion.milestone_pay(fifty, tier) == fifty[2] * tier, "tier %d pays as before" % tier)
	check(Bastion.milestone_pay(first, 11) == 20 * 11 * 16 / 5 and Bastion.milestone_pay(fifty, 20) == 100 * 20 * 25 / 5, "tiers 11-20 add a fifth of the tier on top")
	var last := 0
	for tier in range(1, Bastion.MAX_TIER + 1):
		check(Bastion.milestone_pay(fifty, tier) > last, "tier %d pays more than the one below" % tier)
		last = Bastion.milestone_pay(fifty, tier)
		check(Bastion.milestone_pay(bars, tier) == bars[2] * tier, "tier %d bars stay amount x tier" % tier)
	var repeat: Array = Bastion.milestones_between(Bastion.MILESTONES[-1][0], Bastion.MILESTONES[-1][0] + Bastion.MILESTONE_STEP)[0]
	check(Bastion.milestone_pay(repeat, 15) == repeat[2] * 15, "repeating Marks stay amount x tier")
	# Numbers on the top tier stay positive and under the 1e15 cap.
	var boss: int = Bastion.enemy_health(25, Bastion.MAX_TIER, "siege")
	check(boss > 0 and boss < 1000000000000000, "a tier 20 wave 25 boss is in range (%d)" % boss)
	check(Bastion.enemy_health(Bastion.MAX_BEST, Bastion.MAX_TIER, "siege") == 1000000000000000 and Bastion.enemy_damage(Bastion.MAX_BEST, Bastion.MAX_TIER, "boss", "f6") == 1000000000000000, "the deepest waves stop at the cap")
	# f7 damage grows as a power of the wave: still short of the cap at the deepest saved wave, and capped past it.
	var deep: int = Bastion.enemy_damage(Bastion.MAX_BEST, Bastion.MAX_TIER, "boss")
	check(deep > Bastion.enemy_damage(Bastion.MAX_BEST / 2, Bastion.MAX_TIER, "boss") and deep <= 1000000000000000, "f7 damage stays in range at the deepest wave (%d)" % deep)
	check(Bastion.enemy_damage(Bastion.MAX_BEST * 1000, Bastion.MAX_TIER, "boss") == 1000000000000000, "and f7 damage stops at the cap too")
	# A cleared wave 10 on tier 11 pays the larger milestone.
	var s := Session.new()
	var fixture = preload("res://tests/component_fixture.gd")
	fixture.guardians(s.guardians,{"beaten":s.guardians.COUNT})
	s.apply_bonuses()
	fixture.bastion_edit(s.bastion,"best","fill",[Bastion.TIER_UNLOCK_WAVE])
	fixture.bastion_path(s.bastion,"best",[10],9)
	fixture.bastion(s.bastion,{"tier":11})
	check(s.bastion.select_tier(11), "tier 11 is chosen")
	s.bastion.start(77, 0)
	fixture.bastion(s.bastion,{"wave":10})
	var before: int = s.bastion.marks()
	fixture.bastion_phase(s.bastion,"_clear_wave",[])
	var paid: int = s.bastion.marks() - before
	check(paid == Bastion.wave_reward(10, 11) + Bastion.milestone_pay(first, 11), "clearing wave 10 on tier 11 pays its milestone (%d)" % paid)

# Milestones repeat without end: each wave pays once, in order, however a record is split.
func _milestones_to_2000() -> void:
	var whole: Array = Bastion.milestones_between(0, 2000)
	var waves: Array = whole.map(func(m): return m[0])
	var sorted := waves.duplicate()
	sorted.sort()
	check(waves == sorted and waves.size() == (Array(waves).duplicate() as Array).filter(func(w): return waves.count(w) == 1).size(), "milestones to wave 2000 are ordered and unique")
	check(waves.back() <= 2000 and waves.back() > 1900, "milestones reach the end of the range (wave %d)" % waves.back())
	for cut in [49, 50, 51, 74, 75, 125, 1000, 1999]:
		check(Bastion.milestones_between(0, cut).size() + Bastion.milestones_between(cut, 2000).size() == whole.size(), "splitting at record %d pays each milestone once" % cut)

# Closed-app gain: Marks only, from the record, capped, and nothing else moves.
func _idle_gain() -> void:
	var b = Session.new().bastion
	var fixture = preload("res://tests/component_fixture.gd")
	check(b.idle_gain(36000) == 0 and b.marks() == 0, "no record, no idle gain")
	fixture.bastion_path(b,"best",[0],100)
	var cinders: int = b.cinders()
	var hour: int = Bastion.idle_marks(3600, 100, 1)
	check(hour == 40 * Bastion.wave_reward(50, 1) * 25 / 100 and hour > 0, "an hour pays %d Marks" % hour)
	check(Bastion.idle_marks(89, 100, 1) == 0, "less than one idle wave pays nothing")
	check(Bastion.idle_marks(7200, 100, 1) == 2 * hour, "idle gain is linear in time")
	check(b.idle_gain(3600) == hour and b.marks() == hour, "the Marks are paid")
	check(b.best()[0] == 100 and b.cinders() == cinders and not b.has_active_run(), "records, Cinders and runs do not move")
	fixture.bastion(b,{"marks":Bastion.LIMIT - 1})
	check(b.idle_gain(3600) == 1 and b.marks() == Bastion.LIMIT, "gain stops at the Marks limit")

# The same gain through a real catch-up, once per stretch of time away.
func _idle_through_catch_up() -> void:
	var s := Session.new()
	preload("res://tests/component_fixture.gd").bastion_path(s.bastion,"best",[0],100)
	var codec = preload("res://persistence/excavation_save.gd").new()
	var seconds: int = codec.catch_up(s, 1000, 1000 + 3600)
	# Idle Marks follow the credited time: offline_percent of the hour.
	var credited: int = 3600 * ProgressionBalance.offline_percent / 100
	check(seconds == credited and s.bastion.marks() == Bastion.idle_marks(credited, 100, 1), "an hour away pays the idle Marks (%d)" % s.bastion.marks())
	var after: int = s.bastion.marks()
	codec.catch_up(s, 1000, 1000 + 3600)
	check(s.bastion.marks() == after, "the same time away is paid once")

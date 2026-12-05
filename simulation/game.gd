extends RefCounted
# The one way screens change the game. A screen names an action and shows the
# result; the rules stay in the domains. Screens may read `session` freely.
# To add an action: list it in ACTIONS, handle it in _run, add it to SAVE_NOW if
# it must be saved at once, and make it succeed in tests/actions.gd.

# Sent after every action that succeeds.
signal acted(event: Dictionary)
# What time did in the Bastion, sent after the step is settled: {kind, run, ...}
# where kind is "wave", "milestone" or "finished". Listeners must not act.
signal progressed(event: Dictionary)

const Ledger = preload("res://simulation/ledger.gd")
const Reforge = preload("res://domains/prestige/reforge.gd")
const Heirlooms = preload("res://domains/prestige/heirlooms.gd")
const Bastion = preload("res://domains/bastion/prototype.gd")

# Each action with the arguments it needs, all required, and their types.
const ACTIONS: Dictionary = {
	"strike": {"index": TYPE_INT},
	# The same swing from a screen that knows which rocks lie beside this one.
	"wide_strike": {"index": TYPE_INT, "near": TYPE_ARRAY},
	"previous_floor": {},
	"next_floor": {},
	"set_repeat": {"on": TYPE_BOOL},
	"set_auto_mine": {"on": TYPE_BOOL},
	"research_auto_mine": {},
	"sell_ore": {"tier": TYPE_INT, "percent": TYPE_INT},
	"buy_gear": {"id": TYPE_STRING},
	"fill_contract": {},
	"challenge_guardian": {},
	"prefer_rank_fight": {"on": TYPE_BOOL},
	"throw_keg": {},
	"buy_lode_upgrade": {"id": TYPE_STRING},
	"survey_vein": {"kind": TYPE_INT},
	"carve_vein": {"kind": TYPE_INT},
	"buy_bench": {"id": TYPE_STRING},
	"set_auto_reforge": {"on": TYPE_BOOL, "level": TYPE_INT, "minutes": TYPE_INT},
	"set_auto_carve": {"on": TYPE_BOOL},
	"set_auto_throw": {"on": TYPE_BOOL},
	"start_research": {"id": TYPE_STRING},
	"cancel_research": {"id": TYPE_STRING},
	"refine_all": {},
	"make_alloy": {"alloy": TYPE_INT, "limit": TYPE_INT},
	"buy_upgrade": {"id": TYPE_STRING, "limit": TYPE_INT},
	"raise_power": {},
	"open_cache": {},
	"open_coffer": {},
	"open_geode": {},
	"open_all": {},
	"select_tier": {"tier": TYPE_INT},
	"start_run": {},
	"pause_run": {},
	"resume_run": {},
	"retire_run": {},
	"set_bastion_speed": {"speed": TYPE_INT},
	"venture_raise": {"id": TYPE_STRING},
	"venture_equip": {"id": TYPE_STRING},
	"venture_upgrade": {"id": TYPE_STRING},
	"venture_start": {"id": TYPE_STRING},
	"venture_collect": {"id": TYPE_STRING},
	"venture_trade": {"id": TYPE_STRING},
	"venture_repeat": {"id": TYPE_STRING},
	"goal_claim": {"id": TYPE_STRING},
	"trial_start": {"id": TYPE_STRING},
	"trial_stop": {},
	"tactics": {"op": TYPE_STRING, "id": TYPE_STRING},
	"upgrade_defense": {"stat": TYPE_STRING},
	"buy_cinder_upgrade": {"id": TYPE_STRING},
	"skip_wave": {},
	"buy_automaton": {},
	"upgrade_automata": {"id": TYPE_STRING},
	"buy_shell": {"id": TYPE_STRING},
	"wear_shell": {"unit": TYPE_INT, "id": TYPE_STRING},
	"buy_skill": {"id": TYPE_STRING},
	"reforge": {"revision": TYPE_STRING},
	"seed_heirlooms": {"seed": TYPE_INT},
	"unlock_heirloom": {},
	"upgrade_heirloom": {"id": TYPE_STRING},
	"buy_great_heirloom": {"id": TYPE_STRING},
	"buy_tier_heirloom": {"id": TYPE_STRING},
	"set_guide_paused": {"on": TYPE_BOOL},
	"finish_guide": {},
	"set_pins": {"ids": TYPE_ARRAY},
	"see_screen": {"id": TYPE_STRING},
	"farm_plant": {"plot": TYPE_INT, "crop": TYPE_STRING},
	"farm_harvest": {"plot": TYPE_INT},
	"farm_replant": {"plot": TYPE_INT},
	"farm_uproot": {"plot": TYPE_INT},
	"provision_craft": {"id": TYPE_STRING},
	"provision_cancel": {"index": TYPE_INT},
	"provision_use": {"id": TYPE_STRING, "replace": TYPE_BOOL},
	"provision_away": {"on": TYPE_BOOL},
}
# These are saved as soon as they succeed. The rest wait for the timed save.
const SAVE_NOW: Array[String] = ["open_coffer", "venture_raise", "venture_equip", "venture_upgrade", "tactics", "goal_claim", "trial_start", "trial_stop", "venture_start", "venture_collect", "venture_trade", "venture_repeat", "open_geode", "open_all", "sell_ore", "buy_gear", "fill_contract", "challenge_guardian", "prefer_rank_fight", "throw_keg", "buy_lode_upgrade", "survey_vein", "carve_vein", "buy_bench", "set_auto_reforge", "set_auto_carve", "set_auto_throw", "start_run", "pause_run", "resume_run", "retire_run", "set_bastion_speed", "upgrade_defense", "buy_cinder_upgrade", "skip_wave", "start_research", "cancel_research", "buy_automaton", "upgrade_automata", "buy_shell", "wear_shell", "buy_skill", "reforge", "unlock_heirloom", "upgrade_heirloom", "buy_great_heirloom", "buy_tier_heirloom", "set_guide_paused", "finish_guide", "set_pins", "see_screen", "farm_plant", "farm_harvest", "farm_replant", "farm_uproot", "provision_craft", "provision_cancel", "provision_use", "provision_away"]

var session
var sequence: int = 0 # Numbers the events of this launch; not saved.
var save_wanted: bool = false # Time did something that should be saved.

func _init(played) -> void:
	session = played

# Returns {ok, error, value, save, event}. `error` is "", "unknown_action",
# "bad_argument" or "refused" (the rules said no, and nothing changed). `value`
# is what the rule returned, `save` asks the caller to save now, and `event` is
# {sequence, action, args, value, lost, gained}, empty unless ok.
func act(action: String, args: Dictionary = {}) -> Dictionary:
	if not ACTIONS.has(action):
		return _failure("unknown_action")
	if not _fits(ACTIONS[action], args):
		return _failure("bad_argument")
	var before := Ledger.balances(session)
	var value: Variant = _run(action, args)
	if not _worked(value):
		return _failure("refused", value)
	sequence += 1
	var event := Ledger.changes(before, Ledger.balances(session))
	event.merge({"sequence": sequence, "action": action, "args": args.duplicate(), "value": value})
	acted.emit(event)
	return {"ok": true, "error": "", "value": value, "save": SAVE_NOW.has(action), "event": event}

# Time passing, up to 1200 ticks. The caller owns the clock. The Bastion can run
# faster than the rest. Each tick settles the world, then the Bastion, then any
# automatic Reforge, so splitting the same time differently changes nothing.
# Returns the automatic Reforge's action result, or {}.
func step(ticks: int, run_speed: int = 1) -> Dictionary:
	if session.clock==null or ticks < 0 or ticks > 1200 or not Bastion.SPEEDS.has(run_speed):
		return {}
	var reforged := {}
	var progress: Array[Dictionary] = []
	for i in range(ticks):
		session.advance(1)
		_advance_run(run_speed, progress)
		# The same action as the button, at most once a step. Time away is
		# credited without passing through here, so nothing reforges while the
		# game is closed.
		if reforged.is_empty() and Reforge.due(session):
			reforged = act("reforge", {"revision": Reforge.revision(session)})
	for event in progress:
		if event.kind != "wave":
			save_wanted = true
		progressed.emit(event)
	return reforged

# Whether time passing asked for a save since the last call.
func take_save_request() -> bool:
	var wanted := save_wanted
	save_wanted = false
	return wanted

func _advance_run(run_speed: int, progress: Array[Dictionary]) -> void:
	var b = session.bastion
	if not b.running():
		return
	var paid: int = b.paid_wave()
	var tier: int = b.tier()
	var record: int = b.best()[tier - 1]
	session.advance_bastion_tick(run_speed)
	if b.paid_wave() > paid:
		progress.append({"kind": "wave", "run": b.run_serial(), "tier": tier, "wave": b.paid_wave()})
	if b.best()[tier - 1] > record:
		for milestone in b.milestones_between(record, b.best()[tier - 1]):
			progress.append({"kind": "milestone", "run": b.run_serial(), "tier": tier, "wave": milestone[0]})
	if b.status() == b.FINISHED:
		progress.append({"kind": "finished", "run": b.run_serial(), "reason": b.summary().reason})

func _failure(error: String, value: Variant = null) -> Dictionary:
	return {"ok": false, "error": error, "value": value, "save": false, "event": {}}

static func _fits(wanted: Dictionary, args: Dictionary) -> bool:
	if args.size() != wanted.size():
		return false
	for key in wanted:
		if not args.has(key) or typeof(args[key]) != wanted[key]:
			return false
	return true

# A rule says no with false, zero or nothing.
static func _worked(value: Variant) -> bool:
	match typeof(value):
		TYPE_BOOL: return value
		TYPE_INT: return value > 0
		TYPE_STRING: return value != ""
		TYPE_ARRAY, TYPE_DICTIONARY: return not value.is_empty()
	return false

func _run(action: String, args: Dictionary) -> Variant:
	var s = session
	match action:
		"strike": return s.strike(args.index)
		"wide_strike": return s.strike(args.index, args.near)
		"previous_floor": return s.mining.previous_floor()
		"next_floor": return s.mining.next_floor()
		"set_repeat":
			s.mining.set_repeat(args.on)
			return true
		"set_auto_mine":
			s.mining.set_auto(args.on)
			return true
		"research_auto_mine": return s.unlock_automation()
		"sell_ore": return s.sell_ore(args.tier, args.percent)
		"buy_gear": return s.buy_gear(args.id)
		"fill_contract": return s.fill_contract()
		"challenge_guardian": return s.challenge_guardian()
		"prefer_rank_fight": return s.prefer_rank_fight(args.on)
		"throw_keg": return s.throw_keg()
		"buy_lode_upgrade": return s.buy_lode_upgrade(args.id)
		"survey_vein": return s.survey_vein(args.kind)
		"carve_vein": return s.carve_vein(args.kind)
		"buy_bench": return s.buy_bench(args.id)
		"set_auto_reforge": return s.set_auto_reforge(args.on, args.level, args.minutes)
		"set_auto_carve": return s.set_auto_carve(args.on)
		"set_auto_throw": return s.set_auto_throw(args.on)
		"start_research": return s.start_research(args.id)
		"cancel_research": return s.cancel_research(args.id)
		"refine_all": return s.refine_all()
		"make_alloy": return s.make_alloy(args.alloy, args.limit)
		"buy_upgrade": return s.buy(args.id, args.limit)
		"raise_power": return s.raise_power()
		"open_cache": return s.open_cache()
		"open_coffer": return s.open_coffer()
		"open_geode": return s.open_geode()
		"open_all": return s.open_all()
		"select_tier": return s.bastion.select_tier(args.tier)
		"start_run": return s.start_run()
		"pause_run": return s.bastion.pause()
		"resume_run": return s.bastion.resume()
		"retire_run": return s.bastion.retire()
		"set_bastion_speed": return s.bastion.set_speed(args.speed)
		"upgrade_defense": return s.bastion.upgrade(args.stat)
		"buy_cinder_upgrade": return s.bastion.buy_cinder(args.id)
		"skip_wave": return s.bastion.skip_wave()
		"venture_raise": return s.raise_rank(args.id)
		"venture_equip": return s.equip_venture(args.id)
		"venture_upgrade": return s.upgrade_venture(args.id)
		"venture_start": return s.start_job(args.id)
		"venture_collect": return s.collect_job(args.id)
		"venture_trade": return s.trade_job(args.id)
		"venture_repeat": return s.toggle_repeat(args.id)
		"goal_claim": return s.ventures.goals.claim(s, args.id)
		"trial_start": return s.ventures.goals.start_trial(s, args.id)
		"trial_stop": return s.ventures.goals.stop_trial(s)
		"tactics": return s.act_tactics(args.op, args.id)
		"buy_automaton": return s.automata.buy_automaton()
		"upgrade_automata": return s.automata.buy_upgrade(args.id)
		"buy_shell": return s.automata.buy_shell(args.id)
		"wear_shell": return s.automata.wear(args.unit, args.id)
		"buy_skill": return s.buy_skill(args.id)
		"reforge": return Reforge.apply(s, args.revision)
		"seed_heirlooms":return s.prestige.set_seed(args.seed)
		"unlock_heirloom": return s.unlock_heirloom()
		"upgrade_heirloom": return s.upgrade_heirloom(args.id)
		"buy_great_heirloom": return s.buy_great_heirloom(args.id)
		"buy_tier_heirloom": return s.buy_tier_heirloom(args.id)
		"set_guide_paused":return s.guide.set_paused(args.on)
		"finish_guide":return s.guide.finish()
		"set_pins": return s.set_pins(args.ids)
		"see_screen": return s.see_screen(args.id)
		"farm_plant": return s.farm_plant(args.plot, args.crop)
		"farm_harvest": return s.farm_harvest(args.plot)
		"farm_replant": return s.farm_replant(args.plot)
		"farm_uproot": return s.farm_uproot(args.plot)
		"provision_craft": return s.provision_craft(args.id)
		"provision_cancel": return s.provision_cancel(args.index)
		"provision_use": return s.provision_use(args.id, args.replace)
		"provision_away": return s.provision_away(args.on)
	return null

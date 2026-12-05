extends RefCounted
# Metadata compatibility for existing calibration consumers.
const Upgrades=preload("res://domains/mining/upgrades.gd")
const PlayerLevel = preload("res://domains/player_level.gd")
const Refinery = preload("res://domains/industry/refinery.gd")
const Bastion = preload("res://domains/bastion/prototype.gd")
const Guardians = preload("res://domains/mining/guardians.gd")
const Ladder = preload("res://domains/mining/ladder.gd")
const Veins = preload("res://content/veins.gd")
const Materials = preload("res://content/materials.gd")
const Heirlooms = preload("res://domains/prestige/heirlooms.gd")
const Bench = preload("res://domains/prestige/bench.gd")
const SkillTree = preload("res://domains/skills/skill_tree.gd")
const Swarm = preload("res://domains/automata/swarm.gd")
const AutomataBalance = preload("res://content/balance/automata.gd")
const Screens = preload("res://domains/screens.gd")
const Large = preload("res://core/large.gd")
const World = preload("res://simulation/world.gd")
const Tactics = preload("res://domains/bastion/tactics.gd")
const FarmContent = preload("res://content/farm.gd")
const MineBalance = preload("res://content/balance/mine.gd")
const GuardianBalance = preload("res://content/balance/guardians.gd")
const DropBalance = preload("res://content/balance/drops.gd")
const ProgressionBalance = preload("res://content/balance/progression.gd")
const BELLOWS_TICKS: int = preload("res://content/forge.gd").BELLOWS_TICKS
const EMBER_TICKS: int = preload("res://content/forge.gd").EMBER_TICKS
const LIMIT: int = preload("res://content/session.gd").LIMIT
const OPEN_ALL: int = preload("res://content/session.gd").OPEN_ALL # Of each kind in one go.
var guide = World.create_guide()
var chests = World.create_chests()
var geodes = World.create_geodes()
var research = World.create_research()
var market = World.create_market()
var guardians = World.create_guardians()
var lodes = World.create_lodes()
var kegs = World.create_kegs()
var veins = World.create_veins()
var bench = World.create_bench()
var regions = World.create_regions()
var prestige = World.create_prestige()
var clock=World.create_clock()
var bastion = World.create_bastion()
var navigation = World.create_navigation()
var skills = World.create_skills() # Owned skills, in the order bought.
var automata = World.create_automata()
var stats = World.create_statistics()
var ventures = World.create_ventures() # The smaller systems: collections and the like.
var tactics = World.create_tactics() # Bastion loadout, tactic cards, modules and presets.
var mining = World.create_mining()
var refinery = World.create_forge()

func _init() -> void:
	World.bind_session(self)

# Compatibility operations forward one-way to World; owners receive primitive facts.
func statistics_frame() -> Dictionary:
	return World.session_statistics_frame(self)

func statistics_view() -> Dictionary:
	return World.session_statistics_view(self)

# The regions, their Works with progress and what the next Seal still needs.
func regions_view() -> Dictionary:
	return World.session_regions_view(self)

# The deepest floor of any cycle; Reforge resets the one in `mining`.
func best_floor() -> int:
	return World.session_best_floor(self)

func set_pins(ids: Array) -> bool:
	return World.session_set_pins(self,ids)

func buy_skill(id: String) -> bool:
	return World.session_buy_skill(self,id)

func unlock_heirloom() -> String:
	return World.session_unlock_heirloom(self)

func upgrade_heirloom(id: String) -> bool:
	return World.session_upgrade_heirloom(self,id)

func buy_tier_heirloom(id: String) -> bool:
	return World.session_buy_tier_heirloom(self,id)
func buy_great_heirloom(id: String) -> bool:
	return World.session_buy_great_heirloom(self,id)

func buy_bench(id:String)->bool:
	return World.session_buy_bench(self,id)

func set_auto_reforge(on: bool, player_level: int, minutes: int) -> bool:
	return World.session_set_auto_reforge(self,on,player_level,minutes)

func set_auto_carve(on: bool) -> bool:
	return World.session_set_auto_carve(self,on)

func set_auto_throw(on: bool) -> bool:
	return World.session_set_auto_throw(self,on)

# 100 plus what the Heirloom's levels add.
func _heirloom_percent(id: String) -> int:
	return World.session__heirloom_percent(self,id)

# Levels added to the Workshop's depth limits by Master Patterns.
func extra_cap() -> int:
	return World.session_extra_cap(self)

func refine_all() -> int:
	return World.session_refine_all(self)

# How many of this alloy the held bars make.
func alloy_room(alloy: int) -> int:
	return World.session_alloy_room(self,alloy)

# Alloys are made at once, so a running batch never blocks them.
func make_alloy(alloy: int, limit: int = 1) -> int:
	return World.session_make_alloy(self,alloy,limit)

# Mining owns pickaxe/tool levels and the saved critical-hit stream.
# Hundredths of XP earned since the last Reforge. The player level comes from it.
var xp = World.create_level()

func level(id: String) -> int:
	return World.session_level(self,id)

func cap(id: String) -> int:
	return World.session_cap(self,id)

func plan(id: String, limit: int = 1) -> Dictionary:
	return World.session_plan(self,id,limit)

func player_level() -> int:
	return World.session_player_level(self)

# No XP is earned past this level.
func level_limit() -> int:
	return World.session_level_limit(self)

# Adds hundredths of XP up to the level limit and returns how many were added.
func gain_xp(hundredths: int) -> int:
	return World.session_gain_xp(self,hundredths)

# The highest player level ever reached.
func best_level() -> int:
	return World.session_best_level(self)

# Buys up to `limit` levels at once and returns how many were bought.
func buy(id: String, limit: int = 1) -> int:
	return World.session_buy(self,id,limit)

# Clock owns monotonic simulation counters.

func unlock_automation() -> bool:
	return World.session_unlock_automation(self)

func can_raise_power() -> bool:
	return World.session_can_raise_power(self)

# Forges bars into one more level of Bastion power.
func raise_power() -> bool:
	return World.session_raise_power(self)

func strike_damage() -> float:
	return World.session_strike_damage(self)

func strike_damage_at(pickaxe_level: int) -> float:
	return World.session_strike_damage_at(self,pickaxe_level)

func _research_percent(effect: String) -> int:
	return World.session__research_percent(self,effect)

# Paid for now, finished later. Its bonus applies when it is done.
func sell_ore(tier: int, percent: int) -> bool:
	return World.session_sell_ore(self,tier,percent)

func buy_gear(id: String) -> bool:
	return World.session_buy_gear(self,id)

func fill_contract() -> bool:
	return World.session_fill_contract(self)

func raise_rank(id: String) -> bool:
	return World.session_raise_rank(self,id)

func equip_venture(id: String) -> bool:
	return World.session_equip_venture(self,id)

func upgrade_venture(id: String) -> bool:
	return World.session_upgrade_venture(self,id)

func start_job(id: String) -> bool:
	return World.session_start_job(self,id)

func collect_job(id: String) -> bool:
	return World.session_collect_job(self,id)

func trade_job(id: String) -> bool:
	return World.session_trade_job(self,id)

func toggle_repeat(id: String) -> bool:
	return World.session_toggle_repeat(self,id)

# Cultivation and provisions: domains/ventures/farm.gd.
func farm_plant(plot: int, crop: String) -> bool:
	return World.session_farm_plant(self,plot,crop)

func farm_harvest(plot: int) -> bool:
	return World.session_farm_harvest(self,plot)

func farm_replant(plot: int) -> bool:
	return World.session_farm_replant(self,plot)

func farm_uproot(plot: int) -> bool:
	return World.session_farm_uproot(self,plot)

func provision_craft(id: String) -> bool:
	return World.session_provision_craft(self,id)

func provision_cancel(index: int) -> bool:
	return World.session_provision_cancel(self,index)

func provision_use(id: String, replace: bool) -> bool:
	return World.session_provision_use(self,id,replace)

func provision_away(on: bool) -> bool:
	return World.session_provision_away(self,on)

func challenge_guardian() -> bool:
	return World.session_challenge_guardian(self)

func prefer_rank_fight(on: bool) -> bool:
	return World.session_prefer_rank_fight(self, on)

# Cogs for the first defeat of one guardian.
func guardian_cogs(index: int) -> int:
	return World.session_guardian_cogs(self,index)

# Bars and Cogs for the first defeat, and the way down opens.
func _reward_guardian(index: int) -> void:
	World.session__reward_guardian(self,index)

# Drops the "New" mark of a screen the player has opened.
func see_screen(id: String) -> bool:
	return World.session_see_screen(self,id)

func start_research(id: String) -> bool:
	return World.session_start_research(self,id)

func cancel_research(id: String) -> int:
	return World.session_cancel_research(self,id)

# Ticks a cleared floor takes to refill.
func respawn_delay() -> int:
	return World.session_respawn_delay(self)

func strike_interval() -> int:
	return World.session_strike_interval(self)

func strike(index: int, near: Array = []) -> bool:
	return World.session_strike(self,index,near)

func _hit(index: int, amount: float, ore_bonus: int = 100, xp_bonus: int = 100) -> bool:
	return World.session__hit(self,index,amount,ore_bonus,xp_bonus)

func survey_vein(kind: int) -> bool:
	return World.session_survey_vein(self,kind)

func carve_vein(kind: int) -> bool:
	return World.session_carve_vein(self,kind)

# The chance that a rock holds Lode: nothing until it is researched.
func lode_percent() -> int:
	return World.session_lode_percent(self)

# The Lode grade showing on each rock still standing, -1 for none.
func lode_grades() -> Array[int]:
	return World.session_lode_grades(self)

func buy_lode_upgrade(id: String) -> bool:
	return World.session_buy_lode_upgrade(self,id)

# Kegs stay open once the floor has been reached, also after a Reforge.
func keg_effects() -> Dictionary:
	return World.session_keg_effects(self)

func kegs_open() -> bool:
	return World.session_kegs_open(self)

func can_throw_keg() -> bool:
	return World.session_can_throw_keg(self)

func keg_damage() -> float:
	return World.session_keg_damage(self)

# Hits every rock still standing. Broken ones count like any other.
func throw_keg() -> bool:
	return World.session_throw_keg(self)

func automaton_damage(unit: int) -> float:
	return World.session_automaton_damage(self,unit)

func automaton_interval() -> int:
	return World.session_automaton_interval(self)

# Crew work has a saved random destination and a travel clock per automaton.
func _advance_automata() -> void:
	World.session__advance_automata(self)

func open_cache() -> Array:
	return World.session_open_cache(self)

# Opens one geode and pays what is inside, sized by the deepest floor like cache
# supplies. Returns [grade index, kind, amount], or nothing when none is waiting.
func open_geode() -> Array:
	return World.session_open_geode(self)

# What a geode of this grade holds on the deepest floor: bars, Cogs or XP points.
func geode_amount(grade: int, kind: String) -> int:
	return World.session_geode_amount(self,grade,kind)

func open_coffer() -> String:
	return World.session_open_coffer(self)

# How many of each kind wait to be opened.
func openable() -> int:
	return World.session_openable(self)

# Opens what waits, with the same results as one at a time, at most OPEN_ALL of
# each kind in one go. Returns the totals, or nothing when nothing waits:
# {caches, coffers, geodes, grades, tier, ore, bars, marks, cogs, xp, points,
# sigils}. "grades" counts the geodes of each grade and "sigils" gives the new
# rank of each raised sigil.
func open_all() -> Dictionary:
	return World.session_open_all(self)

# The run takes a copy of the loadout as it is now.
func start_run() -> bool:
	return World.session_start_run(self)

# A raid takes the loadout along as a run does.
func start_raid(tier_number: int) -> bool:
	return World.session_start_raid(self,tier_number)

func act_tactics(op: String, id: String) -> bool:
	return World.session_act_tactics(self,op,id)

# One tick of session time for the Bastion, at its chosen speed.
func advance_bastion_tick(run_speed: int) -> void:
	World.session_advance_bastion_tick(self,run_speed)

# Bastion milestones pay the first bar into the refinery stock.
func advance_bastion(ticks: int) -> void:
	World.session_advance_bastion(self,ticks)

# Effects are derived from sigils, levels, skills and Heirlooms, never stored twice.
func apply_bonuses() -> void:
	World.session_apply_bonuses(self)

func advance(ticks: int) -> bool:
	return World.session_advance(self,ticks)

# The part of a tick before jobs and guardians: research and kegs.
func _world_early() -> void:
	World.session__world_early(self)

# The part after: the Forge, the floor, automatons and automatic mining.
func _world_late() -> void:
	World.session__world_late(self)

func vein_payment():
	return World.session_vein_payment(self)

func rank_frame() -> Dictionary:
	return World.session_rank_frame(self)

func job_costs():
	return World.session_job_costs(self)

func reset_trial_rocks() -> bool:
	return World.session_reset_trial_rocks(self)

func goals_clock_frame() -> Dictionary:
	return World.session_goals_clock_frame(self)

func goals_progress_frame() -> Dictionary:
	return World.session_goals_progress_frame(self)

func jobs_context():
	return World.session_jobs_context(self)

func venture_jobs_changed() -> void:
	World.session_venture_jobs_changed(self)

func farm_context():
	return World.session_farm_context(self)

func venture_farm_changed() -> void:
	World.session_venture_farm_changed(self)

func market_context():
	return World.session_market_context(self)

func reset_market_provider() -> void:
	World.session_reset_market_provider(self)

func research_context():
	return World.session_research_context(self)

func guide_frame()->Dictionary:
	return World.session_guide_frame(self)

func reset_refinery_provider()->void:
	World.session_reset_refinery_provider(self)

func tactics_context():
	return World.session_tactics_context(self)

func guardian_frame()->Dictionary:
	return World.session_guardian_frame(self)

func prestige_context():
	return World.session_prestige_context(self)

func completion_areas()->Array[Dictionary]:
	return World.session_completion_areas(self)

func unlock_points()->Dictionary:
	return World.session_unlock_points(self)


func legacy_job_items_text( values: Variant) -> String:
	return World.legacy_job_items_text(self,values)

func legacy_job_pay( cost: Dictionary) -> void:
	World.legacy_job_pay(self,cost)

func legacy_job_can_pay( cost: Dictionary) -> bool:
	return World.legacy_job_can_pay(self,cost)

func legacy_job_held( kind: String) -> int:
	return World.legacy_job_held(self,kind)

func skill_buy(id:String)->bool:
	return World.skill_buy(self,id)

func skill_state(id:String)->String:
	return World.skill_state(self,id)

func skill_available()->int:
	return World.skill_available(self)

func skill_earned()->int:
	return World.skill_earned(self)

func ladder_earned_before() -> Array[String]:
	return World.ladder_earned_before(self)

func ladder_goal( id: String) -> String:
	return World.ladder_goal(self,id)

func ladder_has( id: String) -> bool:
	return World.ladder_has(self,id)

func screen_goal( id: String) -> String:
	return World.screen_goal(self,id)

func screen_open( id: String) -> bool:
	return World.screen_open(self,id)

extends RefCounted
## Composition for extracted owners. The legacy Session still composes owners
## not yet migrated; only this file constructs extracted components.
const Goals = preload("res://components/goals/component.gd")
const LegacyGoals = preload("res://domains/ventures/goals.gd")
const GoalsFrame = preload("res://contracts/goals_frame.gd")
const Ranks = preload("res://components/ranks/component.gd")
const RankContent = preload("res://content/ranks.gd")
const RankFrame = preload("res://contracts/rank_frame.gd")
const JobCosts = preload("res://contracts/job_costs.gd")
const LegacyJobs = preload("res://domains/ventures/jobs.gd")
const FindsContent = preload("res://content/finds.gd")
const Finds = preload("res://components/finds/component.gd")
const CurrencyPort = preload("res://contracts/currency_port.gd")
const Wallet = preload("res://components/wallet/component.gd")
const LegacyVentures = preload("res://domains/ventures/ventures.gd")
const Veins = preload("res://components/veins/component.gd")
const StockPayment = preload("res://contracts/stock_payment.gd")
const Kegs = preload("res://components/kegs/component.gd")
const KegEffects = preload("res://contracts/keg_effects.gd")
const Lodes = preload("res://components/lodes/component.gd")
const Geodes = preload("res://components/geodes/component.gd")
const Chests = preload("res://components/chests/component.gd")
const Statistics = preload("res://components/statistics/component.gd")
const StatisticsFrame = preload("res://contracts/statistics_frame.gd")
static func create_statistics():
	return Statistics.new()
static func statistics_frame(ticks: int, away: int, rocks: int) -> Dictionary:
	return StatisticsFrame.make(ticks, away, rocks)

static func create_chests():
	return Chests.new()

static func create_geodes():
	return Geodes.new()

static func create_lodes():
	return Lodes.new()

static func create_kegs():
	return Kegs.new()
static func keg_effects(lodes = null) -> Dictionary:
	if lodes==null: return KegEffects.make()
	return KegEffects.make(lodes.bonus("satchel"),lodes.bonus("fuse"),lodes.bonus("powder"),lodes.bonus("spare"))

static func create_veins():
	return Veins.new()
static func stock_payment(provider = null):
	if provider==null: return StockPayment.new()
	return StockPayment.new(provider.can_take_stock,provider.take_stock)

static func create_wallet():
	return Wallet.new()
static func create_ventures():
	var wallet=create_wallet()
	var currency=CurrencyPort.new(wallet.held,wallet.give,wallet.take)
	var ventures=LegacyVentures.new(wallet,currency)
	bind_ranks(ventures,create_ranks())
	bind_finds(ventures,create_finds(currency))
	bind_goals(ventures,create_goals(currency,ventures.record_note))
	return ventures
static func create_finds(currency = null):
	return Finds.new(currency)
static func bind_finds(ventures, finds) -> void:
	ventures.attach_finds(finds)
	finds.effects_changed.connect(ventures.provider_changed)
static func bind_venture_effects(ventures, callback: Callable) -> void:
	ventures.effects_changed.connect(callback)
	ventures.goals.provider().effects_changed.connect(callback)

static func create_ranks():
	return Ranks.new()
static func bind_ranks(ventures, ranks) -> void:
	ventures.attach_ranks(ranks)
	ranks.effects_changed.connect(ventures.provider_changed)
static func rank_frame(session) -> Dictionary:
	if session==null: return RankFrame.make({},{},[],{})
	var screens: Dictionary={}
	for section in RankContent.SECTIONS: screens[section.screen]=session.ventures.screen_open(session,section.screen)
	var groups: Dictionary={}
	for group in FindsContent.GROUPS: groups[group.id]=session.ventures.levels_in(group.id)
	var titles: Dictionary={}
	for id in session.automata.SHELLS: titles[id]=session.automata.SHELLS[id].title
	return RankFrame.make(screens,groups,session.automata.shells,titles)
static func job_costs(session):
	if session==null: return JobCosts.new()
	return JobCosts.new(
		func(costs):return LegacyJobs.can_pay(session,costs),
		func(costs):
			LegacyJobs.pay(session,costs)
			return true,
		func(costs):return LegacyJobs.items_text(session,costs))

static func create_goals(currency = null, note: Callable = Callable()):
	return Goals.new(currency,note)
static func bind_goals(ventures, goals) -> void:
	if ventures.goals==null: ventures.attach_goals(LegacyGoals.new(goals))
	else: ventures.goals.attach_provider(goals)
static func bind_goal_reset(ventures, reset: Callable) -> void:
	ventures.goals.provider().bind_trial_reset(reset)
static func goals_clock_frame(session) -> Dictionary:
	return GoalsFrame.clock(session.sim_ticks,session.mining.floor_number,session.bastion.summary)
static func goals_progress_frame(session) -> Dictionary:
	var facts:=goals_clock_frame(session)
	facts.merge({"best_floor":session.best_floor(),"deepest":session.mining.deepest,"current_level":session.player_level(),"reforges":session.reforges,"bench_since":session.bench.since,"metrics":{
		"rocks":session.chests.count("rocks"),"floor":session.best_floor(),"level":session.best_level(),"guardians":session.guardians.beaten,"bars":session.stats.total("bars"),"cogs":session.stats.total("cogs"),"automatons":session.automata.count,"waves":session.bastion.cleared_waves,"geodes":session.ventures.count("geode"),"reforges":session.reforges,"finds":session.ventures.finds_view().owned.size()}})
	return facts

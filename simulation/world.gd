extends RefCounted
const Persistence=preload("res://components/persistence/component.gd")
const SaveContext=preload("res://contracts/save_context.gd")
const SaveContent=preload("res://content/persistence.gd")
const SaveSaved=preload("res://core/saved.gd")
const SaveGrid=preload("res://content/mine.gd")
const SaveLarge=preload("res://core/large.gd")
const SaveRunCodec=preload("res://domains/bastion/run_codec.gd")
const Completion=preload("res://components/completion/component.gd")
const Preferences=preload("res://components/preferences/component.gd")
const Clock=preload("res://components/clock/component.gd")
const Prestige=preload("res://components/prestige/component.gd")
const PrestigeContext=preload("res://contracts/prestige_context.gd")
const AutomataBalance=preload("res://content/balance/automata.gd")
const Bench=preload("res://components/bench/component.gd")
const Mining=preload("res://components/mining/component.gd")
const MiningContext=preload("res://contracts/mining_context.gd")
const SkillTree=preload("res://domains/skills/skill_tree.gd")
const Heirlooms=preload("res://domains/prestige/heirlooms.gd")
const GuardiansOwner=preload("res://components/guardians/component.gd")
const LegacyGuardians=preload("res://domains/mining/guardians.gd")
const GuardianFrame=preload("res://contracts/guardian_frame.gd")
## Composition for extracted owners. The legacy Session still composes owners
## not yet migrated; only this file constructs extracted components.
const TacticsOwner=preload("res://components/tactics/component.gd")
const LegacyTactics=preload("res://domains/bastion/tactics.gd")
const TacticsContext=preload("res://contracts/tactics_context.gd")
const BastionOwner=preload("res://components/bastion/component.gd")
const Forge=preload("res://components/forge/component.gd")
const ForgeContent=preload("res://content/forge.gd")
const OreStock=preload("res://contracts/ore_stock.gd")
const Automata=preload("res://components/automata/component.gd")
const Navigation=preload("res://components/navigation/component.gd")
const Guide=preload("res://components/guide/component.gd")
const LegacyGuide=preload("res://domains/guided_start.gd")
const GuideFrame=preload("res://contracts/guide_frame.gd")
const Skills=preload("res://components/skills/component.gd")
const Level=preload("res://components/level/component.gd")
const Research=preload("res://components/research/component.gd")
const LegacyResearch=preload("res://domains/research/research.gd")
const ResearchContent=preload("res://content/research.gd")
const ResearchContext=preload("res://contracts/research_context.gd")
const Ladder=preload("res://domains/mining/ladder.gd")
const Market=preload("res://components/market/component.gd")
const LegacyMarket=preload("res://domains/market/market.gd")
const MarketContext=preload("res://contracts/market_context.gd")
const FarmContent=preload("res://content/farm.gd")
const Farm=preload("res://components/farm/component.gd")
const LegacyFarm=preload("res://domains/ventures/farm.gd")
const FarmContext=preload("res://contracts/farm_context.gd")
const Jobs=preload("res://components/jobs/component.gd")
const JobContext=preload("res://contracts/job_context.gd")
const JobRewards=preload("res://contracts/job_rewards.gd")
const JobContent=preload("res://content/jobs.gd")
const Materials=preload("res://content/materials.gd")
const Swarm=preload("res://domains/automata/swarm.gd")
const PlayerLevel=preload("res://domains/player_level.gd")
const ProgressionBalance=preload("res://content/balance/progression.gd")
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
	bind_jobs(ventures,create_jobs())
	bind_ranks(ventures,create_ranks())
	bind_finds(ventures,create_finds(currency))
	bind_goals(ventures,create_goals(currency,ventures.record_note))
	bind_farm(ventures,create_farm())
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
	return RankFrame.make(screens,groups,session.automata.shells(),titles)
static func job_costs(session):
	if session==null: return JobCosts.new()
	return JobCosts.new(
		func(costs):return job_can_pay(session,costs),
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
	if session==null or session.clock==null:return {}
	return GoalsFrame.clock(session.clock.total(),session.mining.floor_number(),session.bastion.summary())
static func goals_progress_frame(session) -> Dictionary:
	if session==null or session.clock==null:return {}
	var facts:=goals_clock_frame(session)
	facts.merge({"best_floor":session.best_floor(),"deepest":session.mining.deepest(),"current_level":session.player_level(),"reforges":session.prestige.reforges(),"bench_since":session.bench.since(),"metrics":{
		"rocks":session.chests.count("rocks"),"floor":session.best_floor(),"level":session.best_level(),"guardians":session.guardians.beaten(),"bars":session.stats.total("bars"),"cogs":session.stats.total("cogs"),"automatons":session.automata.count(),"waves":session.bastion.cleared_waves(),"geodes":session.ventures.count("geode"),"reforges":session.prestige.reforges(),"finds":session.ventures.finds_view().owned.size()}})
	return facts

static func create_jobs():
	return Jobs.new()
static func bind_jobs(ventures, jobs) -> void:
	if ventures.jobs==null: ventures.attach_jobs(LegacyJobs.new(jobs))
	else: ventures.jobs.attach_provider(jobs)
static func bind_job_effects(ventures, callback: Callable) -> void:
	ventures.jobs.provider().effects_changed.connect(callback)
static func job_fact(session, key: String, id: String) -> int:
	match key:
		"screen": return int(session.ventures.screen_open(session,id)) if session.ventures!=null and session.mining!=null and session.stats!=null else 0
		"rank": return session.ventures.ranks.level(id) if session.ventures!=null and session.ventures.ranks!=null else 0
		"companions": return session.ventures.owned_in("companions") if session.ventures!=null else 0
		"companion_levels": return session.ventures.levels_in("companions") if session.ventures!=null else 0
		"bonus": return session.ventures.bonus(id) if session.ventures!=null else 0
		"cog_factor": return Swarm.rock_cogs(session.mining.deepest()) if session.mining!=null else 0
		"xp_factor": return ProgressionBalance.rock_xp[Materials.tier_of(session.mining.deepest())] if session.mining!=null else 0
		"keg_room": return maxi(0,session.kegs.capacity(session.keg_effects())-session.kegs.count("stored")) if session.kegs!=null else 0
	return 0
static func job_delivery_ready(session, rewards: Array, events: Array) -> bool:
	for kind in rewards:
		if kind in ["ore","bars","cogs","xp"] and session.mining==null: return false
		match kind:
			"ore":
				if session.mining==null: return false
			"bars":
				if session.refinery==null: return false
			"cogs":
				if session.automata==null: return false
			"xp":
				if session.guardians==null: return false # gain_xp uses the existing level limit.
			"kegs":
				if session.kegs==null: return false
			_:
				if session.ventures==null or session.ventures.currency_port()==null: return false
	return events.is_empty() or session.ventures!=null
static func job_grant(session, kind: String, amount: int) -> void:
	match kind:
		"ore":
			var tier: int=Materials.tier_of(session.mining.deepest())
			session.mining.credit_ore(tier,amount)
		"bars": session.refinery.add(Materials.tier_of(session.mining.deepest()),amount)
		"cogs": session.automata.credit_cogs(amount)
		"xp": session.gain_xp(amount*PlayerLevel.POINT)
		"kegs": session.kegs.receive(amount)
		_: session.ventures.give(kind,amount)
static func job_context(session):
	if session==null or session.clock==null or session.prestige==null: return JobContext.new()
	return JobContext.new(func(key,id):return job_fact(session,key,id),job_costs(session),JobRewards.new(
		func(rewards,events):return job_delivery_ready(session,rewards,events),
		func(kind,amount):job_grant(session,kind,amount),
		func(event):session.ventures.event(session,event)))

static func create_farm():
	return Farm.new()
static func bind_farm_provider(adapter, farm) -> void:
	adapter.attach_provider(farm)
	farm.effects_changed.connect(adapter.effects_changed.emit)
	farm.venture_effects_changed.connect(adapter.venture_effects_changed.emit)
static func bind_farm(ventures, farm) -> void:
	if ventures.farm==null: ventures.attach_farm(LegacyFarm.new())
	bind_farm_provider(ventures.farm,farm)
static func bind_farm_effects(ventures, bonuses: Callable, combined: Callable) -> void:
	ventures.farm.effects_changed.connect(bonuses)
	ventures.farm.venture_effects_changed.connect(combined)
static func farm_fact(session, key: String, id: String) -> int:
	match key:
		"open": return job_fact(session,"screen","cultivation")
		"rank": return job_fact(session,"rank",id)
		"best_floor": return session.best_floor() if session.mining!=null and session.stats!=null else 0
		"epoch": return session.prestige.reforges()
		"tier": return Materials.tier_of(session.mining.deepest()) if session.mining!=null else 0
		"seed": return session.prestige.heirloom_seed()
		"floor": return session.mining.floor_number() if session.mining!=null else 0
		"forge_remaining": return session.refinery.remaining() if session.refinery!=null else 0
		"kegs_open": return int(session.kegs_open()) if session.kegs!=null and session.mining!=null and session.stats!=null else 0
		"keg_room": return job_fact(session,"keg_room","")
	return 0
static func farm_can_refund(session, costs: Dictionary, _tier: int) -> bool:
	for kind in costs:
		if kind=="ore":
			if session.mining==null: return false
		elif kind.begins_with("bar"):
			if session.refinery==null: return false
		elif session.ventures==null or session.ventures.currency_port()==null: return false
	return true
static func farm_refund(session, kind: String, amount: int, tier: int) -> void:
	if kind=="ore": session.mining.credit_ore(tier,amount)
	elif kind.begins_with("bar"): session.refinery.add(kind.trim_prefix("bar").to_int(),amount)
	else: session.ventures.give(kind,amount)
static func farm_operation(session, kind: String, amount: int, apply: bool) -> bool:
	match kind:
		"forge":
			if session.refinery==null or session.stats==null or session.refinery.remaining()==0: return false
			if apply:
				if amount>=session.refinery.remaining(): session.stats.add("bars",session.refinery.batch_size())
				session.refinery.advance(amount)
			return true
		"kegs":
			if farm_fact(session,"kegs_open","")==0 or farm_fact(session,"keg_room","")<=0: return false
			if apply: session.kegs.fill(session.keg_effects())
			return true
		"work": return session.ventures!=null and session.ventures.jobs!=null and session.ventures.jobs.shorten_work(amount,apply)
		"arcane": return session.ventures!=null and session.ventures.jobs!=null and session.ventures.jobs.clear_spell_rest(apply)
	return false
static func farm_context(session):
	if session==null or session.clock==null or session.prestige==null: return FarmContext.new()
	return FarmContext.new(func(key,id):return farm_fact(session,key,id),job_costs(session),
		func(costs,tier):return farm_can_refund(session,costs,tier),
		func(kind,amount,tier):farm_refund(session,kind,amount,tier),
		func(kind,amount,apply):return farm_operation(session,kind,amount,apply))

static func job_can_pay(session, costs: Dictionary) -> bool:
	for kind in costs:
		if kind=="ore":
			if session.mining==null: return false
		elif kind.begins_with("bar") and kind.trim_prefix("bar").is_valid_int():
			if session.refinery==null: return false
		elif session.ventures==null or session.ventures.currency_port()==null: return false
	return LegacyJobs.can_pay(session,costs)

static func create_market():
	return LegacyMarket.new(Market.new())
static func bind_market_provider(adapter, owner) -> void:
	adapter.attach_provider(owner)
static func market_fact(session, key: String, tier: int) -> int:
	match key:
		"ore_count": return session.mining.ores().size() if session.mining!=null else 0
		"ore": return session.mining.ores()[tier] if session.mining!=null and tier>=0 and tier<session.mining.ores().size() else 0
		"scales": return session.bench.bonus("scales") if session.bench!=null else 0
		"gold_bonus": return session.veins.bonus("gold") if session.veins!=null else 0
		"mining_ready": return int(session.mining!=null)
		"deepest_tier": return Materials.tier_of(session.mining.deepest()) if session.mining!=null else 0
	return 0
static func market_take_ore(session, tier: int, amount: int) -> bool:
	if session.mining==null or tier<0 or tier>=session.mining.ores().size() or amount<0 or session.mining.ores()[tier]<amount: return false
	return session.mining.take_ores([[tier,amount]])
static func market_context(session):
	if session==null: return MarketContext.new()
	return MarketContext.new(func(key,tier):return market_fact(session,key,tier),func(tier,amount):return market_take_ore(session,tier,amount),stock_payment(session.refinery))

static func create_research():
	return LegacyResearch.new(Research.new())
static func bind_research_provider(adapter, owner) -> void:
	adapter.attach_provider(owner)
static func research_gate(session, id: String) -> bool:
	return Ladder.has(session,"research."+id) if session.guardians!=null else session.navigation.has_access("research."+id)
static func research_can_pay(session, bars: Dictionary, marks: int) -> bool:
	if session.refinery==null or (marks>0 and (session.bastion==null or session.bastion.marks()<marks)): return false
	var costs: Array=[]
	for item in bars: costs.append([item,bars[item]])
	return session.refinery.can_take_stock(costs)
static func research_pay(session, bars: Dictionary, marks: int) -> bool:
	if not research_can_pay(session,bars,marks): return false
	var costs: Array=[]
	for item in bars: costs.append([item,bars[item]])
	if not session.refinery.take_stock(costs): return false
	if marks>0: session.bastion.take_marks(marks)
	return true
static func research_can_refund(session, bars: Dictionary, marks: int) -> bool:
	return (bars.is_empty() or session.refinery!=null) and (marks==0 or session.bastion!=null)
static func research_refund(session, bars: Dictionary, marks: int) -> void:
	for item in bars: session.refinery.add(item,bars[item])
	if marks>0: session.bastion.give_marks(marks)
static func research_context(session):
	if session==null or session.prestige==null: return ResearchContext.new()
	return ResearchContext.new(func(id):return research_gate(session,id),func():return session.prestige.reforges(),
		func(bars,marks):return research_can_pay(session,bars,marks),func(bars,marks):return research_pay(session,bars,marks),
		func(bars,marks):return research_can_refund(session,bars,marks),func(bars,marks):research_refund(session,bars,marks))

static func create_level():
	return Level.new()

static func create_skills():
	return Skills.new()

static func create_guide():
	var adapter=LegacyGuide.new()
	adapter.attach(create_guide_owner())
	return adapter
static func guide_frame(s)->Dictionary:
	return GuideFrame.make(s.chests.count("rocks") if s.chests!=null else 0,s.chests.count("caches") if s.chests!=null else 0,s.refinery.stock()[0] if s.refinery!=null else 0,s.mining.damage(),s.automata.count() if s.automata!=null else 0,s.bastion.best()[0] if s.bastion!=null else 0,s.bastion.marks() if s.bastion!=null else 0,s.mining.automation_unlocked(),s.mining.auto_enabled())

static func create_guide_owner():
	return Guide.new()

static func create_navigation():
	return Navigation.new()

static func create_automata():
	return Automata.new()

static func create_forge():
	return Forge.new()
static func forge_ore_costs(session,costs:Array)->Dictionary:
	return {"valid":session!=null and session.mining!=null and session.mining.can_take_ores(costs)}
static func forge_take_ores(session,costs:Array)->bool:
	return session!=null and session.mining!=null and session.mining.take_ores(costs)
static func forge_ore_stock(session):
	if session==null:return OreStock.new()
	return OreStock.new(func():return session.mining.ores().duplicate() if session.mining!=null else [],StockPayment.new(func(costs):return forge_ore_costs(session,costs).valid,func(costs):return forge_take_ores(session,costs)))

static func create_bastion()->BastionOwner:
	return BastionOwner.new()

static func create_tactics_owner():
	return TacticsOwner.new()
static func create_tactics():
	var adapter=LegacyTactics.new()
	adapter.attach_provider(create_tactics_owner())
	return adapter
static func bind_tactics_provider(adapter,owner)->void:adapter.attach_provider(owner)
static func tactics_fact(s,key:String)->Variant:
	if key=="seed":return s.prestige.heirloom_seed()
	if key=="wave_ready":return s.clock!=null and s.prestige!=null and s.bastion!=null and s.stats!=null
	if s.bastion==null:return null
	match key:
		"open_tier":return s.bastion.unlocked_tier()
		"best_wave":return s.bastion.best().max()
		"waves":return s.bastion.cleared_waves()
		"mode":return s.bastion.mode()
		"tier":return s.bastion.tier()
		"marks":return s.bastion.marks()
		"hound":return s.bastion.kit().effects.get("hound",0)
		"active":return s.bastion.has_active_run()
		"kit":return s.bastion.kit()
		"offer":return s.bastion.offer()
		"perks":return s.bastion.perks()
		"wave":return s.bastion.wave()
		"best":return s.bastion.best()
	return null
static func tactics_pay(s,amount:int)->bool:return s.bastion!=null and s.bastion.take_marks(amount)
static func tactics_credit(s,amount:int,raid:bool)->void:
	if raid:s.bastion.credit_raid_marks(amount)
	else:s.bastion.give_marks(amount)
	s.stats.add("marks",amount)
static func tactics_action(s,op:String,id:String)->bool:
	if s.bastion==null:return false
	match op:
		"target":return s.bastion.set_targeting(id)
		"perk":return s.bastion.take_perk(id)
		"raid":return s.tactics!=null and s.start_raid(id.to_int())
	return false
static func tactics_context(s):
	if s==null or s.clock==null or s.prestige==null:return TacticsContext.new()
	return TacticsContext.new(func(key):return tactics_fact(s,key),func(amount):return tactics_pay(s,amount),func(amount,raid):tactics_credit(s,amount,raid),func(op,id):return tactics_action(s,op,id))

static func create_guardians_owner():return GuardiansOwner.new()
static func create_guardians():
	var adapter=LegacyGuardians.new()
	adapter.attach_provider(create_guardians_owner())
	return adapter
static func bind_guardians_provider(adapter,owner)->void:adapter.attach_provider(owner)
static func guardian_frame(s)->Dictionary:
	if s==null:return GuardianFrame.make()
	for provider in [s.mining,s.clock,s.prestige,s.bench,s.ventures,s.skills,s.chests,s.research,s.market,s.lodes,s.veins]:
		if provider==null:return GuardianFrame.make()
	if s.ventures.farm==null or s.ventures.goals==null:return GuardianFrame.make()
	return GuardianFrame.make(s.strike_damage(),s.strike_interval(),s.mining.deepest(),s.bench.bonus("breaker"),s.ventures.farm.effect("guardian"))

static func create_mining():return Mining.new()
static func mining_ready(s)->bool:
	if s==null:return false
	for provider in [s.mining,s.clock,s.prestige,s.ventures,s.skills,s.chests,s.research,s.market,s.lodes,s.veins,s.stats,s.geodes,s.xp,s.guardians,s.bench,s.bastion,s.kegs,s.refinery]:
		if provider==null:return false
	return s.ventures.farm!=null and s.ventures.goals!=null
static func mining_fact(s,key:String)->Variant:
	match key:
		"ready":return mining_ready(s)
		"player_level":return s.player_level() if s.xp!=null else 0
		"extra_cap":return s.extra_cap() if s.skills!=null else 0
		"stock":return s.refinery.stock() if s.refinery!=null else []
		"marks":return s.bastion.marks() if s.bastion!=null else 0
		"seed":return s.prestige.heirloom_seed()
		"sharp":return s.ventures.bonus("sharp") if s.ventures!=null else 0
		"keen":return s.chests.rank("keen") if s.chests!=null else 0
		"spark":return SkillTree.pick(s.skills,"spark",SkillTree.SPARK_DAMAGE,0) if s.skills!=null else 0
		"quiet_damage":return SkillTree.pick(s.skills,"quiet",SkillTree.QUIET_DAMAGE,0) if s.skills!=null else 0
		"motherlode_damage":return SkillTree.pick(s.skills,"motherlode",SkillTree.MOTHERLODE_DAMAGE,100) if s.skills!=null else 100
		"quiet_divisor":return SkillTree.pick(s.skills,"quiet",SkillTree.QUIET_DIVISOR,1) if s.skills!=null else 1
		"maul":return s._heirloom_percent("maul")
		"pulse":return Heirlooms.bonus(s.prestige.heirlooms(),"pulse")
		"research_damage":return 100+s.research.bonus("damage") if s.research!=null else 100
		"venture_damage":return s.ventures.bonus("damage") if s.ventures!=null else 0
		"farm_damage":return s.ventures.farm.effect("damage") if s.ventures!=null and s.ventures.farm!=null else 0
		"market_damage":return s.market.bonus("damage") if s.market!=null else 0
		"lode_edge":return s.lodes.bonus("edge") if s.lodes!=null else 0
		"vein_damage":return s.veins.bonus("damage") if s.veins!=null else 0
		"reach":return s.ventures.farm.effect("reach") if s.ventures!=null and s.ventures.farm!=null else 0
		"auto_extra":return s.ventures.farm.extra("speed") if s.ventures!=null and s.ventures.farm!=null else 0
		"auto_allowed":return s.ventures!=null and s.ventures.goals!=null and not s.ventures.goals.forbids("auto")
	return null
static func mining_notify(s,kind:String,event:Dictionary)->void:
	if kind=="respawn":
		s.ventures.farm.respawned(s)
		return
	var tier:int=event.tier
	s.chests.record_rock()
	s.geodes.record_rock(s.prestige.heirloom_seed())
	s.lodes.collect(s.prestige.heirloom_seed(),event.index,s.lode_percent())
	s.veins.collect(s.prestige.heirloom_seed(),tier)
	var gained:int=ProgressionBalance.rock_xp[tier]*(PlayerLevel.POINT+10*event.study)*s._research_percent("xp")/100*(100+s.market.bonus("xp"))/100*(100+s.bench.bonus("lessons"))/100*(100+s.veins.bonus("xp"))/100
	s.gain_xp(gained*(100+s.ventures.bonus("xp"))/100*(100+s.ventures.farm.effect("xp"))/100*event.xp_bonus/100)
	s.stats.add("ore",event.ore)
	s.ventures.event(s,"rock")
static func mining_context(s):
	if s==null or s.prestige==null:return MiningContext.new()
	return MiningContext.new(func(key):return mining_fact(s,key),
		func(kind):return s.ventures!=null and s.ventures.farm!=null and s.ventures.farm.roll(s,kind),
		func(floor_number):return s.ventures.farm.ore_percent(floor_number) if s.ventures!=null and s.ventures.farm!=null else 100,
		func(kind,event):mining_notify(s,kind,event),
		func(amount):return s.ventures.goals.restrict(amount) if s.ventures!=null and s.ventures.goals!=null else amount,
		func(costs):return s.refinery!=null and s.refinery.take_stock(costs),
		func(amount):return s.bastion!=null and s.bastion.take_marks(amount),s.apply_bonuses)

static func mining_header(d:Dictionary,current:bool)->Dictionary:return Mining.decode_header(d,current)

static func create_bench()->Bench:return Bench.new()
static func bench_currency(s):
	if s==null or s.prestige==null:return CurrencyPort.new()
	return CurrencyPort.new(func(_id):return s.prestige.temper(),Callable(),func(_id,amount):return s.prestige.take_temper(amount))

static func bench_gate(s,id:String)->bool:
	return s!=null and s.guardians!=null and s.navigation!=null and Ladder.has(s,"bench."+id)

static func create_prestige()->Prestige:return Prestige.new()
static func prestige_ready(s)->bool:
	return mining_ready(s) and s.automata!=null and s.navigation!=null
static func prestige_fact(s,key:String,id:String)->Variant:
	match key:
		"ready":return prestige_ready(s)
		"player_level":return s.player_level() if s.xp!=null else 0
		"defense":return s.bastion!=null and s.bastion.best()[0]>=1
		"sim_ticks":return s.clock.total() if s.clock!=null else 0
		"ores":return s.mining.ores() if s.mining!=null else []
		"stock":return s.refinery.stock() if s.refinery!=null else []
		"mining_level":return s.mining.level(id) if s.mining!=null else 0
		"deepest":return s.mining.deepest() if s.mining!=null else 0
		"damage":return s.mining.damage() if s.mining!=null else 0
		"gold":return s.market.balance() if s.market!=null else 0
		"bench_bonus":return s.bench.bonus(id) if s.bench!=null else 0
		"bench_price":return s.bench.price(id) if s.bench!=null else -1
		"bench_level":return s.bench.level(id) if s.bench!=null else 0
		"bench_ready":return s.bench!=null
		"bench_spent":return s.bench.spent() if s.bench!=null else 0
		"bench_due":return s.clock!=null and s.bench!=null and s.xp!=null and s.bench.due(s.clock.total(),s.player_level())
		"crew_power":return s.automata.power() if s.automata!=null else 0
		"crew_speed":return s.automata.speed() if s.automata!=null else 0
		"crew_reach":return s.automata.reach() if s.automata!=null else 0
		"automation":return s.mining!=null and s.mining.automation_unlocked()
		"best_floor":return s.best_floor() if s.mining!=null and s.stats!=null else 0
		"best_level":return s.best_level() if s.xp!=null and s.stats!=null else 0
	return null
static func prestige_gate(s,id:String)->bool:
	return s.guardians!=null and s.navigation!=null and Ladder.has(s,id)
static func prestige_reset(s,gain:int)->void:
	s.stats.record_reforge(gain, s.statistics_frame(), s.best_floor(), s.best_level())
	s.ventures.goals.record_reforge(s, gain)
	s.mining.reset_grid()
	s.reset_refinery_provider()
	s.reset_market_provider()
	s.mining.reset_damage(1 + s.bench.bonus("edge"))
	s.bench.record_reforge(s.clock.total())
	s.guardians.stop()
	s.xp.reset()
	s.mining.reset_respawn()
	s.automata.reset_work() # The rocks they pointed at are gone.
	if AutomataBalance.levels_reset_on_reforge:
		s.automata.reset_levels()
	s.mining.reset_auto_ticks()
	s.mining.reset_transient_levels()
	s.apply_bonuses() # Rebuilds the values derived from what was kept.
static func prestige_restore_bench(s,saved:Variant)->bool:
	if s.bench==null:return saved==null
	s.bench.restore(saved)
	return true
static func prestige_context(s):
	if s==null:return PrestigeContext.new()
	return PrestigeContext.new(func(key,id):return prestige_fact(s,key,id),func(id):return prestige_gate(s,id),s.apply_bonuses,func(gain):prestige_reset(s,gain),func(saved):return prestige_restore_bench(s,saved))

static func create_clock()->Clock:return Clock.new()

static func create_preferences()->Preferences:
	return Preferences.new()

static func create_completion()->Completion:return Completion.new()
static func completion_facts(s)->Dictionary:
	var progress:Dictionary=s.ventures.goals.state_view() if s.ventures!=null and s.ventures.goals!=null else {}
	var finds:Dictionary={}
	if s.ventures!=null:
		for group in preload("res://content/ventures.gd").GROUPS:
			for entry in group.items:finds[entry.id]=s.ventures.level(entry.id)
	return {
		"best_floor":s.best_floor() if s.mining!=null and s.stats!=null else 0,
		"guardians":s.guardians.beaten() if s.guardians!=null else 0,
		"research":s.research.state_view().done.size() if s.research!=null else 0,
		"skills":s.skills.size() if s.skills!=null else 0,
		"workshop":s.mining.levels() if s.mining!=null else {},
		"automata":{"count":s.automata.count(),"power":s.automata.power(),"speed":s.automata.speed(),"reach":s.automata.reach(),"shells":s.automata.shells().size()} if s.automata!=null else {},
		"lode":s.lodes.view().levels if s.lodes!=null else {},
		"bastion":s.bastion.unlocked_tier() if s.bastion!=null else 0,
		"heirlooms":s.prestige.heirlooms() if s.prestige!=null else {},
		"great":s.prestige.great_heirlooms() if s.prestige!=null else {},
		"bench":s.bench.levels() if s.bench!=null else {},"finds":finds,
		"goals":{"passed":progress.get("passed",[]).size(),"steps":progress.get("steps",{}),"feats":progress.get("feats",[]).size(),"honours":progress.get("honours",[]).size()}}
static func completion_areas(s)->Array[Dictionary]:return create_completion().areas(completion_facts(s))

static func save_snapshot(s,timestamp:int)->Dictionary:
	return {"version":SaveContent.VERSION,"crit":{"rolls":str(s.mining.crit().rolls),"dry":s.mining.crit().dry},"guided_start":s.guide.encode(),"pins":s.navigation.pins(),"stats":s.stats.encode(),"geodes":s.geodes.encode(),"veins":s.veins.encode(),"ventures":s.ventures.encode(),"tactics":s.tactics.encode(),"research":s.research.encode(),"market":s.market.encode(),"guardians":s.guardians.encode(),"lodes":s.lodes.encode(),"kegs":s.kegs.encode(),"bench":s.bench.encode(),"access":s.navigation.access(),"fresh":s.navigation.fresh(),"temper":s.prestige.temper(),"heirlooms":s.prestige.heirlooms(),"great_heirlooms":s.prestige.great_heirlooms(),"heirloom_seed":s.prestige.heirloom_seed(),"reforges":str(s.prestige.reforges()),"tree":s.skills.encode(),"automata":save_encode_automata(s.automata),"levels":s.mining.levels().merged({"feeder":0}),"xp":s.xp.encode(),"auto_refine":false,"ore_fraction":s.mining.ore_fraction(),"marks":str(s.bastion.marks()),"power":s.bastion.power(),"automation_unlocked":s.mining.automation_unlocked(),"saved_at":str(timestamp),"floor":s.mining.floor_number(),"nodes":s.mining.nodes().map(SaveLarge.to_text),"ores":SaveContent.counters(s.mining.ores()),"stock":s.refinery.encode().stock,"batch":s.refinery.encode().batch,"remaining":s.refinery.remaining(),"damage":s.mining.damage(),"auto":s.mining.auto_enabled(),"auto_ticks":s.mining.auto_ticks(),"chests":s.chests.encode(),"deepest":s.mining.deepest(),"repeat":s.mining.repeating(),"respawn_ticks":mini(s.mining.respawn_ticks(),s.respawn_delay()-1),"defense":s.bastion.encode_defense(),"bastion_runtime":SaveRunCodec.encode(s.bastion)}

static func save_restore_state(d:Dictionary,factory:Callable)->Dictionary:
	# Versions 1 and 2 had ten floors, a pickaxe cap of 20 and softer deep rock.
	var current := int(d.version) >= 3
	var header:Dictionary=mining_header(d,current)
	var remaining:=SaveSaved.cut(d.get("remaining"),0,ProgressionBalance.refine_ticks)
	if not header.valid or remaining<0:return {}
	var floors:int=header.floors
	var s=factory.call()
	s.mining.restore_header(header)
	if int(d.version) >= 4:
		if not s.mining.restore_ores(d.get("ores")) or not s.refinery.restore({"stock":d.get("stock"),"batch":d.get("batch"),"remaining":d.get("remaining")}):
			return {}
	elif not save_decode_single_material(d,s):
		return {}
	s.mining.reset_damage(header.damage)
	if int(d.version) >= 2:
		if typeof(d.get("automation_unlocked"))!=TYPE_BOOL or not s.bastion.restore_wallet({"marks":d.get("marks"),"power":d.get("power")}):
			return {}
		s.mining.restore_automation(d.automation_unlocked)
	if d.has("chests") and not s.chests.restore(d.chests):
		return {}
	if current and not save_decode_forge(d, s):
		return {}
	# Before the skills, which skill study helps to pay for.
	s.ventures.restore(d.get("ventures"))
	if int(d.version) >= 5 and not (save_decode_reforge(d, s) and save_decode_skills(d, s) and save_decode_automata(d, s.automata)):
		return {}
	s.research.restore(d.get("research"), s.prestige.reforges()) # Before the bonuses it feeds.
	s.market.restore(d.get("market"))
	s.apply_bonuses()
	# Optional so saves from before the refill countdown was kept still load.
	if not s.mining.restore_respawn(d.get("respawn_ticks",0),s.respawn_delay()):return {}
	if not s.mining.restore_depth(d,floors):return {}
	if d.has("defense") and not save_decode_defense(d.defense, s.bastion):
		return {}
	# A bad run does not cost the rest of the save. The caller decides what to do.
	var run_problem: String = SaveRunCodec.restore(d.get("bastion_runtime"), s.bastion)
	s.mining.restore_auto(d.auto,header.auto_ticks)
	# Existing players and unknown tutorial formats get an unobtrusive opt-in.
	s.guide.restore(d.get("guided_start"))
	# Optional, and never a reason to refuse a save.
	s.xp.restore(d.get("xp"))
	s.navigation.restore_pins(d.get("pins"))
	s.geodes.restore(d.get("geodes"))
	s.stats.restore(d.get("stats"), s.prestige.reforges())
	# After the floors reached are known. It sets the deepest floor the dig may reach.
	# Version 6 dropped damage it could not read. From version 7 that rejects the save.
	if not s.guardians.restore(d.get("guardians"), s.best_floor()) and int(d.version) >= 7:
		return {}
	s.lodes.restore(d.get("lodes"))
	s.veins.restore(d.get("veins"))
	# After the Lode upgrades and fillings that size them.
	s.kegs.configure_extra(s.ventures.bonus("keg_store"))
	s.kegs.restore(d.get("kegs"), s.keg_effects())
	s.tactics.restore(d.get("tactics"))
	# A save without the list is from before the guardian ladder. Last, since it
	# reads what the save reached.
	s.navigation.restore_access(d.access if d.has("access") else Ladder.earned_before(s))
	s.navigation.restore_fresh(d.get("fresh"))
	s.apply_bonuses()
	s.stats.settle(s.statistics_frame())
	var out := {"version":int(d.version),"session":s,"saved_at":d.saved_at.to_int()}
	if run_problem != "":
		out["run_problem"] = run_problem
	return out

# A file on disk is the game state in an envelope. Files from before the envelope
# hold the bare state.

static func save_decode_single_material(d: Dictionary, s) -> bool:
	if not SaveContent.counter(d.get("ore")) or not SaveContent.counter(d.get("bars")):
		return false
	s.mining.credit_ore(0,d.ore.to_int())
	return s.refinery.restore_legacy(d.get("bars"),d.get("queued"),int(d.version),d.get("remaining"))

# The critical hit counts. Saves from before them, and unreadable ones, start at none.

static func save__decode_crit(saved:Variant,s)->void:
	s.mining.restore_crit(saved)

static func save_decode_forge(d: Dictionary, s) -> bool:
	var saved:Variant=d.get("levels")
	if not s.mining.restore_levels(d):return false
	# Auto-feed has been removed; bars come only from the Forge. Whoever bought it
	# gets the price back. It is saved as unbought, so this happens once.
	if SaveContent.bounded(saved.get("feeder"),1,1):
		s.refinery.add(0, clampi(SaveContent.FEEDER_REFUND, 0, s.refinery.LIMIT - s.refinery.stock()[0] - s.refinery.batch()[0]))
	s.mining.restore_ore_fraction(int(d.ore_fraction))
	return true

# Optional, so older saves still load. The first skill tree was saved under
# "skills"; that key is no longer read, so every point spent in it is free again.

static func save_decode_skills(d: Dictionary, s) -> bool:
	return s.skills.restore(d.get("tree", []), SkillTree.earned(s))

static func save_encode_automata(a) -> Dictionary:
	return a.encode()

# Missing in saves from before automatons.

static func save_decode_automata(d: Dictionary, a) -> bool:
	return a.restore(d.automata,SaveGrid.MAX_FLOOR,SaveGrid.NODE_COUNT) if d.has("automata") else true

# Held and spent Temper must fit the maximum saved-level payment and historical
# floor-era ceiling. This is a conservative ownership check, not an earning ledger.
# Version 5 paid Heat instead; it becomes the same amount of unspent Temper.

static func save_decode_reforge(d:Dictionary,s)->bool:
	return s.prestige.restore(d,s.prestige_context())

static func save_decode_defense(saved:Variant,bastion)->bool:
	return bastion.restore_defense(saved)

# Research raises it by whole hours and the Night Lantern by minutes, up to the
# cap. What finishes while away counts from the next time away.

static func save_offline_limit(s) -> int:
	return mini(ProgressionBalance.offline_seconds_most, ProgressionBalance.offline_seconds + 3600 * s.research.bonus("offline") + 60 * Heirlooms.great_bonus(s.prestige.great_heirlooms(), "lantern"))

# All of it at once.

static func create_persistence()->Persistence:return Persistence.new()
static func save_context(factory:Callable,source=null,copy:Callable=Callable(),move:Callable=Callable())->SaveContext:
	var ports:Dictionary={
		"restore":func(state):return save_restore_state(state,factory),
		"restore_clock":func(record,total,away):return record.session.clock.restore_counts(total,away),
		"record_ticks":func(record):return record.session.clock.total()}
	if copy.is_valid():ports["copy"]=copy
	if move.is_valid():ports["move"]=move
	if source!=null:
		ports["snapshot"]=func(timestamp):return save_snapshot(source,timestamp) if save_ready(source) else {}
		ports["clock"]=func():return {"ready":save_ready(source),"ticks":source.clock.total() if source.clock!=null else 0,"away":source.clock.away() if source.clock!=null else 0,"limit":save_offline_limit(source) if save_ready(source) else 0}
		ports["away"]=func(on):source.ventures.farm.set_away(source,on)
		ports["advance"]=func(ticks):source.advance(ticks)
		ports["credit_away"]=func(ticks):source.clock.credit_away(ticks)
	return SaveContext.new(ports)

static func save_ready(source)->bool:
	if source==null:return false
	for key in ["clock","mining","guide","navigation","stats","geodes","veins","ventures","tactics","research","market","guardians","lodes","kegs","bench","prestige","skills","automata","xp","bastion","refinery"]:
		if source.get(key)==null:return false
	return source.ventures.jobs!=null and source.ventures.ranks!=null and source.ventures.farm!=null and source.ventures.goals!=null

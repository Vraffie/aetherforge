extends RefCounted
const Persistence=preload("res://components/persistence/component.gd")
const SaveContext=preload("res://contracts/save_context.gd")
const SaveContent=preload("res://content/persistence.gd")
const SaveSaved=preload("res://core/saved.gd")
const SaveGrid=preload("res://content/mine.gd")
const SaveLarge=preload("res://core/large.gd")
const SaveRunCodec=preload("res://domains/bastion/run_codec.gd")
const Completion=preload("res://components/completion/component.gd")
const UnlockRegistry=preload("res://content/unlocks/registry.gd")
const Preferences=preload("res://components/preferences/component.gd")
const Clock=preload("res://components/clock/component.gd")
const Prestige=preload("res://components/prestige/component.gd")
const PrestigeContext=preload("res://contracts/prestige_context.gd")
const AutomataBalance=preload("res://content/balance/automata.gd")
const ChainBalance=preload("res://content/balance/chains.gd")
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
const Regions = preload("res://components/regions/component.gd")
const StockPayment = preload("res://contracts/stock_payment.gd")
const ResourceLedger = preload("res://contracts/resource_ledger.gd")
const ResourceLane = preload("res://contracts/resource_lane.gd")
const WalletContent = preload("res://content/wallet.gd")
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
static func create_regions():
	return Regions.new()
# What the region Works and Seals read: lifetime ore and bars, the best floor
# (every run starts at the top, so it was reached in one run), guardians beaten
# and the Bastion best waves. All of it is in a save, so Works can be re-marked.
static func regions_facts(s)->Dictionary:
	return {"ore":s.stats.total("ore"),"bars":s.stats.total("bars"),"deepest":maxi(s.mining.deepest(),s.best_floor()),"beaten":s.guardians.beaten(),"best":s.bastion.best()}
static func regions_update(s)->bool:
	if s.regions==null or s.stats==null or s.mining==null or s.guardians==null or s.bastion==null:return false
	var open:int=s.regions.open_count()
	var changed:bool=s.regions.evaluate(regions_facts(s))
	# A Seal just broken lets the dig go on into the next region.
	if s.regions.open_count()!=open:configure_mine_ceiling(s)
	return changed
static func stock_payment(provider = null):
	if provider==null: return StockPayment.new()
	return StockPayment.new(provider.can_take_stock,provider.take_stock)

static func create_wallet():
	return Wallet.new()
static func create_ventures():
	var wallet=create_wallet()
	var currency=CurrencyPort.new(wallet.held,wallet.give,wallet.take)
	var ventures=LegacyVentures.new(wallet,currency)
	bind_venture_composition(ventures)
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
		func(costs):return job_can_pay_any(session,costs),
		func(costs):return job_pay_any(session,costs),
		func(costs):return legacy_job_items_text(session,costs))
# A list of `{id, amount}` inputs, or a dictionary that names an input the legacy path never
# knew (a tier of ore, Cogs, a crop or a stocked item), is paid through the shared ledger as
# one all-or-nothing transaction. Every dictionary of the legacy kinds keeps its exact old path.
static func costs_use_ledger(costs) -> bool:
	if costs is Array: return true
	if costs is Dictionary:
		for kind in costs:
			if typeof(kind)==TYPE_STRING and (kind=="cogs" or kind.begins_with("ore:") or kind.begins_with("crop:") or kind.begins_with("item:")): return true
	return false
static func job_tier(session) -> int:
	return CoordMaterials.tier_of(session.mining.deepest()) if session.mining!=null else -1
static func job_can_pay_any(session, costs) -> bool:
	if costs_use_ledger(costs): return resource_ledger(session).can_pay(costs,job_tier(session))
	return job_can_pay(session,costs)
static func job_pay_any(session, costs) -> bool:
	if costs_use_ledger(costs): return not resource_ledger(session).pay(costs,job_tier(session)).is_empty()
	legacy_job_pay(session,costs)
	return true
# The stocks every recipe can pay from, as narrow lanes over each owner's public port. A lane
# is left out when its owner is missing, so a recipe that needs it is refused before anything
# moves. Ore and bars are reset by a Reforge; the wallet, Cogs, crops and items are kept.
static func resource_ledger(session):
	var lanes: Dictionary={}
	if session==null: return ResourceLedger.new(lanes)
	if session.mining!=null:
		var mining=session.mining
		lanes["ore"]=ResourceLane.new(
			func(key):return lane_slot(mining.ores(),key),
			func(key):return mining.ore_room(key.to_int()),
			func(key,amount):return mining.take_ores([[key.to_int(),amount]]),
			func(key,amount):return amount<=mining.ore_room(key.to_int()) and mining.credit_ore(key.to_int(),amount)==amount)
	if session.refinery!=null:
		var forge=session.refinery
		lanes["bar"]=ResourceLane.new(
			func(key):return lane_slot(forge.stock(),key),
			func(key):return forge.pending_room(key.to_int()) if key.to_int()<forge.stock().size() else 0,
			func(key,amount):return forge.take_stock([[key.to_int(),amount]]),
			func(key,amount):
				if key.to_int()>=forge.stock().size() or amount>forge.pending_room(key.to_int()): return false
				forge.add(key.to_int(),amount)
				return true)
	if session.ventures!=null and session.ventures.currency_port()!=null:
		var ventures=session.ventures
		lanes["wallet"]=ResourceLane.new(
			func(key):return ventures.held(key),
			func(key):return WalletContent.LIMIT-ventures.held(key) if WalletContent.CURRENCIES.has(key) else 0,
			func(key,amount):return ventures.spend(key,amount),
			func(key,amount):
				if not WalletContent.CURRENCIES.has(key) or amount>WalletContent.LIMIT-ventures.held(key): return false
				var before: int=ventures.held(key)
				ventures.give(key,amount)
				return ventures.held(key)==before+amount, # A missing wallet credits nothing, so it must not settle.
			true)
	if session.automata!=null:
		var automata=session.automata
		lanes["cogs"]=ResourceLane.new(
			func(_key):return automata.cogs(),
			func(_key):return automata.cogs_room(),
			func(_key,amount):return automata.spend_cogs(amount),
			func(_key,amount):
				if amount>automata.cogs_room(): return false
				automata.credit_cogs(amount)
				return true,
			true)
	if session.ventures!=null and session.ventures.farm!=null and session.ventures.farm.provider()!=null:
		var farm=session.ventures.farm
		for kind in ["crop","item"]:
			lanes[kind]=ResourceLane.new(
				func(key):return farm.crop_held(key) if kind=="crop" else farm.item_held(key),
				func(key):return farm.stock_room(kind,key),
				func(key,amount):return farm.stock_take(kind,key,amount),
				func(key,amount):return farm.stock_give(kind,key,amount),
				true)
	return ResourceLedger.new(lanes)
static func lane_slot(list: Array, key: String) -> int:
	var index: int=key.to_int()
	return list[index] if key.is_valid_int() and index>=0 and index<list.size() else 0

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

static func create_jobs(recipes: Dictionary = {}):
	return Jobs.new(recipes)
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
		"chain": return int(chain_open(session))
		"held": return session.ventures.held(id) if session.ventures!=null else 0
		"tank_room":
			if session.ventures==null: return 0
			return maxi(0,(ChainBalance.banked_tank if id=="banked" else ChainBalance.combustion_levels)-session.ventures.held(id)) if id in ["banked","combustion"] else 0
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

static func create_farm(recipes: Dictionary = {}):
	return Farm.new(recipes)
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
		"chain": return int(chain_open(session))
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
		func(kind,amount,apply):return farm_operation(session,kind,amount,apply),
		resource_ledger(session))

static func job_can_pay(session, costs: Dictionary) -> bool:
	for kind in costs:
		if kind=="ore":
			if session.mining==null: return false
		elif kind.begins_with("bar") and kind.trim_prefix("bar").is_valid_int():
			if session.refinery==null: return false
		elif session.ventures==null or session.ventures.currency_port()==null: return false
	return legacy_job_can_pay(session,costs)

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
	s.gain_xp(rock_xp(s,tier,event.study,event.xp_bonus))
	s.stats.add("ore",event.ore)
	if s.guardians!=null and CoordGates.scalds(s.mining.floor_number(),s.guardians.beaten()):
		s.mining.scald_rock(CoordGates.SCALD_EVERY,CoordGates.SCALD_TICKS)
	s.ventures.event(s,"rock")
# XP hundredths for one broken rock.
static func rock_xp(s,tier:int,study:int,xp_bonus:int)->int:
	var gained:int=ProgressionBalance.rock_xp[tier]*(PlayerLevel.POINT+10*study)*s._research_percent("xp")/100*(100+s.market.bonus("xp"))/100*(100+s.bench.bonus("lessons"))/100*(100+s.veins.bonus("xp"))/100*s.prestige.tier_percent("xp")/100
	return gained*(100+s.ventures.bonus("xp"))/100*(100+s.ventures.farm.effect("xp"))/100*xp_bonus/100
# What `mining_notify` does for many rocks of one tier broken at once, for the
# catch-up after time away: every rock still has its own chest, geode, lode, vein
# and find chances; XP, ore and the rock count are paid together. `xp_counts`
# maps an XP bonus percent to the rocks broken with it.
static func mining_notify_rocks(s,tier:int,indices:Array,ore:int,xp_counts:Dictionary)->void:
	if indices.is_empty():return
	var seed_value:int=s.prestige.heirloom_seed()
	var lode_percent:int=s.lode_percent()
	for index in indices:
		s.chests.record_rock()
		s.geodes.record_rock(seed_value)
		s.lodes.collect(seed_value,index,lode_percent)
		s.veins.collect(seed_value,tier)
	var study:int=s.mining.levels().study
	var xp:int=0
	for bonus in xp_counts:
		xp+=rock_xp(s,tier,study,bonus)*xp_counts[bonus]
	s.gain_xp(xp)
	s.stats.add("ore",ore)
	s.ventures.goals.events(s,"rock",indices.size())
	var finds=s.ventures.source("finds")
	if finds!=null:
		finds.events("rock",seed_value,indices.size())
# The ore a rock on this floor pays, in percent: the farm's bonus, less the
# region's Pressure that its guardians have not yet taken off (none in the Hollow),
# and half again once the region's Seal is broken (its Mastery).
static func floor_ore_percent(s,floor_number:int)->int:
	var percent:int=s.ventures.farm.ore_percent(floor_number) if s.ventures!=null and s.ventures.farm!=null else 100
	var region:int=CoordGates.region_index_of_floor(floor_number)
	if s.regions!=null and s.regions.sealed(region):
		percent=percent*CoordGates.MASTERY_PERCENT/100
	if region==0 or s.guardians==null:return percent
	var pressure:float=CoordGates.pressure_percent(region,s.guardians.beaten())
	return int(floor(percent*(100.0-pressure)/100.0))

# The last floor of the deepest open region: the dig never goes past it.
static func open_floor(s)->int:
	var open:int=s.regions.open_count() if s.regions!=null else 0
	return int(CoordGates.REGIONS[clampi(open,0,CoordGates.REGIONS.size()-1)].last)

# Where the dig stops for now: the next unbeaten guardian or the end of the open regions.
static func configure_mine_ceiling(s)->void:
	var last:int=open_floor(s)
	s.guardians.configure_open_floor(last)
	s.mining.configure_ceiling(mini(s.guardians.ceiling(),last))

static func mining_context(s):
	if s==null or s.prestige==null:return MiningContext.new()
	return MiningContext.new(func(key):return mining_fact(s,key),
		func(kind):return s.ventures!=null and s.ventures.farm!=null and s.ventures.farm.roll(s,kind),
		func(floor_number):return floor_ore_percent(s,floor_number),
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
		"guardian_rank":return s.guardians.rank() if s.guardians!=null else 0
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
	# Before the run is reset: its deepest floor counts for the region Works.
	regions_update(s)
	s.regions.record_reforge(s.mining.deepest())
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
	s.mining.reset_scald() # A Reforge starts on floor 1, far from any vent.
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
static var _unlock_rows:Array[Dictionary]=[]
# The registry is fixed content, so it is built once.
static func unlock_rows()->Array[Dictionary]:
	if _unlock_rows.is_empty():_unlock_rows=UnlockRegistry.rows()
	return _unlock_rows
# Owned level of every unlock registry row, by row id, read from kept state only.
# Nothing is saved: the count follows from what each system already keeps.
static func unlock_levels(s)->Dictionary:
	var facts:=completion_facts(s)
	var goal_view:Dictionary=s.ventures.goals.state_view() if s.ventures!=null and s.ventures.goals!=null else {}
	var met:Array=goal_view.get("passed",[])+goal_view.get("feats",[])+goal_view.get("honours",[])
	var steps:Dictionary=goal_view.get("steps",{})
	var tier:int=facts.bastion
	var workshop:Dictionary=s.bastion.workshop() if s.bastion!=null else {}
	var later:Dictionary=s.prestige.tier_heirlooms() if s.prestige!=null else {}
	var cards:Dictionary=s.tactics.cards() if s.tactics!=null else {}
	var modules:Array=s.tactics.modules() if s.tactics!=null else []
	var drills:Array=s.tactics.research() if s.tactics!=null else []
	var done:Array=s.research.state_view().done if s.research!=null else []
	var skills:Array=s.skills.owned() if s.skills!=null else []
	var shells:Array=s.automata.shells() if s.automata!=null else []
	var out:={}
	for row in unlock_rows():
		var key:String=row.id.get_slice(".",2)
		var level:Variant=0
		match row.family:
			"workshop":level=facts.workshop.get(key,0)
			"lode":level=facts.lode.get(key,0)
			"bastion_workshop":level=workshop.get(key,0)
			"bastion_tiers":level=tier>=key.to_int()
			"heirlooms":level=facts.heirlooms.get(key,0)
			"great_heirlooms":level=facts.great.get(key,0)
			"bench":level=facts["bench"].get(key,0)
			"tier_heirlooms":level=later.get(key,0)
			"finds":level=facts["finds"].get(key,0)
			"ranks":level=s.ventures.ranks.level(key) if s.ventures!=null and s.ventures.ranks!=null else 0
			"automata":
				if key.begins_with("shell_"):level=shells.has(key.trim_prefix("shell_"))
				else:level=facts["automata"].get(key,0)
			"goals":level=1 if met.has(key) else steps.get(key,0)
			"tactics":level=_tactics_level(s,key,tier,cards,modules,drills)
			"farm":level=facts.best_floor>=row.gate.get_slice(":",1).to_int()
			"research":level=done.has(key)
			"skills":level=skills.has(key)
			"guardians":level=facts.guardians>=key.to_int()
			"roles":level=facts.guardians>=row.gate.get_slice(":",1).to_int()
			"works":level=s.regions!=null and s.regions.work_done(_work_id(row.region,key))
			"seal":level=s.regions!=null and s.regions.sealed(_region_index(row.region))
			"boons":level=facts.best_floor>=int(CoordGates.REGIONS[_region_index(row.region)].first)
		if level is bool:level=1 if level else 0
		if level is Array or level is Dictionary:level=level.size()
		out[row.id]=int(level)
	return out
static func _region_index(key:String)->int:
	for r in range(CoordGates.REGIONS.size()):
		if CoordGates.REGIONS[r].key==key:return r
	return -1
static func _work_id(region:String,work:String)->String:
	var r:=_region_index(region)
	for place in range(CoordGates.WORKS.size()):
		if CoordGates.WORKS[place].key==work:return Regions.work_id(r,place)
	return ""
static func _tactics_level(s,key:String,tier:int,cards:Dictionary,modules:Array,drills:Array)->Variant:
	var id:=key.substr(key.find("_")+1)
	if key.begins_with("card_"):return cards.get(id,0)
	if key.begins_with("module_"):return modules.has(id)
	if key.begins_with("research_"):return drills.has(id)
	if key.begins_with("power_"):return s.tactics!=null and s.bastion!=null and s.tactics.power_open(s,id)
	if key.begins_with("ring_"):return tier>=id.to_int()
	return 0
# Points held against the registry: owned, live (what can be had now) and the target.
static func unlock_points(s)->Dictionary:
	var rows:=unlock_rows()
	return {"owned":UnlockRegistry.owned(rows,unlock_levels(s)),"live":UnlockRegistry.points(rows,true),"total":UnlockRegistry.points(rows),"target":UnlockRegistry.TARGET}

static func save_snapshot(s,timestamp:int)->Dictionary:
	return _save_extras(s,{"version":SaveContent.VERSION,"crit":{"rolls":str(s.mining.crit().rolls),"dry":s.mining.crit().dry},"guided_start":s.guide.encode(),"pins":s.navigation.pins(),"stats":s.stats.encode(),"geodes":s.geodes.encode(),"veins":s.veins.encode(),"ventures":s.ventures.encode(),"tactics":s.tactics.encode(),"research":s.research.encode(),"market":s.market.encode(),"guardians":s.guardians.encode(),"lodes":s.lodes.encode(),"kegs":s.kegs.encode(),"bench":s.bench.encode(),"access":s.navigation.access(),"fresh":s.navigation.fresh(),"temper":s.prestige.temper(),"temper_paid":s.prestige.paid(),"heirlooms":s.prestige.heirlooms(),"great_heirlooms":s.prestige.great_heirlooms(),"heirloom_seed":s.prestige.heirloom_seed(),"reforges":str(s.prestige.reforges()),"tree":s.skills.encode(),"automata":save_encode_automata(s.automata),"levels":s.mining.levels().merged({"feeder":0}),"xp":s.xp.encode(),"auto_refine":false,"ore_fraction":s.mining.ore_fraction(),"marks":str(s.bastion.marks()),"power":s.bastion.power(),"automation_unlocked":s.mining.automation_unlocked(),"saved_at":str(timestamp),"floor":s.mining.floor_number(),"nodes":s.mining.nodes().map(SaveLarge.to_text),"ores":SaveContent.counters(s.mining.ores()),"stock":s.refinery.encode().stock,"batch":s.refinery.encode().batch,"remaining":s.refinery.remaining(),"damage":s.mining.damage(),"auto":s.mining.auto_enabled(),"auto_ticks":s.mining.auto_ticks(),"chests":s.chests.encode(),"deepest":s.mining.deepest(),"repeat":s.mining.repeating(),"respawn_ticks":mini(s.mining.respawn_ticks(),s.respawn_delay()-1),"defense":s.bastion.encode_defense(),"bastion_runtime":SaveRunCodec.encode(s.bastion)}.merged(save_encode_scald(s)))

# Keys that are only written once there is something to say.
static func _save_extras(s,saved:Dictionary)->Dictionary:
	var later:Dictionary = s.prestige.tier_heirlooms()
	if not later.is_empty():
		saved["tier_heirlooms"] = later
	if s.prestige.auto_carve_on():
		saved["auto_carve"] = true
	if s.prestige.auto_throw_on():
		saved["auto_throw"] = true
	# Left out when a save without it would load the same (the load marks Works
	# from the facts), so older saves keep their form until a region changes.
	if s.regions != null:
		var plain = Regions.new()
		plain.restore(null, s.prestige.reforges(), s.best_floor())
		plain.evaluate(regions_facts(s))
		# Works are marked once a second, so a marked copy is compared and saved:
		# the save then loads back to the same bytes.
		var marked = Regions.new()
		marked.restore(s.regions.encode(), s.prestige.reforges(), s.best_floor())
		marked.evaluate(regions_facts(s))
		if marked.encode() != plain.encode():
			saved["regions"] = marked.encode()
	var kept: Array[String] = UnlockContent.now_open(s.best_floor(), s.guardians.beaten(), s.bastion.cleared_waves())
	for id in s.navigation.opened():
		if not kept.has(id):
			kept.append(id)
	kept.sort()
	if kept != UnlockContent.first_open(s.best_floor(), s.guardians.beaten(), s.bastion.cleared_waves()):
		saved["opened"] = kept
	return saved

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
	# Optional and never a reason to refuse a save: a bad entry only clears the vent.
	if not s.mining.restore_scald(d.get("scald"),CoordGates.SCALD_EVERY-1,CoordGates.SCALD_TICKS):s.mining.restore_scald(null)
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
	# After the stats, guardians and Reforges it reads; a save without it gets the
	# Hollow's counts from those.
	s.regions.restore(d.get("regions"), s.prestige.reforges(), s.best_floor())
	# Works met by what the save already holds are marked at once, so a save
	# without the block loads the same as one that has it.
	regions_update(s)
	# After the Lode upgrades and fillings that size them.
	s.kegs.configure_extra(s.ventures.bonus("keg_store"))
	s.kegs.restore(d.get("kegs"), s.keg_effects())
	s.tactics.restore(d.get("tactics"))
	# A save without the list is from before the guardian ladder. Last, since it
	# reads what the save reached.
	s.navigation.restore_access(d.access if d.has("access") else Ladder.earned_before(s))
	s.navigation.restore_fresh(d.get("fresh"))
	# A save without the list kept to the first numbers, so it is read by them.
	s.navigation.restore_opened(d.opened if d.get("opened") is Array else UnlockContent.first_open(s.best_floor(), s.guardians.beaten(), s.bastion.cleared_waves()))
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
	return a.restore(d.automata,Mining.MAX_FLOOR,SaveGrid.NODE_COUNT) if d.has("automata") else true

# Temper, Heirlooms and the Bench. Prices never refuse a save.
# Version 5 paid Heat instead; it becomes the same amount of unspent Temper.

static func save_decode_reforge(d:Dictionary,s)->bool:
	return s.prestige.restore(d,s.prestige_context())

static func save_decode_defense(saved:Variant,bastion)->bool:
	return bastion.restore_defense(saved)

# Research raises it by whole hours and the Night Lantern by minutes, up to the
# cap. What finishes while away counts from the next time away. Only
# offline_percent of the counted time is played out.

static func save_offline_limit(s) -> int:
	return mini(ProgressionBalance.offline_seconds_most, ProgressionBalance.offline_seconds + 3600 * s.research.bonus("offline") + 60 * Heirlooms.great_bonus(s.prestige.great_heirlooms(), "lantern"))

# All of it at once.

static func create_persistence()->Persistence:return Persistence.new()
# `away` works through time away in coarse steps: (session, wanted, most,
# engine) -> ticks advanced.
static func save_context(factory:Callable,source=null,copy:Callable=Callable(),move:Callable=Callable(),away:Callable=Callable())->SaveContext:
	var ports:Dictionary={
		"restore":func(state):return save_restore_state(state,factory),
		"restore_clock":func(record,total,away):return record.session.clock.restore_counts(total,away),
		"record_ticks":func(record):return record.session.clock.total()}
	if copy.is_valid():ports["copy"]=copy
	if move.is_valid():ports["move"]=move
	if source!=null:
		ports["snapshot"]=func(timestamp):return save_snapshot(source,timestamp) if save_ready(source) else {}
		ports["clock"]=func():return {"ready":save_ready(source),"ticks":source.clock.total() if source.clock!=null else 0,"away":source.clock.away() if source.clock!=null else 0,"limit":save_offline_limit(source) if save_ready(source) else 0,"percent":clampi(ProgressionBalance.offline_percent,1,100)}
		ports["away"]=func(on):source.ventures.farm.set_away(source,on)
		ports["advance"]=func(ticks):source.advance(ticks)
		if away.is_valid():ports["advance_away"]=func(wanted,most,engine):return away.call(source,wanted,most,engine)
		ports["credit_away"]=func(ticks):source.clock.credit_away(ticks)
		ports["idle"]=func(seconds):
			var paid:int=source.bastion.idle_gain(seconds)
			source.stats.add("marks",paid)
			return paid
		ports["holdings"]=func():return away_holdings(source)
		ports["chronicle"]=func(job):
			if int(job.get("away",0))>=AWAY_CHRONICLE_SECONDS and job.get("before") is Dictionary:
				source.ventures.goals.record_run(away_line(job,job.before,away_holdings(source)))
	return SaveContext.new(ports)

# Time away shorter than this leaves no Chronicle entry.
const AWAY_CHRONICLE_SECONDS:int=60
const AWAY_LINE_LIMIT:int=80

# The main things time away adds, before and after it is played out.
static func away_holdings(source)->Dictionary:
	var ore:float=0.0
	for amount in source.mining.ores():ore+=float(amount)
	var bars:float=0.0
	for amount in source.refinery.stock():bars+=float(amount)
	return {"ore":ore,"bars":bars,"cogs":float(source.automata.cogs()),"marks":float(source.bastion.marks()),"deepest":float(source.mining.deepest())}

# The Chronicle line for one absence, at most AWAY_LINE_LIMIT characters:
# "Away 16h00, 12h00 credited at 75%: +1.2m ore, +3.4k bars, +340 Cogs".
# Gains that do not fit are left out whole.
static func away_line(job:Dictionary,before:Dictionary,after:Dictionary)->String:
	var line:String="Away %s, %s credited at %d%%" % [_away_clock(int(job.get("away",0))),_away_clock(int(job.get("seconds",0))),int(job.get("percent",100))]
	var parts:Array[String]=[]
	for entry in [["ore","ore"],["bars","bars"],["cogs","Cogs"],["marks","Marks"],["deepest","floors deeper"]]:
		var gained:float=float(after.get(entry[0],0.0))-float(before.get(entry[0],0.0))
		if gained>=1.0:parts.append("+%s %s" % [_away_amount(gained),entry[1]])
	if parts.is_empty():return (line+": nothing gained").left(AWAY_LINE_LIMIT)
	var text:String=line+": "+parts[0]
	for index in range(1,parts.size()):
		if (text+", "+parts[index]).length()>AWAY_LINE_LIMIT:break
		text+=", "+parts[index]
	return text.left(AWAY_LINE_LIMIT)

static func _away_clock(seconds:int)->String:
	var minutes:int=maxi(seconds,0)/60
	return "%dh%02d" % [minutes/60,minutes%60]

static func _away_amount(value:float)->String:
	if value<1000.0:return "%d" % int(value)
	for entry in [[1e12,"t"],[1e9,"b"],[1e6,"m"],[1e3,"k"]]:
		if value>=entry[0]:
			var scaled:float=value/entry[0]
			if scaled>=1000.0:return "%.1e" % value
			return "%d%s" % [int(scaled),entry[1]] if scaled>=100.0 else "%.1f%s" % [scaled,entry[1]]
	return "%d" % int(value)

static func save_ready(source)->bool:
	if source==null:return false
	for key in ["clock","mining","guide","navigation","stats","geodes","veins","ventures","tactics","research","market","guardians","lodes","kegs","bench","prestige","skills","automata","xp","bastion","refinery","regions"]:
		if source.get(key)==null:return false
	return source.ventures.jobs!=null and source.ventures.ranks!=null and source.ventures.farm!=null and source.ventures.goals!=null

# Cross-system coordination. Legacy Session holds provider handles only.
const CoordUpgrades=preload("res://domains/mining/upgrades.gd")
const CoordPlayerLevel=preload("res://domains/player_level.gd")
const CoordRefinery=preload("res://domains/industry/refinery.gd")
const CoordBastion=preload("res://domains/bastion/prototype.gd")
const CoordGuardians=preload("res://domains/mining/guardians.gd")
const CoordLadder=preload("res://domains/mining/ladder.gd")
const CoordVeins=preload("res://content/veins.gd")
const CoordGates=preload("res://content/region_gates.gd")
const CoordMaterials=preload("res://content/materials.gd")
const CoordHeirlooms=preload("res://domains/prestige/heirlooms.gd")
const CoordBench=preload("res://domains/prestige/bench.gd")
const CoordSkillTree=preload("res://domains/skills/skill_tree.gd")
const CoordSwarm=preload("res://domains/automata/swarm.gd")
const CoordAutomataBalance=preload("res://content/balance/automata.gd")
const CoordScreens=preload("res://domains/screens.gd")
const CoordLarge=preload("res://core/large.gd")
const CoordTactics=preload("res://domains/bastion/tactics.gd")
const CoordFarmContent=preload("res://content/farm.gd")
const CoordMineBalance=preload("res://content/balance/mine.gd")
const CoordGuardianBalance=preload("res://content/balance/guardians.gd")
const CoordDropBalance=preload("res://content/balance/drops.gd")
const CoordProgressionBalance=preload("res://content/balance/progression.gd")
const CoordSession=preload("res://content/session.gd")
const CoordAutomataContent=preload("res://content/automata.gd")

static func session_completion_areas(s)->Array[Dictionary]:
	return completion_areas(s)
static func session_unlock_points(s)->Dictionary:
	return unlock_points(s)

static func session_prestige_context(s):
	return prestige_context(s)

static func session_guardian_frame(s)->Dictionary:
	return guardian_frame(s)

static func session_tactics_context(s):
	return tactics_context(s)

static func session_reset_refinery_provider(s)->void:
	s.refinery=create_forge()

static func session_guide_frame(s)->Dictionary:
	return guide_frame(s)

static func session_research_context(s):
	return research_context(s)

static func session_reset_market_provider(s) -> void:
	s.market=create_market()

static func session_market_context(s):
	return market_context(s)

static func session_venture_farm_changed(s) -> void:
	s.ventures.changed(s)

static func session_farm_context(s):
	return farm_context(s)

static func session_venture_jobs_changed(s) -> void:
	s.ventures.changed(s)

static func session_jobs_context(s):
	return job_context(s)

static func session_goals_progress_frame(s) -> Dictionary:
	return goals_progress_frame(s)

static func session_goals_clock_frame(s) -> Dictionary:
	return goals_clock_frame(s)

static func session_reset_trial_rocks(s) -> bool:
	return s.mining.reset_trial_nodes()

static func session_job_costs(s):
	return job_costs(s)

static func session_rank_frame(s) -> Dictionary:
	return rank_frame(s)

static func session_vein_payment(s):
	return stock_payment(s.refinery)

static func session__world_late(s) -> void:
	var finishing: int = s.refinery.batch_size() if s.refinery.remaining() == 1 else 0
	s.refinery.advance(1)
	s.stats.add("bars", finishing)
	s.mining.advance_refill(mining_context(s))
	# Emberdeep's Scald: a vent pauses the automatons and the auto-strike.
	if s.mining.scald_hold():
		return
	s._advance_automata()
	s.mining.advance_auto(mining_context(s))

# The Scald entry of a save: only while a vent is pending, so other saves are unchanged.
static func save_encode_scald(s) -> Dictionary:
	if s.mining.scald_rocks() == 0 and s.mining.scald_ticks() == 0:
		return {}
	return {"scald": [s.mining.scald_rocks(), s.mining.scald_ticks()]}

static func session__world_early(s) -> void:
	if s.research.advance_tick() != "":
		s.apply_bonuses()
	s.tactics.advance(1)
	s.kegs.advance_tick(s.keg_effects())
	for step in range(s.ventures.farm.extra("keg")):
		s.kegs.advance_tick(s.keg_effects())

static func session_advance(s,ticks: int) -> bool:
	if s.clock==null or ticks < 0 or ticks > 1200:
		return false
	var farm = s.ventures.farm
	for i in range(ticks):
		# Counted tick by tick, so what reads the clock sees the same time
		# however the ticks are batched.
		s.clock.advance(1)
		# Haste runs the world twice; guardians, jobs, goals and the farm once.
		var runs: int = 2 if farm.effect("haste") > 0 else 1
		var fought: bool = s.guardians.fight() > 0
		for run in range(runs):
			s._world_early()
		s.ventures.jobs.advance_tick(s)
		var beaten: int = s.guardians.advance_tick(s)
		if beaten >= 0:
			s._reward_guardian(beaten)
		for run in range(runs):
			s._world_late()
		s.ventures.goals.advance_tick(s)
		if s.veins.auto_tick(s.prestige.auto_carve_interval()) >= 0:
			s.apply_bonuses()
		if s.prestige.auto_throw_on() and s.kegs.until_full(s.keg_effects()) == 0:
			s.throw_keg()
		# Last, so an item that starts on this tick works for exactly its ticks.
		farm.advance_tick(s, fought)
	# Works stay done once met, so once a second (and once per batch) is enough.
	if ticks > 1 or s.clock.total() % 20 == 0:
		regions_update(s)
	return true

static func session_apply_bonuses(s) -> void:
	if not effects_ready(s):return
	var forge_duration:int = CoordProgressionBalance.refine_ticks - CoordSession.EMBER_TICKS * s.chests.rank("ember") - CoordSession.BELLOWS_TICKS * s.mining.levels().bellows
	forge_duration = forge_duration * CoordSkillTree.pick(s.skills, "crucible", CoordSkillTree.CRUCIBLE_PERCENT, 100) / 100
	forge_duration = forge_duration * (100 - CoordHeirlooms.bonus(s.prestige.heirlooms(), "coal")) / 100
	forge_duration = forge_duration * (100 - s.research.bonus("refine")) / 100
	forge_duration = maxi(1, forge_duration * 100 / (100 + s.ventures.bonus("refine")))
	s.refinery.configure_duration(forge_duration)
	var skill_ore: int = CoordSkillTree.pick(s.skills, "pockets", CoordSkillTree.POCKETS_PERCENT, 100) * CoordSkillTree.pick(s.skills, "motherlode", CoordSkillTree.MOTHERLODE_PERCENT, 100)
	s.mining.configure_ore_percent((100 + 10 * s.mining.levels().prospect) * (100 + 10 * s.mining.levels().seams) * s._heirloom_percent("compass") * skill_ore * s._research_percent("ore") / 10000000000 * (100 + s.market.bonus("ore")) / 100 * (100 + s.veins.bonus("ore")) / 100 * (100 + s.ventures.bonus("ore")) / 100)
	# Spells and meals: their own multiplier, capped together.
	s.mining.configure_ore_percent(s.mining.ore_percent() * (100 + s.ventures.temporary_ore()) / 100)
	s.refinery.configure_cost(CoordSkillTree.pick(s.skills, "mould", CoordSkillTree.MOULD_ORE, CoordProgressionBalance.refine_cost))
	s.bastion.configure_ward(s.chests.rank("ward"))
	s.bastion.configure_rank(s.guardians.rank() if s.guardians != null else 0)
	configure_mine_ceiling(s)
	s.guardians.configure_cut(s.ventures.bonus("armour") + CoordHeirlooms.great_bonus(s.prestige.great_heirlooms(), "wedge"))
	s.veins.configure_charm(CoordHeirlooms.great_bonus(s.prestige.great_heirlooms(), "dowser") + s.ventures.farm.effect("vein"))
	s.kegs.configure_extra(s.ventures.bonus("keg_store"))

static func session_advance_bastion(s,ticks: int) -> void:
	var marks_before: int = s.bastion.marks()
	var waves_before: int = s.bastion.paid_wave()
	var farm = s.ventures.farm
	if farm.effect("ward") > 0:
		# One combat tick at a time, so the draught is used up only by ticks
		# actually fought and ends on the right one.
		var left: int = ticks
		while left > 0 and farm.effect("ward") > 0 and s.bastion.status() == s.bastion.RUNNING:
			s.bastion.configure_draught(farm.effect("ward"))
			s.bastion.advance(1)
			farm.spend(s, "combat")
			left -= 1
		s.bastion.configure_draught(0)
		s.bastion.advance(left)
	else:
		s.bastion.advance(ticks)
	s.stats.add("marks", s.bastion.marks() - marks_before)
	for i in range(maxi(0, s.bastion.paid_wave() - waves_before)):
		s.ventures.event(s, "wave")
		s.tactics.wave_cleared(s, waves_before + 1 + i)
	if s.bastion.pending_bars() > 0:
		# The stock and a running batch must still fit one number together.
		var paid: int = clampi(s.bastion.pending_bars(), 0, CoordSession.LIMIT - s.refinery.stock()[0] - s.refinery.batch()[0])
		s.refinery.add(0, paid)
		if paid < s.bastion.pending_bars():
			s.bastion.return_bars(s.bastion.pending_bars() - paid)
		s.bastion.clear_pending_bars()

static func session_advance_bastion_tick(s,run_speed: int) -> void:
	s.bastion.count_base_tick()
	s.advance_bastion(run_speed)

static func session_act_tactics(s,op: String, id: String) -> bool:
	return s.tactics.act(s, op, id)

static func session_start_raid(s,tier_number: int) -> bool:
	if s.clock==null:return false
	if s.bastion.has_active_run():
		return false
	s.bastion.configure_loadout(s.tactics.kit(s))
	return s.bastion.start_raid(s.prestige.heirloom_seed(), s.clock.total(), tier_number)

static func session_start_run(s) -> bool:
	if s.clock==null:return false
	if not s.bastion.has_active_run():
		s.bastion.configure_loadout(s.tactics.kit(s))
	return s.bastion.start(s.prestige.heirloom_seed(), s.clock.total())

static func session_open_all(s) -> Dictionary:
	if s.openable() <= 0:
		return {}
	var total := {"caches": 0, "coffers": 0, "geodes": 0, "grades": [], "tier": CoordMaterials.tier_of(s.mining.deepest()), "ore": 0, "bars": 0, "marks": 0, "cogs": 0, "xp": 0, "points": 0, "sigils": {}}
	total.grades.resize(CoordDropBalance.geode_grades.size())
	total.grades.fill(0)
	while total.caches < CoordSession.OPEN_ALL:
		var supply:Array = s.open_cache()
		if supply.is_empty():
			break
		total.caches += 1
		total[supply[0]] += supply[1]
	while total.coffers < CoordSession.OPEN_ALL:
		var sigil:String = s.open_coffer()
		if sigil == "":
			break
		total.coffers += 1
		total.points += 1
		if sigil != "point":
			total.sigils[sigil] = s.chests.rank(sigil)
	while total.geodes < CoordSession.OPEN_ALL:
		var inside:Array = s.open_geode()
		if inside.is_empty():
			break
		total.geodes += 1
		total.grades[inside[0]] += 1
		total[inside[1]] += inside[2]
	return total

static func session_openable(s) -> int:
	return s.chests.caches_ready() + s.chests.coffers_ready() + s.geodes.waiting()

static func session_open_coffer(s) -> String:
	var sigil: String = s.chests.open_coffer()
	if sigil != "":
		s.ventures.event(s, "coffer")
	s.apply_bonuses()
	return sigil

static func session_geode_amount(s,grade: int, kind: String) -> int:
	var worth: int = CoordDropBalance.geode_grades[grade].worth
	match kind:
		"cogs": return worth * CoordDropBalance.geode_cogs_per_worth * CoordSwarm.rock_cogs(s.mining.deepest())
		"xp": return worth * CoordDropBalance.geode_xp_per_worth * CoordProgressionBalance.rock_xp[CoordMaterials.tier_of(s.mining.deepest())]
	return worth

static func session_open_geode(s) -> Array:
	var result: Array = s.geodes.open(s.prestige.heirloom_seed())
	if result.is_empty():
		return result
	s.ventures.event(s, "geode")
	var amount:int = s.geode_amount(result[0], result[1])
	match result[1]:
		"bars": s.refinery.add(CoordMaterials.tier_of(s.mining.deepest()), amount)
		"cogs": s.automata.credit_cogs(amount)
		"xp": amount = s.gain_xp(amount * CoordPlayerLevel.POINT) / CoordPlayerLevel.POINT # Report what arrived.
	result.append(amount)
	return result

static func session_open_cache(s) -> Array:
	var supply: Array = s.chests.open_cache()
	if supply.is_empty():
		return supply
	supply[1] *= CoordSkillTree.pick(s.skills, "pockets", CoordSkillTree.POCKETS_FACTOR, 1)
	var amount: int = supply[1]
	# Ore and bar supplies match the deepest floor reached.
	var tier: int = CoordMaterials.tier_of(s.mining.deepest())
	match supply[0]:
		"ore": s.mining.credit_ore(tier,amount)
		"bars": s.refinery.add(tier, amount)
		"marks": s.bastion.give_marks(amount)
	return supply

static func session__advance_automata(s) -> void:
	if s.automata.count() == 0 or s.ventures.goals.forbids("crew"):
		return
	if s.mining.cleared():
		s.automata.reset_work()
		return
	s.automata.prepare_floor(s.mining.floor_number())
	var effort: int = 1 + s.ventures.farm.extra("speed", "crew")
	s.automata.advance_clock(effort,s.automaton_interval())
	var reach: int = s.automata.rocks_per_swing() + s.ventures.farm.effect("reach")
	var cog_percent: int = session_automaton_cog_percent(s)
	for unit in range(s.automata.count()):
		var target: int = s.automata.work(unit,s.mining.nodes(),s.prestige.heirloom_seed(),s.automaton_interval(),effort)
		if target < 0:
			continue
		var alive: Array[int] = []
		for index in range(s.mining.nodes().size()):
			if s.mining.nodes()[index] > 0 and CoordSwarm.rock_point(index).distance_squared_to(CoordSwarm.rock_point(target)) <= CoordSwarm.REACH_RADIUS * CoordSwarm.REACH_RADIUS:
				alive.append(index)
		# A distant remaining rock needs a new route, not an extra hit across
		# the whole floor. Reach counts only the destination's neighborhood.
		alive.sort_custom(func(a: int,b: int) -> bool:
			var da := CoordSwarm.rock_point(a).distance_squared_to(CoordSwarm.rock_point(target))
			var db := CoordSwarm.rock_point(b).distance_squared_to(CoordSwarm.rock_point(target))
			return a < b if da == db else da < db)
		var amount:float = s.automaton_damage(unit)
		var bonus: Dictionary = automaton_bonuses(s, unit)
		var hit: Array[int] = []
		for index in alive.slice(0,mini(reach,alive.size())):
			if s._hit(index, amount, bonus.ore, bonus.xp):
				hit.append(index)
				if s.mining.nodes()[index] == 0:
					var cogs_before: int = s.automata.cogs()
					s.automata.earn(s.mining.floor_number(), cog_percent * bonus.tinker / 100)
					s.stats.add("cogs", s.automata.cogs() - cogs_before)
		s.automata.record_hits(unit,hit)

# Percent of a rock's cogs an automaton break pays, before its shell.
static func session_automaton_cog_percent(s) -> int:
	return CoordSkillTree.pick(s.skills, "harvest", CoordSkillTree.HARVEST_PERCENT, 100) * s._heirloom_percent("ledger") * (100 + 10 * s.mining.levels().salvage) * s._research_percent("cogs") / 1000000 * (100 + s.veins.bonus("cogs")) / 100 * (100 + s.ventures.bonus("cogs")) / 100

# What one automaton's shell adds to the ore, XP and cogs of its breaks.
static func automaton_bonuses(s, unit: int) -> Dictionary:
	var worn: String = s.automata.worn()[unit]
	return {
		"ore": CoordAutomataBalance.hauler_percent + s.ventures.bonus("hauler") if worn == "hauler" else 100,
		"xp": CoordAutomataBalance.scholar_percent + s.ventures.bonus("scholar") if worn == "scholar" else 100,
		"tinker": CoordAutomataBalance.tinker_percent + s.ventures.bonus("tinker") if worn == "tinker" else 100}

# Cogs in one rock on a floor, before any percent.
static func rock_cogs(floor_number: int) -> int:
	return CoordAutomataContent.rock_cogs(floor_number)

static func session_automaton_interval(s) -> int:
	return maxi(1, (CoordAutomataBalance.swing_ticks - CoordAutomataBalance.swing_step * s.automata.speed()) * CoordSkillTree.pick(s.skills, "springs", CoordSkillTree.SPRINGS_PERCENT, 100) / 100)

static func session_automaton_damage(s,unit: int) -> float:
	var claws: int = CoordSkillTree.pick(s.skills, "claws", CoordSkillTree.CLAWS_PERCENT, 100)
	var breaker: bool = unit >= 0 and unit < s.automata.count() and s.automata.worn()[unit] == "breaker"
	var shell: int = CoordAutomataBalance.breaker_percent + s.ventures.bonus("breaker") if breaker else 100
	var grease: int = 100 + 10 * s.mining.levels().grease
	var factors: int = s.automata.power_percent() * claws * shell * s._heirloom_percent("spring") * grease
	var amount := CoordLarge.up(s.strike_damage(), factors, 10000000000)
	amount = CoordLarge.up(amount, 100 + s.veins.bonus("crew"))
	amount = CoordLarge.up(amount, 100 + s.ventures.bonus("swarm"))
	# Combustion tuning: its own multiplier after every other phase, exactly neutral at level 0.
	return CoordLarge.up(amount, 100 + ChainBalance.combustion_percent * mini(s.ventures.held("combustion"), ChainBalance.combustion_levels))

static func session_throw_keg(s) -> bool:
	if not s.can_throw_keg():
		return false
	var amount:float = s.keg_damage()
	for index in range(s.mining.nodes().size()):
		if s.mining.nodes()[index] > 0:
			s._hit(index, amount, 100 + s.ventures.bonus("keg_ore"))
	s.kegs.spend(s.prestige.heirloom_seed(), s.keg_effects())
	var bars: int = s.ventures.bonus("keg_bars")
	if bars > 0:
		s.refinery.add(CoordMaterials.tier_of(s.mining.deepest()), bars)
	s.ventures.give("scrip", s.ventures.bonus("keg_scrip"))
	s.ventures.event(s, "keg")
	return true

static func session_keg_damage(s) -> float:
	var amount := CoordLarge.down(s.kegs.damage(s.strike_damage(), s.keg_effects()), 100 + s.ventures.bonus("keg_damage"))
	amount = CoordLarge.down(amount, 100 + s.ventures.farm.effect("keg"))
	return CoordLarge.down(amount, s.prestige.tier_percent("throw"))

static func session_can_throw_keg(s) -> bool:
	return s.kegs.can_throw(s.best_floor(),not s.mining.cleared(),not s.ventures.goals.forbids("kegs"))

static func session_kegs_open(s) -> bool:
	return s.kegs.unlocked(s.best_floor())

static func session_keg_effects(s) -> Dictionary:
	return keg_effects(s.lodes)

static func session_buy_lode_upgrade(s,id: String) -> bool:
	if not s.lodes.buy(id):
		return false
	s.apply_bonuses()
	return true

static func session_lode_grades(s) -> Array[int]:
	var grades: Array[int] = []
	for slot in range(s.mining.nodes().size()):
		grades.append(s.lodes.grade(s.prestige.heirloom_seed(), slot, s.lode_percent()) if s.mining.nodes()[slot] > 0 else -1)
	return grades

static func session_lode_percent(s) -> int:
	return s.research.bonus("lodes")

static func session_carve_vein(s,kind: int) -> bool:
	if not s.veins.carve(kind):
		return false
	s.apply_bonuses()
	return true

static func session_set_auto_carve(s,on: bool) -> bool:
	return s.prestige.set_auto_carve(on)

static func session_set_auto_throw(s,on: bool) -> bool:
	return s.prestige.set_auto_throw(on)

static func session_survey_vein(s,kind: int) -> bool:
	return s.veins.survey(kind, s.vein_payment(), s.best_floor())

static func session__hit(s,index: int, amount: float, ore_bonus: int = 100, xp_bonus: int = 100) -> bool:
	return s.mining.hit(mining_context(s),index,amount,ore_bonus,xp_bonus)

static func session_strike(s,index: int, near: Array = []) -> bool:
	return s.mining.pick_strike(mining_context(s),index,near)

static func session_strike_interval(s) -> int:
	return s.mining.strike_interval()

static func session_respawn_delay(s) -> int:
	return s.mining.respawn_delay(mining_context(s))

static func session_cancel_research(s,id: String) -> int:
	return s.research.cancel(s, id)

static func session_start_research(s,id: String) -> bool:
	return s.research.start(s, id)

static func session_see_screen(s,id: String) -> bool:
	return s.navigation.see_screen(id)

static func session__reward_guardian(s,index: int) -> void:
	var reward: Dictionary = CoordGuardians.reward(index)
	s.refinery.add(reward.item, reward.bars)
	s.ventures.event(s, "guardian")
	s.automata.credit_cogs(s.guardian_cogs(index))
	configure_mine_ceiling(s)
	# A rank win may open Bastion tiers at once, not at the next bonus rebuild.
	s.bastion.configure_rank(s.guardians.rank())
	# Only the first win opens anything; a rank win re-fights a beaten guardian.
	if s.guardians.rank_of(index) <= 1:
		s.navigation.mark_openings(CoordLadder.opens(index))

static func session_guardian_cogs(s,index: int) -> int:
	return CoordGuardianBalance.reward_cog_rocks * CoordSwarm.rock_cogs(CoordGuardians.floor_of(index))

static func session_challenge_guardian(s) -> bool:
	return s.guardians.start(s)

static func session_prefer_rank_fight(s, on: bool) -> bool:
	return s.guardians.prefer_rank(on)

static func session_provision_away(s,on: bool) -> bool:
	return s.ventures.farm.set_use_away(s, on)

static func session_provision_use(s,id: String, replace: bool) -> bool:
	return s.ventures.farm.use(s, id, replace)

static func session_provision_cancel(s,index: int) -> bool:
	return s.ventures.farm.cancel(s, index)

static func session_provision_craft(s,id: String) -> bool:
	return s.ventures.farm.craft(s, id)

static func session_farm_uproot(s,plot: int) -> bool:
	return s.ventures.farm.uproot(plot)

static func session_farm_replant(s,plot: int) -> bool:
	return s.ventures.farm.replant(s, plot)

static func session_farm_harvest(s,plot: int) -> bool:
	return s.ventures.farm.harvest(s, plot)

static func session_farm_plant(s,plot: int, crop: String) -> bool:
	return s.ventures.farm.plant(s, plot, crop)

static func session_toggle_repeat(s,id: String) -> bool:
	return s.ventures.jobs.toggle_repeat(s, id)

static func session_trade_job(s,id: String) -> bool:
	return s.ventures.jobs.trade(s, id)

static func session_collect_job(s,id: String) -> bool:
	return s.ventures.jobs.collect(s, id)

static func session_start_job(s,id: String) -> bool:
	return s.ventures.jobs.start(s, id)

static func session_upgrade_venture(s,id: String) -> bool:
	return s.ventures.upgrade(s, id)

static func session_equip_venture(s,id: String) -> bool:
	return s.ventures.equip(s, id)

static func session_raise_rank(s,id: String) -> bool:
	return s.ventures.ranks.raise(id,s.rank_frame(),s.job_costs())

static func session_fill_contract(s) -> bool:
	if not s.market.fill(s):
		return false
	s.ventures.event(s, "contract")
	return true

static func session_buy_gear(s,id: String) -> bool:
	if not s.market.buy(id):
		return false
	s.apply_bonuses()
	return true

static func session_sell_ore(s,tier: int, percent: int) -> bool:
	return s.market.sell(s, tier, percent) > 0

static func session__research_percent(s,effect: String) -> int:
	return 100 + s.research.bonus(effect)

static func session_strike_damage_at(s,pickaxe_level: int) -> float:
	return s.mining.strike_damage_at(mining_context(s),pickaxe_level)

static func session_strike_damage(s) -> float:
	return s.mining.strike_damage(mining_context(s))

static func session_raise_power(s) -> bool:
	return s.bastion.raise_power(stock_payment(s.refinery))

static func session_can_raise_power(s) -> bool:
	return s.bastion.can_raise_power(s.refinery.stock()[0])

static func session_unlock_automation(s) -> bool:
	return s.mining.unlock_automation(mining_context(s))

static func session_buy(s,id: String, limit: int = 1) -> int:
	return s.mining.buy(mining_context(s),id,limit)

static func session_best_level(s) -> int:
	return maxi(s.stats.recorded_level(), s.player_level())

static func session_gain_xp(s,hundredths: int) -> int:
	return s.xp.gain(hundredths, s.level_limit())

static func session_level_limit(s) -> int:
	return CoordPlayerLevel.limit(s.guardians.beaten(), s.guardians.rank())

static func session_player_level(s) -> int:
	return s.xp.level()

static func session_plan(s,id: String, limit: int = 1) -> Dictionary:
	return s.mining.plan(mining_context(s),id,limit)

static func session_cap(s,id: String) -> int:
	return s.mining.cap(mining_context(s),id)

static func session_level(s,id: String) -> int:
	return s.mining.level(id)

static func session_make_alloy(s,alloy: int, limit: int = 1) -> int:
	if alloy < 0 or alloy >= CoordMaterials.ALLOYS.size():
		return 0
	var count:int=s.refinery.make_alloy(alloy,limit)
	s.stats.add("bars", count)
	return count

static func session_alloy_room(s,alloy: int) -> int:
	return s.refinery.alloy_room(alloy)

static func session_refine_all(s) -> int:
	return s.refinery.start(forge_ore_stock(s))

static func session_extra_cap(s) -> int:
	return CoordSkillTree.pick(s.skills, "patterns", CoordSkillTree.PATTERNS_LEVELS, 0)

static func session__heirloom_percent(s,id: String) -> int:
	var kind: String = {"maul": "damage", "compass": "ore", "spring": "crew", "ledger": "cogs"}.get(id, "")
	var percent: int = 100 + CoordHeirlooms.bonus(s.prestige.heirlooms(), id)
	return percent if kind == "" else percent * s.prestige.tier_percent(kind) / 100

static func session_set_auto_reforge(s,on: bool, player_level: int, minutes: int) -> bool:
	if s.clock==null:return false
	return s.bench.set_auto(on, player_level, minutes, s.clock.total())

static func session_buy_bench(s,id:String)->bool:
	return s.bench.buy(id,bench_gate(s,id),bench_currency(s))

static func session_buy_tier_heirloom(s,id: String) -> bool:
	return CoordHeirlooms.buy_tier(s,id)

static func session_buy_great_heirloom(s,id: String) -> bool:
	return CoordHeirlooms.buy_great(s,id)

static func session_upgrade_heirloom(s,id: String) -> bool:
	return CoordHeirlooms.upgrade(s, id)

static func session_unlock_heirloom(s) -> String:
	return CoordHeirlooms.unlock(s)

static func session_buy_skill(s,id: String) -> bool:
	return CoordSkillTree.buy(s, id)

static func session_set_pins(s,ids: Array) -> bool:
	return s.navigation.set_pins(ids)

static func session_best_floor(s) -> int:
	return maxi(s.stats.recorded_floor(), s.mining.deepest())

static func session_regions_view(s) -> Dictionary:
	return s.regions.view(regions_facts(s))

static func session_statistics_view(s) -> Dictionary:
	return s.stats.view(s.statistics_frame())

static func session_statistics_frame(s) -> Dictionary:
	return statistics_frame(s.clock.total() if s.clock!=null else 0,s.clock.away() if s.clock!=null else 0,s.chests.count("rocks"))

static func bind_session(s)->void:
	configure_mine_ceiling(s)
	bind_venture_effects(s.ventures,s.apply_bonuses)
	bind_goal_reset(s.ventures,s.reset_trial_rocks)
	bind_job_effects(s.ventures,s.venture_jobs_changed)
	bind_farm_effects(s.ventures,s.apply_bonuses,s.venture_farm_changed)

static func bind_venture_composition(ventures)->void:
	var totals:Dictionary={}
	var reference:WeakRef=weakref(ventures)
	ventures.attach_composition({
		"refresh":func():venture_refresh(reference.get_ref(),totals),
		"bonus":func(effect):return venture_bonus(reference.get_ref(),totals,effect),
		"temporary_ore":func():return venture_temporary_ore(reference.get_ref()),
		"event":func(source,name):venture_event(source,reference.get_ref(),name),
		"changed":func(source):venture_changed(source,reference.get_ref(),totals),
		"encode":func():return venture_encode(reference.get_ref()),
		"restore":func(saved):venture_restore(reference.get_ref(),totals,saved),
		"unlocked":func(source,screen):return venture_unlocked(source,reference.get_ref(),screen)})
static func venture_refresh(ventures,totals:Dictionary)->void:
	var finds=ventures.source("finds")
	var ranks=ventures.source("ranks")
	var farm=ventures.source("farm")
	totals.clear()
	totals.merge(finds.effects() if finds!=null else {})
	if ranks!=null:
		var bonuses:Dictionary=ranks.effects()
		for effect in bonuses:totals[effect]=totals.get(effect,0)+bonuses[effect]
	if farm!=null and farm.permanent_ore()>0:totals["ore"]=totals.get("ore",0)+farm.permanent_ore()
static func venture_bonus(ventures,totals:Dictionary,effect:String)->int:
	var jobs=ventures.source("jobs")
	var goals=ventures.source("goals")
	var running:int=0 if effect=="ore" or jobs==null else jobs.running_bonus(effect)
	return totals.get(effect,0)+running+(goals.bonus(effect) if goals!=null else 0)
static func venture_temporary_ore(ventures)->int:
	var jobs=ventures.source("jobs")
	var farm=ventures.source("farm")
	return mini(FarmContent.TEMPORARY_ORE_CAP,(jobs.running_bonus("ore") if jobs!=null else 0)+(farm.effect("ore") if farm!=null else 0))
static func venture_event(source,ventures,name:String)->void:
	if source==null or source.prestige==null:return
	var goals=ventures.source("goals")
	var finds=ventures.source("finds")
	if goals!=null:goals.event(source,name)
	if finds!=null:finds.event(name,source.prestige.heirloom_seed())
static func venture_changed(source,ventures,totals:Dictionary)->void:
	var finds=ventures.source("finds")
	if finds!=null:finds.refresh()
	venture_refresh(ventures,totals)
	if source!=null:source.apply_bonuses()
static func venture_encode(ventures)->Dictionary:
	var saved:Dictionary=ventures.finds_encode()
	for id in ["wallet","jobs","ranks","goals","farm"]:
		var provider=ventures.source(id)
		saved[id]=provider.encode() if provider!=null else {}
	return saved
static func venture_restore(ventures,totals:Dictionary,saved:Variant)->void:
	if not saved is Dictionary:return
	var finds=ventures.source("finds")
	if finds!=null:finds.restore(saved)
	for id in ["wallet","ranks","jobs","farm"]:
		var provider=ventures.source(id)
		if provider!=null:provider.restore(saved.get(id))
	venture_refresh(ventures,totals)
	var goals=ventures.source("goals")
	if goals!=null:goals.restore(saved.get("goals"))
static func venture_unlocked(source,ventures,screen:String)->bool:
	var finds=ventures.source("finds")
	if finds==null or source==null or source.stats==null or source.mining==null:return false
	var kept=source.get("navigation")
	return (kept!=null and kept.is_opened(screen)) or finds.unlocked(source.best_floor(),screen)

static func legacy_job_items_text(s, values) -> String:
	var tier: int = CoordMaterials.tier_of(s.mining.deepest())
	var parts: Array = []
	var pairs: Array = []
	if values is Dictionary:
		for kind in values: pairs.append([kind,values[kind]])
	elif values is Array:
		for row in values:
			if row is Dictionary and row.has("id") and row.has("amount"): pairs.append([row.id,row.amount])
	for pair in pairs:
		var kind: String = str(pair[0])
		var amount: int = int(pair[1])
		match kind:
			"ore": parts.append("%d %s ore" % [amount, CoordMaterials.ORES[tier]])
			"bars": parts.append("%d %s" % [amount, CoordMaterials.item_name(tier, amount)])
			"cogs": parts.append("%d Cogs" % amount)
			"xp": parts.append("%d XP" % amount)
			"kegs": parts.append("%d blast keg%s" % [amount, "" if amount == 1 else "s"])
			_:
				if kind.begins_with("bar") and kind.trim_prefix("bar").is_valid_int():
					parts.append("%d %s" % [amount, CoordMaterials.item_name(kind.trim_prefix("bar").to_int(), amount)])
				elif kind.begins_with("ore:") and kind.trim_prefix("ore:").is_valid_int() and kind.trim_prefix("ore:").to_int()>=0 and kind.trim_prefix("ore:").to_int()<CoordMaterials.ORES.size():
					parts.append("%d %s ore" % [amount, CoordMaterials.ORES[kind.trim_prefix("ore:").to_int()]])
				elif kind.begins_with("crop:") and not LegacyFarm.crop(kind.trim_prefix("crop:")).is_empty():
					parts.append("%d %s" % [amount, LegacyFarm.crop(kind.trim_prefix("crop:")).title])
				elif kind.begins_with("item:") and not LegacyFarm.item(kind.trim_prefix("item:")).is_empty():
					parts.append("%d %s" % [amount, LegacyFarm.item(kind.trim_prefix("item:")).get("title",kind)])
				else:
					parts.append("%d %s" % [amount, kind])
	return ", ".join(parts)

static func legacy_job_pay(s, cost: Dictionary) -> void:
	for kind in cost:
		if kind == "ore":
			s.mining.take_ores([[CoordMaterials.tier_of(s.mining.deepest()),cost[kind]]])
		elif kind.begins_with("bar") and kind.trim_prefix("bar").is_valid_int():
			s.refinery.take_stock([[kind.trim_prefix("bar").to_int(),cost[kind]]])
		else:
			s.ventures.spend(kind,cost[kind])

static func legacy_job_can_pay(s, cost: Dictionary) -> bool:
	for kind in cost:
		if legacy_job_held(s, kind) < cost[kind]:
			return false
	return true

static func legacy_job_held(s, kind: String) -> int:
	if kind == "ore":
		return s.mining.ores()[CoordMaterials.tier_of(s.mining.deepest())]
	if kind.begins_with("bar") and kind.trim_prefix("bar").is_valid_int():
		return s.refinery.stock()[kind.trim_prefix("bar").to_int()]
	return s.ventures.held(kind)

static func skill_buy(s,id:String)->bool:
	if not s.skills.buy(id,skill_earned(s)):return false
	s.apply_bonuses()
	return true

static func skill_state(s,id:String)->String:
	return s.skills.state(id,skill_earned(s))

static func skill_available(s)->int:
	return s.skills.available(skill_earned(s))

static func skill_earned(s)->int:
	return s.chests.count("coffers")+s.ventures.bonus("skill_points")

static func ladder_earned_before(s) -> Array[String]:
	var ids: Array[String] = []
	var reforged: bool = s.prestige.reforges() > 0
	var researching: bool = reforged or s.best_floor() >= 4
	for rung in Ladder.RUNGS:
		for id in rung.opens:
			var earned := researching
			if id == "market":
				earned = reforged or s.best_floor() >= 5
			elif id == "bench.clockwork":
				earned = reforged
			elif id == "heirlooms.great":
				earned = false # Newer than the ladder, so no older save had it.
			if earned and s.guardians.beaten() < Ladder.rung_of(id):
				ids.append(id)
	return ids

static func ladder_goal(s, id: String) -> String:
	if ladder_has(s, id):
		return ""
	var index := Ladder.rung_of(id) - 1
	return "Beat the %s on floor %d" % [Ladder.title(index), LegacyGuardians.floor_of(index)]

# The common gate of the supply chains: reforged, Great Heirlooms reached and a crew owned.
static func chain_open(s) -> bool:
	return s.prestige!=null and s.guardians!=null and s.navigation!=null and s.automata!=null and s.prestige.reforges()>0 and ladder_has(s,"heirlooms.great") and s.automata.count()>0

static func ladder_has(s, id: String) -> bool:
	return s.guardians.beaten() >= Ladder.rung_of(id) or s.navigation.has_access(id) or s.navigation.is_opened(id)
const UnlockContent=preload("res://content/unlocks.gd")

static func screen_goal(s, id: String) -> String:
	if screen_open(s, id):
		return ""
	match id:
		"market", "research", "veins": return Ladder.goal(s, id)
		"lodes": return "Research %s" % ResearchContent.find("lodes").title if Ladder.has(s, "research.lodes") else Ladder.goal(s, "research.lodes")
		"collections": return "Find a collectible by breaking rocks"
		"supplies", "exploration", "cultivation", "provisions", "arcanum": return UnlockContent._depth(id)
		"companions": return "Find a companion by breaking rocks"
		"challenges", "records": return UnlockContent._beat(UnlockContent.UnlocksBalance.challenge_guardians - 1)
		"mastery": return UnlockContent._beat(UnlockContent.UnlocksBalance.mastery_guardians - 1)
		"tactics": return "Clear %d Bastion waves (%d/%d)" % [UnlockContent.UnlocksBalance.tactics_waves, s.bastion.cleared_waves(), UnlockContent.UnlocksBalance.tactics_waves]
		"automatons": return "Upgrade your pickaxe"
		"skills": return "Break %d rocks (%d/%d)" % [s.chests.coffer_total(1), s.chests.count("rocks"), s.chests.coffer_total(1)]
		"reforge": return "Research automatic mining, or reach player level %d" % UnlockContent.PrestigeBalance.gate_level
		"effigies": return UnlockContent._beat(UnlockContent.Guardians.COUNT - 1)
		"regions": return UnlockContent._beat(0)
	return ""

static func screen_open(s, id: String) -> bool:
	if s.navigation != null and s.navigation.is_opened(id):
		return true
	match id:
		# Reforge resets the pickaxe and the deepest floor, so it counts too.
		"collections", "supplies", "companions", "exploration", "cultivation", "provisions", "arcanum": return s.ventures.screen_open(s, id)
		"challenges", "records": return s.guardians.beaten() >= UnlockContent.UnlocksBalance.challenge_guardians
		"mastery": return s.guardians.beaten() >= UnlockContent.UnlocksBalance.mastery_guardians
		"tactics": return s.tactics.unlocked(s)
		"automatons": return s.automata.unlocked(s.mining.damage(),s.prestige.reforges())
		"skills": return s.skills.unlocked(s.chests.coffers_earned())
		"veins": return s.veins.unlocked(Ladder.has(s,id))
		"market", "research": return Ladder.has(s, id)
		"lodes": return s.lodes.unlocked(s.lode_percent())
		# Temper and Heirlooms also come from saves that predate the Reforge count.
		"reforge": return s.prestige.unlocked(s.prestige_context())
		# Stands in for the seal of the region, which is not built yet.
		"effigies": return s.guardians.beaten() >= UnlockContent.Guardians.COUNT
		# The Hollow's Works count from the first guardian.
		"regions": return s.guardians.beaten() >= 1
		# Open from the start.
		"excavation", "bastion", "forge", "guardians", "geodes", "statistics", "settings": return true
	# An id nobody listed stays closed.
	return false

static func effects_ready(source)->bool:
	if source==null:return false
	for key in ["refinery","chests","mining","skills","prestige","research","market","veins","guardians","lodes","kegs","ventures"]:
		if source.get(key)==null:return false
	return source.ventures.farm!=null

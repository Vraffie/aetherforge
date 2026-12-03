extends RefCounted
## Read-only audit of the live economy. Audit IDs do not rename saved resources.
## Table rows are derived; rule-only edges carry a file/method evidence anchor.
const Materials = preload("res://content/materials.gd")
const Jobs = preload("res://content/jobs.gd")
const Ventures = preload("res://content/ventures.gd")
const VentureRules = preload("res://domains/ventures/ventures.gd")
const Farm = preload("res://content/farm.gd")
const Ranks = preload("res://content/ranks.gd")
const Goals = preload("res://content/goals.gd")
const Tactics = preload("res://content/tactics.gd")
const Research = preload("res://domains/research/research.gd")
const Upgrades = preload("res://domains/mining/upgrades.gd")
const UpgradeBalance = preload("res://content/balance/upgrades.gd")
const Progression = preload("res://content/balance/progression.gd")
const Veins = preload("res://content/veins.gd")
const Chests = preload("res://components/chests/component.gd")
const Swarm = preload("res://domains/automata/swarm.gd")
const Drops = preload("res://content/balance/drops.gd")
const DependencyMap = preload("res://tools/dependency_map.gd")

var resources: Dictionary = {}
var operations: Array = []
var errors: Array[String] = []

static func ore(tier: int) -> String:
	return "ore.hollow." + Materials.ORES[tier].to_lower()
static func stock(tier: int) -> String:
	return ("bar.hollow." + Materials.ORES[tier].to_lower()) if tier < Materials.BARS else "alloy.hollow." + Materials.ALLOYS[tier-Materials.BARS].name.to_lower()

func _resource(id: String, title: String, owner: String, reforge: String, saved: String) -> void:
	resources[id] = {"id":id,"title":title,"owner":owner,"reforge":reforge,"save_section":saved,"sources":[],"uses":[]}

# A selector is ONE material at the specified point, never all its alternatives.
func _requirement(ids: Array, amount: int, selection: String = "exact") -> Dictionary:
	return {"one_of":ids,"amount":amount,"selection":selection}
func _one(id: String, amount: int = 1) -> Dictionary:
	return _requirement([id],amount)
func _all_ores() -> Array:
	var out: Array = []
	for tier in range(Materials.BARS): out.append(ore(tier))
	return out
func _all_bars() -> Array:
	var out: Array = []
	for tier in range(Materials.BARS): out.append(stock(tier))
	return out
func _costs(values: Dictionary, output: bool = false) -> Array:
	var out: Array = []
	for key in values:
		match key:
			"ore": out.append(_requirement(_all_ores(),int(values[key]),"deepest material at collection" if output else "deepest material at payment"))
			"bars": out.append(_requirement(_all_bars(),int(values[key]),"deepest material at collection"))
			_:
				if key.begins_with("bar") and key.trim_prefix("bar").is_valid_int():
					var tier: int = key.trim_prefix("bar").to_int()
					out.append(_one(stock(tier) if tier >= 0 and tier < Materials.ITEMS else "UNKNOWN:"+key,int(values[key])))
				else: out.append(_one("wallet."+key if key in VentureRules.CURRENCIES else key,int(values[key])))
	return out

# Recipe input lines {id, amount}: crops, one ore tier, stocked items, Cogs, bars or a wallet currency.
func _lines(lines: Array) -> Array:
	var out: Array = []
	for line in lines:
		var id: String = line.id
		var amount: int = int(line.amount)
		if id.begins_with("crop:"): out.append(_one("crop."+id.substr(5),amount))
		elif id.begins_with("ore:"): out.append(_one(ore(int(id.substr(4))),amount))
		elif id.begins_with("item:"): out.append(_one("provision."+id.substr(5),amount))
		else: out.append_array(_costs({id: amount}))
	return out

func _op(id: String, inputs: Array, outputs: Array, ticks: int, repeatable: bool, evidence: String, note: String = "", long_running: bool = false) -> void:
	var row := {"id":id,"inputs":inputs,"outputs":outputs,"ticks":ticks,"play_seconds":ticks/20.0 if ticks>0 else null,"clock":"fixed game ticks; active 20/s, credited away 10/s" if ticks>0 else "action/event; no fixed production time, see note","repeatable":repeatable,"long_running":long_running,"output_mode":"one category" if id in ["open.geode","open.cache"] else ("conditional equipped effect" if id=="keg.slag" else "all"),"evidence":evidence,"note":note,"amount_mode":"exact table/base" if evidence.begins_with("content/") or id.begins_with("forge.") or id.begins_with("sell.") or id.begins_with("alloy.") or id.begins_with("upgrade.") else "presence edge; see rule anchor/formula note, not a quantity quote"}
	operations.append(row)
	for side in [[inputs,"uses"],[outputs,"sources"]]:
		for requirement in side[0]:
			for resource in requirement.one_of:
				if resources.has(resource): resources[resource][side[1]].append(id)
				else: errors.append("%s refers to unknown resource %s" % [id,resource])

func build(include_dependencies: bool = true) -> Dictionary:
	resources.clear(); operations.clear(); errors.clear()
	for tier in range(Materials.BARS):
		_resource(ore(tier),Materials.ORES[tier]+" ore","mining","reset","ores[%d]" % tier)
	for tier in range(Materials.ITEMS):
		_resource(stock(tier),Materials.item_name(tier),"forge","reset","stock[%d]" % tier)
	for id in VentureRules.CURRENCIES: _resource("wallet."+id,id,"ventures","kept","ventures.wallet."+id)
	for row in [["cogs","Cogs","automata","kept","automata.cogs"],["marks","Marks","bastion","kept","marks"],["temper","Temper","prestige","kept","temper"],["gold","Gold","market","reset","market.gold"],["xp","XP","level","reset","xp"],["kegs","Blast kegs","kegs","kept","kegs.stored"],["lode","Lode","lodes","kept","lodes.held"],["geodes","Geodes","geodes","kept","geodes"],["caches","Salvage Caches","chests","kept","chests"],["coffers","Sigil Coffers","chests","kept","chests"],["skill_points","Skill points","skills","kept","chests coffers + ventures bonuses - skills"],["charge","Charge","bastion","kept during saved run; cleared by new run","bastion_runtime"],["raid_seals","Raid seals","tactics","kept","tactics.seals"]]:
		_resource(row[0],row[1],row[2],row[3],row[4])
	for id in Chests.SIGILS: _resource("sigil."+id,id+" sigil","chests","kept","chests coffers (derived ranks)")
	for crop in Farm.CROPS: _resource("crop."+crop.id,crop.title,"farm","kept","ventures.farm.crops."+crop.id)
	for item in Farm.ITEMS: _resource("provision."+item.id,item.title,"farm","kept","ventures.farm.held."+item.id)
	for item in Farm.materials(): _resource("provision."+item.id,item.title,"farm","kept","ventures.farm.held."+item.id)
	for tier in range(Materials.ITEMS): _resource("vein.%d" % tier,Materials.short_name(tier)+" veins","veins","kept","veins.held[%d]" % tier)
	for group in Ventures.GROUPS:
		for item in group.items: _resource("find."+item.id,item.title,"finds","kept","ventures.owned."+item.id)
	for rows in [[Tactics.CARDS,"tactic.card."],[Tactics.MODULES,"tactic.module."]]:
		for item in rows[0]: _resource(rows[1]+item.id,item.title,"tactics","kept","tactics" )
	# Rule-only sources: tested against the real rules in tests/resource_map.gd.
	for tier in range(Materials.BARS):
		_op("mine.%d" % tier,[],[_one(ore(tier))],0,true,"components/mining/component.gd:strike","One ore before bonuses per rock on floors %d–%d; time depends on health/damage/swing/travel." % [Materials.first_floor(tier),Materials.first_floor(tier)+2])
		_op("forge.%d" % tier,[_one(ore(tier),Progression.refine_cost)],[_one(stock(tier))],Progression.refine_ticks,true,"components/forge/component.gd:start,advance","Manual Forge batch; ALL chosen bars finish together. Cost/time can be reduced by owned effects.")
		_op("sell.%d" % tier,[_one(ore(tier))],[_one("gold",Progression.market_prices[tier])],0,true,"components/market/component.gd:sell","Action, resets each Reforge.")
	for index in range(Materials.ALLOYS.size()):
		var alloy: Dictionary = Materials.ALLOYS[index]
		_op("alloy."+alloy.name,[_one(stock(alloy.parts[0])),_one(stock(alloy.parts[1]))],[_one(stock(Materials.BARS+index))],0,true,"components/forge/component.gd:make_alloy","Manual Forge action; one of each bar.")
	for job in Jobs.all_jobs():
		var inputs := _lines(Jobs.inputs_at(job, 0)) if job.has("inputs") or job.has("scaled") else _costs(job.get("cost",{}))
		var outputs := _costs(job.reward,true)
		# Stock/finished-job claimables are inventories, separate from their rewards.
		if not job.reward.is_empty():
			_resource("ready."+job.id,job.title+" ready","jobs","kept","ventures.jobs.ready."+job.id)
			_op("produce."+job.id,inputs,[_one("ready."+job.id)],job.ticks,true,"content/jobs.gd:"+job.id,"Pool=%s; queue=%d; store=%d; repeat=%s. Requires collect. Team output scales with companion levels. Gate: section=%s, rank=%s, companions=%d." % [job.get("pool","independent"),job.get("queue",0),job.get("store",Jobs.WORK_STORE),str(job.get("repeat",false)),job.section,str(job.get("rank",[])),job.get("companions",0)])
			_op("collect."+job.id,[_one("ready."+job.id)],outputs,0,true,"components/jobs/component.gd:_pay_out","Ore/bars resolve deepest at COLLECTION; Cogs scale by floor; XP scales by rock XP. Rewards may also emit find events.")
		else:
			_op("run."+job.id,inputs,[],job.ticks,true,"content/jobs.gd:"+job.id,"Timed effect %s; cooldown %d ticks; no job cancellation exists." % [str(job.get("while",{})),job.get("cool",0)])
		if job.has("trade"):
			var cost := _costs(job.trade.cost)
			cost.append(_one("ready."+job.id))
			_op("trade."+job.id,cost,_costs(job.trade.reward,true),0,true,"content/jobs.gd:"+job.id)
	for crop in Farm.CROPS:
		_op("grow."+crop.id,[_requirement(_all_ores(),crop.ore,"deepest at planting")],[_one("crop."+crop.id,crop.yields)],crop.ticks,true,"content/farm.gd:"+crop.id,"Floor %d; manually harvest/replant; growth lamps accelerate; full store leaves crop on plot." % crop.floor)
	for item in Farm.ITEMS:
		var cost := _costs(item.get("cost",{}))
		for crop in item.crops: cost.append(_one("crop."+crop,int(item.crops[crop])))
		_op("craft."+item.id,cost,[_one("provision."+item.id)],item.craft,true,"content/farm.gd:"+item.id,"Floor %d; one serial bench queue. Refund crops; ore/bars only in original Reforge epoch." % item.floor)
		_op("use."+item.id,[_one("provision."+item.id)],[],0,true,"components/farm/component.gd:use", "Clock=%s; duration=%d ticks; effects=%s" % [item.get("clock","instant"),item.get("ticks",0),str(item.get("effects",item.get("instant","")))])
	for item in Farm.materials():
		var cost: Array = _lines(item.inputs)
		_op("craft."+item.id,cost,[_one("provision."+item.id,int(item.yields))],item.craft,true,"content/farm.gd:"+item.id,"Floor %d; needs a Reforge, Great Heirlooms and a crew; one serial bench queue. Refund crops; ore only in the original Reforge epoch." % item.floor)
	for rank in Ranks.RANKS:
		_op("rank."+rank.id,_costs(rank.cost),[],0,false,"content/ranks.gd:"+rank.id,"Max %d; base costs multiply by next level; requires %s." % [rank.max,str(rank.get("need",{}))])
	for group in Ventures.GROUPS:
		for item in group.items:
			_op("find."+item.id,[],[_one("find."+item.id)],0,not (group.id in ["relics","etchings"]),"content/ventures.gd:"+group.id,"Events %s; %d%% per eligible event; guaranteed by %d empty events; missing-first; duplicates at cap give shards." % [str(group.sources),group.percent,group.limit])
			_op("effect."+item.id,[_one("find."+item.id)],[],0,false,"domains/ventures/ventures.gd:_refresh_totals","Passive/equipped %s bonus; max %d (0 uses defensive level limit). Not consumed." % [item.effect,item.max],true)
			_op("raise."+item.id,[_one("wallet.shards",VentureRules.UPGRADE_SHARDS)],[_one("find."+item.id)],0,false,"domains/ventures/ventures.gd:upgrade_price","Shard price is base × owned level; bounded even for max=0.")
			if group.has("grows"):
				_op("grow.find."+item.id,[],[_one("find."+item.id)],0,true,"components/finds/component.gd:_grow","Equipped companion grows after per × current level rock events, up to item cap.")
	for tier in range(Materials.ITEMS):
		_op("discover.vein.%d" % tier,[],[_one("vein.%d" % tier)],0,true,"components/veins/component.gd:collect","Needs survey and eligible material; base chance/rarity/bad-luck limits derive from content/balance/drops.gd.")
		_op("carve.vein.%d" % tier,[_one("vein.%d" % tier)],[],0,false,"components/veins/component.gd:carve","%d carvings per kind; formula-priced; survey next kind also consumes previous vein stock." % Drops.vein_carve_max)
		var price := Veins.survey_cost(tier)
		var costs: Array = []
		for row in price.bars: costs.append(_one(stock(row[0]),row[1]))
		for row in price.veins: costs.append(_one("vein.%d" % row[0],row[1]))
		_op("survey.vein.%d" % tier,costs,[],0,false,"components/veins/component.gd:survey_cost","Survey once; eligible floor and prerequisite surveys required.")
	for project in Research.PROJECTS:
		var cost: Array = []
		for tier in project.bars: cost.append(_one(stock(tier),int(project.bars[tier])))
		if project.marks>0: cost.append(_one("marks",project.marks))
		_op("research."+project.id,cost,[],project.minutes*Research.TICKS_PER_MINUTE,false,"content/research.gd:PROJECTS","Paid queue; kept progress; same-epoch cancellation only; gate/prerequisites apply.")
	for id in UpgradeBalance.tracks:
		var row: Dictionary = UpgradeBalance.tracks[id]
		for level in range(1 if id=="pickaxe" else 0,row.max):
			var price := Upgrades.cost(id,level)
			_op("upgrade.%s.%d" % [id,level],[_one(stock(price.item),price.amount)],[],0,id in ["pickaxe","drill","swing","sweep","aim","impact","prospect","study","grease","salvage"],"domains/mining/upgrades.gd:cost","Finite per run; only reset tracks recur across Reforges.")
	_rule_edges()
	var validation := validate()
	return {"schema":1,"scope":"World 1 live content; no gameplay changes", "resources":resources,"operations":operations,"validation":validation,"findings":findings(),"dependencies":DependencyMap.build() if include_dependencies else {}}

func _rule_edges() -> void:
	_op("crew.rock",[],[_one("cogs")],0,true,"domains/excavation_session.gd:_advance_automata","Cogs scale with floor and effects; requires a walking worker to break a rock.")
	_op("crew.shop",[_one("cogs")],[],0,false,"components/automata/component.gd:buy_automaton,upgrade,buy_shell","Count/upgrade/shell caps; all kept by default.")
	_op("guardian.rewards",[],[_requirement(_all_bars(),1,"guardian material"),_one("cogs")],0,false,"components/guardians/component.gd:reward","One reward per guardian, actual amounts use guardian balance; no change.")
	_op("wave.rewards",[],[_one("marks"),_one("charge")],0,true,"components/bastion/model.gd:_pay_marks","Combat; bars also from finite milestone claims.")
	_op("bastion.milestone",[],[_one(stock(0))],0,false,"components/bastion/model.gd:_clear_wave","Fixed milestone claims are once per tier; later endless milestones pay Marks, not necessarily bars.")
	_op("bastion.shop",[_one("marks")],[],0,false,"components/bastion/model.gd:upgrade","Caps increase by opened tier; retained.")
	_op("bastion.power()",[_one(stock(0))],[],0,false,"domains/excavation_session.gd:raise_power","Finite Cinderite-bar power track.")
	_op("bastion.charge()",[_one("charge")],[],0,true,"components/bastion/model.gd:upgrade","Run upgrades; new runs clear Charge.")
	_op("tactics.seals",[],[_one("raid_seals")],0,true,"components/tactics/component.gd:wave_cleared","%d cleared waves per seal, capped at %d." % [Tactics.RAID_WAVES,Tactics.RAID_SEALS])
	_op("tactics.raid",[_one("raid_seals")],[_one("marks")],0,true,"components/tactics/component.gd:act,wave_cleared","Raid must be fought; not instant exchange; cards/modules also rewarded.")
	for rows in [[Tactics.CARDS,"tactic.card."],[Tactics.MODULES,"tactic.module."]]:
		for item in rows[0]:
			_op("drop."+rows[1]+item.id,[],[_one(rows[1]+item.id)],0,true,"content/tactics.gd:DROPS","Wave/elite draws and won raids; odds/pity in DROPS; capped duplicates pay Marks.")
			_op("equip."+rows[1]+item.id,[_one(rows[1]+item.id)],[],0,false,"components/tactics/component.gd:loadout","Not consumed; bounded slot effects.",true)
	for row in Tactics.RESEARCH: _op("tactics.study."+row.id,[_one("marks",row.marks)],[],0,false,"content/tactics.gd:RESEARCH")
	_op("gold.gear",[_one("gold")],[],0,true,"components/market/component.gd:buy","Finite gear per Reforge; price from progression balance.")
	_op("market.contract",[_requirement(_all_bars(),1,"rotating reached material")],[],0,true,"components/market/component.gd:fill","%d per run; reset each Reforge." % Progression.contract_max)
	_op("rock.xp",[],[_one("xp")],0,true,"domains/excavation_session.gd:_hit","Material-specific XP; level capped by beaten guardians.")
	_op("level.growth",[_one("xp")],[],0,true,"domains/player_level.gd:level_for","Cumulative threshold, not debited; XP resets each Reforge.")
	_op("rock.geode",[],[_one("geodes")],0,true,"components/geodes/component.gd:record_rock","Find probability/pity and rarity from drops balance.")
	_op("open.geode",[_one("geodes")],[_requirement(_all_bars(),1,"deepest"),_one("cogs"),_one("xp")],0,true,"domains/excavation_session.gd:open_geode","ONE reward category, not all outputs; size and type odds from geodes rules.")
	_op("rock.cache",[],[_one("caches")],0,true,"components/chests/component.gd:record_rock","One cache per configured rock count.")
	_op("open.cache",[_one("caches")],[_requirement(_all_ores(),1,"deepest"),_requirement(_all_bars(),1,"deepest"),_one("marks")],0,true,"domains/excavation_session.gd:open_cache","Rotating ONE category, not all outputs; quantities from chest rules/effects.")
	_op("rock.coffer",[],[_one("coffers")],0,false,"components/chests/component.gd:coffers_earned","%d total; escalating rock thresholds." % Chests.MAX_COFFERS)
	_op("open.coffer",[_one("coffers")],[_one("skill_points")],0,false,"domains/excavation_session.gd:open_coffer","First nine also raise sigils; finite etching events.")
	_op("skills.buy",[_one("skill_points")],[],0,false,"components/skills/component.gd:buy","Permanent finite tree; points derived, not a separate balance.")
	_op("study.points",[_one("wallet.fragments")],[_one("skill_points")],0,false,"components/ranks/component.gd:raise","60 fragments for five ranks; also listed as rank costs.")
	_op("rock.lode",[],[_one("lode")],0,true,"components/lodes/component.gd:collect","Research required; shown odds and bad-luck limits in drops balance.")
	_op("lode.shop",[_one("lode")],[],0,false,"components/lodes/component.gd:buy","Finite upgrades retained.")
	_op("keg.refill",[],[_one("kegs")],Drops.keg_refill_ticks,true,"components/kegs/component.gd:advance_tick","Free timed refill up to capacity, modified by upgrades/effects.")
	_op("keg.throw",[_one("kegs")],[],0,true,"domains/excavation_session.gd:throw_keg","Damages rocks; may keep keg; equipped slag/coin filling can pay bars/scrip.")
	_op("keg.slag",[_one("kegs")],[_requirement(_all_bars(),1,"deepest"),_one("wallet.scrip")],0,true,"domains/excavation_session.gd:throw_keg","Conditional filling effects; not both with one equipped filling; actual rock yields separate.")
	_op("prestige.pay",[],[_one("temper")],0,true,"domains/prestige/reforge.gd:apply","Requires current level/defense; burns reset stocks and run state; not free value.")
	_op("prestige.shop",[_one("temper")],[],0,false,"domains/prestige/heirlooms.gd,domains/prestige/bench.gd","Finite Heirlooms/Great Heirlooms/Bench; prices and pay unchanged.")
	_op("duplicate.tactics",[],[_one("marks")],0,true,"components/tactics/component.gd:_roll","Maxed cards and owned modules convert eligible duplicate drops to Marks.")
	_op("duplicate.finds",[],[_one("wallet.shards")],0,true,"components/finds/component.gd:_roll","Only maxed duplicate draws; not a conversion button.")
	for id in Chests.SIGILS:
		_op("coffer.sigil."+id,[_one("coffers")],[_one("sigil."+id)],0,false,"components/chests/component.gd:open_coffer","First nine openings only; rotating ranks, not extra coffer consumption.")
		_op("sigil.effect."+id,[_one("sigil."+id)],[],0,false,"domains/excavation_session.gd:apply_bonuses","Passive effect; not consumed.",true)
	for row in Goals.TASKS: _op("task."+row.id,[],[_one("wallet.shards",row.shards)],0,true,"content/goals.gd:TASKS","Repeat event quota, not elapsed-time-free.")
	for row in Goals.ACHIEVEMENTS: _op("achievement."+row.id,[],[_one("wallet.shards",row.shards)],0,false,"content/goals.gd:ACHIEVEMENTS")
	for row in Goals.EVENTS: _op("event."+row.id,[],[_one("wallet.shards",row.shards)],Goals.EVENT_TICKS,true,"content/goals.gd:EVENTS","Must satisfy quota; one claim per turn.")

# Stocks whose first use arrives in a later Stage 4 step. Empty once Vent jackets and Banked fuel use them.
const AWAITING_USE: Array[String] = ["wallet.combustion"] # Spent only as a damage level in the world, which the map does not list

func validate() -> Array[String]:
	var out: Array[String] = errors.duplicate()
	var seen := {}
	for op in operations:
		if seen.has(op.id): out.append("Duplicate operation "+op.id)
		seen[op.id]=true
	for id in resources:
		if resources[id].sources.is_empty(): out.append("No source: "+id)
		if resources[id].uses.is_empty() and not AWAITING_USE.has(id): out.append("No use: "+id)
	return out

func findings() -> Dictionary:
	var one_source: Array = []
	var finite_uses: Array = []
	var lookup := {}
	for op in operations: lookup[op.id]=op
	for id in resources:
		if resources[id].sources.size()==1: one_source.append(id)
		var repeat_use := false
		for use in resources[id].uses:
			if lookup[use].repeatable or lookup[use].long_running: repeat_use=true
		if not repeat_use: finite_uses.append(id)
	var instant_graph := {}
	for id in resources: instant_graph[id]=[]
	for op in operations:
		if op.ticks>0: continue
		for input in op.inputs:
			for source in input.one_of:
				for output in op.outputs:
					for destination in output.one_of:
						instant_graph[source].append(destination)
	return {"instantaneous_resource_cycles":DependencyMap.cycles(instant_graph),"early_material_demand":"Generic ore costs follow deepest material and do not retain early-ore demand. Bars 0–4 already have repeatable farm uses. Alloys have finite permanent sinks; repeated Forge production alone does not create demand.","single_source":one_source,"no_repeatable_or_long_running_use":finite_uses,
		"cycle_notes":["survey: scrip 2 -> 4 and descent: 6 -> 12; positive return consumes 1h/3h team time and collection, not instant arbitrage.","ore -> Forge bar -> temporary provision -> extra ore is an effect feedback loop with positive time/input costs and caps, not a reversible free exchange.","Resource-edge SCCs over selectors/alternative reward categories over-approximate executable cycles. No zero-input conversion cycle is asserted safe by graph topology alone."]}

static func markdown(report: Dictionary) -> String:
	var lines: Array[String] = ["# Live resource map", "", "Generated from live tables plus explicit rule contracts. See JSON operations for amounts, selectors, clocks, gates and evidence. No save is read.","", "| Resource | Owner | Reforge | Sources | Uses |", "|---|---|---|---|---|"]
	for id in report.resources:
		var row: Dictionary = report.resources[id]
		lines.append("| %s | %s | %s | %s | %s |" % [id,row.owner,row.reforge,", ".join(row.sources),", ".join(row.uses)])
	lines.append("\n## Audit findings\n")
	lines.append("No repeatable/long-running use: "+", ".join(report.findings.no_repeatable_or_long_running_use))
	lines.append("\nSingle source: "+", ".join(report.findings.single_source))
	lines.append("\nValidation errors: "+str(report.validation))
	return "\n".join(lines)+"\n"

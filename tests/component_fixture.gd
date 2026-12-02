extends RefCounted
## Fixture-only owner setup through its serializer, never a production setter.
static func statistics(session, key: String, value: Variant) -> void:
	var saved: Dictionary=session.stats.encode()
	saved[key]=str(value) if key in ["ore","bars","cogs","marks","temper","best_temper","fastest"] else value
	session.stats.restore(saved,session.prestige.reforges())

static func chests(session, key: String, value: int) -> void:
	var saved: Dictionary=session.chests.encode()
	saved[key]=value if key=="coffers" else str(value)
	assert(session.chests.restore(saved),"invalid Chests fixture")

static func geodes(owner, updates: Dictionary) -> void:
	var saved: Dictionary=owner.encode()
	for key in updates:
		saved[key]=str(updates[key]) if key in ["rolls","found","opened"] else updates[key]
	# Some original opening-only fixtures set found without simulating rocks.
	# Keep the same pending rewards using a valid saved section.
	if int(saved.found)>int(saved.rolls): saved.rolls=saved.found
	owner.restore(saved)
	assert(owner.encode()==saved,"invalid Geodes fixture")

static func lodes(owner, updates: Dictionary) -> void:
	var saved: Dictionary=owner.encode()
	for key in updates: saved[key]=str(updates[key]) if key=="held" else updates[key]
	owner.restore(saved)
	assert(owner.encode()==saved,"invalid Lode fixture")
static func lode_level(owner, id: String, value: int) -> void:
	var levels: Dictionary=owner.view().levels
	levels[id]=value
	lodes(owner,{"levels":levels})

static func kegs(session, updates: Dictionary) -> void:
	var saved: Dictionary=session.kegs.encode()
	for key in updates: saved[key]=str(updates[key]) if key=="thrown" else updates[key]
	# Original lucky-wick stress fixtures hold more than save corruption limits;
	# prepare the same state through the existing job-grant public operation.
	var wanted: int=int(saved.stored)
	var base: Dictionary=saved.duplicate()
	if wanted>preload("res://core/saved.gd").LEVEL_MAX: base.stored=0
	session.kegs.restore(base,session.keg_effects())
	if wanted>preload("res://core/saved.gd").LEVEL_MAX: session.kegs.receive(wanted)
	assert(session.kegs.encode()==saved,"invalid Keg fixture")

static func veins(owner, updates: Dictionary) -> void:
	var saved: Dictionary=owner.encode()
	for key in updates:
		saved[key]=updates[key].map(func(value):return str(value)) if key=="held" else updates[key]
	owner.restore(saved)
	assert(owner.encode()==saved,"invalid Vein fixture")
static func vein_value(owner, key: String, index: int, value: Variant) -> void:
	var saved: Dictionary=owner.encode()
	saved[key][index]=str(value) if key=="held" else value
	owner.restore(saved)
	assert(owner.encode()==saved,"invalid Vein value fixture")

static func _replace_finds(ventures, saved: Dictionary) -> void:
	# Compose a fresh owner so legacy merge/append restore is never mistaken for
	# an arbitrary production setter. Ports/signals bind through World only.
	var world=preload("res://simulation/world.gd")
	var replacement=world.create_finds(ventures.currency_port())
	replacement.restore(saved)
	# Legacy restore filters counters to declared find sources. Runtime contract
	# notifications are not one; replay their no-listener notifications so this
	# fixture-only rebind preserves the original live state without a raw setter.
	var catalog=preload("res://content/finds.gd")
	for source in saved.counts:
		if not catalog.SOURCES.has(source) and catalog._listening(source).is_empty():
			for event in range(int(saved.counts[source])): replacement.event(source,0)
	assert(replacement.encode()==saved,"invalid Finds fixture")
	world.bind_finds(ventures,replacement)
static func finds_value(ventures, field: String, id: String, value: int) -> void:
	var saved: Dictionary=ventures.finds_encode()
	saved[field][id]=str(value) if field in ["tries","found","counts"] else value
	_replace_finds(ventures,saved)
static func finds_field(ventures, field: String, value: Variant) -> void:
	var saved: Dictionary=ventures.finds_encode()
	saved[field]=value
	_replace_finds(ventures,saved)

static func rank_levels(ventures, levels: Dictionary) -> void:
	var world=preload("res://simulation/world.gd")
	var replacement=world.create_ranks()
	replacement.restore(levels)
	assert(replacement.encode()==levels,"invalid Rank fixture")
	world.bind_ranks(ventures,replacement)
static func rank_value(ventures, id: String, value: int) -> void:
	var levels: Dictionary=ventures.ranks.encode()
	levels[id]=value
	rank_levels(ventures,levels)

static func goals(session, updates: Dictionary) -> void:
	var saved: Dictionary=session.ventures.goals.encode()
	for key in updates: saved[key]=updates[key]
	var world=preload("res://simulation/world.gd")
	var replacement=world.create_goals(session.ventures.currency_port(),session.ventures.record_note)
	replacement.restore(saved)
	assert(replacement.encode()==saved,"invalid Goals fixture")
	world.bind_goals(session.ventures,replacement)
	world.bind_goal_reset(session.ventures,session.reset_trial_rocks)
	replacement.effects_changed.connect(session.apply_bonuses)
static func goal_value(session, field: String, id: String, value: Variant) -> void:
	var saved: Dictionary=session.ventures.goals.encode()
	saved[field][id]=str(value) if field in ["bases","turns","seasons"] else value
	goals(session,{field:saved[field]})
static func goal_append(session, field: String, id: String) -> void:
	var saved: Dictionary=session.ventures.goals.encode()
	saved[field].append(id)
	goals(session,{field:saved[field]})

static func jobs(session, updates: Dictionary) -> void:
	var saved: Dictionary=session.ventures.jobs.encode()
	for key in updates: saved[key]=updates[key]
	var world=preload("res://simulation/world.gd")
	var replacement=world.create_jobs()
	replacement.restore(saved)
	assert(replacement.encode()==saved,"invalid Jobs fixture")
	world.bind_jobs(session.ventures,replacement)
	world.bind_job_effects(session.ventures,session.venture_jobs_changed)
static func job_value(session, field: String, id: String, value: int) -> void:
	var saved: Dictionary=session.ventures.jobs.encode()
	saved[field][id]=value
	jobs(session,{field:saved[field]})

static func farm(adapter, updates: Dictionary) -> void:
	var saved: Dictionary=adapter.encode()
	var away: bool=adapter.state_view().away
	for key in updates: saved[key]=updates[key]
	# Use the original tolerant serializer's canonical state for fixtures too.
	# Runtime crop debits can retain zero entries; old saves drop those on load.
	for field in ["crops","held"]:
		for id in saved[field].keys():
			if saved[field][id]==0: saved[field].erase(id)
	# Old layout fixtures reused a long tonic time while swapping its ID.
	# Keep those projections within that item's existing saved duration limit.
	var content=preload("res://content/farm.gd")
	for slot in saved.slots:
		var entry: Dictionary=content.item(saved.slots[slot].id)
		saved.slots[slot].left=mini(saved.slots[slot].left,2*entry.ticks)
	var world=preload("res://simulation/world.gd")
	var replacement=world.create_farm()
	replacement.restore(saved)
	assert(replacement.encode()==saved,"invalid Farm fixture")
	if away: replacement.set_away(preload("res://contracts/farm_context.gd").new(),true)
	world.bind_farm_provider(adapter,replacement)
static func farm_value(adapter, field: String, id: String, value: int) -> void:
	var saved: Dictionary=adapter.encode()
	saved[field][id]=value
	farm(adapter,{field:saved[field]})
static func farm_nested(adapter, field: String, id: Variant, key: String, value: Variant) -> void:
	var saved: Dictionary=adapter.encode()
	saved[field][id][key]=value
	farm(adapter,{field:saved[field]})
static func farm_append(adapter, field: String, value: Variant) -> void:
	var saved: Dictionary=adapter.encode()
	saved[field].append(value)
	farm(adapter,{field:saved[field]})
static func farm_erase(adapter, field: String, id: String) -> void:
	var saved: Dictionary=adapter.encode()
	saved[field].erase(id)
	farm(adapter,{field:saved[field]})

static func farm_slot(adapter, slot: String, value: Dictionary) -> void:
	var saved: Dictionary=adapter.encode()
	saved.slots[slot]=value
	farm(adapter,{"slots":saved.slots})

static func market(adapter, updates: Dictionary) -> void:
	var saved: Dictionary=adapter.encode()
	for key in updates: saved[key]=str(updates[key]) if key=="gold" else updates[key]
	var world=preload("res://simulation/world.gd")
	var replacement=world.create_market()
	replacement.restore(saved)
	assert(replacement.encode()==saved,"invalid Market fixture")
	world.bind_market_provider(adapter,replacement.provider())
static func market_gear(adapter, id: String, value: int) -> void:
	var saved: Dictionary=adapter.encode()
	saved.gear[id]=value
	market(adapter,{"gear":saved.gear})

static func research(adapter, updates: Dictionary) -> void:
	var saved: Dictionary=adapter.encode()
	for key in updates: saved[key]=updates[key]
	var epoch: int=0
	for entry in saved.queue: epoch=maxi(epoch,int(entry[1]))
	var world=preload("res://simulation/world.gd")
	var replacement=world.create_research()
	replacement.restore(saved,epoch)
	assert(replacement.encode()==saved,"invalid Research fixture")
	world.bind_research_provider(adapter,replacement.provider())
static func _research_add(ids: Array, id: String) -> void:
	if ids.has(id): return
	var content=preload("res://content/research.gd")
	for need in content.find(id).needs: _research_add(ids,need)
	ids.append(id)
static func research_done(adapter, requested: Array, replace: bool = false) -> void:
	var saved: Dictionary=adapter.encode()
	var ids: Array=[] if replace else saved.done.duplicate()
	for id in requested: _research_add(ids,id)
	research(adapter,{"done":ids})
static func research_remove_leaf(adapter, id: String) -> void:
	var ids: Array=adapter.encode().done
	ids.erase(id)
	research(adapter,{"done":ids})

static func automata(owner,updates:Dictionary)->void:
	var saved:Dictionary=owner.encode()
	for key in updates:
		if key in ["targets","swings"]:continue
		saved["fraction" if key=="cog_fraction" else key]=str(updates[key]) if key=="cogs" else updates[key]
	if updates.has("targets") and saved.count<updates.targets.size():saved.count=updates.targets.size()
	if updates.has("count") or updates.has("targets"):
		saved.worn.resize(int(saved.count))
		for i in range(saved.worn.size()):
			if saved.worn[i]==null:saved.worn[i]=""
	if updates.has("worn"):
		for shell in saved.worn:
			if shell!="" and not saved.shells.has(shell):saved.shells.append(shell)
	assert(owner.restore(saved,preload("res://domains/mining/grid.gd").MAX_FLOOR,preload("res://domains/mining/grid.gd").NODE_COUNT),"invalid Automaton fixture")
	if updates.has("targets"):
		owner.prepare_floor(1)
		for unit in range(updates.targets.size()):owner.record_hits(unit,updates.targets[unit])

static func forge_stock(owner,item:int,value:int)->void:
	var held:int=owner.stock()[item]
	if value>=held:owner.add(item,value-held)
	else:assert(owner.take_stock([[item,held-value]]),"invalid Forge fixture debit")
static func forge_fill(owner,value:int)->void:
	for item in range(owner.stock().size()):forge_stock(owner,item,value)

# White-box Bastion scenarios stay inside that component's test-only harness.
static func bastion(owner,updates:Dictionary)->void:
	preload("res://components/bastion/testing.gd").patch(owner,updates)
static func bastion_path(owner,field:String,path:Array,value:Variant)->void:
	preload("res://components/bastion/testing.gd").path(owner,field,path,value)
static func bastion_edit(owner,field:String,op:String,args:Array)->void:
	preload("res://components/bastion/testing.gd").edit(owner,field,op,args)
static func bastion_phase(owner,name:String,args:Array=[])->Variant:
	return preload("res://components/bastion/testing.gd").phase(owner,name,args)

static func tactics(adapter,updates:Dictionary)->void:
	var saved:Dictionary=adapter.encode()
	for key in updates:
		var value:Variant=updates[key]
		if key=="hound_waves":saved.hound=str(value)
		elif key=="rolls":
			saved.rolls={}
			for group in value:saved.rolls[group]=str(value[group])
		else:saved[key]=value.duplicate(true) if value is Array or value is Dictionary else value
	var fresh=preload("res://simulation/world.gd").create_tactics_owner()
	fresh.restore(saved)
	preload("res://simulation/world.gd").bind_tactics_provider(adapter,fresh)
static func tactics_path(adapter,field:String,keys:Array,value:Variant)->void:
	var copied:Variant=adapter.call(field).duplicate(true)
	var cursor:Variant=copied
	for i in range(keys.size()-1):cursor=cursor[keys[i]]
	cursor[keys.back()]=value
	tactics(adapter,{field:copied})
static func tactics_edit(adapter,field:String,op:String,args:Array)->void:
	var copied:Variant=adapter.call(field).duplicate(true)
	match op:
		"assign":copied.assign(args[0])
		"erase":copied.erase(args[0])
		"append":copied.append(args[0])
		"clear":copied.clear()
		_:assert(false,"unknown Tactics fixture edit")
	tactics(adapter,{field:copied})

static func guardians(adapter,updates:Dictionary)->void:
	var saved:Dictionary=adapter.encode()
	for key in updates:
		if key!="cut":saved[key]=preload("res://core/large.gd").to_text(float(updates[key])) if key=="dealt" else updates[key]
	var fresh=preload("res://simulation/world.gd").create_guardians_owner()
	fresh.restore(saved,1)
	fresh.configure_cut(updates.get("cut",adapter.cut()))
	preload("res://simulation/world.gd").bind_guardians_provider(adapter,fresh)

static func mining(owner,updates:Dictionary)->void:preload("res://components/mining/testing.gd").patch(owner,updates)
static func mining_path(owner,field:String,keys:Array,value:Variant)->void:preload("res://components/mining/testing.gd").path(owner,field,keys,value)
static func mining_edit(owner,field:String,op:String,args:Array)->void:preload("res://components/mining/testing.gd").edit(owner,field,op,args)

static func bench(owner,updates:Dictionary)->void:preload("res://components/bench/testing.gd").patch(owner,updates)
static func bench_level(owner,id:String,value:int)->void:preload("res://components/bench/testing.gd").level(owner,id,value)

static func prestige(owner,updates:Dictionary)->void:preload("res://components/prestige/testing.gd").patch(owner,updates)
static func prestige_path(owner,field:String,id:String,value:Variant)->void:preload("res://components/prestige/testing.gd").path(owner,field,id,value)
static func prestige_edit(owner,field:String,op:String,args:Array)->void:preload("res://components/prestige/testing.gd").edit(owner,field,op,args)

static func clock(owner,updates:Dictionary)->void:preload("res://components/clock/testing.gd").patch(owner,updates)

static func persistence(owner,updates:Dictionary)->void:
	preload("res://components/persistence/testing.gd").patch(owner,updates)

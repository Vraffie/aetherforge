extends SceneTree
const Jobs=preload("res://components/jobs/component.gd")
const Content=preload("res://content/jobs.gd")
const Context=preload("res://contracts/job_context.gd")
const Costs=preload("res://contracts/job_costs.gd")
const Rewards=preload("res://contracts/job_rewards.gd")
var failures: Array[String]=[]
var facts: Dictionary={"screen":1,"companions":3,"companion_levels":0,"rank":3,"cog_factor":2,"xp_factor":3,"keg_room":1}
var stock: Dictionary={"ore":10000,"reagent":100,"fuel":100}
var log: Array=[]
func check(ok: bool, message: String) -> void:
	if not ok: failures.append(message)
func query(key: String, id: String) -> int:
	return facts.get(key+":"+id,facts.get(key,0))
func can_pay(costs: Dictionary) -> bool:
	for id in costs:
		if stock.get(id,0)<costs[id]: return false
	return true
func pay(costs: Dictionary) -> bool:
	log.append(["pay",costs])
	for id in costs: stock[id]-=costs[id]
	return true
func grant(kind: String, amount: int) -> void:
	log.append([kind,amount])
func notify(event: String) -> void:
	log.append(["event",event])
	if event=="expedition": facts.companion_levels+=10
func context() -> Context:
	return Context.new(query,Costs.new(can_pay,pay),Rewards.new(func(_rewards,_events):return true,grant,notify))
func _initialize() -> void:
	var owner=Jobs.new()
	var empty:=owner.encode()
	var missing=Context.new()
	check(not owner.start(missing,"kiln") and owner.encode()==empty,"missing facts/payment disable start")
	var refusing=Context.new(query,Costs.new(func(_costs):return true,func(_costs):return false))
	check(not owner.start(refusing,"kiln") and owner.encode()==empty,"refused payment does not start work")
	check(owner.start(context(),"kiln") and stock.ore==9920,"start pays before timer")
	check(owner.start(context(),"kiln") and owner.state_view().queued.kiln==1,"paid queue retained")
	var saved:=owner.encode()
	var snapshot:=owner.state_view()
	snapshot.left.kiln=0
	saved.ready.fake=99
	check(owner.state_view().left.kiln==Content.job("kiln").ticks and owner.state_view().ready.is_empty(),"serializer and views are detached")
	var delivered=Jobs.new()
	delivered.restore({"ready":{"forage":2}})
	log.clear()
	check(delivered.collect(context(),"forage"),"independent delivery")
	check(log==[["ore",150],["scrip",1],["event","expedition"],["ore",225],["scrip",1],["event","expedition"]],"per-run live companion facts and ordered grants/events")
	check(delivered.state_view().ready.is_empty(),"collected counts removed")
	var unavailable=Jobs.new()
	unavailable.restore({"ready":{"visitor":1,"crate":1,"assembler":2}})
	var before:=unavailable.encode()
	var no_delivery=Context.new(query,Costs.new(can_pay,pay),Rewards.new(func(_kinds,_events):return false,grant,notify))
	log.clear()
	check(not unavailable.trade(no_delivery,"visitor") and not unavailable.collect(no_delivery,"crate") and unavailable.encode()==before and log.is_empty(),"refused reward preflight precedes stock removal and trade debit")
	var missing_event=Context.new(query,Costs.new(can_pay,pay),Rewards.new(func(_kinds,_events):return true,grant))
	check(not unavailable.trade(missing_event,"visitor") and unavailable.encode()==before and log.is_empty(),"event capability required before paying trade")
	var missing_grant=Context.new(query,Costs.new(can_pay,pay),Rewards.new(func(_kinds,_events):return true))
	check(not unavailable.collect(missing_grant,"crate") and unavailable.encode()==before,"grant capability required for all reward kinds")
	log.clear()
	check(unavailable.collect(context(),"assembler") and unavailable.state_view().ready.assembler==1 and log==[["kegs",1]],"keg-room limit preserves uncollected runs")
	var spell=Jobs.new()
	spell.restore({"left":{"spell_edge":1},"queued":{"spell_edge":1}})
	var signals: Array=[]
	var listener: Callable=func():signals.append(spell.running_bonus("damage"))
	spell.effects_changed.connect(listener)
	spell.advance_tick(context())
	check(signals==[30] and spell.state_view().left.spell_edge==Content.job("spell_edge").ticks and spell.state_view().cooling.spell_edge==Content.job("spell_edge").cool,"paid grandfathered spell queue resumes before deciding final effect signal")
	spell.effects_changed.disconnect(listener)
	check(not spell.start(context(),"spell_seam"),"shared pool remains exclusive")
	var timers=Jobs.new()
	timers.restore({"left":{"kiln":8,"spell_edge":8,"parcel":8},"cooling":{"spell_edge":5}})
	check(timers.shorten_work(6000,false) and timers.state_view().left.kiln==8,"provision preview is read only")
	check(timers.shorten_work(6000,true) and timers.state_view().left=={"kiln":1,"spell_edge":8,"parcel":8} and timers.state_view().ready.is_empty(),"work shortening leaves one tick, excludes boosts and stocks")
	check(timers.clear_spell_rest(false) and timers.state_view().cooling.spell_edge==5 and timers.clear_spell_rest(true) and timers.state_view().cooling.is_empty(),"spell-rest preview and application")
	var full=Jobs.new()
	full.restore({"left":{"kiln":1},"ready":{"kiln":Content.WORK_STORE},"queued":{"kiln":2},"runs":{"kiln":3},"repeating":["kiln"]})
	log.clear()
	full.advance_tick(context())
	check(not full.state_view().left.has("kiln") and full.state_view().ready.kiln==Content.WORK_STORE+1 and full.state_view().queued.kiln==2 and log.is_empty(),"full store preserves paid queue without paying repeat")
	var stars=Jobs.new()
	stars.restore({"ready":{"star":2}})
	facts["bonus:auto_star"]=1
	log.clear()
	stars.advance_tick(context())
	check(not stars.state_view().ready.has("star") and stars.state_view().left.star==Content.job("star").ticks-1 and log==[["xp",60],["event","star"],["xp",60],["event","star"]],"auto-collection precedes stock wake and same-tick decrement")
	var restored=Jobs.new()
	restored.restore(owner.encode())
	check(restored.encode()==owner.encode(),"six-field save round trip")
	restored.restore({"ready":{"parcel":500},"queued":{"kiln":50},"runs":{"kiln":3},"repeating":["kiln",null],"left":{"unknown":5,"kiln":-1}})
	check(restored.state_view().ready.parcel==500 and restored.state_view().queued.kiln==50 and restored.state_view().left.kiln==Content.job("kiln").ticks and restored.repeat_open("kiln"),"tolerant merge restore retains above-cap earned stock and paid queue")
	check(owner.advance(0,context(),true) and not owner.advance(-1,context()),"independent clock validation")
	check(owner.reforge_policy()=={"kept":["ventures.jobs"],"reset":[]} and owner.unlocked(context(),"supplies") and not owner.unlocked(missing,"supplies"),"retention and existing access query")
	check(owner.actions()==(["venture_start","venture_collect","venture_trade","venture_repeat"] as Array[String]),"same player action IDs")
	# Exercise the actual composition adapter with a disconnected neighbour.
	var world=preload("res://simulation/world.gd")
	var partial=preload("res://domains/excavation_session.gd").new()
	var mining=partial.mining
	partial.mining=null
	var port=world.job_context(partial)
	var disconnected=world.create_jobs()
	disconnected.restore({"ready":{"crate":1,"star":1,"kiln":1,"assembler":1}})
	var kept: Dictionary=disconnected.encode()
	check(not disconnected.collect(port,"crate") and not disconnected.collect(port,"star") and disconnected.encode()==kept,"mining-scaled rewards reject a missing Mining provider before consuming stock")
	check(world.job_fact(partial,"cog_factor","")==0 and world.job_fact(partial,"xp_factor","")==0,"missing scaling facts are safe")
	check(disconnected.collect(port,"kiln") and partial.ventures.held("fuel")==1,"currency-only delivery remains independent of Mining")
	partial.kegs=null
	var awaiting_kegs: Dictionary=disconnected.encode()
	check(not disconnected.collect(port,"assembler") and disconnected.encode()==awaiting_kegs,"missing Kegs provider leaves assembler ready stock untouched")
	partial.mining=mining
	partial.guardians=null
	check(not world.job_delivery_ready(partial,["xp"],[]),"XP level-limit provider participates in preflight")
	partial.ventures=null
	check(world.job_fact(partial,"screen","supplies")==0 and world.job_fact(partial,"rank","arcanist")==0 and world.job_fact(partial,"companions","")==0 and world.job_fact(partial,"companion_levels","")==0 and world.job_fact(partial,"bonus","arcane")==0,"missing venture fact ties return closed/zero facts")
	for message in failures: printerr(message)
	print(JSON.stringify({"suite":"jobs_component","passed":failures.is_empty(),"failures":failures}))
	quit(0 if failures.is_empty() else 1)

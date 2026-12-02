extends SceneTree
const Farm=preload("res://components/farm/component.gd")
const Content=preload("res://content/farm.gd")
const Context=preload("res://contracts/farm_context.gd")
const Costs=preload("res://contracts/job_costs.gd")
var failures: Array[String]=[]
var facts: Dictionary={"open":1,"best_floor":30,"epoch":0,"tier":2,"seed":77,"floor":19,"forge_remaining":1,"kegs_open":1,"keg_room":1}
var log: Array=[]
func check(ok: bool, message: String) -> void:
	if not ok: failures.append(message)
func query(key: String, id: String) -> int:
	return facts.get(key+":"+id,facts.get(key,0))
func port() -> Context:
	return Context.new(query,Costs.new(func(_cost):return true,func(cost):log.append(["pay",cost]);return true),func(_cost,_tier):return true,func(kind,amount,tier):log.append(["refund",kind,amount,tier]),func(kind,amount,apply):log.append(["operation",kind,amount,apply]);return true)
func _initialize() -> void:
	var owner=Farm.new()
	var initial:=owner.encode()
	var missing=Context.new()
	check(not owner.plant(missing,0,"embercap") and owner.encode()==initial,"missing facts/payment cannot plant")
	var refusing=Context.new(query,Costs.new(func(_cost):return true,func(_cost):return false))
	check(not owner.plant(refusing,0,"embercap") and owner.encode()==initial,"refused payment cannot occupy plot")
	check(owner.plant(port(),0,"embercap") and log==[["pay",{"ore":20}]],"planting pays original deepest-ore cost")
	var saved:=owner.encode()
	saved.plots[0].left=0
	var view:=owner.state_view()
	view.plots[0].left=0
	check(not owner.ripe(0),"views and encode are detached")
	var ripe=Farm.new()
	ripe.restore({"plots":[{"crop":"embercap","left":0}]})
	var before:=ripe.encode()
	check(not ripe.replant(refusing,0) and ripe.encode()==before,"refused replant restores exact harvest state")
	var crafted=Farm.new()
	crafted.restore({"crops":{"embercap":4}})
	before=crafted.encode()
	check(not crafted.craft(refusing,"embercap_ration") and crafted.encode()==before,"refused craft restores exact crops without queue entry")
	var paying=Context.new(query,Costs.new(func(_cost):return true,func(_cost):log.append(["debit_crops",crafted.crop_held("embercap")]);return true))
	log.clear()
	check(crafted.craft(paying,"embercap_ration") and log==[["debit_crops",0]] and crafted.state_view().queue[0].tier==2,"crops debit precedes payment and saved tier comes from facts")
	before=crafted.encode()
	check(not crafted.cancel(missing,0) and crafted.encode()==before,"unknown epoch cannot discard a refund")
	check(not crafted.cancel(Context.new(query),0) and crafted.encode()==before,"missing same-epoch refund tie changes no crops or queue")
	log.clear()
	check(crafted.cancel(port(),0) and crafted.crop_held("embercap")==4 and log==[["refund","ore",50,2]],"same-epoch refund uses recorded tier")
	check(not crafted.cancel(port(),0),"refund only once")
	var prior=Farm.new()
	prior.restore({"queue":[{"id":"gatebreaker","left":1,"cycle":0,"tier":2}]})
	facts.epoch=1
	check(prior.cancel(Context.new(query),0) and prior.crop_held("ironroot")==2,"post-Reforge cancellation needs no material provider and returns crops only")
	facts.epoch=0
	var serial=Farm.new()
	serial.restore({"queue":[{"id":"embercap_ration","left":1,"cycle":0,"tier":2},{"id":"gatebreaker","left":1,"cycle":0,"tier":2}]})
	serial.advance_tick(port(),false)
	check(serial.item_held("embercap_ration")==1 and serial.item_held("gatebreaker")==0 and serial.state_view().queue.size()==1 and serial.state_view().queue[0].left==1,"bench completes only one item per tick")
	var effects=Farm.new()
	effects.restore({"held":{"hearth_pie":1},"slots":{"meal":{"id":"embercap_ration","left":1},"tonic":{"id":"keen_drops","left":1}}})
	var events: Array=[]
	var direct: Callable=func():events.append(["direct",effects.state_view().slots.keys()])
	var combined: Callable=func():events.append(["combined",effects.permanent_ore()])
	effects.effects_changed.connect(direct)
	effects.venture_effects_changed.connect(combined)
	effects.advance_tick(port(),false)
	check(events==[["direct",["tonic"]],["direct",[]]],"each expired slot immediately notifies before continuing")
	events.clear()
	check(effects.use(port(),"hearth_pie",false) and events==[["combined",1]],"using pie follows original combined bonus path")
	events.clear()
	check(effects.set_use_away(port(),true) and events.is_empty(),"away preference emits no bonus signal")
	effects.set_away(port(),true)
	check(events.size()==1 and effects.working("meal"),"away mode emits direct bonus refresh and opted-in meal works")
	effects.effects_changed.disconnect(direct)
	effects.venture_effects_changed.disconnect(combined)
	var flask=Farm.new()
	flask.restore({"held":{"bellows_flask":1}})
	var decline=Context.new(query,null,Callable(),Callable(),func(_kind,_amount,apply):return not apply)
	before=flask.encode()
	check(not flask.use(decline,"bellows_flask",false) and flask.encode()==before,"refused flask apply restores exact consumed stock")
	var at_apply: Array=[]
	var operation: Callable=func(_kind,_amount,apply):
		if apply: at_apply.append(flask.item_held("bellows_flask"))
		return true
	check(flask.use(Context.new(query,null,Callable(),Callable(),operation),"bellows_flask",false) and at_apply==[0],"accepted flask applies after item decrement")
	var random=Farm.new()
	random.restore({"slots":{"tonic":{"id":"keen_drops","left":100}},"rolls":{"crit":"3"}})
	before=random.encode()
	check(not random.roll(missing,"crit") and random.encode()==before,"missing seed facts do not consume a draw")
	var back=Farm.new()
	back.restore(random.encode())
	var outcomes: Array=[]
	var replay: Array=[]
	for i in range(30): outcomes.append(random.roll(port(),"crit")); replay.append(back.roll(port(),"crit"))
	check(outcomes==replay and random.encode()==back.encode(),"chance counters resume identically")
	var grand=Farm.new()
	grand.restore({"crops":{"embercap":1008},"held":{"hearth_pie":29},"eaten":29})
	check(grand.crop_held("embercap")==1008 and grand.item_held("hearth_pie")==29 and grand.permanent_ore()==29,"grandfathered stocks and permanent ore preserved")
	check(owner.reforge_policy()=={"kept":["ventures.farm"],"reset":[]} and owner.open(port()) and not owner.open(missing),"retention and existing visibility")
	check(owner.advance(0,port()) and not owner.advance(-1,port()),"independent time validation")
	var world=preload("res://simulation/world.gd")
	var partial=preload("res://domains/excavation_session.gd").new()
	partial.mining.deepest=30
	partial.ventures.ranks.restore({"farm_burner":1})
	partial.refinery=null
	var tied=world.create_farm()
	tied.restore({"crops":{"embercap":3},"held":{"bellows_flask":1,"keg_charge":1},"queue":[{"id":"keen_drops","left":1,"cycle":0,"tier":0}]})
	var kept: Dictionary=tied.encode()
	check(not tied.craft(world.farm_context(partial),"keen_drops") and tied.encode()==kept,"missing Forge blocks bar payment safely")
	check(not tied.cancel(world.farm_context(partial),0) and tied.encode()==kept,"missing Forge blocks same-epoch refund safely")
	check(not tied.use(world.farm_context(partial),"bellows_flask",false) and tied.encode()==kept,"missing Forge cannot consume flask")
	partial.kegs=null
	check(not tied.use(world.farm_context(partial),"keg_charge",false) and tied.encode()==kept,"missing Kegs cannot consume charge")
	partial.reforges=1
	check(tied.cancel(world.farm_context(partial),0),"actual composition permits crop-only post-Reforge cancellation without Forge")
	for message in failures: printerr(message)
	print(JSON.stringify({"suite":"farm_component","passed":failures.is_empty(),"failures":failures}))
	quit(0 if failures.is_empty() else 1)

extends SceneTree
const World=preload("res://simulation/world.gd")
const Context=preload("res://contracts/prestige_context.gd")
const Rules=preload("res://content/reforge.gd")
const Heirlooms=preload("res://content/heirlooms.gd")
var failures:Array[String]=[]
func check(ok:bool,label:String)->void:
	if not ok:failures.append(label)
func _initialize()->void:
	var owner=World.create_prestige()
	var missing=Context.new()
	check(owner.temper()==0 and owner.reforges()==0 and not owner.preview(missing).available,"standalone default and missing reset tie")
	check(owner.set_seed(77) and not owner.set_seed(78) and owner.heirloom_seed()==77,"one validated caller-supplied seed")
	var initial:Dictionary=owner.encode();initial.reforges="25";initial.temper=200
	check(owner.restore(initial,missing),"own section restores without foreign Bench data")
	var before:Dictionary=owner.encode()
	check(owner.unlock(missing)=="" and not owner.upgrade(missing,"maul") and not owner.apply(missing,"stale") and owner.encode()==before,"missing effects/reset leaves stocks intact")
	var facts:Dictionary={"ready":true,"player_level":30,"defense":true}
	var calls:Array=[]
	var context=Context.new(func(key,_id):return facts.get(key),func(_id):return true,func():calls.append(["effect",owner.temper(),owner.heirlooms()]),func(gain):calls.append(["reset",gain,owner.reforges(),owner.temper()]))
	check(owner.unlock(context)==Heirlooms.FIRST and calls.back()[0]=="effect" and calls.back()[1]==owner.temper() and calls.back()[2].has(Heirlooms.FIRST),"unlock pays/grants before effect callback")
	check(owner.upgrade(context,"maul") and owner.heirlooms().maul==2,"existing level purchase")
	check(owner.buy_great(context,"anvil") and owner.great_heirlooms().anvil==1,"great upgrade with existing gate")
	var detached:Dictionary=owner.heirlooms();detached.clear()
	check(not owner.heirlooms().is_empty(),"ownership view detached")
	var saved:Dictionary=owner.encode()
	var restored=World.create_prestige();check(restored.restore(saved,missing) and restored.encode()==saved,"own save round trip")
	var old_revision:String=owner.revision(context)
	check(owner.take_temper(1) and owner.revision(context)!=old_revision and not owner.apply(context,old_revision),"spending invalidates the five-field confirmation")
	var offer:Dictionary=owner.preview(context)
	var count:int=owner.reforges()
	check(owner.apply(context,offer.revision) and owner.reforges()==count+1 and calls.back()==["reset",offer.temper_gain,count+1,offer.temper_after],"count and Temper commit before synchronous reset callback")
	check(owner.temper()==offer.temper_after and not owner.take_temper(owner.temper()+1),"reset payoff and no overspend")
	check(Rules.base_gain(15)==8 and Rules.base_gain(30)==22 and owner.reforge_policy()=="kept" and not owner.advance(1200),"same level payoff and own retention/clock")
	var modern:Dictionary=owner.encode();modern.bench={"levels":{"lessons":1}}
	check(not restored.restore(modern,missing),"unavailable foreign Bench restore refuses safely")
	var heat=World.create_prestige()
	check(heat.restore({"version":5,"reforges":"3","heat":30},missing) and heat.temper()==30 and heat.heirlooms().is_empty(),"legacy Heat branch requires no Bench callback")
	var session=preload("res://domains/excavation_session.gd").new()
	check(session.prestige.restore(initial,session.prestige_context()),"composed earned stock fixture")
	session.xp.restore(preload("res://content/level.gd").total_for(30))
	for key in ["bastion","kegs","refinery","automata","navigation","bench"]:
		var provider:Variant=session.get(key);session.set(key,null)
		var held:Dictionary=session.prestige.encode()
		check(session.unlock_heirloom()=="" and not session.prestige.apply(session.prestige_context(),session.prestige.revision(session.prestige_context())) and session.prestige.encode()==held,"missing reset/effect producer refuses before payment: "+key)
		session.set(key,provider)
	session.guardians.restore({"beaten":1},1)
	session.refinery.add(0,100)
	check(session.start_research("survey"),"paid epoch fixture starts")
	var research_saved:Dictionary=session.research.encode()
	var paid_stock:Array[int]=session.refinery.stock()
	var live_tactics_context=session.tactics_context()
	var tactic_saved:Dictionary=session.tactics.encode()
	var isolated_tactics=World.create_tactics_owner()
	var isolated_saved:Dictionary=isolated_tactics.encode()
	var prestige=session.prestige;session.prestige=null
	session.tactics.wave_cleared(session,25)
	isolated_tactics.wave_cleared(live_tactics_context,25)
	check(session.tactics.encode()==tactic_saved and isolated_tactics.encode()==isolated_saved,"missing seed provider suspends fresh and previously bound Tactics ports before mutation")
	check(session.cancel_research("survey")==0 and session.research.encode()==research_saved and session.refinery.stock()==paid_stock,"missing epoch producer cannot cancel or refund queued work")
	check(not session.strike(0) and not session.buy_bench("lessons"),"missing Prestige disables dependent mining/payment ties")
	session.prestige=prestige
	# The carving Heirloom's switch: refused until owned, kept by a save, off in an older save.
	var carver=World.create_prestige()
	check(not carver.set_auto_carve(true) and carver.auto_carve_interval()==0,"auto-carve refused without the Heirloom")
	check(carver.set_auto_carve(false),"switching off always works")
	preload("res://tests/component_fixture.gd").prestige(carver,{"tier_heirlooms":{"chisel":1}})
	check(carver.set_auto_carve(true) and carver.auto_carve_interval()==576,"level 1 carves every 576 ticks: %d" % carver.auto_carve_interval())
	preload("res://tests/component_fixture.gd").prestige(carver,{"tier_heirlooms":{"chisel":15}})
	check(carver.auto_carve_interval()==240,"level 15 carves every 240 ticks")
	var carver_saved:Dictionary=carver.encode()
	var carver_back=World.create_prestige()
	check(carver_back.restore(carver_saved,missing) and carver_back.auto_carve_on(),"the switch survives a reload")
	var older:Dictionary=carver_saved.duplicate(true);older.erase("auto_carve")
	check(carver_back.restore(older,missing) and not carver_back.auto_carve_on(),"an older save loads with the switch off")
	var unowned:Dictionary=carver_saved.duplicate(true);unowned.erase("tier_heirlooms")
	check(carver_back.restore(unowned,missing) and not carver_back.auto_carve_on(),"the switch is off without the Heirloom")
	for wrong in ["true",1,1.0,{"on":true}]:
		var odd:Dictionary=carver_saved.duplicate(true);odd["auto_carve"]=wrong
		check(carver_back.restore(odd,missing) and not carver_back.auto_carve_on(),"a switch saved as %s loads off" % type_string(typeof(wrong)))
	# The throwing Heirloom's switch: the same rules.
	var thrower=World.create_prestige()
	check(not thrower.set_auto_throw(true) and not thrower.auto_throw_on(),"auto-throw refused without the Heirloom")
	check(thrower.set_auto_throw(false),"switching auto-throw off always works")
	preload("res://tests/component_fixture.gd").prestige(thrower,{"tier_heirlooms":{"fuse":3}})
	check(thrower.set_auto_throw(true) and thrower.auto_throw_on(),"auto-throw switches on once owned")
	check(thrower.tier_percent("throw")==130,"level 3 adds 30%% keg damage: %d" % thrower.tier_percent("throw"))
	var thrower_saved:Dictionary=thrower.encode()
	var thrower_back=World.create_prestige()
	check(thrower_back.restore(thrower_saved,missing) and thrower_back.auto_throw_on(),"auto-throw survives a reload")
	var older_throw:Dictionary=thrower_saved.duplicate(true);older_throw.erase("auto_throw")
	check(thrower_back.restore(older_throw,missing) and not thrower_back.auto_throw_on(),"an older save loads with auto-throw off")
	check(not World.create_prestige().encode().has("auto_throw"),"auto-throw is written only when on")
	_single_losses()
	for failure in failures:printerr(failure)
	print(JSON.stringify({"suite":"prestige_component","passed":failures.is_empty(),"failures":failures}))
	quit(0 if failures.is_empty() else 1)

# One of a thing is written in the singular in what a Reforge takes away.
func _single_losses()->void:
	var one:Dictionary={"stock":[1],"ores":[1],"mining_level":1,"crew_power":1}
	var first:String=preload("res://content/reforge.gd").RESET.levels[0]
	var context=Context.new(func(key,id):return (1 if id==first else 0) if key=="mining_level" else one.get(key,0))
	var text:String=World.create_prestige().losses(context)
	check(text.contains("1 bar or alloy,") and text.contains("1 Upgrade or Field kit level.") and not text.contains("1 bars"),"one bar and one level read singular: "+text)
	if preload("res://content/balance/automata.gd").levels_reset_on_reforge:
		check(text.contains("1 automaton upgrade level."),"one automaton level reads singular: "+text)
	var many:Dictionary={"stock":[2,3],"mining_level":2}
	var plural:String=World.create_prestige().losses(Context.new(func(key,_id):return many.get(key,0)))
	check(plural.contains("5 bars and alloys,") and plural.contains("Upgrade and Field kit levels."),"many read plural: "+plural)

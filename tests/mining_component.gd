extends SceneTree
const World=preload("res://simulation/world.gd")
const Context=preload("res://contracts/mining_context.gd")
const Content=preload("res://content/mine.gd")
var failures:Array[String]=[]
func check(ok:bool,label:String)->void:
	if not ok:failures.append(label)
func _initialize()->void:
	var owner=World.create_mining()
	check(owner.nodes().size()==Content.NODE_COUNT and owner.damage()==1 and owner.unlocked(),"standalone defaults")
	var before:Dictionary=owner.encode()
	check(not owner.pick_strike(Context.new(),0) and owner.encode()==before,"missing delivery disables held swing before counters mutate")
	check(not owner.strike(-1,1) and owner.strike(0,1) and owner.nodes()[0]==owner.node_health()-1,"raw rock damage and invalid index")
	var nodes:Array=owner.nodes();nodes[0]=0
	check(owner.nodes()[0]>0,"rock projection detached")
	check(owner.credit_ore(0,10)==10 and owner.credit_ore(1,4)==4,"ore credits")
	check(not owner.take_ores([[0,6],[0,5],[1,1]]) and owner.ores()[0]==10 and owner.ores()[1]==4,"whole cost set preflight including duplicates")
	check(owner.take_ores([[0,4],[1,3]]) and owner.ores()[0]==6 and owner.ores()[1]==1,"atomic ore debit")
	check(not owner.can_take_ores([[0,Content.LIMIT],[0,1]]),"cost sum overflow refuses")
	var facts:Dictionary={"ready":true,"player_level":30,"marks":1000,"stock":[]}
	var events:Array=[]
	var live=Context.new(func(key):return facts.get(key),func(_kind):return false,Callable(),func(kind,event):events.append([kind,event]),Callable(),Callable(),func(_amount):return false)
	check(not owner.unlock_automation(live) and not owner.automation_unlocked(),"refused Marks debit cannot unlock")
	var successful=Context.new(func(key):return facts.get(key),func(_kind):return false,Callable(),func(kind,event):events.append([kind,event]),Callable(),Callable(),func(_amount):return true)
	check(owner.unlock_automation(successful) and owner.set_auto(true),"automatic mining public actions")
	owner.reset_trial_nodes()
	check(owner.hit(successful,0,owner.node_health()) and events.size()==1 and events[0][0]=="rock" and events[0][1].ore==1,"immediate rock notification")
	var saved:Dictionary=owner.encode()
	var restored=World.create_mining()
	check(restored.restore(saved,successful) and restored.encode()==saved,"own flat save round trip")
	var crit:Dictionary=owner.crit()
	owner.reset_grid();owner.reset_damage(2);owner.reset_respawn();owner.reset_auto_ticks();owner.reset_transient_levels()
	check(owner.crit()==crit and owner.automation_unlocked() and owner.auto_enabled() and owner.damage()==2 and owner.floor_number()==1 and owner.ores().max()==0,"ordered reset keeps crit and automatic mining")
	var splash=World.create_mining()
	var splash_events:Array=[]
	var splash_context=Context.new(func(key):return true if key=="ready" else null,func(_kind):return false,Callable(),func(kind,event):splash_events.append([kind,event]);splash.configure_ore_percent(200))
	var splash_save:Dictionary=splash.encode();splash_save.damage=1000;splash_save.levels.sweep=1
	check(splash.restore(splash_save,splash_context) and splash.pick_strike(splash_context,0,[1]),"wide swing prepared through own restore")
	check(splash_events.size()==2 and splash_events[0][1].ore==1 and splash_events[1][1].ore==2,"per-hit callbacks change later payout immediately")
	var saturated=World.create_mining()
	saturated.credit_ore(0,Content.LIMIT)
	var full:Dictionary=saturated.encode()
	check(not saturated.strike(0,saturated.node_health()) and saturated.encode()==full,"ore saturation refuses before rock damage")
	var session=preload("res://domains/excavation_session.gd").new()
	var forge_stock:Array[int]=session.refinery.stock()
	forge_stock.fill(1000)
	for item in range(forge_stock.size()):session.refinery.add(item,1000)
	for key in ["xp","bastion","kegs","refinery"]:
		var provider:Variant=session.get(key)
		var stored:Array[int]=session.refinery.stock()
		var missing_before:Dictionary=session.mining.encode()
		session.set(key,null)
		check(session.buy("pickaxe")==0 and session.mining.encode()==missing_before,"missing effect producer disables purchase before payment: "+key)
		session.set(key,provider)
		check(session.refinery.stock()==stored,"missing producer leaves Forge stock intact: "+key)
	var farm=session.ventures.farm;session.ventures.farm=null
	check(not session.strike(0),"missing Farm suspends composed hit safely")
	session.ventures.farm=farm
	for failure in failures:printerr(failure)
	print(JSON.stringify({"suite":"mining_component","passed":failures.is_empty(),"failures":failures}))
	quit(0 if failures.is_empty() else 1)

extends SceneTree
const World=preload("res://simulation/world.gd")
const OreStock=preload("res://contracts/ore_stock.gd")
const Payment=preload("res://contracts/stock_payment.gd")
const Materials=preload("res://content/materials.gd")
const Progression=preload("res://content/balance/progression.gd")
const Content=preload("res://content/forge.gd")
class Ore:
	var stock:Array[int]=[]
	func _init()->void:
		stock.resize(Materials.BARS);stock.fill(0)
	func read()->Array[int]:return stock.duplicate()
	func take(costs:Array)->bool:
		for row in costs:
			if stock[row[0]]<row[1]:return false
		for row in costs:stock[row[0]]-=row[1]
		return true
var failures:Array[String]=[]
func check(ok:bool,label:String)->void:
	if not ok:failures.append(label)
func _initialize()->void:
	var owner=World.create_forge()
	var ore=Ore.new()
	ore.stock[0]=12;ore.stock[1]=8
	var initial:Dictionary=owner.encode()
	check(owner.unlocked() and owner.start(OreStock.new())==0 and owner.encode()==initial,"missing ore provider disables smelting")
	var refused=OreStock.new(ore.read,Payment.new(func(_costs):return true,func(_costs):return false))
	check(owner.start(refused)==0 and owner.encode()==initial and ore.stock[0]==12,"refused atomic debit leaves queue untouched")
	var port=OreStock.new(ore.read,Payment.new(func(_costs):return true,ore.take))
	check(owner.start(port)==3 and ore.stock[0]==2 and ore.stock[1]==3,"all tier costs paid before batch")
	check(owner.batch()[0]==2 and owner.batch()[1]==1 and owner.remaining()==Progression.refine_ticks,"whole batch scheduled")
	check(owner.start(port)==0,"one running batch")
	owner.add(0,1);owner.add(1,1)
	check(owner.make_alloy(0,1)==1 and owner.remaining()==Progression.refine_ticks,"alloys work during smelting")
	var saved:Dictionary=owner.encode()
	var restored=World.create_forge()
	check(restored.restore(saved) and restored.encode()==saved,"running batch round trip")
	check(owner.advance(Progression.refine_ticks) and owner.stock()[0]==2 and owner.stock()[1]==1 and owner.stock()[Materials.BARS]==1,"one-time completion")
	check(not owner.advance(-1) and owner.advance(0),"step acceptance preserved")
	var detached:Array=owner.stock();detached.clear()
	check(owner.stock().size()==Materials.ITEMS,"stock views detached")
	var bad:Dictionary=saved.duplicate(true);bad.stock[0]="01"
	var before:Dictionary=restored.encode()
	check(not restored.restore(bad) and restored.encode()==before,"invalid mandatory data does not mutate")
	bad=saved.duplicate(true);bad.remaining=0
	check(not restored.restore(bad),"running batch iff positive timer")
	bad=saved.duplicate(true);bad.remaining=9999999
	check(restored.restore(bad) and restored.remaining()==Progression.refine_ticks,"restore clamps against base timer")
	check(not owner.configure_cost(0) and not owner.configure_duration(0),"invalid effect configuration retained")
	var legacy=World.create_forge()
	check(legacy.restore_legacy("3","2",3,4) and legacy.stock()[0]==3 and legacy.batch()[0]==3,"legacy queued counts become one plus queue")
	check(not legacy.restore_legacy(str(Content.LIMIT),"0",3,1),"legacy strict pending capacity")
	check(not legacy.restore_legacy("3","1",3,0),"idle legacy requires empty queue")
	var huge=World.create_forge();ore.stock.fill(Content.LIMIT)
	check(huge.start(port)==Content.LIMIT and huge.batch().all(func(n):return n==Content.LIMIT/Progression.refine_cost),"return total saturates without clipping per-tier batch")
	check(huge.reforge_policy()=="reset","Reforge clears Forge")
	for failure in failures:printerr(failure)
	print(JSON.stringify({"suite":"forge_component","passed":failures.is_empty(),"failures":failures}))
	quit(0 if failures.is_empty() else 1)

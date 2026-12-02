extends SceneTree
const Market=preload("res://components/market/component.gd")
const Content=preload("res://content/market.gd")
const Context=preload("res://contracts/market_context.gd")
const Payment=preload("res://contracts/stock_payment.gd")
var failures: Array[String]=[]
var ores: Array=[3,10]
var scales: int=31
var gold_bonus: int=47
var tier_now: int=0
var debits: Array=[]
func check(ok: bool, what: String) -> void:
	if not ok: failures.append(what)
func query(key: String, tier: int) -> int:
	match key:
		"ore_count": return ores.size()
		"ore": return ores[tier]
		"scales": return scales
		"gold_bonus": return gold_bonus
		"mining_ready": return 1
		"deepest_tier": return tier_now
	return 0
func take(tier: int, amount: int) -> bool:
	if amount>ores[tier]: return false
	debits.append([tier,amount])
	ores[tier]-=amount
	return true
func _initialize() -> void:
	var owner=Market.new()
	var context=Context.new(query,take)
	check(owner.quote(context,0,100)==([3,4] as Array[int]),"two successive integer roundings remain distinct")
	var before:=owner.encode()
	check(owner.sell(Context.new(query),0,100)==0 and owner.encode()==before,"missing ore debit changes no owned Gold")
	check(owner.sell(Context.new(query,func(_tier,_amount):return false),0,100)==0 and owner.encode()==before,"refused ore debit changes no owned Gold")
	check(owner.sell(context,0,100)==4 and ores[0]==0 and owner.balance()==4,"sale pays only after atomic ore debit")
	var saturated=Market.new()
	saturated.restore({"gold":str(Content.GOLD_MAX-10)})
	ores=[10,10]
	scales=100
	gold_bonus=0
	check(saturated.quote(context,0,100)==([10,10] as Array[int]),"ore-room cap remains before bonuses")
	debits.clear()
	check(saturated.sell(context,-1,100)==10 and debits==[[0,10]] and ores==[0,10],"sell-all recalculates Gold room in tier order")
	var zero=Market.new()
	ores=[3,10]
	scales=-100
	check(zero.sell(context,0,100)==0 and ores[0]==0 and zero.balance()==0,"legacy zero-Gold offer still debits its quoted ore")
	var contract=Market.new()
	before=contract.encode()
	check(not contract.fill(Context.new()) and contract.encode()==before,"missing Mining and bars disable contract")
	var no=Payment.new(func(_costs):return true,func(_costs):return false)
	check(not contract.fill(Context.new(query,Callable(),no)) and contract.encode()==before,"refused bar debit cannot advance contract")
	var order: Array=[]
	var payment=Payment.new(func(_costs):return true,func(costs):
		order.append([costs,contract.state_view().contracts])
		tier_now=2
		return true)
	check(contract.fill(Context.new(query,Callable(),payment)) and order==[[[[0,2]],0]] and contract.state_view().contracts==1 and contract.state_view().wanted==1,"contract debit precedes count increment and live next-tier lookup")
	var saved:=contract.encode()
	var projected:=contract.state_view()
	projected.gear.whetstone=999
	saved.gear.sacks=999
	check(contract.gear_level("whetstone")==0 and contract.gear_level("sacks")==0,"saved maps/projections are detached")
	contract.restore({"contracts":7,"wanted":40,"gear":{"whetstone":100}})
	check(contract.state_view().contracts==1 and contract.state_view().wanted==1 and contract.gear_level("whetstone")==100 and contract.price("whetstone")==0,"coupled contract restore and grandfathered gear retained")
	var back=Market.new()
	back.restore(contract.encode())
	check(back.encode()==contract.encode(),"existing four-field section round-trips")
	check(Content.portion(9000000000000000000,100)==9000000000000000000,"huge portion uses overflow-safe original decomposition")
	var stable:=contract.encode()
	check(contract.advance(1200) and contract.advance(1200,true) and not contract.advance(-1) and contract.encode()==stable,"no independent production clock")
	check(contract.reforge_policy()=={"kept":[],"reset":["market"]} and contract.unlocked(true) and not contract.unlocked(),"original reset/access policy")
	var world=preload("res://simulation/world.gd")
	var partial=preload("res://domains/excavation_session.gd").new()
	preload("res://tests/component_fixture.gd").forge_fill(partial.refinery,50)
	partial.mining=null
	check(not partial.market.fill(partial) and partial.refinery.stock()[0]==50,"actual composition blocks contract without next-tier provider")
	for message in failures: printerr(message)
	print(JSON.stringify({"suite":"market_component","passed":failures.is_empty(),"failures":failures}))
	quit(0 if failures.is_empty() else 1)

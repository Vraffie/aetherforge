extends SceneTree
const World=preload("res://simulation/world.gd")
const Currency=preload("res://contracts/currency_port.gd")
const Balance=preload("res://content/balance/prestige.gd")
const Content=preload("res://content/bench.gd")
var failures:Array[String]=[]
func check(ok:bool,label:String)->void:
	if not ok:failures.append(label)
func _initialize()->void:
	var owner=World.create_bench()
	var before:Dictionary=owner.encode()
	check(not owner.buy("lessons",true,Currency.new()) and owner.encode()==before,"missing currency leaves Bench unchanged")
	var balance:Array[int]=[1000]
	var costs:Array=[]
	var money=Currency.new(func(_id):return balance[0],Callable(),func(id,amount):costs.append([id,amount]);balance[0]-=amount;return true)
	check(not owner.buy("lessons",false,money) and costs.is_empty(),"closed gate cannot spend")
	check(owner.buy("lessons",true,money) and owner.level("lessons")==1 and costs==[["temper",Balance.bench.lessons.base]],"successful purchase debits before ownership")
	var refusing=Currency.new(func(_id):return 1000,Callable(),func(_id,_amount):return false)
	check(not owner.buy("edge",true,refusing) and owner.level("edge")==0,"failed debit cannot grant upgrade")
	var levels:Dictionary=owner.levels();levels.clear()
	check(owner.level("lessons")==1,"public levels detached")
	owner.restore({"levels":{"clockwork":1,"breaker":20},"on":true,"floor":25,"wait":16,"since":"001"})
	check(owner.auto_level()==25 and owner.auto_floor()==25 and owner.auto_wait()==30 and owner.since()==1 and owner.level("breaker")==20,"legacy settings grandfathered levels wait rounding and permissive timestamp")
	owner.restore({"level":40})
	check(owner.auto_level()==40,"explicit optional target overrides fallback")
	check(owner.set_auto(true,20,5,100) and not owner.due(100,20) and owner.due(100+5*Content.MINUTE_TICKS,20),"automatic wait uses player level and simulation ticks")
	var saved:Dictionary=owner.encode()
	var restored=World.create_bench();restored.restore(saved)
	check(restored.encode()==saved,"own tolerant save round trip")
	restored.record_reforge(999)
	check(restored.since()==999 and restored.auto_on() and restored.levels()==owner.levels(),"Reforge restarts wait and keeps settings/upgrades")
	var no_clock=World.create_bench();no_clock.restore({"on":true})
	check(not no_clock.auto_on() and not no_clock.set_auto(true,20,5,0),"automatic Reforge requires Clockwork")
	check(owner.unlocked(true) and not owner.unlocked(false) and not owner.advance(100) and owner.reforge_policy()=="kept; restart automatic wait","unlock clock and retention surface")
	var session=preload("res://domains/excavation_session.gd").new();session.guardians=null
	check(not session.buy_bench("lessons"),"missing gate neighbour safely disables purchase")
	for failure in failures:printerr(failure)
	print(JSON.stringify({"suite":"bench_component","passed":failures.is_empty(),"failures":failures}))
	quit(0 if failures.is_empty() else 1)

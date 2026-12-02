extends SceneTree
const Ranks=preload("res://components/ranks/component.gd")
const Content=preload("res://content/ranks.gd")
const Frame=preload("res://contracts/rank_frame.gd")
const Payment=preload("res://contracts/job_costs.gd")
var failures: Array[String]=[]
func check(ok: bool, message: String) -> void:
	if not ok: failures.append(message)
func _initialize() -> void:
	var owner=Ranks.new()
	check(owner.actions()==(["venture_raise"] as Array[String]),"existing action only")
	var initial:=owner.encode()
	check(owner.advance(1200) and owner.advance(1200,true) and not owner.advance(-1) and owner.encode()==initial,"independent clocks create no upgrades")
	var facts:=Frame.make({"collections":true,"supplies":true,"exploration":true},{"fish":2},["breaker"],{"breaker":"Breaker"})
	check(owner.unlocked(facts,"collections") and not owner.unlocked({},"collections"),"existing screen facts and missing-neighbor gate")
	check(not owner.raise("statue_miner",facts) and owner.encode()==initial,"missing payment tie leaves rank unchanged")
	var yes:=func(_costs):return true
	var no:=func(_costs):return false
	check(not owner.raise("statue_miner",facts,Payment.new(yes,no)) and owner.encode()==initial,"refused debit cannot grant rank")
	var paid: Array=[]
	var events: Array=[]
	var payment=Payment.new(yes,func(costs):paid.append(costs); return true)
	var listener: Callable=func():events.append(owner.level("statue_miner"))
	owner.effects_changed.connect(listener)
	check(owner.raise("statue_miner",facts,payment) and paid==[{"ore":150}] and events==[1] and owner.effects().damage==2,"payment precedes level increment and synchronous effect notification")
	owner.effects_changed.disconnect(listener)
	check(owner.price(Content.rank("statue_miner"))=={"ore":300},"original linear price")
	check(owner.missing({},Content.rank("tribute_tide"))=="Needs 1 levels of fish (0).","original prerequisite text and missing group facts")
	check(owner.missing({},Content.rank("monument_gate"))=="Needs 10 statue levels (1).","original section prerequisite text")
	check(owner.missing({},Content.rank("tune_breaker"))=="Needs the breaker shell." and owner.missing(facts,Content.rank("tune_breaker"))=="","shell facts are independent of Swarm")
	var encoded:=owner.encode()
	var projected:=owner.levels_view()
	projected.statue_miner=999
	var effect:=owner.effects()
	effect.damage=999
	check(owner.encode()==encoded and owner.effects().damage==2,"state and effects are detached")
	var restored=Ranks.new()
	restored.restore(encoded)
	check(restored.encode()==encoded,"numeric saved map round-trip")
	restored.restore({"statue_porter":100,"statue_miner":-1,"unknown":5})
	check(restored.level("statue_miner")==1 and restored.level("statue_porter")==100 and not restored.can_raise("statue_porter",facts,payment),"merge restore preserves valid existing and grandfathered levels")
	var missing=Payment.new()
	check(not missing.pay({"ore":1}),"missing resource callback never succeeds")
	check(owner.reforge_policy()=={"kept":["ventures.ranks"],"reset":[]},"all permanent ranks retained")
	for message in failures: printerr(message)
	print(JSON.stringify({"suite":"ranks_component","passed":failures.is_empty(),"failures":failures}))
	quit(0 if failures.is_empty() else 1)

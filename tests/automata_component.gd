extends SceneTree
const World=preload("res://simulation/world.gd")
const Content=preload("res://content/automata.gd")
var failures:Array[String]=[]
func check(ok:bool,label:String)->void:
	if not ok:failures.append(label)
func _initialize()->void:
	var owner=World.create_automata()
	check(not owner.unlocked() and owner.unlocked(2,0) and owner.unlocked(0,1) and owner.count()==0 and owner.buy_automaton(),"standalone free first unit")
	owner.credit_cogs(Content.LIMIT)
	owner.credit_cogs(100)
	check(owner.cogs()==Content.LIMIT,"saturating Cog credits")
	check(owner.buy_upgrade("power") and owner.power()==1 and owner.buy_shell("hauler") and owner.wear(0,"hauler"),"own purchases and shell")
	var nodes:Array[float]=[];nodes.resize(20);nodes.fill(10.0)
	owner.prepare_floor(1)
	check(owner.work(0,nodes,77,20,1)==-1,"travel precedes strike")
	var rng:int=owner.target_state()
	var saved:Dictionary=owner.encode()
	var absent:Array[float]=[]
	check(owner.work(0,absent,77,20,1)==-1 and owner.encode()==saved,"missing mining provider preserves state")
	owner.record_hits(99,[])
	check(owner.swings()==0,"missing unit cannot record a hit")
	var restored=World.create_automata()
	check(restored.restore(saved,30,20) and restored.encode()==saved,"movement and ownership round trip")
	for tick in range(200):
		check(owner.work(0,nodes,77,20,1)==restored.work(0,nodes,77,20,1),"same restored route timeline")
	check(owner.encode()==restored.encode(),"restored continuation identical")
	owner.record_hits(0,[])
	check(owner.swings()==1 and owner.targets()==[[]],"empty hit still counts a swing")
	var detached:Array=owner.routes();detached.clear()
	check(not owner.routes().is_empty(),"route views detached")
	owner.reset_work()
	check(owner.target_state()==rng and owner.targets().is_empty(),"floor reset keeps random stream")
	owner.advance_clock(3,20)
	check(owner.ticks()==3,"global display clock")
	var before:Dictionary=owner.encode()
	var invalid:Dictionary=before.duplicate(true);invalid.shells=["unknown"]
	check(not owner.restore(invalid,30,20) and owner.encode()==before,"mandatory validation before mutation")
	invalid=before.duplicate(true);invalid.work={"floor":999}
	check(owner.restore(invalid,30,20) and owner.encode()==before,"bad optional work preserves owned stock")
	invalid=before.duplicate(true);invalid.count=5;invalid.worn=["hauler","","","",""];invalid.power=20
	check(owner.restore(invalid,30,20) and owner.count()==5 and owner.power()==20,"grandfathered ownership retained")
	owner.reset_levels()
	check(owner.power()==0 and owner.count()==5 and owner.shells()==["hauler"],"balance-selected reset affects only upgrade levels")
	for failure in failures:printerr(failure)
	print(JSON.stringify({"suite":"automata_component","passed":failures.is_empty(),"failures":failures}))
	quit(0 if failures.is_empty() else 1)

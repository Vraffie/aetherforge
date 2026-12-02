extends SceneTree
const World=preload("res://simulation/world.gd")
const Session=preload("res://domains/excavation_session.gd")
const FarmContent=preload("res://content/farm.gd")
class PhaseSession extends "res://domains/excavation_session.gd":
	var calls:Array=[]
	func _world_early()->void:calls.append("early")
	func _world_late()->void:calls.append("late")
class PhaseProvider extends RefCounted:
	var tag:String
	var calls:Array
	func _init(name:String,output:Array)->void:tag=name;calls=output
	func effect(id:String)->int:return 1 if id=="haste" else 0
	func fight()->int:return 1
	func advance_tick(_source,fought:Variant=null)->int:
		calls.append(tag+":"+str(fought) if fought!=null else tag)
		return -1
class Provider extends RefCounted:
	signal effects_changed
	var tag:String
	var calls:Array
	var values:Dictionary
	func _init(name:String,output:Array,data:Dictionary={})->void:tag=name;calls=output;values=data
	func effects()->Dictionary:calls.append(tag+".effects");return values.duplicate()
	func permanent_ore()->int:calls.append(tag+".permanent");return 7
	func effect(_id:String)->int:return 13
	func running_bonus(_id:String)->int:return 11
	func bonus(_id:String)->int:return 2
	func event(_source,_event)->void:calls.append(tag+".event")
	func refresh()->void:calls.append(tag+".refresh")
	func restore(_saved:Variant)->void:calls.append(tag+".restore")
	func encode()->Dictionary:return {"source":tag}
var failures:Array[String]=[]
func check(ok:bool,label:String)->void:
	if not ok:failures.append(label)
func _initialize()->void:
	var phase=PhaseSession.new()
	phase.guardians=PhaseProvider.new("guardian",phase.calls)
	phase.ventures.jobs=PhaseProvider.new("jobs",phase.calls)
	phase.ventures.goals=PhaseProvider.new("goals",phase.calls)
	phase.ventures.farm=PhaseProvider.new("farm",phase.calls)
	check(phase.advance(1),"one fixed tick accepted")
	check(phase.calls==["early","early","jobs","guardian","late","late","goals","farm:true"],"haste keeps exact early/jobs/guardian/late/goals/farm order")
	check(phase.clock.total()==1,"haste does not double simulation clock")
	phase.calls.clear()
	check(not phase.advance(-1) and not phase.advance(1201) and phase.clock.total()==1 and phase.calls.is_empty(),"invalid tick budget mutates nothing")
	var source=Session.new()
	var calls:Array=[]
	var v=source.ventures
	v.attach_finds(Provider.new("finds",calls,{"ore":10,"damage":5}))
	v.attach_ranks(Provider.new("ranks",calls,{"ore":3}))
	v.attach_farm(Provider.new("farm",calls))
	v.attach_jobs(Provider.new("jobs",calls))
	v.attach_goals(Provider.new("goals",calls))
	v.provider_changed()
	check(v.bonus("ore")==22 and v.bonus("damage")==18,"cached permanent totals plus separate running/goals effects")
	check(v.temporary_ore()==mini(FarmContent.TEMPORARY_ORE_CAP,24),"spell and meal effects share original cap")
	calls.clear();v.event(source,"rock")
	check(calls==["goals.event","finds.event"],"goal event precedes seeded collectible event")
	var held=source.prestige;source.prestige=null;calls.clear();v.event(source,"rock")
	check(calls.is_empty(),"missing seed provider disables event before progress changes")
	source.prestige=held
	calls.clear();v.restore({"wallet":{},"ranks":{},"jobs":{},"farm":{},"goals":{}})
	check(calls==["finds.restore","ranks.restore","jobs.restore","farm.restore","finds.effects","ranks.effects","farm.permanent","farm.permanent","goals.restore"],"aggregate restore preserves effects-before-goals timing")
	var saved:Dictionary=v.encode()
	check(saved.jobs=={"source":"jobs"} and saved.goals=={"source":"goals"} and saved.farm=={"source":"farm"},"aggregate encoding uses public provider codecs")
	v.attach_jobs(null);v.attach_farm(null);v.attach_goals(null);v.attach_ranks(null);v.attach_finds(null)
	v.provider_changed()
	check(v.bonus("ore")==0 and v.temporary_ore()==0,"missing optional effect providers contribute nothing")
	check(v.encode().jobs.is_empty() and not v.screen_open(source,"cultivation"),"missing ties refuse safely")
	var ready=Session.new()
	var costs=World.job_costs(ready)
	for pair in [["mining",{"ore":1}],["refinery",{"bar0":1}],["ventures",{"fuel":1}]]:
		var held_provider=ready.get(pair[0])
		ready.set(pair[0],null)
		check(not costs.can_pay(pair[1]) and not costs.pay(pair[1]),"already-bound cost port keeps provider preflight: "+pair[0])
		ready.set(pair[0],held_provider)

	for message in failures:printerr(message)
	print(JSON.stringify({"suite":"component_composition","passed":failures.is_empty(),"failures":failures}))
	quit(0 if failures.is_empty() else 1)

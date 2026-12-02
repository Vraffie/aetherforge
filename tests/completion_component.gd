extends SceneTree
const World=preload("res://simulation/world.gd")
const Content=preload("res://content/completion.gd")
var failures:Array[String]=[]
func check(ok:bool,label:String)->void:
	if not ok:failures.append(label)
func _initialize()->void:
	var owner=World.create_completion()
	var empty:Array=owner.areas()
	check(empty.size()==17 and empty.all(func(a):return a.done==0 and a.of>0),"standalone projection with absent neighbors")
	var facts:Dictionary={"best_floor":999,"guardians":-2,"heirlooms":{"lesson":999},"finds":{"unknown":999},"goals":{"passed":1,"steps":{},"feats":1,"honours":0}}
	var before:Dictionary=facts.duplicate(true)
	var areas:Array=owner.areas(facts)
	check(facts==before and areas[0].done==areas[0].of and areas[1].done==0,"clamp without mutating supplied facts")
	areas[0].done=0
	check(owner.areas(facts)[0].done==areas[0].of,"detached derived results")
	check(Content.tenths([{ "done":1,"of":1},{"done":999,"of":1000}])==999,"equal-area integer rounding")
	check(Content.tenths_of(29,30)==966 and Content.text(1000)=="100%","legacy precision and formatting")
	check(owner.restore(null) and owner.restore({"ignored":1}) and owner.encode().is_empty() and owner.reforge_policy()=="derived-from-kept","stateless save and Reforge boundary")
	var session=preload("res://domains/excavation_session.gd").new()
	var snapshot:Dictionary=World.completion_facts(session)
	snapshot.workshop.clear()
	check(session.mining.levels().size()>0,"composition facts detached from providers")
	for key in ["mining","stats","guardians","research","skills","automata","lodes","bastion","prestige","bench","ventures"]:
		var held=session.get(key)
		session.set(key,null)
		check(World.completion_areas(session).size()==17,"missing projection provider: "+key)
		session.set(key,held)
	for message in failures:printerr(message)
	print(JSON.stringify({"suite":"completion_component","passed":failures.is_empty(),"failures":failures}))
	quit(0 if failures.is_empty() else 1)

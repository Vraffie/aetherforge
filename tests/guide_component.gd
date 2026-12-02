extends SceneTree
const World=preload("res://simulation/world.gd")
const Content=preload("res://content/guide.gd")
const Frame=preload("res://contracts/guide_frame.gd")
var failures:Array[String]=[]
func check(ok:bool,label:String)->void:
	if not ok:failures.append(label)
func _initialize()->void:
	var owner=World.create_guide_owner()
	check(owner.step()==Content.ORE and not owner.paused() and owner.unlocked(),"fresh guide")
	check(not owner.update({}) and not owner.finish(),"missing producers unmet; cannot finish early")
	var complete:Dictionary=Frame.make(60,1,1,2,1,1,10,true,true)
	check(owner.set_paused(true) and owner.set_paused(true),"pause always accepted")
	check(not owner.update(complete) and owner.step()==Content.ORE,"paused progress retained")
	check(owner.set_paused(false) and owner.update(complete) and owner.step()==Content.PREVIEW,"all achieved objectives advance synchronously")
	check(not owner.update(complete),"preview waits for explicit finish")
	owner.set_paused(true)
	check(owner.finish() and owner.step()==Content.DONE and owner.paused() and not owner.finish(),"finish only preview without changing pause")
	owner.restore({"step":Content.PICK,"paused":false})
	for bad in [null,{}, {"step":999,"paused":false},{"step":1.5,"paused":false},{"step":true,"paused":false},{"step":2,"paused":1}]:
		owner.restore(bad)
		check(owner.step()==Content.PICK and owner.paused(),"bad restore pauses without losing step")
	owner.restore({"step":6.0,"paused":false})
	check(owner.step()==Content.DRILL and not owner.paused(),"whole float saved step")
	check(owner.destination({})=="Bastion" and owner.destination({"marks":10})=="Excavation","destination uses observed means")
	check(owner.instruction({}).contains("0/10") and owner.instruction({"automation":true}).contains("Switch on"),"instructions observe current facts")
	var copy:Dictionary=owner.encode();copy.step=0
	check(owner.step()==Content.DRILL,"detached save view")
	var restored=World.create_guide_owner();restored.restore(owner.encode())
	check(restored.encode()==owner.encode() and restored.reforge_policy()=="kept" and not restored.advance(99999),"round trip; no independent clock")
	for step in range(Content.PREVIEW):
		owner.restore({"step":step,"paused":false})
		check(not owner.update({}),"missing producer does not complete step "+str(step))
	for failure in failures:printerr(failure)
	print(JSON.stringify({"suite":"guide_component","passed":failures.is_empty(),"failures":failures}))
	quit(0 if failures.is_empty() else 1)

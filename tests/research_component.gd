extends SceneTree
const Research=preload("res://components/research/component.gd")
const Content=preload("res://content/research.gd")
const Context=preload("res://contracts/research_context.gd")
var failures: Array[String]=[]
var epoch: int=0
func check(ok: bool, what: String) -> void:
	if not ok: failures.append(what)
func _initialize() -> void:
	var owner=Research.new()
	var before:=owner.encode()
	check(not owner.start(Context.new(),"survey") and owner.encode()==before,"missing epoch/gate/payment cannot enqueue")
	var no=Context.new(func(_id):return true,func():return epoch,func(_bars,_marks):return true,func(_bars,_marks):return false)
	check(not owner.start(no,"survey") and owner.encode()==before,"refused debit cannot enqueue")
	var paid: Array=[]
	var payment: Callable=func(bars,marks):
		paid.append([bars,marks,owner.state_view().queue.size()])
		epoch=2
		return true
	var yes=Context.new(func(_id):return true,func():return epoch,func(_bars,_marks):return true,payment)
	check(owner.start(yes,"survey") and paid==[[{0:20},0,0]] and owner.state_view().queue[0].paid==2,"payment precedes enqueue and live epoch capture")
	check(owner.start(yes,"tips") and not owner.start(yes,"atlas"),"queued prerequisites count in order")
	var snapshot:=owner.state_view()
	snapshot.queue[0].paid=99
	var encoded:=owner.encode()
	encoded.done.append("atlas")
	encoded.queue[0][1]="99"
	check(owner.state_view().queue[0].paid==2 and owner.state_view().done.is_empty(),"views and saved maps are detached")
	var cancel=Research.new()
	cancel.restore({"done":["flues"],"queue":[["survey","0"],["shift","0"],["lamps","0"]],"progress":99},0)
	epoch=0
	before=cancel.encode()
	var checks: Array=[]
	var refusing=Context.new(Callable(),func():return epoch,Callable(),Callable(),func(bars,_marks):checks.append(cancel.state_view().progress);return not bars.has(4),func(_bars,_marks):pass)
	check(cancel.cancel(refusing,"survey")==0 and cancel.encode()==before and checks==[99,99,99],"all refunds preflight before progress reset or any queue mutation")
	check(cancel.cancel(Context.new(),"survey")==0 and cancel.encode()==before,"unknown epoch cannot discard refund entitlement")
	var refunds: Array=[]
	var refunder=Context.new(Callable(),func():return epoch,Callable(),Callable(),func(_bars,_marks):return true,func(bars,marks):refunds.append([bars.keys()[0],marks,cancel.state_view().queue.size(),cancel.state_view().progress]))
	check(cancel.cancel(refunder,"survey")==3 and refunds==[[4,30,3,0],[1,10,2,0],[0,0,1,0]] and cancel.state_view().queue.is_empty(),"reverse project refunds precede individual removals, with progress cleared first")
	check(cancel.cancel(refunder,"survey")==0,"refund cannot repeat")
	var prior=Research.new()
	prior.restore(before,0)
	epoch=1
	check(prior.cancel(Context.new(Callable(),func():return epoch),"survey")==3,"post-Reforge cancellation needs no old material providers")
	var working=Research.new()
	working.restore({"queue":[["survey","0"],["tips","0"]],"progress":Content.ticks_for("survey")-1},0)
	check(working.advance_tick()=="survey" and working.state_view().progress==0 and working.state_view().queue[0].id=="tips" and working.bonus("ore")==10,"one completion per tick returns ID and exposes bonus immediately")
	var restored=Research.new()
	restored.restore(working.encode(),0)
	check(restored.encode()==working.encode(),"same three saved fields round-trip")
	var long_queue: Array=[]
	for project in Content.PROJECTS: long_queue.append([project.id,"0"])
	var grand=Research.new()
	grand.restore({"queue":long_queue,"progress":999999999},0)
	check(grand.state_view().queue.size()==Content.PROJECTS.size() and grand.ticks_left()==1,"paid queue above purchase cap retained; only timer retuned")
	var ordered=Research.new()
	ordered.restore({"queue":[["survey","0"]]},0)
	ordered.restore({"done":["tips"]},0)
	check(ordered.state_view().done==["tips"],"legacy done restore still recognizes prerequisites in an existing live queue")
	check(working.advance(1,true) and not working.advance(-1) and working.reforge_policy()=={"kept":["research"],"reset":[]},"standalone clock and retention")
	var world=preload("res://simulation/world.gd")
	var partial=preload("res://domains/excavation_session.gd").new()
	preload("res://tests/component_fixture.gd").guardians(partial.guardians,{"beaten":10})
	preload("res://tests/component_fixture.gd").forge_fill(partial.refinery,1000)
	var bastion=partial.bastion
	partial.bastion=null
	var tied=world.create_research()
	tied.restore({"done":["survey"]},0)
	var kept: Dictionary=tied.encode()
	check(not tied.start(partial,"shift") and partial.refinery.stock()[1]==1000 and tied.encode()==kept,"missing Marks provider prevents all bar debits")
	var free_marks=world.create_research()
	check(free_marks.start(partial,"survey") and partial.refinery.stock()[0]==980,"zero-Marks project needs only its actual price providers")
	var forge=partial.refinery
	partial.refinery=null
	kept=free_marks.encode()
	check(free_marks.cancel(partial,"survey")==0 and free_marks.encode()==kept,"missing Forge preserves current-epoch queue")
	preload("res://tests/component_fixture.gd").prestige(partial.prestige,{"reforges":1})
	check(free_marks.cancel(partial,"survey")==1,"actual old-epoch cancellation succeeds without Forge")
	partial.bastion=bastion
	partial.refinery=forge
	preload("res://tests/component_fixture.gd").bastion(partial.bastion,{"marks":Content.LIMIT-2})
	preload("res://tests/component_fixture.gd").forge_stock(partial.refinery,1,Content.LIMIT-1)
	world.research_refund(partial,{1:30},10)
	check(partial.refinery.stock()[1]==Content.LIMIT and partial.bastion.marks()==Content.LIMIT,"legacy large refund saturation preserved")
	for message in failures: printerr(message)
	print(JSON.stringify({"suite":"research_component","passed":failures.is_empty(),"failures":failures}))
	quit(0 if failures.is_empty() else 1)

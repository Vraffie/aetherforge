extends SceneTree
const Goals=preload("res://components/goals/component.gd")
const Content=preload("res://content/goals.gd")
const Frame=preload("res://contracts/goals_frame.gd")
const Currency=preload("res://contracts/currency_port.gd")
var failures: Array[String]=[]
func check(ok: bool, message: String) -> void:
	if not ok: failures.append(message)
func _initialize() -> void:
	var owner=Goals.new()
	var initial: Dictionary=owner.encode()
	check(not owner.start_trial({"best_floor":30},Content.TRIALS[0].id) and owner.encode()==initial,"missing reset capability cannot start trial")
	owner.bind_trial_reset(func():return false)
	check(not owner.start_trial({"best_floor":30},Content.TRIALS[0].id) and owner.encode()==initial,"refusing reset leaves no run")
	var order: Array=[]
	owner.bind_trial_reset(func():order.append(owner.state_view().run.id);return true)
	check(owner.start_trial({"best_floor":30},Content.TRIALS[0].id) and order==[Content.TRIALS[0].id],"trial is installed before reset as before")
	check(owner.forbids("damage") and owner.restrict(100)==50,"original trial restriction")
	var running:=owner.encode()
	var view:=owner.state_view()
	view.run.rocks=999
	view.passed.append("unknown")
	var encoded:=owner.encode()
	encoded.run.left=0
	check(owner.encode()==running,"views and serialization do not expose state")
	check(owner.advance(1,Frame.clock(0,30,{}),true) and owner.state_view().run.left==running.run.left-1,"away time uses same trial clock")
	check(not owner.advance(-1),"negative time rejected")
	for i in range(Content.TRIALS[0].rocks): owner.event(Frame.clock(0,30,{}),"rock")
	check(owner.state_view().run.is_empty() and owner.state_view().passed==[Content.TRIALS[0].id] and owner.bonus("sharp")==2,"trial passes independently of a Session")
	var effects: Array=[]
	var notes: Array=[]
	var grants: Array=[]
	var accepting=Currency.new(Callable(),func(id,amount):grants.append([id,amount]);return true)
	var paid=Goals.new(accepting,func(words):notes.append(words))
	var effect_listener: Callable=func():effects.append(paid.bonus("damage"))
	paid.effects_changed.connect(effect_listener)
	var facts: Dictionary={"metrics":{"rocks":1000,"guardians":6}}
	check(paid.claim(facts,"task:task_quarry") and grants==[["shards",1]] and paid.measure(facts,"tasks")==1,"successful task pays and advances its own count")
	check(paid.claim(facts,"mastery:mastery_gates") and effects==[4],"effects update synchronously after mastery claim")
	var no=Currency.new(Callable(),func(_id,_amount):return false)
	for missing in [null,no]:
		var refused=Goals.new(missing,func(words):notes.append(words))
		refused.event(Frame.clock(0,30,{}),"contract")
		for i in range(Content.EVENTS[0].target): refused.event(Frame.clock(0,30,{}),Content.EVENTS[0].source)
		var before:=refused.encode()
		var notes_before:=notes.duplicate()
		for key in ["task:task_quarry","event:"+Content.EVENTS[0].id,"feat:feat_gate"]:
			check(not refused.claim(facts,key) and refused.encode()==before and notes==notes_before,"missing/refused grant rolls back exact claim state without a note: "+key)
	var reloaded=Goals.new()
	var saved:=paid.encode()
	reloaded.restore(saved)
	check(reloaded.encode()==saved,"existing nested section round-trips")
	reloaded.restore({"steps":{"mastery_gates":1000},"passed":["unknown"],"runs":[3]})
	check(reloaded.state_view().steps.mastery_gates==1000 and reloaded.state_view().passed.is_empty(),"tolerant merge restore keeps grandfathered mastery")
	owner.start_trial({"best_floor":30},Content.TRIALS[1].id)
	owner.record_reforge({"reforges":1,"deepest":20,"current_level":30,"ticks":100,"bench_since":0},16)
	check(owner.state_view().run.is_empty() and owner.bonus("sharp")==2 and "ended by Reforge" in owner.state_view().runs[-2],"Reforge ends trial and retains rewards")
	var last: Dictionary={"run":1,"tier":1,"cleared":2,"marks":3,"reason":"retired"}
	var count_before: int=owner.state_view().runs.size()
	owner.advance(3,Frame.clock(0,30,last))
	check(owner.state_view().runs.size()==count_before+1,"Bastion summary recorded once")
	last.run=2
	check(owner.state_view().logged_run==1,"summary facts are detached")
	check(owner.reforge_policy()=={"kept":["ventures.goals"],"reset":["ventures.goals.run"]},"original retention policy")
	check(owner.unlocked(true) and not owner.unlocked() and owner.actions()==(["trial_start","trial_stop","goal_claim"] as Array[String]),"existing access facts and action IDs")
	owner.bind_trial_reset(Callable())
	paid.effects_changed.disconnect(effect_listener)
	for message in failures: printerr(message)
	print(JSON.stringify({"suite":"goals_component","passed":failures.is_empty(),"failures":failures}))
	quit(0 if failures.is_empty() else 1)

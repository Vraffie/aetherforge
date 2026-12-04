extends SceneTree
const World=preload("res://simulation/world.gd")
const Context=preload("res://contracts/save_context.gd")
const Envelope=preload("res://content/save_envelope.gd")
var failures:Array[String]=[]
func check(ok:bool,label:String)->void:
	if not ok:failures.append(label)
func _initialize()->void:
	var owner=World.create_persistence()
	check(owner.unlocked() and owner.reforge_policy()=="kept","independent persistence policy")
	var state:Dictionary={"ticks":0,"away":0,"limit":60,"away_on":false}
	var marker:RefCounted=RefCounted.new()
	var ports:Dictionary={
		"snapshot":func(timestamp):return {"version":7,"saved_at":str(timestamp),"token":"sample"},
		"restore":func(saved):return {"version":7,"saved_at":int(saved.saved_at),"payload":marker},
		"restore_clock":func(_record,total,away):state.ticks=total;state.away=away;return true,
		"record_ticks":func(_record):return state.ticks,
		"clock":func():return {"ready":true,"ticks":state.ticks,"away":state.away,"limit":state.limit,"percent":75},
		"away":func(on):state.away_on=on,
		"advance":func(ticks):state.ticks+=ticks,
		"credit_away":func(ticks):state.away+=ticks,
		"copy":owner.copy_file,"move":owner.move_file}
	var ctx=Context.new(ports)
	var raw:String=owner.encode(ctx,100)
	check(owner.decode(ctx,raw).payload==marker,"opaque standalone record passthrough without Session")
	var loaded:Dictionary=owner.decode_file(ctx,Envelope.pack(raw,3,50,20))
	check(loaded.payload==marker and loaded.revision==3 and state.ticks==50 and state.away==20,"clock restoration through supplied capability only")
	var job:Dictionary=owner.start_catch_up(ctx,100,200)
	check(job.seconds==45 and job.ticks==900 and job.away==100 and job.counted==60 and job.percent==75 and state.away_on and owner.accounted_until()==200,"initial offline cap and consumed UTC cursor")
	state.limit=600
	owner.step_catch_up(ctx,job,137)
	check(job.left==763 and state.ticks==187 and state.away==20,"partial catch-up does not credit away yet")
	while not owner.step_catch_up(ctx,job,137):pass
	check(state.ticks==950 and state.away==920 and not state.away_on,"budget stays fixed and away credits only at completion")
	owner.step_catch_up(ctx,job,600)
	check(state.away==920 and owner.catch_up(ctx,100,200)==0,"completion and cursor idempotence")
	var meta:Dictionary=owner.metadata()
	var restored=World.create_persistence()
	check(restored.restore_metadata(meta) and restored.metadata()==meta,"own metadata round trip")
	check(not restored.restore_metadata({"revision":"001","accounted_until":"0"}) and restored.metadata()==meta,"malformed metadata atomic refusal")
	check(restored.restore_metadata(null),"optional missing metadata")
	var absent=Context.new()
	check(not absent.ready() and owner.start_catch_up(absent,100,999).done and owner.metadata()==meta,"missing capabilities cannot consume time budget")
	check(not owner.save_slot(absent,"user://persistence_missing.json",999) and not FileAccess.file_exists("user://persistence_missing.json"),"missing capabilities cannot write")
	check(owner.decode(absent,raw).is_empty(),"standalone absent restore provider refuses")
	var path:String="user://persistence_component.json"
	check(owner.save_slot(ctx,path,201) and owner.read_valid(ctx,path).payload==marker,"standalone IO round trip with stand-in codec")
	var before_revision:int=owner.revision()
	check(not owner.save_slot(ctx,"user://absent-directory/persistence.json",300) and owner.accounted_until()==300 and owner.revision()==before_revision,"failed write consumes cursor but not revision as before")
	for suffix in ["",".tmp",".bak"]:
		if FileAccess.file_exists(path+suffix):DirAccess.remove_absolute(path+suffix)
	var session=preload("res://domains/excavation_session.gd").new()
	var codec=preload("res://persistence/excavation_save.gd").new()
	for key in ["clock","prestige","research","ventures","mining","refinery","bastion"]:
		var held=session.get(key);session.set(key,null)
		check(not codec.save_slot(path,session,900) and codec.accounted_until()==0,"missing live provider refuses before write/cursor: "+key)
		check(codec.start_catch_up(session,100,900).done and codec.accounted_until()==0,"missing live provider refuses catch-up: "+key)
		session.set(key,held)
	for message in failures:printerr(message)
	print(JSON.stringify({"suite":"persistence_component","passed":failures.is_empty(),"failures":failures}))
	quit(0 if failures.is_empty() else 1)

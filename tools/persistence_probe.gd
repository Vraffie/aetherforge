extends RefCounted
const Save=preload("res://persistence/excavation_save.gd")
const Envelope=preload("res://persistence/save_envelope.gd")
class NoCopy extends "res://persistence/excavation_save.gd":
	func copy_file(from:String,to:String)->bool:return false if to.contains(".bak2") else super(from,to)
static func put(path:String,raw:String)->void:
	var file=FileAccess.open(path,FileAccess.WRITE);file.store_string(raw);file.close()
static func summary(codec,slot:String,label:String,result:Dictionary={})->Dictionary:
	var files:Array=[]
	for name in DirAccess.get_files_at("user://"):
		if name.begins_with("component_persistence_probe"):
			files.append({"name":name.trim_prefix("component_persistence_probe"),"sha":FileAccess.get_file_as_string("user://"+name).sha256_text()})
	var payload:Dictionary=result.duplicate()
	if payload.has("loaded"):
		var loaded:Dictionary=payload.loaded.duplicate()
		if loaded.has("session"):
			loaded["state"]=codec.encode(loaded.session,100).sha256_text()
			loaded.erase("session")
		payload.loaded=loaded
	return {"label":label,"revision":codec.revision(),"until":codec.accounted_until(),"files":files,"result":payload}
static func trace(initial:String,mode:String)->Array:
	var slot:String="user://component_persistence_probe.json"
	for name in DirAccess.get_files_at("user://"):
		if name.begins_with("component_persistence_probe"):DirAccess.remove_absolute("user://"+name)
	var codec=NoCopy.new() if mode=="failed-copy" else Save.new()
	var loaded:Dictionary=codec.decode_file(initial)
	if loaded.is_empty():return [{"refused":true}]
	var session=loaded.session
	var out:Array=[]
	for n in range(1,8):
		session.clock.restore_counts(n*12000,0)
		session.bastion.give_marks(1)
		var ok:bool=codec.save_slot(slot,session,100+n)
		out.append(summary(codec,slot,"save-%d"%n,{"ok":ok}))
	if mode=="broken":put(slot,"broken save")
	if mode=="newer":
		var wrapped:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(slot))
		wrapped.content=Envelope.CONTENT+1
		wrapped.checksum=Envelope._checksum(wrapped.content,wrapped.revision,wrapped.sim_ticks,wrapped.offline_ticks,wrapped.state)
		put(slot,JSON.stringify(wrapped))
	if mode.begins_with("run-"):
		session.start_run()
		var state:Dictionary=JSON.parse_string(codec.encode(session,107))
		state.bastion_runtime.run.rules="future-invalid"
		put(slot,Envelope.pack(JSON.stringify(state),8,session.clock.total(),session.clock.away()))
	var opened:Dictionary=codec.open_slots(slot,[],900)
	out.append(summary(codec,slot,"opened",opened))
	if opened.has("recovery"):
		var recovered:Dictionary=codec.recover(slot,opened.recovery,mode=="run-backup",901)
		out.append(summary(codec,slot,"recovered",recovered))
	if mode=="failed-path":
		var blocked:String="user://component_persistence_probe_blocked"
		DirAccess.make_dir_recursive_absolute(blocked)
		out.append(summary(codec,slot,"failed-path",{"ok":codec.save_slot(blocked+"/absent/file.json",session,2000)}))
		DirAccess.remove_absolute(blocked)
	for name in DirAccess.get_files_at("user://"):
		if name.begins_with("component_persistence_probe"):DirAccess.remove_absolute("user://"+name)
	return out

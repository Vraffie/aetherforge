extends RefCounted
const Session=preload("res://domains/excavation_session.gd")
const Save=preload("res://persistence/excavation_save.gd")
const Envelope=preload("res://persistence/save_envelope.gd")
const Game=preload("res://simulation/game.gd")
const Reforge=preload("res://domains/prestige/reforge.gd")
static func record(label:String,s,codec,job:Dictionary={})->Dictionary:
	var raw:String=codec.encode(s,100)
	return {"label":label,"sha256":raw.sha256_text(),"envelope":Envelope.pack(raw,7,s.clock.total(),s.clock.away()).sha256_text(),"ticks":str(s.clock.total()),"away":str(s.clock.away()),"job":job.duplicate(true)}
static func trace(initial:String)->Array:
	var codec=Save.new();var loaded:Dictionary=codec.decode_file(initial)
	if loaded.is_empty():return [{"refused":true}]
	var s=loaded.session;var game=Game.new(s)
	var out:Array=[record("loaded",s,codec)]
	game.step(61)
	var job:Dictionary=codec.start_catch_up(s,100,160)
	codec.step_catch_up(s,job,137)
	out.append(record("partial",s,codec,job))
	# Synthetic codec-only partial snapshot; the product UI forbids saving here.
	var reloaded:Dictionary=codec.decode_file(Envelope.pack(codec.encode(s,100),7,s.clock.total(),s.clock.away()))
	out.append(record("partial-reload",reloaded.session,codec,job))
	while not codec.step_catch_up(s,job,137):pass
	out.append(record("finished",s,codec,job))
	game.act("reforge",{"revision":Reforge.revision(s)})
	out.append(record("reforged",s,codec))
	codec.catch_up(s,100,160)
	out.append(record("cursor-noop",s,codec))
	return out

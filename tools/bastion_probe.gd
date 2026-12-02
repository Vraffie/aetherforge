extends RefCounted
const Session=preload("res://domains/excavation_session.gd")
const Save=preload("res://persistence/excavation_save.gd")
const Game=preload("res://simulation/game.gd")
const Reforge=preload("res://domains/prestige/reforge.gd")
static func record(label:String,s,codec)->Dictionary:
	var raw:String=codec.encode(s,100)
	var data:Dictionary=JSON.parse_string(raw)
	return {"label":label,"sha256":raw.sha256_text(),"marks":data.marks,"defense":data.defense,"runtime":data.bastion_runtime}
static func trace(initial:String)->Array:
	var codec=Save.new()
	var loaded:Dictionary=codec.decode(initial)
	if loaded.is_empty():return [{"refused":true}]
	var s=loaded.session
	var game=Game.new(s)
	var out:Array=[record("loaded",s,codec)]
	game.act("resume_run",{})
	game.act("start_run",{})
	game.act("upgrade_defense",{"stat":"force"})
	game.act("set_bastion_speed",{"speed":2})
	for i in range(2):game.step(1200)
	out.append(record("combat",s,codec))
	s=codec.decode(codec.encode(s,100)).session
	game=Game.new(s)
	game.act("resume_run",{})
	game.step(61)
	out.append(record("reloaded",s,codec))
	game.act("reforge",{"revision":Reforge.revision(s)})
	out.append(record("reforged",s,codec))
	codec.catch_up(s,100,160)
	out.append(record("away",s,codec))
	return out

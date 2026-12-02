extends RefCounted
const Session=preload("res://domains/excavation_session.gd")
const Save=preload("res://persistence/excavation_save.gd")
const Game=preload("res://simulation/game.gd")
const Reforge=preload("res://domains/prestige/reforge.gd")
static func record(label:String,s,codec)->Dictionary:
	var raw:String=codec.encode(s,100)
	return {"label":label,"sha256":raw.sha256_text(),"guide":JSON.parse_string(raw).guided_start,"destination":s.guide.destination(s),"instruction":s.guide.instruction(s)}
static func trace(initial:String)->Array:
	var codec=Save.new()
	var loaded:Dictionary=codec.decode(initial)
	if loaded.is_empty():return []
	var s=loaded.session
	var game=Game.new(s)
	var out:Array=[record("loaded",s,codec)]
	out.append({"updated":s.guide.update(s)})
	out.append(record("update",s,codec))
	game.act("set_guide_paused",{"on":false})
	s.guide.update(s)
	game.act("finish_guide",{})
	out.append(record("resume-finish",s,codec))
	game.step(1200)
	s=codec.decode(codec.encode(s,100)).session
	game=Game.new(s)
	game.act("reforge",{"revision":Reforge.revision(s)})
	out.append(record("reforged",s,codec))
	codec.catch_up(s,100,160)
	out.append(record("away",s,codec))
	return out

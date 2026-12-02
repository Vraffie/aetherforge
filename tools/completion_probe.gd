extends RefCounted
const Save=preload("res://persistence/excavation_save.gd")
const Completion=preload("res://domains/completion.gd")
const Game=preload("res://simulation/game.gd")
const Reforge=preload("res://domains/prestige/reforge.gd")
static func record(label:String,codec,s)->Dictionary:
	var before:String=codec.encode(s,100)
	var areas:Array=Completion.areas(s)
	return {"label":label,"areas":areas,"percent":Completion.percent(s),"records":s.ventures.goals.checklist(s),"save":before.sha256_text(),"read_only":before==codec.encode(s,100)}
static func trace(initial:String)->Array:
	var codec=Save.new();var loaded:Dictionary=codec.decode_file(initial)
	if loaded.is_empty():return [{"refused":true}]
	var s=loaded.session;var game=Game.new(s)
	var out:Array=[record("loaded",codec,s)]
	game.step(61)
	out.append(record("advanced",codec,s))
	game.act("reforge",{"revision":Reforge.revision(s)})
	out.append(record("reforged",codec,s))
	var reloaded:Dictionary=codec.decode(codec.encode(s,100))
	out.append(record("reloaded",codec,reloaded.session))
	return out

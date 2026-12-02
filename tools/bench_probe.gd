extends RefCounted
const Session=preload("res://domains/excavation_session.gd")
const Save=preload("res://persistence/excavation_save.gd")
const Game=preload("res://simulation/game.gd")
const Reforge=preload("res://domains/prestige/reforge.gd")
static func record(label:String,s,codec)->Dictionary:
	var raw:String=codec.encode(s,100)
	return {"label":label,"sha256":raw.sha256_text(),"bench":s.bench.encode(),"due":Reforge.due(s),"waiting":s.bench.waiting(s.clock.total())}
static func trace(initial:String)->Array:
	var codec=Save.new();var loaded:Dictionary=codec.decode(initial)
	if loaded.is_empty():return [{"refused":true}]
	var s=loaded.session;var game=Game.new(s)
	var out:Array=[record("loaded",s,codec)]
	for id in ["lessons","breaker","edge","clockwork"]:game.act("buy_bench",{"id":id})
	game.act("set_auto_reforge",{"on":true,"level":20,"minutes":5})
	game.step(61)
	out.append(record("bought",s,codec))
	s=codec.decode(codec.encode(s,100)).session;game=Game.new(s)
	game.act("reforge",{"revision":Reforge.revision(s)})
	out.append(record("reforged",s,codec))
	codec.catch_up(s,100,160)
	out.append(record("away",s,codec))
	return out

extends RefCounted
const Session=preload("res://domains/excavation_session.gd")
const Save=preload("res://persistence/excavation_save.gd")
const Game=preload("res://simulation/game.gd")
const Reforge=preload("res://domains/prestige/reforge.gd")
static func record(label: String,s,codec)->Dictionary:
	var raw: String=codec.encode(s,100)
	return {"label":label,"sha256":raw.sha256_text(),"chests":JSON.parse_string(raw).chests}
static func trace(initial:String)->Array:
	var codec=Save.new()
	var loaded:Dictionary=codec.decode(initial)
	if loaded.is_empty():return []
	var s=loaded.session
	var game=Game.new(s)
	var out:Array=[record("loaded",s,codec)]
	game.act("open_cache")
	game.act("open_coffer")
	out.append(record("opened",s,codec))
	game.act("open_all")
	out.append(record("all",s,codec))
	game.act("reforge",{"revision":Reforge.revision(s)})
	out.append(record("reforged",s,codec))
	game.step(120)
	codec.catch_up(s,100,160)
	out.append(record("away",s,codec))
	return out

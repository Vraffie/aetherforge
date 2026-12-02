extends RefCounted
const Session=preload("res://domains/excavation_session.gd")
const Save=preload("res://persistence/excavation_save.gd")
const Game=preload("res://simulation/game.gd")
const Reforge=preload("res://domains/prestige/reforge.gd")
static func record(label: String,s,codec)->Dictionary:
	var raw: String=codec.encode(s,100)
	return {"label":label,"sha256":raw.sha256_text(),"geodes":JSON.parse_string(raw).geodes}
static func trace(initial:String)->Array:
	var codec=Save.new()
	var loaded:Dictionary=codec.decode(initial)
	if loaded.is_empty():return []
	var s=loaded.session
	var game=Game.new(s)
	var out:Array=[record("loaded",s,codec)]
	for i in range(10):game.act("open_geode")
	out.append(record("opened",s,codec))
	game.act("open_all")
	game.act("strike",{"index":0})
	game.step(1200)
	out.append(record("production",s,codec))
	game.act("reforge",{"revision":Reforge.revision(s)})
	out.append(record("reforged",s,codec))
	codec.catch_up(s,100,160)
	out.append(record("away",s,codec))
	return out

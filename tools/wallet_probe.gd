extends RefCounted
const Session=preload("res://domains/excavation_session.gd")
const Save=preload("res://persistence/excavation_save.gd")
const Game=preload("res://simulation/game.gd")
const Reforge=preload("res://domains/prestige/reforge.gd")
static func record(label: String,s,codec)->Dictionary:
	var raw: String=codec.encode(s,100)
	return {"label":label,"sha256":raw.sha256_text(),"wallet":JSON.parse_string(raw).ventures.wallet}
static func trace(initial:String)->Array:
	var codec=Save.new()
	var loaded:Dictionary=codec.decode(initial)
	if loaded.is_empty():return []
	var s=loaded.session
	var game=Game.new(s)
	var out:Array=[record("loaded",s,codec)]
	game.act("venture_upgrade",{"id":"card_pickman"})
	game.act("venture_start",{"id":"stoke"})
	game.act("venture_start",{"id":"assembler"})
	out.append(record("paid",s,codec))
	game.step(1200)
	game.act("venture_collect",{"id":"parcel"})
	game.act("venture_collect",{"id":"crate"})
	out.append(record("collected",s,codec))
	game.act("reforge",{"revision":Reforge.revision(s)})
	out.append(record("reforged",s,codec))
	codec.catch_up(s,100,160)
	out.append(record("away",s,codec))
	return out

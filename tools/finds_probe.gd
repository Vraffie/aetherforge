extends RefCounted
const Session=preload("res://domains/excavation_session.gd")
const Save=preload("res://persistence/excavation_save.gd")
const Game=preload("res://simulation/game.gd")
const Reforge=preload("res://domains/prestige/reforge.gd")
static func record(label: String,s,codec)->Dictionary:
	var raw: String=codec.encode(s,100)
	var ventures: Dictionary=JSON.parse_string(raw).ventures
	var finds: Dictionary={}
	for key in ["owned","equipped","tries","dry","found","counts","history","growth"]: finds[key]=ventures[key]
	return {"label":label,"sha256":raw.sha256_text(),"finds":finds}
static func trace(initial:String)->Array:
	var codec=Save.new()
	var loaded:Dictionary=codec.decode(initial)
	if loaded.is_empty():return []
	var s=loaded.session
	var game=Game.new(s)
	var out:Array=[record("loaded",s,codec)]
	game.act("venture_upgrade",{"id":"card_pickman"})
	game.act("venture_equip",{"id":"card_pickman"})
	out.append(record("upgraded-equipped",s,codec))
	for slot in range(20): game.act("strike",{"index":slot})
	game.step(120)
	out.append(record("events",s,codec))
	game.act("reforge",{"revision":Reforge.revision(s)})
	out.append(record("reforged",s,codec))
	codec.catch_up(s,100,160)
	out.append(record("away",s,codec))
	return out

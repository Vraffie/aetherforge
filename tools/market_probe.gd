extends RefCounted
const Session=preload("res://domains/excavation_session.gd")
const Save=preload("res://persistence/excavation_save.gd")
const Game=preload("res://simulation/game.gd")
const Reforge=preload("res://domains/prestige/reforge.gd")
static func record(label:String,s,codec)->Dictionary:
	var raw:String=codec.encode(s,100)
	return {"label":label,"sha256":raw.sha256_text(),"market":JSON.parse_string(raw).market,"quotes":[s.market.quote(s,0,25),s.market.quote(s,2,100)],"prices":[s.market.price("whetstone"),s.market.price("sacks"),s.market.price("notes")]}
static func trace(initial:String)->Array:
	var codec=Save.new()
	var loaded:Dictionary=codec.decode(initial)
	if loaded.is_empty():return []
	var s=loaded.session
	var game=Game.new(s)
	var out:Array=[record("loaded",s,codec)]
	game.act("sell_ore",{"tier":-1,"percent":25})
	for id in ["whetstone","sacks","notes"]:game.act("buy_gear",{"id":id})
	game.act("fill_contract")
	game.act("fill_contract")
	out.append(record("actions",s,codec))
	game.act("strike",{"index":0})
	game.step(120)
	out.append(record("production",s,codec))
	game.act("reforge",{"revision":Reforge.revision(s)})
	out.append(record("reforged",s,codec))
	codec.catch_up(s,100,160)
	out.append(record("away",s,codec))
	return out

extends RefCounted
const Session=preload("res://domains/excavation_session.gd")
const Save=preload("res://persistence/excavation_save.gd")
const Game=preload("res://simulation/game.gd")
const Reforge=preload("res://domains/prestige/reforge.gd")
static func record(label:String,s,codec)->Dictionary:
	var raw:String=codec.encode(s,100)
	var data:Dictionary=JSON.parse_string(raw)
	return {"label":label,"sha256":raw.sha256_text(),"pins":data.pins,"access":data.access,"fresh":data.fresh}
static func trace(initial:String)->Array:
	var codec=Save.new()
	var loaded:Dictionary=codec.decode(initial)
	if loaded.is_empty():return []
	var s=loaded.session
	var game=Game.new(s)
	var out:Array=[record("loaded",s,codec)]
	for index in [0,5,6]:s._reward_guardian(index)
	out.append(record("openings",s,codec))
	game.act("see_screen",{"id":"research"})
	game.act("set_pins",{"ids":["reforge","skills"]})
	game.act("set_pins",{"ids":["skills","skills"]})
	out.append(record("actions",s,codec))
	game.step(1200)
	s=codec.decode(codec.encode(s,100)).session
	game=Game.new(s)
	game.act("reforge",{"revision":Reforge.revision(s)})
	out.append(record("reforged",s,codec))
	codec.catch_up(s,100,160)
	out.append(record("away",s,codec))
	return out

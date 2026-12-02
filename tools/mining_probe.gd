extends RefCounted
const Session=preload("res://domains/excavation_session.gd")
const Save=preload("res://persistence/excavation_save.gd")
const Game=preload("res://simulation/game.gd")
const Reforge=preload("res://domains/prestige/reforge.gd")
static func record(label:String,s,codec)->Dictionary:
	var raw:String=codec.encode(s,100)
	return {"label":label,"sha256":raw.sha256_text(),"damage":str(s.strike_damage()),"interval":s.strike_interval(),"respawn":s.respawn_delay(),"plan":s.plan("pickaxe",5)}
static func trace(initial:String)->Array:
	var codec=Save.new()
	var loaded:Dictionary=codec.decode(initial)
	if loaded.is_empty():return [{"refused":true}]
	var s=loaded.session
	var game=Game.new(s)
	var out:Array=[record("loaded",s,codec)]
	game.act("wide_strike",{"index":0,"near":[1,2,2,-1,3]})
	game.act("buy_upgrade",{"id":"pickaxe","limit":5})
	game.act("research_auto_mine")
	game.act("set_auto_mine",{"on":true})
	game.step(61)
	game.act("refine_all")
	out.append(record("mined",s,codec))
	s=codec.decode(codec.encode(s,100)).session
	game=Game.new(s)
	game.act("previous_floor")
	game.act("set_repeat",{"on":false})
	game.act("next_floor")
	game.step(1200)
	out.append(record("reloaded",s,codec))
	game.act("reforge",{"revision":Reforge.revision(s)})
	out.append(record("reforged",s,codec))
	codec.catch_up(s,100,160)
	out.append(record("away",s,codec))
	return out

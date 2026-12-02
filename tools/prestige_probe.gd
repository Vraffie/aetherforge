extends RefCounted
const Session=preload("res://domains/excavation_session.gd")
const Save=preload("res://persistence/excavation_save.gd")
const Game=preload("res://simulation/game.gd")
const Reforge=preload("res://domains/prestige/reforge.gd")
static func record(label:String,s,codec)->Dictionary:
	var raw:String=codec.encode(s,100)
	return {"label":label,"sha256":raw.sha256_text(),"offer":Reforge.preview(s),"due":Reforge.due(s)}
static func trace(initial:String)->Array:
	var codec=Save.new();var loaded:Dictionary=codec.decode(initial)
	if loaded.is_empty():return [{"refused":true}]
	var s=loaded.session;var game=Game.new(s)
	var out:Array=[record("loaded",s,codec)]
	game.act("seed_heirlooms",{"seed":77})
	game.act("unlock_heirloom")
	game.act("upgrade_heirloom",{"id":"maul"})
	game.act("buy_great_heirloom",{"id":"anvil"})
	game.act("buy_bench",{"id":"lessons"})
	game.step(61)
	out.append(record("purchased",s,codec))
	s=codec.decode(codec.encode(s,100)).session;game=Game.new(s)
	game.act("reforge",{"revision":Reforge.revision(s)})
	game.act("unlock_heirloom")
	game.act("upgrade_heirloom",{"id":"maul"})
	out.append(record("reforged",s,codec))
	codec.catch_up(s,100,160)
	out.append(record("away",s,codec))
	return out

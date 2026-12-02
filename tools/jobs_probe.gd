extends RefCounted
const Session=preload("res://domains/excavation_session.gd")
const Save=preload("res://persistence/excavation_save.gd")
const Game=preload("res://simulation/game.gd")
const Reforge=preload("res://domains/prestige/reforge.gd")
static func record(label: String,s,codec)->Dictionary:
	var raw: String=codec.encode(s,100)
	return {"label":label,"sha256":raw.sha256_text(),"jobs":JSON.parse_string(raw).ventures.jobs,"views":{"supplies":s.ventures.view(s,"supplies"),"arcanum":s.ventures.view(s,"arcanum")}}
static func trace(initial:String)->Array:
	var codec=Save.new()
	var loaded:Dictionary=codec.decode(initial)
	if loaded.is_empty():return []
	var s=loaded.session
	var game=Game.new(s)
	var out:Array=[record("loaded",s,codec)]
	for id in ["kiln","kiln","spell_edge","spell_seam","forage"]:game.act("venture_start",{"id":id})
	game.act("venture_repeat",{"id":"kiln"})
	game.act("venture_trade",{"id":"visitor"})
	for id in ["crate","forage","assembler","star","visitor"]:game.act("venture_collect",{"id":id})
	out.append(record("actions",s,codec))
	game.step(120)
	game.act("provision_use",{"id":"waylight","replace":false})
	game.act("provision_use",{"id":"arcane_curd","replace":false})
	out.append(record("timers-flasks",s,codec))
	var middle:Dictionary=codec.decode(codec.encode(s,100))
	if middle.is_empty():return []
	s=middle.session
	game=Game.new(s)
	game.step(1200)
	out.append(record("reloaded-production",s,codec))
	game.act("reforge",{"revision":Reforge.revision(s)})
	out.append(record("reforged",s,codec))
	codec.catch_up(s,100,160)
	out.append(record("away",s,codec))
	return out

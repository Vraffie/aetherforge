extends RefCounted
const Session=preload("res://domains/excavation_session.gd")
const Save=preload("res://persistence/excavation_save.gd")
const Game=preload("res://simulation/game.gd")
const Reforge=preload("res://domains/prestige/reforge.gd")
const Research=preload("res://domains/research/research.gd")
static func record(label:String,s,codec)->Dictionary:
	var raw:String=codec.encode(s,100)
	return {"label":label,"sha256":raw.sha256_text(),"research":JSON.parse_string(raw).research,"offline_limit":codec.offline_limit(s)}
static func trace(initial:String)->Array:
	var codec=Save.new()
	var loaded:Dictionary=codec.decode(initial)
	if loaded.is_empty():return []
	var s=loaded.session
	var game=Game.new(s)
	var out:Array=[record("loaded",s,codec)]
	game.act("cancel_research",{"id":"shift"})
	game.act("start_research",{"id":"tips"})
	game.step(1)
	out.append(record("cancel-complete",s,codec))
	for id in ["lodes","tallies"]:game.act("start_research",{"id":id})
	game.step(1200)
	out.append(record("production",s,codec))
	var mid:Dictionary=codec.decode(codec.encode(s,100))
	if mid.is_empty():return []
	s=mid.session
	game=Game.new(s)
	game.act("reforge",{"revision":Reforge.revision(s)})
	for id in ["tips","lodes"]:game.act("cancel_research",{"id":id})
	out.append(record("reforged-cancel",s,codec))
	codec.catch_up(s,100,160)
	out.append(record("away",s,codec))
	return out

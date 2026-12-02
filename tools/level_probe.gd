extends RefCounted
const Session=preload("res://domains/excavation_session.gd")
const Save=preload("res://persistence/excavation_save.gd")
const Game=preload("res://simulation/game.gd")
const Reforge=preload("res://domains/prestige/reforge.gd")
const Level=preload("res://domains/player_level.gd")
static func record(label:String,s,codec)->Dictionary:
	var raw:String=codec.encode(s,100)
	return {"label":label,"sha256":raw.sha256_text(),"xp":JSON.parse_string(raw).xp,"level":s.player_level(),"limit":s.level_limit()}
static func trace(initial:String)->Array:
	var codec=Save.new()
	var loaded:Dictionary=codec.decode(initial)
	if loaded.is_empty():return []
	var s=loaded.session
	var game=Game.new(s)
	var out:Array=[record("loaded",s,codec)]
	var gains:Array=[]
	for amount in [-1,0,1,100,9223372036854775807]:gains.append(s.gain_xp(amount))
	out.append({"gains":gains})
	out.append(record("capped",s,codec))
	game.step(1200)
	out.append(record("production",s,codec))
	s=codec.decode(codec.encode(s,100)).session
	game=Game.new(s)
	game.act("reforge",{"revision":Reforge.revision(s)})
	out.append(record("reforged",s,codec))
	codec.catch_up(s,100,160)
	out.append(record("away",s,codec))
	return out
